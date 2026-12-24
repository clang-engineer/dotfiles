package app

import (
	"crypto/sha256"
	"fmt"
	"io"
	"net/url"
	"os"
	"os/exec"
	"path/filepath"
	"slices"
	"strings"
	"testing"

	"github.com/BurntSushi/toml"
)

const groupFixture = `alpha-group:
  driver: postgres
  host: example.invalid
  port: 5432
  params: {sslmode: disable}
  connections:
    second-account:
      username: second user
      password: second-secret
      databases: [second-only]
    first-account:
      username: "first user'"
      password: 'pw'';$(touch "$INJECTED")'
      databases: ['db'';$(touch "$INJECTED")', shared db]
zeta-group:
  driver: vertica
  host: vertica.invalid
  port: 5433
  connections:
    first-account:
      username: 'vertica''user'
      password: 'v'';$(touch "$INJECTED")'
      databases: [warehouse]
`

const h2GroupFixture = `h2-group:
  driver: h2
  connections:
    empty-account:
      username: "sa';$(touch \"$INJECTED\")"
      password: ""
      databases: ["jdbc:h2:mem:one';$(touch \"$INJECTED\")", "jdbc:h2:mem:shared"]
    other-account:
      username: other
      password: secret
      databases: ["jdbc:h2:mem:other"]
`

func groupSource(t *testing.T, source string) string {
	t.Helper()
	dir := setupCatalog(t)
	writeEncryptedCatalog(t, dir, "local", source, fixtureRecipient(t))
	if err := initializeSource(dir); err != nil {
		t.Fatal(err)
	}
	return dir
}

func commandOutput(t *testing.T, args ...string) (string, int, error) {
	t.Helper()
	reader, writer, err := os.Pipe()
	if err != nil {
		t.Fatal(err)
	}
	previous := os.Stdout
	os.Stdout = writer
	defer func() { os.Stdout = previous }()
	code, runErr := Run(args)
	if err := writer.Close(); err != nil {
		t.Fatal(err)
	}
	output, err := io.ReadAll(reader)
	if err != nil {
		t.Fatal(err)
	}
	if err := reader.Close(); err != nil {
		t.Fatal(err)
	}
	return string(output), code, runErr
}

func databaseToken(database string) string {
	return fmt.Sprintf("%x", sha256.Sum256([]byte(database)))
}

func TestGroupCandidatesAreAccountScopedAndReadOnly(t *testing.T) {
	dir := groupSource(t, fixture+groupFixture)
	path := defaultConfigPath()
	before, err := os.ReadFile(path)
	if err != nil {
		t.Fatal(err)
	}
	for _, tc := range []struct {
		args []string
		want string
	}{
		{[]string{"--list-groups"}, "alpha-group\nzeta-group\n"},
		{[]string{"--list-connections", "alpha-group"}, "first-account\nsecond-account\n"},
		{[]string{"--list-databases", "alpha-group", "first-account"}, fmt.Sprintf("%s\tdb';$(touch \"$INJECTED\")\n%s\tshared db\n", databaseToken("db';$(touch \"$INJECTED\")"), databaseToken("shared db"))},
		{[]string{"--list-databases", "alpha-group", "second-account"}, databaseToken("second-only") + "\tsecond-only\n"},
	} {
		output, code, err := commandOutput(t, tc.args...)
		if err != nil || code != 0 || output != tc.want || strings.Contains(output, "second-secret") || strings.Contains(output, "pw'") {
			t.Fatalf("candidate %q: code=%d err=%v output=%q", tc.args, code, err, output)
		}
	}
	for _, args := range [][]string{
		{"--list-connections", "removed-group"},
		{"--list-databases", "alpha-group", "removed-account"},
		{"--render-command", "alpha-group", "first-account", "2"},
		{"--render-command", "alpha-group", "first-account", "01"},
		{"--render-command", "alpha-group", "second-account", databaseToken("shared db")},
	} {
		output, code, err := commandOutput(t, args...)
		if code != 1 || err == nil || output != "" || strings.Contains(err.Error(), "secret") {
			t.Fatalf("invalid candidate %q: code=%d err=%v output=%q", args, code, err, output)
		}
	}
	if output, code, err := commandOutput(t, "--list-databases", "alpha-group", "removed-account"); code != 1 || err == nil || err.Error() != "unknown connection" || output != "" {
		t.Fatalf("unknown connection: %d %v %q", code, err, output)
	}
	if output, code, err := commandOutput(t, "--list-accounts", "alpha-group"); code != 2 || err != nil || !strings.Contains(output, "--list-connections GROUP") || strings.Contains(output, "--list-accounts") {
		t.Fatalf("stale flag accepted: %d %v %q", code, err, output)
	}
	writeEncryptedCatalog(t, dir, "local", fixture+strings.Replace(groupFixture, "databases: [second-only]", "databases: [new-only]", 1), fixtureRecipient(t))
	if output, code, err := commandOutput(t, "--render-command", "alpha-group", "second-account", databaseToken("second-only")); code != 1 || err == nil || output != "" {
		t.Fatalf("stale database token was accepted: %d %v %q", code, err, output)
	}
	after, err := os.ReadFile(path)
	if err != nil || !slices.Equal(before, after) {
		t.Fatal("candidate operations wrote generator config")
	}
	if _, err := os.Stat(filepath.Join(configBase(), "db", "harlequin.toml")); !os.IsNotExist(err) {
		t.Fatal("candidate operations wrote native profiles")
	}
}

