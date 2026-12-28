package main

import (
	"context"
	"errors"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
	"time"
)

// tunnel matches sqlit's native connection index. The DB endpoint stays remote;
// sqlit creates the local forwarding port when the connection is opened.
type tunnel struct {
	Enabled  bool   `json:"enabled"`
	Host     string `json:"host"`
	Port     string `json:"port"`
	Username string `json:"username"`
	AuthType string `json:"auth_type"`
	KeyPath  string `json:"key_path"`
}

// Resolve the local OpenSSH config rather than duplicate private host details.
// ssh -G prints effective settings without establishing a connection.
func resolveTunnel(alias string) (*tunnel, error) {
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	out, err := exec.CommandContext(ctx, "ssh", "-G", "--", alias).Output()
	if err != nil {
		return nil, errors.New("could not resolve SSH host with ssh -G")
	}
	home, err := os.UserHomeDir()
	if err != nil {
		return nil, errors.New("could not resolve SSH identity home directory")
	}
	return parseTunnel(string(out), home)
}

func parseTunnel(config, home string) (*tunnel, error) {
	t := &tunnel{Enabled: true, AuthType: "key"}
	var identities []string
	for _, line := range strings.Split(config, "\n") {
		key, value, ok := strings.Cut(line, " ")
		if !ok {
			continue
		}
		value = strings.TrimSpace(value)
		switch key {
		case "hostname":
			t.Host = value
		case "port":
			t.Port = value
		case "user":
			t.Username = value
		case "identityfile":
			identities = append(identities, value)
		case "proxyjump", "proxycommand":
			if value != "" && value != "none" {
				return nil, errors.New("sqlit native tunnel cannot preserve ProxyJump/ProxyCommand; use Navi instead")
			}
		}
	}
	port, err := strconv.Atoi(t.Port)
	if t.Host == "" || t.Username == "" || err != nil || port < 1 || port > 65535 {
		return nil, errors.New("incomplete SSH host settings")
	}
	for _, path := range identities {
		if strings.HasPrefix(path, "~/") {
			path = filepath.Join(home, path[2:])
		}
		if !filepath.IsAbs(path) || strings.Contains(path, "%") {
			continue
		}
		if info, err := os.Stat(path); err == nil && info.Mode().IsRegular() {
			t.KeyPath = path
			return t, nil
		}
	}
	return nil, errors.New("no usable SSH identity file resolved; use a configured key or Navi")
}
