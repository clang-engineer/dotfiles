package main

import (
	"bytes"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"

	"github.com/clang-engineer/dotfiles/tools/db-tools/internal/db"
)

const managedSource = "dotfiles-sops"

type endpoint struct {
	Kind            string `json:"kind"`
	Host            string `json:"host"`
	Port            string `json:"port"`
	Database        string `json:"database"`
	Username        string `json:"username"`
	PasswordCommand string `json:"password_command"`
}

type connection struct {
	Name         string            `json:"name"`
	DBType       string            `json:"db_type"`
	Source       string            `json:"source"`
	FolderPath   string            `json:"folder_path"`
	Endpoint     endpoint          `json:"endpoint"`
	Tunnel       *tunnel           `json:"tunnel,omitempty"`
	Options      map[string]string `json:"options,omitempty"`
	ExtraOptions map[string]string `json:"extra_options,omitempty"`
}

func main() {
	if err := run(os.Args[1:], os.Stdout); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

func run(args []string, out io.Writer) error {
	flags := flag.NewFlagSet("sqlit-sync", flag.ContinueOnError)
	flags.SetOutput(out)
	dryRun := flags.Bool("dry-run", false, "show planned counts without writing")
	includeVertica := flags.Bool("include-vertica", false, "include Vertica targets (requires a Vertica-enabled sqlit build)")
	includeSSH := flags.Bool("include-ssh", false, "include native SSH targets (requires a loopback-bound tunnel implementation)")
	flags.Usage = func() {
		fmt.Fprintln(out, "usage: sqlit-sync [--dry-run] [--include-vertica] [--include-ssh]")
		flags.PrintDefaults()
	}
	if err := flags.Parse(args); err != nil {
		if errors.Is(err, flag.ErrHelp) {
			return nil
		}
		return err
	}
	if flags.NArg() != 0 {
		return errors.New("unexpected arguments; use sqlit-sync --help")
	}
	groups, err := db.LoadGroups()
	if err != nil {
		return err
	}
	desired, skipped, err := generate(groups, *includeVertica, *includeSSH)
	if err != nil {
		return err
	}
	path, err := configPath()
	if err != nil {
		return err
	}
	before, exists, err := readIndex(path)
	if err != nil {
		return err
	}
	data, manual, err := merge(before, desired)
	if err != nil {
		return err
	}
	if !*dryRun {
		if !exists || !bytes.Equal(before, data) {
			// Avoid silently overwriting changes made since the first read.
			current, currentExists, err := readIndex(path)
			if err != nil {
				return err
			}
			if exists != currentExists || !bytes.Equal(before, current) {
				return errors.New("sqlit connections changed during sync; close sqlit and retry")
			}
			if err := writeIndex(path, data); err != nil {
				return err
			}
		}
	}
	action := "Synced"
	if *dryRun {
		action = "Would sync"
	}
	fmt.Fprintf(out, "%s %d managed connection(s); preserved %d unmanaged; skipped %d unsupported target(s).\n", action, len(desired), manual, skipped)
	return nil
}

func generate(groups map[string]db.Group, includeVertica, includeSSH bool) ([]connection, int, error) {
	return generateWithResolver(groups, includeVertica, includeSSH, resolveTunnel)
}

func generateWithResolver(groups map[string]db.Group, includeVertica, includeSSH bool, resolve func(string) (*tunnel, error)) ([]connection, int, error) {
	var result []connection
	skipped := 0
	for groupID, g := range groups {
		if g.Driver != "postgres" && g.Driver != "oracle" && !(includeVertica && g.Driver == "vertica") {
			for _, acct := range g.Connections {
				skipped += len(acct.Databases)
			}
			continue
		}
		var ssh *tunnel
		if g.SSHHost != "" {
			if !includeSSH {
				return nil, 0, fmt.Errorf("%s: native SSH requires --include-ssh and a loopback-bound sqlit build", groupID)
			}
			var err error
			ssh, err = resolve(g.SSHHost)
			if err != nil {
				return nil, 0, fmt.Errorf("%s: %w", groupID, err)
			}
		}
		for accountID, acct := range g.Connections {
			ref := groupID + "/" + accountID
			// sqlit strips stdout from password-command, so do not generate a
			// connection that would silently change the catalog password.
			if strings.TrimSpace(acct.Password) != acct.Password {
				return nil, 0, fmt.Errorf("%s: sqlit cannot preserve surrounding password whitespace", ref)
			}
			for _, target := range acct.Databases {
				c := connection{
					Name:       ref + "/" + target,
					Source:     managedSource,
					FolderPath: "SOPS/" + groupID,
					Tunnel:     ssh,
					Endpoint: endpoint{
						Kind: "tcp", Host: g.Host, Port: strconv.Itoa(g.Port),
						Database: target, Username: acct.Username,
						PasswordCommand: "db-password " + ref,
					},
				}
				switch g.Driver {
				case "postgres":
					c.DBType = "postgresql"
					c.ExtraOptions = g.Params
					for key := range g.Params {
						// extra_options overrides the driver's endpoint and
						// password kwargs; never allow a second target/source.
						switch strings.ToLower(key) {
						case "host", "hostaddr", "port", "database", "dbname", "user", "username", "dsn", "service", "servicefile", "passfile":
							return nil, 0, fmt.Errorf("%s: PostgreSQL address or credential override is unsupported", ref)
						}
					}
				case "vertica":
					c.DBType = "vertica"
					for key, value := range g.Params {
						if key != "tlsmode" && key != "sslmode" {
							return nil, 0, fmt.Errorf("%s: unsupported Vertica parameter", ref)
						}
						if c.Options != nil {
							return nil, 0, fmt.Errorf("%s: duplicate Vertica TLS mode", ref)
						}
						switch value {
						case "prefer", "default":
							value = "default"
						case "disable", "require", "verify-ca", "verify-full":
						default:
							return nil, 0, fmt.Errorf("%s: unsupported Vertica TLS mode", ref)
						}
						c.Options = map[string]string{"tls_mode": value}
					}
				case "oracle":
					c.DBType = "oracle"
					kind, name, ok := strings.Cut(target, ":")
					if !ok || name == "" {
						return nil, 0, fmt.Errorf("%s: invalid Oracle target", ref)
					}
					c.Endpoint.Database = name
					switch kind {
					case "sid":
						c.Options = map[string]string{"oracle_connection_type": "sid", "oracle_sid": name}
					case "service":
						c.Options = map[string]string{"oracle_connection_type": "service_name"}
					default:
						return nil, 0, fmt.Errorf("%s: invalid Oracle target type", ref)
					}
				}
				result = append(result, c)
			}
		}
	}
	sort.Slice(result, func(i, j int) bool { return result[i].Name < result[j].Name })
	return result, skipped, nil
}

// Preserve raw unmanaged entries (including unknown fields) and top-level
// metadata. Only replace entries explicitly marked with our source.
func merge(data []byte, desired []connection) ([]byte, int, error) {
	payload := map[string]json.RawMessage{}
	var old []json.RawMessage
	if data != nil {
		switch trimmed := bytes.TrimSpace(data); {
		case len(trimmed) > 0 && trimmed[0] == '[':
			if err := json.Unmarshal(trimmed, &old); err != nil {
				return nil, 0, errors.New("invalid legacy sqlit connection index")
			}
		case len(trimmed) > 0 && trimmed[0] == '{':
			if err := json.Unmarshal(trimmed, &payload); err != nil {
				return nil, 0, errors.New("invalid sqlit connection index")
			}
			var version int
			if err := json.Unmarshal(payload["version"], &version); err != nil || (version != 1 && version != 2) {
				return nil, 0, errors.New("unsupported sqlit connection index version")
			}
			if raw := bytes.TrimSpace(payload["connections"]); len(raw) == 0 || raw[0] != '[' || json.Unmarshal(raw, &old) != nil {
				return nil, 0, errors.New("invalid sqlit connections array")
			}
		default:
			return nil, 0, errors.New("invalid sqlit connection index")
		}
	}
	names := map[string]bool{}
	all := make([]json.RawMessage, 0, len(old)+len(desired))
	for _, raw := range old {
		var header struct {
			Name   string `json:"name"`
			Source string `json:"source"`
		}
		if err := json.Unmarshal(raw, &header); err != nil || header.Name == "" {
			return nil, 0, errors.New("invalid saved sqlit connection")
		}
		if header.Source == managedSource {
			continue
		}
		if names[header.Name] {
			return nil, 0, errors.New("duplicate unmanaged sqlit connection name")
		}
		names[header.Name] = true
		all = append(all, raw)
	}
	manual := len(all)
	for _, c := range desired {
		if names[c.Name] {
			return nil, 0, fmt.Errorf("connection name collision: %s; rename the unmanaged connection", c.Name)
		}
		names[c.Name] = true
		raw, err := json.Marshal(c)
		if err != nil {
			return nil, 0, err
		}
		all = append(all, raw)
	}
	encoded, err := json.Marshal(all)
	if err != nil {
		return nil, 0, err
	}
	payload["connections"] = encoded
	payload["version"] = json.RawMessage("2")
	result, err := json.MarshalIndent(payload, "", "  ")
	return append(result, '\n'), manual, err
}

func configPath() (string, error) {
	home, err := os.UserHomeDir()
	if err != nil {
		return "", err
	}
	expand := func(path string) string {
		if path == "~" {
			return home
		}
		if strings.HasPrefix(path, "~/") {
			return filepath.Join(home, path[2:])
		}
		return path
	}
	if override := os.Getenv("SQLIT_CONFIG_DIR"); override != "" {
		return filepath.Join(expand(override), "connections.json"), nil
	}
	base := os.Getenv("XDG_CONFIG_HOME")
	if base == "" {
		base = filepath.Join(home, ".config")
	}
	dir := filepath.Join(expand(base), "sqlit")
	// Let native sqlit handle its legacy config migration first.
	if info, err := os.Stat(filepath.Join(home, ".sqlit")); err == nil && info.IsDir() {
		hasCore := false
		for _, name := range []string{"settings.json", "connections.json", "credentials.json"} {
			if _, err := os.Stat(filepath.Join(dir, name)); err == nil {
				hasCore = true
			} else if !errors.Is(err, os.ErrNotExist) {
				return "", err
			}
		}
		if !hasCore {
			return "", errors.New("legacy ~/.sqlit exists; launch and close sqlit once before syncing")
		}
	} else if err != nil && !errors.Is(err, os.ErrNotExist) {
		return "", err
	}
	return filepath.Join(dir, "connections.json"), nil
}

func readIndex(path string) ([]byte, bool, error) {
	info, err := os.Lstat(path)
	if errors.Is(err, os.ErrNotExist) {
		return nil, false, nil
	}
	if err != nil {
		return nil, false, err
	}
	if !info.Mode().IsRegular() {
		return nil, false, errors.New("refusing to replace non-regular sqlit connection file")
	}
	data, err := os.ReadFile(path)
	return data, true, err
}

// Atomic replacement, with private permissions even for a newly created file.
func writeIndex(path string, data []byte) error {
	dir := filepath.Dir(path)
	if err := os.MkdirAll(dir, 0700); err != nil {
		return err
	}
	file, err := os.CreateTemp(dir, ".sqlit-sync-*")
	if err != nil {
		return err
	}
	defer os.Remove(file.Name())
	if _, err := file.Write(data); err != nil {
		file.Close()
		return err
	}
	if err := file.Close(); err != nil {
		return err
	}
	return os.Rename(file.Name(), path)
}
