package main

import (
	"bytes"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
)

func fixture(t *testing.T) {
	t.Helper()
	t.Setenv("XDG_CONFIG_HOME", t.TempDir())
	dir := filepath.Join(os.Getenv("XDG_CONFIG_HOME"), "db", "connections")
	if err := os.MkdirAll(dir, 0700); err != nil {
		t.Fatal(err)
	}
	key, err := exec.Command("age-keygen").Output()
	if err != nil {
		t.Fatal(err)
	}
	file := filepath.Join(t.TempDir(), "age-key")
	if err = os.WriteFile(file, key, 0600); err != nil {
		t.Fatal(err)
	}
	t.Setenv("SOPS_AGE_KEY_FILE", file)
	var recipient string
	for _, l := range strings.Split(string(key), "\n") {
		if strings.HasPrefix(l, "# public key: ") {
			recipient = strings.TrimPrefix(l, "# public key: ")
		}
	}
	src := `pg:
  driver: postgres
  host: node1.invalid
  port: 5433
  ssh_host: jump
  connections:
    reader:
      username: test
      password: "fake-password ' @"
      databases: [demo]
    other:
      username: other
      password: unavailable
      databases: [other]
ora:
  driver: oracle
  host: oracle.invalid
  port: 1521
  connections:
    reader:
      username: test
      password: oracle-fake
      databases: [service:demo]
vert:
  driver: vertica
  host: vertica.invalid
  port: 5433
  ssh_host: other-jump
  connections:
    reader:
      username: test
      password: 'fake};password'
      databases: [demo]
h2:
  driver: h2
  connections:
    reader:
      username: sa
      password: ""
      databases: [jdbc:h2:mem:demo]
`
	cmd := exec.Command("sops", "encrypt", "--age", recipient, "--input-type", "yaml", "--output-type", "yaml", "/dev/stdin")
	cmd.Stdin = strings.NewReader(src)
	out, err := cmd.Output()
	if err != nil {
		t.Fatal(err)
	}
	if err = os.WriteFile(filepath.Join(dir, "fixture.sops.yaml"), out, 0600); err != nil {
		t.Fatal(err)
	}
}
func cat(t *testing.T, args ...string) string {
	t.Helper()
	var b bytes.Buffer
	if err := run(args, &b); err != nil {
		t.Fatal(err)
	}
	return b.String()
}

func TestRegisteredSource(t *testing.T) {
	fixture(t)
	configDir := filepath.Join(os.Getenv("XDG_CONFIG_HOME"), "db")
	dir := filepath.Join(t.TempDir(), "registered")
	if err := os.Rename(filepath.Join(configDir, "connections"), dir); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(configDir, "config.toml"), []byte("custom = true\n[tool]\nname = 'legacy'\n[connection]\nname = 'legacy'\n"), 0600); err != nil {
		t.Fatal(err)
	}
	cat(t, "init", dir)
	config, err := os.ReadFile(filepath.Join(configDir, "config.toml"))
	if err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(string(config), "custom = true") || strings.Contains(string(config), "legacy") {
		t.Fatal("configuration migration changed")
	}
	if got := cat(t, "validate"); got != "Database catalog validated.\n" {
		t.Fatal("registered catalog validation failed")
	}
	resolver := buildResolver(t)
	out, err := exec.Command(resolver, "pg/reader", "--option").Output()
	if err != nil || string(out) != "--password=fake-password ' @" {
		t.Fatal("registered password resolution failed")
	}
}

