package main

import (
	"bytes"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestUsqlDSN(t *testing.T) {
	c := connection{Driver: "postgres", Host: "::1", Port: 5432, Username: "a b", Password: "fake @:/", Database: "demo", Params: map[string]string{"sslmode": "verify-full"}}
	dsn, err := usqlDSN(c)
	if err != nil {
		t.Fatal(err)
	}
	u, err := url.Parse(dsn)
	if err != nil {
		t.Fatal("invalid PostgreSQL URL")
	}
	pw, ok := u.User.Password()
	if !ok || pw != c.Password || u.User.Username() != c.Username || u.Hostname() != c.Host || u.Query().Get("sslmode") != "verify-full" {
		t.Fatal("incorrect PostgreSQL URL encoding")
	}
	c.Driver, c.Host, c.Port, c.Params = "oracle", "oracle.invalid", 1521, nil
	for _, tc := range []struct {
		database string
		want     string
	}{
		{"sid:demo", "oracle://a%20b:fake%20%40%3A%2F@oracle.invalid:1521?sid=demo"},
		{"service:demo", "oracle://a%20b:fake%20%40%3A%2F@oracle.invalid:1521/demo"},
	} {
		c.Database = tc.database
		if got, err := usqlDSN(c); err != nil || got != tc.want {
			t.Fatal("incorrect Oracle URL")
		}
	}
	c.Driver, c.Database, c.Password = "vertica", "demo", ""
	if got, err := usqlDSN(c); err != nil || got != "vertica://a%20b:@oracle.invalid:1521/demo" {
		t.Fatal("incorrect Vertica URL")
	}
	c.Driver = "h2"
	if _, err := usqlDSN(c); err == nil {
		t.Fatal("H2 should be rejected")
	}
}

func TestUsqlLaunch(t *testing.T) {
	fixture(t)
	dir := t.TempDir()
	stub := filepath.Join(dir, "usql")
	script := `#!/bin/sh
set -eu
test "$#" -eq 0
test "$USQL_DSN" = "postgresql://test:fake-password%20%27%20%40@node1.invalid:5433/demo"
printf 'native usql launched\n'
`
	if err := os.WriteFile(stub, []byte(script), 0700); err != nil {
		t.Fatal(err)
	}
	t.Setenv("PATH", dir+string(os.PathListSeparator)+os.Getenv("PATH"))
	t.Setenv("USQL_DSN", "stale")
	if got := cat(t, "usql", "pg/reader", token("demo")); got != "native usql launched\n" {
		t.Fatal("native usql did not receive expected environment")
	}
	for _, args := range [][]string{
		{"usql", "pg/other", token("demo")},
		{"usql", "h2/reader", token("jdbc:h2:mem:demo")},
	} {
		var b bytes.Buffer
		if err := run(args, &b); err == nil || strings.Contains(b.String(), "launched") {
			t.Fatal("invalid selection launched usql")
		}
	}
}
