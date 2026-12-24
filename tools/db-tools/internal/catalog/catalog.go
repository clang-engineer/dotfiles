// Package catalog loads and validates Harlequin database connection sources.
package catalog

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net"
	"net/url"
	"os/exec"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
)

// Connection is a selected database target.
type Connection struct {
	Driver   string            `json:"driver"`
	URL      string            `json:"url"`
	Host     string            `json:"host"`
	Port     int               `json:"port"`
	Database string            `json:"database"`
	Username string            `json:"username"`
	Password string            `json:"password"`
	Params   map[string]string `json:"params"`
}

// Account pairs credentials with the databases they may access.
type Account struct {
	Username  string   `json:"username"`
	Password  string   `json:"password"`
	Databases []string `json:"databases"`
}

// Group shares server settings across named connections.
type Group struct {
	Driver      string             `json:"driver"`
	Host        string             `json:"host"`
	Port        int                `json:"port"`
	Params      map[string]string  `json:"params"`
	Connections map[string]Account `json:"connections"`
}

var slug = regexp.MustCompile(`^[a-z0-9][a-z0-9-]*$`)

// ReadGroups decrypts and validates grouped catalogs.
func ReadGroups(dir string) (map[string]Group, error) {
	files, err := filepath.Glob(filepath.Join(dir, "*.sops.yaml"))
	if err != nil {
		return nil, err
	}
	if len(files) == 0 {
		return nil, errors.New("no encrypted connection YAML files found; run db-catalog init /path/to/connections")
	}
	groups := map[string]Group{}
	for _, path := range files {
		name := filepath.Base(path)
		project := strings.TrimSuffix(name, ".sops.yaml")
		if !slug.MatchString(project) {
			return nil, fmt.Errorf("invalid project filename: %s", name)
		}
		// Output contains secrets: never attach the command's stdout or stderr to errors.
		plaintext, err := exec.Command("sops", "decrypt", "--output-type", "json", path).Output()
		if err != nil {
			if errors.Is(err, exec.ErrNotFound) {
				return nil, fmt.Errorf("%s: sops unavailable", name)
			}
			return nil, fmt.Errorf("%s: decryption failed", name)
		}
		entries, err := decodeEntries(plaintext)
		if err != nil {
			return nil, fmt.Errorf("%s: invalid connection JSON", name)
		}
		for id, fields := range entries {
			if _, exists := groups[id]; exists {
				return nil, fmt.Errorf("%s: duplicate connection ID", name)
			}
			if _, stale := fields["accounts"]; stale {
				return nil, fmt.Errorf("%s: invalid connection JSON", name)
			}
			if _, isGroup := fields["connections"]; !isGroup {
				return nil, fmt.Errorf("%s: legacy connection is unsupported", name)
			}
			g, err := decodeGroup(fields)
			if err != nil {
				return nil, fmt.Errorf("%s: invalid connection JSON", name)
			}
			if err := validateGroup(id, g); err != nil {
				return nil, fmt.Errorf("%s: %w", name, err)
			}
			groups[id] = g
		}
	}
	if len(groups) == 0 {
		return nil, errors.New("catalog contains no connections")
	}
	return groups, nil
}

// decodeEntries rejects duplicate IDs and incorrectly typed top-level entries.
func decodeEntries(data []byte) (map[string]map[string]json.RawMessage, error) {
	decoder := json.NewDecoder(bytes.NewReader(data))
	token, err := decoder.Token()
	if err != nil || token != json.Delim('{') {
		return nil, errors.New("invalid top-level mapping")
	}
	entries := map[string]map[string]json.RawMessage{}
	for decoder.More() {
		key, err := decoder.Token()
		if err != nil {
			return nil, err
		}
		id, ok := key.(string)
		if !ok {
			return nil, errors.New("invalid connection ID")
		}
		if _, exists := entries[id]; exists {
			return nil, errors.New("duplicate connection ID")
		}
		var fields map[string]json.RawMessage
		if err := decoder.Decode(&fields); err != nil || fields == nil {
			return nil, errors.New("invalid connection mapping")
		}
		entries[id] = fields
	}
	if _, err := decoder.Token(); err != nil {
		return nil, err
	}
	if _, err := decoder.Token(); err != io.EOF {
		return nil, errors.New("trailing JSON value")
	}
	return entries, nil
}

func decodeGroup(fields map[string]json.RawMessage) (Group, error) {
	var g Group
	for _, field := range []string{"url", "database", "username", "password"} {
		if _, present := fields[field]; present {
			return g, errors.New("mixed connection fields")
		}
	}
	for field, value := range fields {
		var target any
		switch field {
		case "driver":
			target = &g.Driver
		case "host":
			target = &g.Host
		case "port":
			target = &g.Port
		case "params":
			target = &g.Params
		case "connections":
			target = &g.Connections
		default:
			continue
		}
		if bytes.Equal(bytes.TrimSpace(value), []byte("null")) {
			return g, errors.New("null group field")
		}
		if err := json.Unmarshal(value, target); err != nil {
			return g, err
		}
	}
	return g, nil
}