func TestCandidatesAndFragments(t *testing.T) {
	fixture(t)
	if got := cat(t, "groups", "postgres"); got != "pg\n" {
		t.Fatal("wrong postgres filter")
	}
	if got := cat(t, "groups", "ssh"); got != "ora\npg\nvert\n" {
		t.Fatal("wrong SSH filter")
	}
	if got := cat(t, "ssh-hosts"); got != "jump\nother-jump\n" {
		t.Fatal("wrong mapped SSH hosts")
	}
	for _, x := range []struct{ host, want string }{
		{"jump", "postgres\n"},
		{"other-jump", "vertica\n"},
		{"unmapped", ""},
	} {
		if got := cat(t, "drivers", x.host); got != x.want {
			t.Fatalf("wrong SSH driver filter: %s: %q", x.host, got)
		}
	}
	for _, x := range []struct{ driver, host, want string }{
		{"postgres", "jump", "pg\n"},
		{"vertica", "other-jump", "vert\n"},
		{"ssh", "jump", "pg\n"},
		{"oracle", "jump", ""},
		{"postgres", "other-jump", ""},
	} {
		if got := cat(t, "groups", x.driver, x.host); got != x.want {
			t.Fatalf("wrong SSH group filter: %s %s: %q", x.driver, x.host, got)
		}
	}
	if got := cat(t, "connections", "pg"); got != "other\nreader\n" {
		t.Fatal("wrong connections")
	}
	if got := cat(t, "databases", "pg/reader"); got != token("demo")+"\tdemo\n" {
		t.Fatal("wrong database scope")
	}
	if got := cat(t, "port", "pg"); got != "5433\n" {
		t.Fatal("wrong default port")
	}
	for _, x := range []struct{ ref, db, want string }{
		{"pg/reader", "demo", "--adapter postgres"},
		{"ora/reader", "service:demo", "--adapter odbc-oracle"},
		{"vert/reader", "demo", "--adapter odbc-vertica"},
		{"h2/reader", "jdbc:h2:mem:demo", "--adapter h2"},
	} {
		got := cat(t, "args", x.ref, token(x.db))
		if !strings.Contains(got, x.want) || !strings.Contains(got, "$(db-password ") || strings.Contains(got, "fake-password") || strings.Contains(got, "oracle-fake") || strings.Contains(got, "fake};password") {
			t.Fatalf("bad fragment for %s", x.ref)
		}
	}
	got := cat(t, "ssh-args", "pg/reader", token("demo"), "15432")
	for _, want := range []string{"127.0.0.1:15432:node1.invalid:5433", "node1.invalid:15432", "hostaddr=127.0.0.1"} {
		if !strings.Contains(got, want) {
			t.Fatalf("missing SSH field %s", want)
		}
	}
	for _, args := range [][]string{{"args", "pg/other", token("demo")}, {"ssh-args", "h2/reader", token("jdbc:h2:mem:demo"), "1234"}, {"ssh-args", "pg/reader", token("demo"), "65536"}, {"groups", "postgres", ""}, {"ssh-hosts", "extra"}, {"drivers", ""}} {
		var b bytes.Buffer
		if err := run(args, &b); err == nil || b.Len() != 0 {
			t.Fatal("invalid candidate allowed")
		}
	}
}
func TestPassword(t *testing.T) {
	fixture(t)
	resolver := buildResolver(t)
	for _, x := range []struct {
		args []string
		want string
	}{
		{[]string{"pg/reader"}, "fake-password ' @"},
		{[]string{"pg/reader", "--option"}, "--password=fake-password ' @"},
		{[]string{"h2/reader", "--option"}, "--password="},
		{[]string{"vert/reader", "--odbc-prefix", "DRIVER={Vertica};PWD="}, "DRIVER={Vertica};PWD={fake}};password}"},
		{[]string{"ora/reader", "--odbc-prefix", "DRIVER={Oracle};PWD="}, "DRIVER={Oracle};PWD=oracle-fake"},
	} {
		var b bytes.Buffer
		cmd := exec.Command(resolver, x.args...)
		cmd.Stdout = &b
		if err := cmd.Run(); err != nil || b.String() != x.want {
			t.Fatal("password encoding failed")
		}
	}
	var b bytes.Buffer
	cmd := exec.Command(resolver, "missing/reader", "--option")
	cmd.Stdout = &b
	if err := cmd.Run(); err == nil || b.String() != "--db-password-resolution-failed" {
		t.Fatal("failure must produce invalid option")
	}
}
func TestShellFragment(t *testing.T) {
	fixture(t)
	resolver := buildResolver(t)
	for _, shell := range []string{"bash", "zsh", "fish"} {
		exe, err := exec.LookPath(shell)
		if err != nil {
			t.Logf("skip absent %s", shell)
			continue
		}
		t.Setenv("PATH", filepath.Dir(resolver)+string(os.PathListSeparator)+os.Getenv("PATH"))
		for _, x := range []struct{ ref, db, want string }{{"pg/reader", "demo", "--password=fake-password ' @"}, {"h2/reader", "jdbc:h2:mem:demo", "--password="}, {"vert/reader", "demo", "PWD={fake}};password}"}} {
			fragment := cat(t, "args", x.ref, token(x.db))
			cmd := exec.Command(exe, "-c", fmt.Sprintf("printf '%%s\\n' %s", fragment))
			out, e := cmd.CombinedOutput()
			if e != nil || !strings.Contains(string(out), x.want) {
				t.Fatalf("%s failed for %s", shell, x.ref)
			}
		}
	}
}

func TestSingleHostSSH(t *testing.T) {
	c := connection{Driver: "postgres", Host: "a.invalid,b.invalid", Port: 5432}
	if _, _, err := sshTarget(&c, 15432); err == nil {
		t.Fatal("multi-host SSH must be rejected")
	}
}

func buildResolver(t *testing.T) string {
	t.Helper()
	resolver := filepath.Join(t.TempDir(), "db-password")
	// Exercise the real sibling command without using real credentials.
	cmd := exec.Command("go", "build", "-buildvcs=false", "-o", resolver, "../db-password")
	if out, err := cmd.CombinedOutput(); err != nil {
		t.Fatalf("build resolver: %s", out)
	}
	return resolver
}
