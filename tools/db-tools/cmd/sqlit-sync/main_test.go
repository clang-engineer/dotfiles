package main

import (
	"bytes"
	"encoding/json"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"

	"github.com/clang-engineer/dotfiles/tools/db-tools/internal/db"
)

func groups() map[string]db.Group {
	return map[string]db.Group{
		"pg": {
			Project: "dev", Driver: "postgres", Host: "pg.invalid", Port: 5433,
			Params: map[string]string{"sslmode": "verify-full", "sslrootcert": "/test/ca.crt"},
			Connections: map[string]db.Account{
				"reader": {Username: "reader", Password: "synthetic-password", Databases: []string{"z", "a"}},
			},
		},
		"ora": {
			Project: "dev", Driver: "oracle", Host: "ora.invalid", Port: 1521,
			Connections: map[string]db.Account{
				"reader": {Username: "reader", Password: "synthetic-oracle", Databases: []string{"sid:ORCL", "service:demo"}},
			},
		},
		"vert": {
			Driver: "vertica", Host: "vert.invalid", Port: 5433,
			Connections: map[string]db.Account{"reader": {Databases: []string{"demo"}}},
		},
		"h2": {
			Driver:      "h2",
			Connections: map[string]db.Account{"reader": {Databases: []string{"jdbc:h2:mem:demo"}}},
		},
	}
}

func TestGenerate(t *testing.T) {
	got, skipped, err := generate(groups(), false, false)
	if err != nil || skipped != 2 || len(got) != 4 {
		t.Fatalf("generate: count=%d skipped=%d err=%v", len(got), skipped, err)
	}
	if c := got[0]; c.Name != "ora/reader/service:demo" || c.FolderPath != "dev" || c.Endpoint.Database != "demo" || c.Options["oracle_connection_type"] != "service_name" {
		t.Fatal("service mapping incorrect")
	}
	if c := got[1]; c.Name != "ora/reader/sid:ORCL" || c.Endpoint.Database != "ORCL" || c.Options["oracle_sid"] != "ORCL" {
		t.Fatal("SID mapping incorrect")
	}
	if c := got[2]; c.Name != "pg/reader/a" || c.FolderPath != "dev" || c.DBType != "postgresql" || c.Endpoint.Port != "5433" || c.Endpoint.PasswordCommand != "db-password pg/reader" || c.ExtraOptions["sslmode"] != "verify-full" || c.ExtraOptions["sslrootcert"] != "/test/ca.crt" {
		t.Fatal("PostgreSQL mapping incorrect")
	}
	raw, err := json.Marshal(got)
	if err != nil || bytes.Contains(raw, []byte("synthetic-")) {
		t.Fatal("catalog passwords must not appear in output")
	}
}

func TestUnsafeParameters(t *testing.T) {
	for _, key := range []string{"hostaddr", "DBNAME", "service", "passfile"} {
		g := groups()
		g["pg"].Params[key] = "override"
		if _, _, err := generate(g, false, false); err == nil {
			t.Fatalf("allowed unexpected parameter %s", key)
		}
	}
	g := groups()
	pg := g["pg"]
	a := pg.Connections["reader"]
	a.Password = " synthetic "
	pg.Connections["reader"] = a
	if _, _, err := generate(g, false, false); err == nil {
		t.Fatal("allowed password that sqlit would trim")
	}
}

func TestMergeOwnership(t *testing.T) {
	desired, _, _ := generate(groups(), false, false)
	old := []byte(`{"version":2,"extension":{"kept":true},"connections":[
		{"name":"mine","db_type":"sqlite","endpoint":{"kind":"file","path":"demo.db"},"future":7},
		{"name":"cloud","source":"aws","db_type":"postgresql"},
		{"name":"old","source":"dotfiles-sops"},
		{"name":"pg/reader/a","source":"dotfiles-sops","old":"field"}]}`)
	result, manual, err := merge(old, desired)
	if err != nil || manual != 2 {
		t.Fatalf("merge: count=%d err=%v", manual, err)
	}
	var payload struct {
		Version     int                          `json:"version"`
		Extension   map[string]bool              `json:"extension"`
		Connections []map[string]json.RawMessage `json:"connections"`
	}
	if err := json.Unmarshal(result, &payload); err != nil {
		t.Fatal(err)
	}
	if payload.Version != 2 || !payload.Extension["kept"] || len(payload.Connections) != 6 || string(payload.Connections[0]["future"]) != "7" || string(payload.Connections[1]["source"]) != `"aws"` || bytes.Contains(result, []byte(`"old"`)) {
		t.Fatal("unmanaged records or ownership handling incorrect")
	}
	again, _, err := merge(result, desired)
	if err != nil || !bytes.Equal(again, result) {
		t.Fatal("sync must be idempotent")
	}
	removed, manual, err := merge(result, nil)
	if err != nil || manual != 2 || bytes.Contains(removed, []byte(managedSource)) {
		t.Fatal("stale managed targets were not removed")
	}
}

