package app

import (
	"net/url"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
)

const multiHostFixture = `multi-group:
  driver: postgres
  host: db-one.invalid,db-two.invalid
  port: 5432
  params: {target_session_attrs: primary, sslmode: verify-full}
  connections:
    writer:
      username: "test' user"
      password: "pw';$(touch \"$INJECTED\")"
      databases: ["app db"]
`

func TestMultiHostSSHCommand(t *testing.T) {
	groupSource(t, multiHostFixture)
	token := databaseToken("app db")
	line, code, err := commandOutput(t, "--render-ssh-command", "test-bastion", "multi-group", "writer", token)
	if code != 0 || err != nil {
		t.Fatalf("multi-host command failed: code=%d err=%v", code, err)
	}
	bin := t.TempDir()
	argsPath := filepath.Join(t.TempDir(), "args")
	injected := filepath.Join(t.TempDir(), "injected")
	if err := os.WriteFile(filepath.Join(bin, "harlequin"), []byte("#!/bin/sh\nprintf '%s\\000' \"$@\" > \"$ARGS_FILE\"\n"), 0o700); err != nil {
		t.Fatal(err)
	}
	for _, shell := range []string{"bash", "zsh", "fish"} {
		t.Run(shell, func(t *testing.T) {
			flags := []string{"-c", line}
			if shell == "zsh" {
				flags[0] = "-fc"
			}
			cmd := exec.Command(shell, flags...)
			cmd.Env = append(os.Environ(), "PATH="+bin+":"+os.Getenv("PATH"), "ARGS_FILE="+argsPath, "INJECTED="+injected)
			if output, err := cmd.CombinedOutput(); err != nil {
				t.Fatalf("shell rejected generated command: %v %q", err, output)
			}
			data, err := os.ReadFile(argsPath)
			if err != nil {
				t.Fatal(err)
			}
			args := strings.Split(strings.TrimSuffix(string(data), "\x00"), "\x00")
			if len(args) != 9 || args[0] != "--ssh-host" || args[1] != "test-bastion" || args[2] != "--ssh-forward" || args[3] != "127.0.0.1:5432:db-one.invalid:5432" || args[4] != "--ssh-forward" || args[5] != "127.0.0.1:5433:db-two.invalid:5432" || args[6] != "--adapter" || args[7] != "postgres" {
				t.Fatalf("wrong forwarded arguments: %q", args[:min(len(args), 8)])
			}
			u, err := url.Parse(args[8])
			if err != nil {
				t.Fatal(err)
			}
			password, exists := u.User.Password()
			if u.Scheme != "postgresql" || u.Host != "db-one.invalid:5432,db-two.invalid:5433" || u.Path != "/app db" || u.User.Username() != "test' user" || !exists || password != "pw';$(touch \"$INJECTED\")" || u.Query().Get("hostaddr") != "127.0.0.1,127.0.0.1" || u.Query().Get("target_session_attrs") != "primary" || u.Query().Get("sslmode") != "verify-full" {
				t.Fatal("multi-host URL lost selected settings")
			}
			if _, err := os.Stat(injected); !os.IsNotExist(err) {
				t.Fatal("injected shell syntax was executed")
			}
		})
	}
	custom, code, err := commandOutput(t, "--render-ssh-command", "test-bastion", "multi-group", "writer", token, "15432")
	if code != 0 || err != nil || !strings.Contains(custom, "127.0.0.1:15432:db-one.invalid:5432") || !strings.Contains(custom, "127.0.0.1:15433:db-two.invalid:5432") || !strings.Contains(custom, "db-one.invalid:15432,db-two.invalid:15433") {
		t.Fatal("multi-host custom port not propagated")
	}
	if output, code, err := commandOutput(t, "--render-ssh-command", "test-bastion", "multi-group", "writer", token, "65535"); code != 1 || err == nil || output != "" {
		t.Fatal("multi-host port overflow accepted")
	}
	direct, code, err := commandOutput(t, "--render-command", "multi-group", "writer", token)
	if code != 0 || err != nil || !strings.HasPrefix(direct, "harlequin --adapter postgres ") || !strings.Contains(direct, "db-one.invalid,db-two.invalid:5432") || !strings.Contains(direct, "target_session_attrs=primary") {
		t.Fatal("direct multi-host command changed")
	}
}

func TestMultiHostSSHRejectsUnsafeTargets(t *testing.T) {
	for _, tc := range []struct {
		host, driver string
	}{
		{"db-one.invalid,-oProxyCommand=unsafe", "postgres"},
		{"db-one.invalid,", "postgres"},
		{"db-one.invalid,db-two.invalid", "vertica"},
		{strings.Repeat("db.invalid,", 65536-15432) + "db.invalid", "postgres"},
	} {
		conn := connection{Driver: tc.driver, Host: tc.host, Port: 5432, Username: "user", Password: "secret-marker"}
		command, dbURL, err := sshCommand(&conn, "test-bastion", 15432)
		if err == nil || command != "" || dbURL != "" || strings.Contains(err.Error(), "secret-marker") {
			t.Fatalf("invalid destination accepted or leaked credentials: %v", err)
		}
	}
}
