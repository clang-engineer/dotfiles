package catalog_test

import (
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"

	"github.com/clang-engineer/dotfiles/tools/db-tools/internal/catalog"
)

func testRecipient(t *testing.T) string {
	t.Helper()
	keys, err := exec.Command("age-keygen").Output()
	if err != nil {
		t.Fatalf("generate fixture key: %v", err)
	}
	var recipient, private string
	for _, line := range strings.Split(string(keys), "\n") {
		if strings.HasPrefix(line, "# public key: ") {
			recipient = strings.TrimPrefix(line, "# public key: ")
		}
		if strings.HasPrefix(line, "AGE-SECRET-KEY-") {
			private = line
		}
	}
	if recipient == "" || private == "" {
		t.Fatal("invalid age-keygen output")
	}
	keyFile := filepath.Join(t.TempDir(), "key.txt")
	if err := os.WriteFile(keyFile, keys, 0600); err != nil {
		t.Fatal(err)
	}
	t.Setenv("SOPS_AGE_KEY_FILE", keyFile)
	return recipient
}

func encryptCatalog(t *testing.T, dir, project, source, recipient string) {
	t.Helper()
	cmd := exec.Command("sops", "encrypt", "--age", recipient, "--input-type", "yaml", "--output-type", "yaml", "/dev/stdin")
	cmd.Stdin = strings.NewReader(source)
	encrypted, err := cmd.Output()
	if err != nil {
		t.Fatalf("encrypt fixture: %v", err)
	}
	if err := os.WriteFile(filepath.Join(dir, project+".sops.yaml"), encrypted, 0o600); err != nil {
		t.Fatal(err)
	}
}

func TestURL(t *testing.T) {
	c := catalog.Connection{Host: "::1", Port: 5432, Username: "a b", Password: "@/", Database: "demo"}
	if got := catalog.URL(c); got != "postgresql://a%20b:%40%2F@[::1]:5432/demo" {
		t.Fatal("incorrect PostgreSQL URL escaping")
	}
	c.Password = ""
	if got := catalog.URL(c); got != "postgresql://a%20b@[::1]:5432/demo" {
		t.Fatal("incorrect password-free PostgreSQL URL")
	}
}

func TestOracleURL(t *testing.T) {
	c := catalog.Connection{Driver: "oracle", Host: "db.example.invalid", Port: 1522, Database: "sid:MICS", Username: "example_user", Password: "safe-password"}
	for _, tc := range []struct{ target, connectData string }{
		{"sid:MICS", "SID=MICS"},
		{"service:mics", "SERVICE_NAME=mics"},
	} {
		c.Database = tc.target
		want := "DRIVER={Oracle};DBQ=(DESCRIPTION=(ADDRESS=(PROTOCOL=TCP)(HOST=db.example.invalid)(PORT=1522))(CONNECT_DATA=(" + tc.connectData + ")));UID=example_user;PWD=safe-password"
		if got := catalog.URL(c); got != want {
			t.Fatal("incorrect Oracle descriptor or credential formatting")
		}
	}
}

func TestReadOracleGroups(t *testing.T) {
	recipient := testRecipient(t)
	source := `ods:
  driver: oracle
  host: db.example.invalid
  port: 1522
  connections:
    reader:
      username: reader
      password: private-marker
      databases: [sid:MICS, service:mics]
`
	for _, tc := range []struct {
		name, source string
		valid        bool
	}{
		{"sid and service", source, true},
		{"invalid target", strings.Replace(source, "sid:MICS", "MICS", 1), false},
		{"empty target", strings.Replace(source, "sid:MICS", "sid:", 1), false},
		{"descriptor injection", strings.Replace(source, "sid:MICS", "sid:MICS)(ROLE=SYSDBA", 1), false},
		{"host injection", strings.Replace(source, "db.example.invalid", "db.example.invalid)(ROLE=SYSDBA", 1), false},
		{"unsupported params", strings.Replace(source, "  connections:", "  params: {sslmode: require}\n  connections:", 1), false},
		{"unsafe username", strings.Replace(source, "username: reader", "username: 'secret-marker;unsafe'", 1), false},
		{"unsafe password", strings.Replace(source, "password: private-marker", "password: 'secret-marker;unsafe'", 1), false},
		{"unsafe braces", strings.Replace(source, "password: private-marker", "password: 'secret-marker{unsafe}'", 1), false},
		{"unsafe whitespace", strings.Replace(source, "password: private-marker", "password: ' secret-marker'", 1), false},
	} {
		t.Run(tc.name, func(t *testing.T) {
			dir := t.TempDir()
			encryptCatalog(t, dir, "oracle", tc.source, recipient)
			_, err := catalog.ReadGroups(dir)
			if tc.valid && err != nil {
				t.Fatal(err)
			}
			if !tc.valid && (err == nil || strings.Contains(err.Error(), "private-marker") || strings.Contains(err.Error(), "secret-marker")) {
				t.Fatal("invalid Oracle entry accepted or leaked credentials")
			}
		})
	}
}

func TestReadH2Groups(t *testing.T) {
	recipient := testRecipient(t)
	const source = `h2-group:
  driver: h2
  connections:
    sa:
      username: sa
      password: ""
      databases: ['jdbc:h2:mem:report;MODE=PostgreSQL']
`
	for _, tc := range []struct {
		name, source string
		valid        bool
	}{
		{"empty password", source, true},
		{"missing password", strings.Replace(source, "      password: \"\"\n", "", 1), true},
		{"missing URL target", strings.Replace(source, "jdbc:h2:mem:report;MODE=PostgreSQL", "jdbc:h2:", 1), false},
		{"invalid URL prefix", strings.Replace(source, "jdbc:h2:mem:report;MODE=PostgreSQL", "jdbc:other:mem:report", 1), false},
		{"host", strings.Replace(source, "  connections:", "  host: example.invalid\n  connections:", 1), false},
		{"port", strings.Replace(source, "  connections:", "  port: 9092\n  connections:", 1), false},
		{"params", strings.Replace(source, "  connections:", "  params: {MODE: PostgreSQL}\n  connections:", 1), false},
	} {
		t.Run(tc.name, func(t *testing.T) {
			dir := t.TempDir()
			encryptCatalog(t, dir, "h2", tc.source, recipient)
			groups, err := catalog.ReadGroups(dir)
			if tc.valid {
				if err != nil || groups["h2-group"].Connections["sa"].Password != "" {
					t.Fatalf("valid H2 group rejected: %v", err)
				}
			} else if err == nil || strings.Contains(err.Error(), "jdbc:") {
				t.Fatal("invalid H2 group accepted or URL exposed")
			}
		})
	}
}
