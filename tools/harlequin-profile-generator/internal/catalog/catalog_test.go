package catalog_test

import (
	"os"
	"os/exec"
	"path/filepath"
	"reflect"
	"strings"
	"testing"

	"github.com/clang-engineer/dotfiles/tools/harlequin-profile-generator/internal/catalog"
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
	t.Setenv("SOPS_AGE_KEY", private)
	t.Setenv("SOPS_AGE_KEY_FILE", "")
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

func TestLegacyOracleRejectsUnsafeCredentials(t *testing.T) {
	dir := t.TempDir()
	encryptCatalog(t, dir, "oracle", `old-oracle:
  driver: oracle
  host: db.example.invalid
  port: 1522
  database: sid:MICS
  username: example
  password: 'secret-marker;unsafe'
`, testRecipient(t))
	if _, err := catalog.Read(dir); err == nil || strings.Contains(err.Error(), "secret-marker") {
		t.Fatal("unsafe legacy Oracle credentials accepted or leaked")
	}
}

func TestReadEncryptedConnectionsAndDuplicate(t *testing.T) {
	recipient := testRecipient(t)
	dir := t.TempDir()
	source := `local-db:
  driver: postgres
  host: "::1"
  port: 5432
  database: demo
  username: test-user
  password: private-marker
  params: {sslmode: disable}
  description: "Local development DB (start service first)"
  label: Ignored annotation
  tools: [nvim]
  schema: public
`
	encryptCatalog(t, dir, "local", source, recipient)
	got, err := catalog.Read(dir)
	if err != nil {
		t.Fatal(err)
	}
	c := got["local-db"]
	if len(got) != 1 || c.Driver != "postgres" || c.Host != "::1" || c.Port != 5432 || c.Database != "demo" || c.Username != "test-user" || c.Password != "private-marker" || c.Params["sslmode"] != "disable" {
		t.Fatal("encrypted connection fields changed")
	}
	encryptCatalog(t, dir, "duplicate", source, recipient)
	if _, err := catalog.Read(dir); err == nil || !strings.Contains(err.Error(), "duplicate connection ID") || strings.Contains(err.Error(), "private-marker") {
		t.Fatal("duplicate IDs accepted or error exposed a secret")
	}
}

func TestReadRejectsEmptyAndLegacySources(t *testing.T) {
	dir := t.TempDir()
	if _, err := catalog.Read(dir); err == nil {
		t.Fatal("empty source accepted")
	}
	if err := os.WriteFile(filepath.Join(dir, "local.toml"), []byte("[local-db]\npassword = 'private-marker'\n"), 0o600); err != nil {
		t.Fatal(err)
	}
	if _, err := catalog.Read(dir); err == nil || !strings.Contains(err.Error(), "no encrypted connection YAML") {
		t.Fatal("legacy plaintext source accepted")
	}
}

func TestReadRejectsInvalidEncryptedSources(t *testing.T) {
	recipient := testRecipient(t)
	for _, tc := range []struct {
		name    string
		project string
		source  string
	}{
		{"invalid project", "Invalid", "local-db:\n  driver: h2\n  url: jdbc:h2:mem:test\n"},
		{"invalid ID", "local", "invalid_id:\n  driver: h2\n  url: jdbc:h2:mem:test\n"},
		{"unknown driver", "local", "local-db:\n  driver: unknown\n"},
		{"missing driver", "local", "local-db:\n  url: jdbc:h2:mem:test\n"},
		{"invalid H2 URL", "local", "local-db:\n  driver: h2\n  url: jdbc:other:mem:test\n"},
		{"H2 params", "local", "local-db:\n  driver: h2\n  url: jdbc:h2:mem:test\n  params: {ssl: 'true'}\n"},
		{"missing host", "local", "local-db:\n  driver: postgres\n  database: demo\n  port: 5432\n"},
		{"missing database", "local", "local-db:\n  driver: vertica\n  host: localhost\n  port: 5433\n"},
		{"missing port", "local", "local-db:\n  driver: postgres\n  host: localhost\n  database: demo\n"},
		{"invalid port", "local", "local-db:\n  driver: postgres\n  host: localhost\n  database: demo\n  port: 65536\n"},
		{"control character", "local", "local-db:\n  driver: h2\n  url: jdbc:h2:mem:test\n  password: \"bad\\nvalue\"\n"},
		{"invalid connection type", "local", "local-db: [h2, jdbc:h2:mem:test]\n"},
		{"invalid port type", "local", "local-db:\n  driver: postgres\n  host: localhost\n  database: demo\n  port: private-marker\n"},
		{"invalid params type", "local", "local-db:\n  driver: postgres\n  host: localhost\n  database: demo\n  port: 5432\n  params: {sslmode: 7}\n"},
		{"null field", "local", "local-db:\n  driver: h2\n  url: jdbc:h2:mem:test\n  username: null\n"},
	} {
		t.Run(tc.name, func(t *testing.T) {
			dir := t.TempDir()
			encryptCatalog(t, dir, tc.project, tc.source, recipient)
			if _, err := catalog.Read(dir); err == nil || strings.Contains(err.Error(), "private-marker") || strings.Contains(err.Error(), "bad\u0001value") {
				t.Fatal("invalid catalog accepted or error exposed a secret")
			}
		})
	}
}

func TestReadGroupsAndLegacyEntries(t *testing.T) {
	recipient := testRecipient(t)
	dir := t.TempDir()
	group := `shared:
  driver: postgres
  host: db.example.invalid
  port: 5432
  params: {sslmode: require}
  connections:
    reporter:
      username: "report user"
      password: private-marker
      databases: ["reports v1", finance]
    writer:
      username: write-user
      password: second-marker
      databases: [finance]
`
	encryptCatalog(t, dir, "groups", group, recipient)
	connections, err := catalog.Read(dir)
	if err != nil || len(connections) != 0 {
		t.Fatal("group-only source should produce no legacy profiles", err)
	}
	groups, err := catalog.ReadGroups(dir)
	if err != nil {
		t.Fatal(err)
	}
	want := catalog.Group{
		Driver: "postgres", Host: "db.example.invalid", Port: 5432,
		Params: map[string]string{"sslmode": "require"},
		Connections: map[string]catalog.Account{
			"reporter": {Username: "report user", Password: "private-marker", Databases: []string{"reports v1", "finance"}},
			"writer":   {Username: "write-user", Password: "second-marker", Databases: []string{"finance"}},
		},
	}
	if !reflect.DeepEqual(groups, map[string]catalog.Group{"shared": want}) {
		t.Fatal("group fields or account-specific databases changed")
	}
	encryptCatalog(t, dir, "passwordless", `passwordless:
  driver: postgres
  host: localhost
  port: 5432
  connections:
    local:
      username: local-user
      password: ""
      databases: [local]
`, recipient)
	groups, err = catalog.ReadGroups(dir)
	if err != nil || groups["passwordless"].Connections["local"].Password != "" {
		t.Fatal("passwordless network group did not load", err)
	}
	if err := os.Remove(filepath.Join(dir, "passwordless.sops.yaml")); err != nil {
		t.Fatal(err)
	}
	encryptCatalog(t, dir, "legacy", `standalone:
  driver: h2
  url: jdbc:h2:mem:test
`, recipient)
	connections, err = catalog.Read(dir)
	if err != nil || len(connections) != 1 || connections["standalone"].URL != "jdbc:h2:mem:test" {
		t.Fatal("mixed catalog did not preserve legacy profiles", err)
	}
	groups, err = catalog.ReadGroups(dir)
	if err != nil || !reflect.DeepEqual(groups, map[string]catalog.Group{"shared": want}) {
		t.Fatal("legacy records changed group selection", err)
	}
	if err := os.Remove(filepath.Join(dir, "groups.sops.yaml")); err != nil {
		t.Fatal(err)
	}
	groups, err = catalog.ReadGroups(dir)
	if err != nil || len(groups) != 0 {
		t.Fatal("legacy-only source should produce no group choices", err)
	}
	connections, err = catalog.Read(dir)
	if err != nil || len(connections) != 1 {
		t.Fatal("legacy-only source changed", err)
	}
}

func TestReadRejectsInvalidGroupsBeforeReturningConnections(t *testing.T) {
	recipient := testRecipient(t)
	const valid = `shared:
  driver: postgres
  host: db.example.invalid
  port: 5432
  connections:
    reporter:
      username: report-user
      password: private-marker
      databases: [reports]
`
	for _, tc := range []struct{ name, source string }{
		{"missing host", strings.Replace(valid, "  host: db.example.invalid\n", "", 1)},
		{"missing port", strings.Replace(valid, "  port: 5432\n", "", 1)},
		{"unsupported driver", strings.Replace(valid, "driver: postgres", "driver: sqlite", 1)},
		{"stale accounts", strings.Replace(valid, "  connections:", "  accounts:", 1)},
		{"mixed stale accounts", strings.Replace(valid, "  connections:", "  accounts: {reporter: {username: private-marker, databases: [reports]}}\n  connections:", 1)},
		{"no connections", strings.Replace(valid, "  connections:\n    reporter:\n      username: report-user\n      password: private-marker\n      databases: [reports]\n", "  connections: {}\n", 1)},
		{"missing username", strings.Replace(valid, "      username: report-user\n", "", 1)},
		{"empty database list", strings.Replace(valid, "databases: [reports]", "databases: []", 1)},
		{"duplicate database", strings.Replace(valid, "databases: [reports]", "databases: [reports, reports]", 1)},
		{"empty database", strings.Replace(valid, "databases: [reports]", `databases: [""]`, 1)},
		{"bad connection alias", strings.Replace(valid, "    reporter:", "    bad_alias:", 1)},
		{"bad group ID", strings.Replace(valid, "shared:", "bad_id:", 1)},
		{"invalid database type", strings.Replace(valid, "databases: [reports]", "databases: private-marker", 1)},
		{"invalid params type", strings.Replace(valid, "  connections:", "  params: {sslmode: 3}\n  connections:", 1)},
		{"null connections", strings.Replace(valid, "  connections:\n    reporter:\n      username: report-user\n      password: private-marker\n      databases: [reports]\n", "  connections: null\n", 1)},
		{"mixed legacy fields", strings.Replace(valid, "  connections:", "  database: private-marker\n  connections:", 1)},
		{"mixed URL", strings.Replace(valid, "  connections:", "  url: private-marker\n  connections:", 1)},
		{"control character", strings.Replace(valid, "databases: [reports]", `databases: ["private-marker\n"]`, 1)},
	} {
		t.Run(tc.name, func(t *testing.T) {
			dir := t.TempDir()
			encryptCatalog(t, dir, "legacy", "standalone:\n  driver: h2\n  url: jdbc:h2:mem:test\n", recipient)
			encryptCatalog(t, dir, "group", tc.source, recipient)
			for _, read := range []func(string) error{
				func(path string) error { _, err := catalog.Read(path); return err },
				func(path string) error { _, err := catalog.ReadGroups(path); return err },
			} {
				if err := read(dir); err == nil || strings.Contains(err.Error(), "private-marker") {
					t.Fatal("invalid group accepted or error exposed credentials")
				}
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

func TestReadRejectsCrossFormatDuplicateIDsAndInvalidLegacyForGroups(t *testing.T) {
	recipient := testRecipient(t)
	dir := t.TempDir()
	encryptCatalog(t, dir, "one", `shared:
  driver: vertica
  host: db.example.invalid
  port: 5433
  connections:
    reporter:
      username: user
      password: private-marker
      databases: [reports]
`, recipient)
	encryptCatalog(t, dir, "two", "shared:\n  driver: h2\n  url: jdbc:h2:mem:test\n", recipient)
	for _, read := range []func(string) error{
		func(path string) error { _, err := catalog.Read(path); return err },
		func(path string) error { _, err := catalog.ReadGroups(path); return err },
	} {
		if err := read(dir); err == nil || !strings.Contains(err.Error(), "duplicate connection ID") {
			t.Fatal("group/legacy ID collision accepted")
		}
	}
	if err := os.Remove(filepath.Join(dir, "two.sops.yaml")); err != nil {
		t.Fatal(err)
	}
	encryptCatalog(t, dir, "two", "standalone:\n  driver: unsupported\n  password: private-marker\n", recipient)
	if _, err := catalog.ReadGroups(dir); err == nil || strings.Contains(err.Error(), "private-marker") {
		t.Fatal("invalid legacy entry accepted by group selection or leaked secret")
	}
}

func TestReadSanitizesDecryptionFailures(t *testing.T) {
	recipient := testRecipient(t)
	dir := t.TempDir()
	encryptCatalog(t, dir, "local", "local-db:\n  driver: h2\n  url: jdbc:h2:mem:test\n  password: private-marker\n", recipient)
	path := filepath.Join(dir, "local.sops.yaml")
	key := os.Getenv("SOPS_AGE_KEY")
	testRecipient(t) // Replace the active key with an unrelated age identity.
	if _, err := catalog.Read(dir); err == nil || !strings.Contains(err.Error(), "local.sops.yaml: decryption failed") || strings.Contains(err.Error(), "private-marker") {
		t.Fatal("wrong age key accepted or error leaked source")
	}
	t.Setenv("SOPS_AGE_KEY", "")
	t.Setenv("SOPS_AGE_KEY_FILE", filepath.Join(t.TempDir(), "missing-key"))
	t.Setenv("SOPS_AGE_KEY_CMD", "")
	if _, err := catalog.Read(dir); err == nil || !strings.Contains(err.Error(), "local.sops.yaml: decryption failed") || strings.Contains(err.Error(), "private-marker") {
		t.Fatal("missing age key accepted or error leaked source")
	}
	t.Setenv("SOPS_AGE_KEY", key)
	if err := os.WriteFile(path, []byte("private-marker: [invalid YAML"), 0o600); err != nil {
		t.Fatal(err)
	}
	if _, err := catalog.Read(dir); err == nil || !strings.Contains(err.Error(), "decryption failed") || strings.Contains(err.Error(), "private-marker") {
		t.Fatal("malformed encrypted source accepted or error leaked source")
	}
	t.Setenv("PATH", t.TempDir())
	if _, err := catalog.Read(dir); err == nil || !strings.Contains(err.Error(), "local.sops.yaml: sops unavailable") {
		t.Fatal("missing sops did not return safe error")
	}
}
