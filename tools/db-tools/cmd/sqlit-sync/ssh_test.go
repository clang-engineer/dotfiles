package main

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestParseTunnel(t *testing.T) {
	home := t.TempDir()
	if err := os.Mkdir(filepath.Join(home, ".ssh"), 0700); err != nil {
		t.Fatal(err)
	}
	key := filepath.Join(home, ".ssh", "id_test")
	if err := os.WriteFile(key, []byte("synthetic fixture"), 0600); err != nil {
		t.Fatal(err)
	}
	config := strings.Join([]string{
		"hostname jump.invalid",
		"user reader",
		"port 2222",
		"identityfile ~/.ssh/missing",
		"identityfile ~/.ssh/id_test",
		"proxycommand none",
	}, "\n")
	got, err := parseTunnel(config, home)
	if err != nil || got.Host != "jump.invalid" || got.Username != "reader" ||
		got.Port != "2222" || got.KeyPath != key || !got.Enabled || got.AuthType != "key" {
		t.Fatalf("invalid tunnel: %v", err)
	}
	for _, unsupported := range []string{"proxyjump proxy.invalid", "proxycommand ssh -W %h:%p bridge"} {
		if _, err := parseTunnel(config+"\n"+unsupported, home); err == nil {
			t.Fatal("unsupported proxy accepted")
		}
	}
	if _, err := parseTunnel(strings.ReplaceAll(config, "id_test", "missing"), home); err == nil {
		t.Fatal("missing identity accepted")
	}
	if _, err := parseTunnel(strings.ReplaceAll(config, "2222", "invalid"), home); err == nil {
		t.Fatal("invalid port accepted")
	}
}
