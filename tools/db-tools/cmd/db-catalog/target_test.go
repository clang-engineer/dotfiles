package main

import "testing"

func TestURL(t *testing.T) {
	c := connection{Host: "::1", Port: 5432, Username: "a b", Password: "@/", Database: "demo"}
	if got := connectionURL(c); got != "postgresql://a%20b:%40%2F@[::1]:5432/demo" {
		t.Fatal("incorrect PostgreSQL URL escaping")
	}
	c.Password = ""
	if got := connectionURL(c); got != "postgresql://a%20b@[::1]:5432/demo" {
		t.Fatal("incorrect password-free PostgreSQL URL")
	}
}

func TestOracleURL(t *testing.T) {
	c := connection{Driver: "oracle", Host: "db.example.invalid", Port: 1522, Database: "sid:MICS", Username: "example_user", Password: "safe-password"}
	for _, tc := range []struct{ target, connectData string }{
		{"sid:MICS", "SID=MICS"},
		{"service:mics", "SERVICE_NAME=mics"},
	} {
		c.Database = tc.target
		want := "DRIVER={Oracle};DBQ=(DESCRIPTION=(ADDRESS=(PROTOCOL=TCP)(HOST=db.example.invalid)(PORT=1522))(CONNECT_DATA=(" + tc.connectData + ")));UID=example_user;PWD=safe-password"
		if got := connectionURL(c); got != want {
			t.Fatal("incorrect Oracle descriptor or credential formatting")
		}
	}
}