func TestRenderSSHCommand(t *testing.T) {
	groupSource(t, groupFixture+h2GroupFixture+`oracle-fixture:
  driver: oracle
  host: oracle.invalid
  port: 1521
  connections:
    first-account:
      username: example
      password: example-password
      databases: [service:EXAMPLE]
`)
	for _, tc := range []struct {
		group, database, forward, target string
	}{
		{"alpha-group", "shared db", "127.0.0.1:5432:example.invalid:5432", "@example.invalid:5432/shared%20db?hostaddr=127.0.0.1&sslmode=disable"},
		{"zeta-group", "warehouse", "127.0.0.1:5433:vertica.invalid:5433", "SERVER={127.0.0.1};PORT=5433;DATABASE={warehouse}"},
		{"oracle-fixture", "service:EXAMPLE", "127.0.0.1:1521:oracle.invalid:1521", "(HOST=127.0.0.1)(PORT=1521))(CONNECT_DATA=(SERVICE_NAME=EXAMPLE))"},
	} {
		output, code, err := commandOutput(t, "--render-ssh-command", "test-bastion", tc.group, "first-account", databaseToken(tc.database))
		prefix := "harlequin --ssh-host 'test-bastion' --ssh-forward '" + tc.forward + "' --adapter "
		if err != nil || code != 0 || !strings.HasPrefix(output, prefix) || !strings.Contains(output, tc.target) {
			t.Fatalf("fixture %s: code=%d err=%v output=%q", tc.group, code, err, output)
		}
	}
	if output, code, err := commandOutput(t, "--list-forward-ports"); code != 0 || err != nil || output != "1521\n5432\n5433\n" {
		t.Fatalf("forward port candidates: %d %v %q", code, err, output)
	}
	custom, code, err := commandOutput(t, "--render-ssh-command", "test-bastion", "zeta-group", "first-account", databaseToken("warehouse"), "15432")
	if code != 0 || err != nil || !strings.Contains(custom, "--ssh-forward '127.0.0.1:15432:vertica.invalid:5433'") || !strings.Contains(custom, "SERVER={127.0.0.1};PORT=15432;DATABASE={warehouse}") {
		t.Fatalf("custom port: %d %v %q", code, err, custom)
	}
	if selected, code, err := commandOutput(t, "--render-ssh-command-selected", "test-bastion", "15432", "zeta-group", "first-account", databaseToken("warehouse")); code != 0 || err != nil || selected != custom {
		t.Fatalf("navi selection rendered differently: %d %v", code, err)
	}
	for _, args := range [][]string{
		{"--render-ssh-command", "-oProxyCommand=unsafe", "alpha-group", "first-account", databaseToken("shared db")},
		{"--render-ssh-command", "test-bastion", "zeta-group", "first-account", databaseToken("warehouse"), "0"},
		{"--render-ssh-command", "test-bastion", "zeta-group", "first-account", databaseToken("warehouse"), "65536"},
		{"--render-ssh-command", "test-bastion", "zeta-group", "first-account", databaseToken("warehouse"), "15432;echo unsafe"},
		{"--render-ssh-command-selected", "-oProxyCommand=unsafe", "15432", "zeta-group", "first-account", databaseToken("warehouse")},
		{"--render-ssh-command-selected", "test-bastion", "65536", "zeta-group", "first-account", databaseToken("warehouse")},
		{"--render-ssh-command-selected", "test-bastion", "15432", "h2-group", "other-account", databaseToken("jdbc:h2:mem:other")},
		{"--render-ssh-command", "test-bastion", "h2-group", "other-account", databaseToken("jdbc:h2:mem:other")},
		{"--render-ssh-command", "test-bastion", "alpha-group", "first-account", databaseToken("unknown")},
		{"--render-ssh-command", "test-bastion", "unknown-group", "first-account", databaseToken("shared db")},
		{"--render-ssh-command", "test-bastion", "alpha-group", "unknown-account", databaseToken("shared db")},
	} {
		if output, code, err := commandOutput(t, args...); code != 1 || err == nil || output != "" {
			t.Fatalf("invalid tunnel: code=%d err=%v output=%q", code, err, output)
		}
	}
}