func TestLegacyAndInvalidInputs(t *testing.T) {
	desired, _, _ := generate(groups(), false, false)
	if v, manual, err := merge([]byte(`[{"name":"local"}]`), desired); err != nil || manual != 1 || !bytes.Contains(v, []byte(`"version": 2`)) {
		t.Fatal("legacy index migration failed")
	}
	for _, input := range []string{"", "{", "null", `{"version":3,"connections":[]}`, `{"version":2,"connections":null}`, `[{"name":"pg/reader/a"}]`, `[{"name":"x"},{"name":"x"}]`, `[null]`} {
		if _, _, err := merge([]byte(input), desired); err == nil {
			t.Fatal("accepted invalid or colliding index")
		}
	}
}

func TestConfigPath(t *testing.T) {
	home := t.TempDir()
	t.Setenv("HOME", home)
	t.Setenv("XDG_CONFIG_HOME", "")
	t.Setenv("SQLIT_CONFIG_DIR", "")
	path, err := configPath()
	if err != nil || path != filepath.Join(home, ".config", "sqlit", "connections.json") {
		t.Fatal("default path mismatch")
	}
	legacy := filepath.Join(home, ".sqlit")
	if err := os.Mkdir(legacy, 0700); err != nil {
		t.Fatal(err)
	}
	if _, err := configPath(); err == nil {
		t.Fatal("legacy migration guard missing")
	}
	t.Setenv("XDG_CONFIG_HOME", t.TempDir())
	t.Setenv("SQLIT_CONFIG_DIR", "~/custom")
	path, err = configPath()
	if err != nil || path != filepath.Join(home, "custom", "connections.json") {
		t.Fatal("explicit path mismatch")
	}
	t.Setenv("SQLIT_CONFIG_DIR", "")
	if err := os.Remove(legacy); err != nil {
		t.Fatal(err)
	}
	path, err = configPath()
	if err != nil || path != filepath.Join(os.Getenv("XDG_CONFIG_HOME"), "sqlit", "connections.json") {
		t.Fatal("XDG path mismatch")
	}
}

func TestSyncWithEncryptedFixture(t *testing.T) {
	if _, err := exec.LookPath("sops"); err != nil {
		t.Skip("sops unavailable")
	}
	if _, err := exec.LookPath("age-keygen"); err != nil {
		t.Skip("age-keygen unavailable")
	}
	home := t.TempDir()
	t.Setenv("HOME", home)
	t.Setenv("XDG_CONFIG_HOME", filepath.Join(home, "config"))
	t.Setenv("SQLIT_CONFIG_DIR", filepath.Join(home, "sqlit"))
	key, err := exec.Command("age-keygen").Output()
	if err != nil {
		t.Fatal(err)
	}
	keyFile := filepath.Join(home, "test-age-key")
	if err := os.WriteFile(keyFile, key, 0600); err != nil {
		t.Fatal(err)
	}
	t.Setenv("SOPS_AGE_KEY_FILE", keyFile)
	var recipient string
	for _, line := range strings.Split(string(key), "\n") {
		if strings.HasPrefix(line, "# public key: ") {
			recipient = strings.TrimPrefix(line, "# public key: ")
		}
	}
	dir := filepath.Join(os.Getenv("XDG_CONFIG_HOME"), "db", "connections")
	if err := os.MkdirAll(dir, 0700); err != nil {
		t.Fatal(err)
	}
	cmd := exec.Command("sops", "encrypt", "--age", recipient, "--input-type", "yaml", "--output-type", "yaml", "/dev/stdin")
	cmd.Stdin = strings.NewReader(`pg:
  driver: postgres
  host: pg.invalid
  port: 5432
  params: {sslmode: require}
  connections:
    reader:
      username: reader
      password: synthetic-secret
      databases: [demo]
`)
	encrypted, err := cmd.Output()
	if err != nil {
		t.Fatal(err)
	}
	file := filepath.Join(dir, "fixture.sops.yaml")
	if err := os.WriteFile(file, encrypted, 0600); err != nil {
		t.Fatal(err)
	}
	path := filepath.Join(os.Getenv("SQLIT_CONFIG_DIR"), "connections.json")
	var out bytes.Buffer
	if err := run([]string{"--dry-run"}, &out); err != nil || !strings.Contains(out.String(), "Would sync 1") {
		t.Fatalf("dry-run: %s %v", out.String(), err)
	}
	if _, err := os.Stat(path); !os.IsNotExist(err) {
		t.Fatal("dry-run wrote connection file")
	}
	if err := run(nil, &out); err != nil {
		t.Fatal(err)
	}
	first, _, err := readIndex(path)
	if err != nil || !bytes.Contains(first, []byte("db-password pg/reader")) || !bytes.Contains(first, []byte(`"folder_path": "fixture"`)) || bytes.Contains(first, []byte("synthetic-secret")) {
		t.Fatal("incorrect generated config")
	}
	info, err := os.Stat(path)
	if err != nil || info.Mode().Perm() != 0600 {
		t.Fatal("config permissions must be private")
	}
	// A failing catalog decryption must not modify the existing file.
	if err := os.WriteFile(file, []byte("invalid encrypted data"), 0600); err != nil {
		t.Fatal(err)
	}
	if err := run(nil, &out); err == nil {
		t.Fatal("invalid catalog accepted")
	}
	after, _, err := readIndex(path)
	if err != nil || !bytes.Equal(first, after) {
		t.Fatal("failed catalog modified connection file")
	}
}