func validateGroup(id string, g Group) error {
	invalid := func(field string) error { return fmt.Errorf("invalid group %s", field) }
	if !slug.MatchString(id) {
		return invalid("ID")
	}
	if g.Driver != "postgres" && g.Driver != "vertica" && g.Driver != "h2" && g.Driver != "oracle" {
		return invalid("driver")
	}
	if g.Driver == "h2" {
		if g.Host != "" || g.Port != 0 || len(g.Params) != 0 {
			return invalid("H2 host/port/params")
		}
	} else if g.Host == "" || strings.Contains(g.Host, ",") || g.Port < 1 || g.Port > 65535 {
		return invalid("host/port")
	}
	if g.Driver == "oracle" && (len(g.Params) != 0 || strings.ContainsAny(g.Host, "();{}=")) {
		return invalid("Oracle host/params")
	}
	if len(g.Connections) == 0 {
		return invalid("connections")
	}
	if hasControl(g.Host) {
		return invalid("control character")
	}
	for key, value := range g.Params {
		if hasControl(key) || hasControl(value) || strings.Contains(strings.ToLower(key), "password") || strings.Contains(strings.ToLower(key), "secret") || strings.Contains(strings.ToLower(key), "token") {
			return invalid("control character")
		}
	}
	for alias, account := range g.Connections {
		if !slug.MatchString(alias) || account.Username == "" || len(account.Databases) == 0 {
			return invalid("connection")
		}
		if hasControl(account.Username) || hasControl(account.Password) {
			return invalid("control character")
		}
		if g.Driver == "oracle" && (!safeOracleCredential(account.Username) || !safeOracleCredential(account.Password)) {
			return invalid("connection credentials")
		}
		seen := map[string]bool{}
		for _, database := range account.Databases {
			if database == "" || hasControl(database) || seen[database] || (g.Driver == "h2" && (!strings.HasPrefix(database, "jdbc:h2:") || len(database) == len("jdbc:h2:") || strings.Contains(strings.ToLower(database), "password="))) || (g.Driver == "oracle" && !validOracleTarget(database)) {
				return invalid("database")
			}
			seen[database] = true
		}
	}
	return nil
}

func safeOracleCredential(value string) bool {
	return !strings.ContainsAny(value, ";{}") && strings.TrimSpace(value) == value
}

func validOracleTarget(target string) bool {
	for _, prefix := range []string{"sid:", "service:"} {
		if strings.HasPrefix(target, prefix) {
			name := strings.TrimPrefix(target, prefix)
			return name != "" && !strings.ContainsAny(name, "/();{}=")
		}
	}
	return false
}

func hasControl(s string) bool {
	return strings.ContainsFunc(s, func(r rune) bool { return r < 32 || r == 127 })
}

// URL encodes a target using the database driver's connection-string syntax.
func URL(c Connection) string {
	if c.Driver == "h2" {
		return c.URL
	}
	if c.Driver == "vertica" {
		escape := func(s string) string { return "{" + strings.ReplaceAll(s, "}", "}}") + "}" }
		return fmt.Sprintf("DRIVER={Vertica};SERVER=%s;PORT=%d;DATABASE=%s;UID=%s;PWD=%s", escape(c.Host), c.Port, escape(c.Database), escape(c.Username), escape(c.Password))
	}
	if c.Driver == "oracle" {
		target := strings.SplitN(c.Database, ":", 2)
		kind := "SID"
		if target[0] == "service" {
			kind = "SERVICE_NAME"
		}
		dbq := fmt.Sprintf("(DESCRIPTION=(ADDRESS=(PROTOCOL=TCP)(HOST=%s)(PORT=%d))(CONNECT_DATA=(%s=%s)))",
			c.Host, c.Port, kind, target[1])
		return fmt.Sprintf("DRIVER={Oracle};DBQ=%s;UID=%s;PWD=%s", dbq, c.Username, c.Password)
	}
	u := url.URL{Scheme: "postgresql", Host: net.JoinHostPort(c.Host, strconv.Itoa(c.Port)), Path: "/" + c.Database}
	u.User = url.User(c.Username)
	if c.Password != "" {
		u.User = url.UserPassword(c.Username, c.Password)
	}
	q := url.Values{}
	for k, v := range c.Params {
		q.Set(k, v)
	}
	u.RawQuery = q.Encode()
	return u.String()
}
