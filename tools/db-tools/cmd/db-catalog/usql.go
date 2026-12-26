package main

import (
	"errors"
	"io"
	"net"
	"net/url"
	"os"
	"os/exec"
	"strconv"
	"strings"
)

// usqlDSN converts a selected catalog target to the native usql driver URL.
func usqlDSN(c connection) (string, error) {
	if err := safeTarget(c); err != nil {
		return "", err
	}
	u := url.URL{
		Scheme: c.Driver,
		Host:   net.JoinHostPort(c.Host, strconv.Itoa(c.Port)),
		User:   url.UserPassword(c.Username, c.Password),
		Path:   "/" + c.Database,
	}
	q := url.Values{}
	for k, v := range c.Params {
		q.Set(k, v)
	}
	switch c.Driver {
	case "postgres":
		u.Scheme = "postgresql"
	case "vertica":
		// Parameters must use the native Vertica Go driver's names.
	case "oracle":
		kind, name, ok := strings.Cut(c.Database, ":")
		if !ok || name == "" {
			return "", errors.New("invalid Oracle target")
		}
		switch kind {
		case "sid":
			u.Path = ""
			q.Set("sid", name)
		case "service":
			u.Path = "/" + name
		default:
			return "", errors.New("invalid Oracle target")
		}
	default:
		return "", errors.New("usql does not support this catalog driver")
	}
	u.RawQuery = q.Encode()
	return u.String(), nil
}

// launchUsql uses the native USQL_DSN startup variable (usql >= 0.22.1).
// The credential is never printed, recorded in a profile, or passed as argv.
func launchUsql(c connection, w io.Writer) error {
	dsn, err := usqlDSN(c)
	if err != nil {
		return err
	}
	cmd := exec.Command("usql")
	cmd.Env = append(os.Environ(), "USQL_DSN="+dsn)
	cmd.Stdin = os.Stdin
	cmd.Stdout = w
	cmd.Stderr = os.Stderr
	return cmd.Run()
}