func TestRefuseSymlink(t *testing.T) {
	dir := t.TempDir()
	dest := filepath.Join(dir, "unrelated")
	if err := os.WriteFile(dest, []byte("unrelated"), 0600); err != nil {
		t.Fatal(err)
	}
	path := filepath.Join(dir, "connections.json")
	if err := os.Symlink(dest, path); err != nil {
		t.Fatal(err)
	}
	if _, _, err := readIndex(path); err == nil {
		t.Fatal("symlink accepted")
	}
}

func TestGenerateVerticaOptInAndTunnel(t *testing.T) {
	g := groups()
	vert := g["vert"]
	vert.SSHHost = "test-jump"
	vert.Params = map[string]string{"tlsmode": "require"}
	vert.Connections["reader"] = db.Account{Username: "reader", Password: "synthetic-secret", Databases: []string{"demo"}}
	g["vert"] = vert
	resolved := 0
	resolve := func(alias string) (*tunnel, error) {
		if alias != "test-jump" {
			t.Fatal("incorrect SSH alias")
		}
		resolved++
		return &tunnel{Enabled: true, Host: "jump.invalid", Port: "2222", Username: "ssh-user", AuthType: "key", KeyPath: "/test/key"}, nil
	}
	got, skipped, err := generateWithResolver(g, false, false, resolve)
	if err != nil || len(got) != 4 || skipped != 2 || resolved != 0 {
		t.Fatal("stable version must not generate or resolve Vertica")
	}
	if _, _, err := generateWithResolver(g, true, false, resolve); err == nil || resolved != 0 {
		t.Fatal("SSH mapping must never fall back to direct access")
	}
	got, skipped, err = generateWithResolver(g, true, true, resolve)
	if err != nil || len(got) != 5 || skipped != 1 || resolved != 1 {
		t.Fatal("development version must generate Vertica and resolve SSH once")
	}
	c := got[4]
	if c.DBType != "vertica" || c.Endpoint.Host != "vert.invalid" || c.Endpoint.Port != "5433" ||
		c.Endpoint.Database != "demo" || c.Endpoint.PasswordCommand != "db-password vert/reader" ||
		c.Tunnel == nil || c.Tunnel.Host != "jump.invalid" || c.Tunnel.Port != "2222" ||
		c.Tunnel.Username != "ssh-user" || c.Tunnel.KeyPath != "/test/key" || c.Options["tls_mode"] != "require" {
		t.Fatal("incorrect Vertica endpoint or native SSH mapping")
	}
	raw, err := json.Marshal(c)
	if err != nil || bytes.Contains(raw, []byte("synthetic-secret")) {
		t.Fatal("generated connection must not include a password")
	}
}

func TestTunnelFailureStopsSync(t *testing.T) {
	g := groups()
	pg := g["pg"]
	pg.SSHHost = "missing"
	g["pg"] = pg
	if got, _, err := generateWithResolver(g, false, true, func(string) (*tunnel, error) {
		return nil, os.ErrNotExist
	}); err == nil || got != nil {
		t.Fatal("failed SSH resolution must not produce direct connections")
	}
}

func TestVerticaUnexpectedParamsRejected(t *testing.T) {
	for _, key := range []string{"host", "port", "user", "database", "ssl", "backup_server_node"} {
		g := groups()
		v := g["vert"]
		v.Params = map[string]string{key: "override"}
		g["vert"] = v
		if _, _, err := generate(g, true, false); err == nil {
			t.Fatalf("unexpected Vertica parameter accepted: %s", key)
		}
	}
}
