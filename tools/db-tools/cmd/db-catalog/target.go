package main

import (
	"errors"
	"fmt"
	"net"
	"net/url"
	"regexp"
	"strconv"
	"strings"
)

var sshAlias = regexp.MustCompile(`^[A-Za-z0-9_][A-Za-z0-9_.-]*$`)

func shellQuote(s string) string { return "'" + strings.ReplaceAll(s, "'", "'\\''") + "'" }

// Do not insert extra password-bearing parameters into an editable command.
func safeTarget(c connection) error {
	for k := range c.Params {
		lower := strings.ToLower(k)
		if strings.Contains(lower, "password") || strings.Contains(lower, "secret") || strings.Contains(lower, "token") {
			return errors.New("sensitive connection parameter is unsupported in an editable command")
		}
	}
	if c.Driver == "h2" && strings.Contains(strings.ToLower(c.Database), "password=") {
		return errors.New("embedded H2 password is unsupported")
	}
	return nil
}

// The password is deliberately not part of c. Resolve only at shell execution.
// Quoting the complete substitution preserves spaces, quotes, and empty values.
func connectionArgs(c connection, ref, target string, includeAdapter bool) (string, error) {
	adapter := c.Driver
	if c.Driver == "oracle" {
		adapter = "odbc-oracle"
	}
	if c.Driver == "vertica" {
		adapter = "odbc-vertica"
	}
	prefix := ""
	if includeAdapter {
		prefix = "--adapter " + adapter + " "
	}
	if c.Driver == "oracle" && strings.HasPrefix(ref, "kahp-ods-mics-") {
		prefix += "--catalog-schema MICS "
	}
	lookup := "db-password " + shellQuote(ref)
	switch c.Driver {
	case "h2":
		return prefix + "--user " + shellQuote(c.Username) + " " + shellQuote(c.Database) + " \"$(" + lookup + " --option)\"", nil
	case "postgres":
		if target == "" {
			target = connectionURL(c)
		}
		return prefix + shellQuote(target) + " \"$(" + lookup + " --option)\"", nil
	case "oracle", "vertica":
		if target == "" {
			target = connectionURL(c)
		}
		target = strings.TrimSuffix(target, "{}")
		if !strings.HasSuffix(target, ";PWD=") {
			return "", errors.New("invalid ODBC target")
		}
		return prefix + "\"$(" + lookup + " --odbc-prefix " + shellQuote(target) + ")\"", nil
	}
	return "", errors.New("unknown driver")
}

// Generate forwarding arguments and a credential-free target; Navi owns the
// harlequin command and SSH alias option.
func sshTarget(c *connection, localPort int) (string, string, error) {
	if c.Driver == "h2" {
		return "", "", errors.New("SSH forwarding is not supported for H2")
	}
	if localPort < 1 || localPort > 65535 {
		return "", "", errors.New("invalid local forwarding port")
	}
	if strings.Contains(c.Host, ",") {
		return "", "", errors.New("select one host in the catalog before using SSH")
	}
	if !sshAlias.MatchString(c.Host) && net.ParseIP(c.Host) == nil {
		return "", "", errors.New("invalid SSH forwarding destination")
	}
	if c.Driver == "postgres" {
		for _, key := range []string{"host", "hostaddr", "port"} {
			if _, ok := c.Params[key]; ok {
				return "", "", errors.New("PostgreSQL address override is unsupported with SSH")
			}
		}
	}
	p := strconv.Itoa(localPort)
	prefix := "--ssh-forward " + shellQuote(net.JoinHostPort("127.0.0.1", p)+":"+net.JoinHostPort(c.Host, strconv.Itoa(c.Port))) + " "
	c.Port = localPort
	if c.Driver == "postgres" {
		if c.Params == nil {
			c.Params = map[string]string{}
		}
		// Keep the original hostname for TLS verification; connect via loopback.
		c.Params["hostaddr"] = "127.0.0.1"
		u := url.URL{Scheme: "postgresql", Host: net.JoinHostPort(c.Host, p), Path: "/" + c.Database, User: url.User(c.Username)}
		q := url.Values{}
		for k, v := range c.Params {
			q.Set(k, v)
		}
		u.RawQuery = q.Encode()
		return prefix, u.String(), nil
	}
	c.Host = "127.0.0.1"
	return prefix, "", nil
}

// connection is a selected database target.
type connection struct {
	Driver   string            `json:"driver"`
	URL      string            `json:"url"`
	Host     string            `json:"host"`
	Port     int               `json:"port"`
	Database string            `json:"database"`
	Username string            `json:"username"`
	Password string            `json:"password"`
	Params   map[string]string `json:"params"`
}

// connectionURL encodes a target using the database driver's connection-string syntax.
func connectionURL(c connection) string {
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
