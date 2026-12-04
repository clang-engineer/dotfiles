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

// Connection is a database target for a Harlequin profile.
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

var slug = regexp.MustCompile(`^[a-z0-9][a-z0-9-]*$`)

// Read validates all encrypted project catalogs before returning connections keyed by unique ID.
func Read(dir string) (map[string]Connection, error) {
	files, err := filepath.Glob(filepath.Join(dir, "*.sops.yaml"))
	if err != nil {
		return nil, err
	}
	if len(files) == 0 {
		return nil, errors.New("no encrypted connection YAML files found; run harlequin-profile-generator init --source /path/to/connections")
	}
	result := map[string]Connection{}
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
		entries, err := decodeConnections(plaintext)
		if err != nil {
			return nil, fmt.Errorf("%s: invalid connection JSON", name)
		}
		for id, c := range entries {
			if _, exists := result[id]; exists {
				return nil, fmt.Errorf("%s: duplicate connection ID", name)
			}
			if err := validateConnection(id, c); err != nil {
				return nil, fmt.Errorf("%s: %w", name, err)
			}
			result[id] = c
		}
	}
	if len(result) == 0 {
		return nil, errors.New("catalog contains no connections")
	}
	return result, nil
}

// decodeConnections rejects duplicate IDs and incorrectly typed supported fields.
func decodeConnections(data []byte) (map[string]Connection, error) {
	decoder := json.NewDecoder(bytes.NewReader(data))
	token, err := decoder.Token()
	if err != nil || token != json.Delim('{') {
		return nil, errors.New("invalid top-level mapping")
	}
	entries := map[string]Connection{}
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
		var c Connection
		for field, value := range fields {
			var target any
			switch field {
			case "driver":
				target = &c.Driver
			case "url":
				target = &c.URL
			case "host":
				target = &c.Host
			case "port":
				target = &c.Port
			case "database":
				target = &c.Database
			case "username":
				target = &c.Username
			case "password":
				target = &c.Password
			case "params":
				target = &c.Params
			default:
				continue // Catalog annotations such as label, schema and tools are not connection fields.
			}
			if bytes.Equal(bytes.TrimSpace(value), []byte("null")) {
				return nil, errors.New("null connection field")
			}
			if err := json.Unmarshal(value, target); err != nil {
				return nil, err
			}
		}
		entries[id] = c
	}
	if _, err := decoder.Token(); err != nil {
		return nil, err
	}
	if _, err := decoder.Token(); err != io.EOF {
		return nil, errors.New("trailing JSON value")
	}
	return entries, nil
}

func validateConnection(id string, c Connection) error {
	invalid := func(field string) error { return fmt.Errorf("invalid connection %s", field) }
	if !slug.MatchString(id) {
		return errors.New("connection IDs must be lowercase hyphenated slugs")
	}
	for _, s := range []string{c.Host, c.Database, c.Username, c.Password, c.URL} {
		if strings.ContainsFunc(s, func(r rune) bool { return r < 32 || r == 127 }) {
			return invalid("control character")
		}
	}
	switch c.Driver {
	case "postgres", "vertica", "h2":
	default:
		return invalid("driver")
	}
	if c.Driver == "h2" {
		if !strings.HasPrefix(c.URL, "jdbc:h2:") || len(c.Params) != 0 {
			return invalid("H2 URL/params")
		}
	} else if c.Host == "" || c.Database == "" || c.Port < 1 || c.Port > 65535 {
		return invalid("host/database/port")
	}
	return nil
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