func TestH2CandidateIsolation(t *testing.T) {
	groupSource(t, h2GroupFixture)
	for _, tc := range []struct{ account, want string }{
		{"empty-account", databaseToken("jdbc:h2:mem:one';$(touch \"$INJECTED\")") + "\tjdbc:h2:mem:one';$(touch \"$INJECTED\")\n" + databaseToken("jdbc:h2:mem:shared") + "\tjdbc:h2:mem:shared\n"},
		{"other-account", databaseToken("jdbc:h2:mem:other") + "\tjdbc:h2:mem:other\n"},
	} {
		output, code, err := commandOutput(t, "--list-databases", "h2-group", tc.account)
		if err != nil || code != 0 || output != tc.want {
			t.Fatalf("H2 candidates: %d %v %q", code, err, output)
		}
	}
	output, code, err := commandOutput(t, "--render-command", "h2-group", "other-account", databaseToken("jdbc:h2:mem:shared"))
	if code != 1 || err == nil || output != "" {
		t.Fatalf("cross-account H2 candidate accepted: %d %v %q", code, err, output)
	}
}

func TestGroupOnlySyncRemovesRetiredProfile(t *testing.T) {
	dir := groupSource(t, fixture+groupFixture)
	if _, err := syncCatalog(); err != nil {
		t.Fatal(err)
	}
	path := filepath.Join(configBase(), "db", "harlequin.toml")
	var mixed struct{ Profiles map[string]any }
	if _, err := toml.DecodeFile(path, &mixed); err != nil || len(mixed.Profiles) != 1 || mixed.Profiles["local-db"] == nil {
		t.Fatalf("mixed catalog generated unexpected profiles: %v %v", mixed.Profiles, err)
	}
	writeEncryptedCatalog(t, dir, "local", groupFixture, fixtureRecipient(t))
	legacy, err := syncCatalog()
	if err != nil || len(legacy) != 0 {
		t.Fatalf("group-only generation: %v %v", legacy, err)
	}
	var output struct{ Profiles map[string]any }
	if _, err := toml.DecodeFile(path, &output); err != nil || len(output.Profiles) != 0 {
		t.Fatalf("retired legacy profile retained: %v %v", output.Profiles, err)
	}
}

func TestGroupValidationDoesNotWriteOrRevealSecrets(t *testing.T) {
	dir := groupSource(t, fixture+groupFixture)
	if _, err := syncCatalog(); err != nil {
		t.Fatal(err)
	}
	path := filepath.Join(configBase(), "db", "harlequin.toml")
	before, err := os.ReadFile(path)
	if err != nil {
		t.Fatal(err)
	}
	writeEncryptedCatalog(t, dir, "local", strings.Replace(groupFixture, "databases: [warehouse]", "databases: [warehouse, warehouse]", 1), fixtureRecipient(t))
	for _, operation := range [][]string{{"--list-groups"}, {"--list-databases", "alpha-group", "first-account"}, {"--render-command", "alpha-group", "first-account", "0"}} {
		output, code, err := commandOutput(t, operation...)
		if code != 1 || err == nil || output != "" || strings.Contains(err.Error(), "second-secret") || strings.Contains(err.Error(), "warehouse") {
			t.Fatalf("invalid encrypted group leaked data: %d %v %q", code, err, output)
		}
	}
	if _, err := syncCatalog(); err == nil {
		t.Fatal("invalid group accepted during sync")
	}
	after, err := os.ReadFile(path)
	if err != nil || !slices.Equal(before, after) {
		t.Fatal("invalid group changed native profiles")
	}
	t.Setenv("SOPS_AGE_KEY", "")
	t.Setenv("SOPS_AGE_KEY_FILE", filepath.Join(t.TempDir(), "no-key"))
	output, code, err := commandOutput(t, "--list-groups")
	if code != 1 || err == nil || output != "" || strings.Contains(err.Error(), "second-secret") {
		t.Fatalf("decryption failure leaked catalog: %d %v %q", code, err, output)
	}
}

