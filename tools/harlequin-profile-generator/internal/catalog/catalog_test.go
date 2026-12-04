package catalog_test

import (
	"os"
	"os/exec"
	"path/filepath"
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