func TestRenderedCommandsPassLiteralArgumentsAcrossShells(t *testing.T) {
	groupSource(t, groupFixture+h2GroupFixture)
	bin := t.TempDir()
	argsPath := filepath.Join(t.TempDir(), "args")
	injected := filepath.Join(t.TempDir(), "injected")
	if err := os.WriteFile(filepath.Join(bin, "harlequin"), []byte("#!/bin/sh\nprintf '%s\\000' \"$@\" > \"$ARGS_FILE\"\n"), 0o700); err != nil {
		t.Fatal(err)
	}
	for _, tc := range []struct {
		group, account, index, adapter, part string
	}{
		{"alpha-group", "first-account", databaseToken("db';$(touch \"$INJECTED\")"), "postgres", "db';$(touch \"$INJECTED\")"},
		{"zeta-group", "first-account", databaseToken("warehouse"), "odbc-vertica", "DRIVER={Vertica};SERVER={vertica.invalid};PORT=5433;DATABASE={warehouse};UID={vertica'user};PWD={v';$(touch \"$INJECTED\")}"},
		{"h2-group", "empty-account", databaseToken("jdbc:h2:mem:one';$(touch \"$INJECTED\")"), "h2", "jdbc:h2:mem:one';$(touch \"$INJECTED\")"},
		{"h2-group", "other-account", databaseToken("jdbc:h2:mem:other"), "h2", "jdbc:h2:mem:other"},
	} {
		line, code, err := commandOutput(t, "--render-command", tc.group, tc.account, tc.index)
		if code != 0 || err != nil || !strings.HasPrefix(line, "harlequin --adapter "+tc.adapter+" ") {
			t.Fatalf("render command: %d %v %q", code, err, line)
		}
		for _, shell := range []string{"bash", "zsh", "fish"} {
			t.Run(shell+"/"+tc.group, func(t *testing.T) {
			if err := os.Remove(argsPath); err != nil && !os.IsNotExist(err) {
				t.Fatal(err)
			}
			shellArgs := []string{"-c", line}
			if shell == "zsh" {
				shellArgs[0] = "-fc" // Isolate from the user's interactive startup scripts.
			}
			cmd := exec.Command(shell, shellArgs...)
			cmd.Env = append(os.Environ(), "PATH="+bin+":"+os.Getenv("PATH"), "ARGS_FILE="+argsPath, "INJECTED="+injected)
			if output, err := cmd.CombinedOutput(); err != nil {
				t.Fatalf("shell rejected command: %v %q", err, output)
			}
			data, err := os.ReadFile(argsPath)
			if err != nil {
				t.Fatal(err)
			}
			args := strings.Split(strings.TrimSuffix(string(data), "\x00"), "\x00")
			if len(args) < 3 || args[0] != "--adapter" || args[1] != tc.adapter {
				t.Fatalf("incorrect arguments: %q", args)
			}
			if tc.adapter == "h2" {
				username, password := "sa';$(touch \"$INJECTED\")", ""
				if tc.account == "other-account" {
					username, password = "other", "secret"
				}
				if len(args) != 7 || args[2] != "--user" || args[3] != username || args[4] != "--password" || args[5] != password || args[6] != tc.part {
					t.Fatalf("H2 command lost selected values: %q", args)
				}
			} else if len(args) != 3 {
				t.Fatalf("incorrect network arguments: %q", args)
			}
			if tc.adapter == "odbc-vertica" && args[2] != tc.part {
				t.Fatalf("Vertica connection lost selected values: %q", args)
			}
			if tc.adapter == "postgres" {
				parsed, err := url.Parse(args[2])
				if err != nil {
					t.Fatal(err)
				}
				password, exists := parsed.User.Password()
				if parsed.Scheme != "postgresql" || parsed.Host != "example.invalid:5432" || parsed.User.Username() != "first user'" || !exists || password != "pw';$(touch \"$INJECTED\")" || parsed.Path != "/"+tc.part || parsed.Query().Get("sslmode") != "disable" {
					t.Fatalf("PostgreSQL connection lost selected values: %q", args)
				}
			}
			if _, err := os.Stat(injected); !os.IsNotExist(err) {
				t.Fatal("injected shell syntax was executed")
			}
		})
	}
	}
}
