package app

import (
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"strings"

	"github.com/BurntSushi/toml"
	"github.com/clang-engineer/dotfiles/tools/db-tools/internal/catalog"
	"github.com/clang-engineer/dotfiles/tools/db-tools/internal/storage"
)

type dbConfig struct {
	ConnectionsDir string `toml:"connections_dir"`
}

func configBase() string {
	if home := os.Getenv("XDG_CONFIG_HOME"); home != "" {
		return expandHome(home)
	}
	home, _ := os.UserHomeDir()
	return filepath.Join(home, ".config")
}

func expandHome(path string) string {
	if path == "~" || strings.HasPrefix(path, "~/") {
		home, _ := os.UserHomeDir()
		if path == "~" {
			return home
		}
		return filepath.Join(home, strings.TrimPrefix(path, "~/"))
	}
	return path
}

func defaultConfigPath() string { return filepath.Join(configBase(), "db", "config.toml") }

func loadDBConfig() (dbConfig, map[string]any, error) {
	path := defaultConfigPath()
	var cfg dbConfig
	raw := map[string]any{}
	data, err := os.ReadFile(path)
	if errors.Is(err, os.ErrNotExist) {
		return cfg, raw, nil
	}
	if err != nil {
		return cfg, raw, err
	}
	if _, err := toml.Decode(string(data), &cfg); err != nil {
		return cfg, raw, configError(fmt.Sprintf("invalid database config: %v", err))
	}
	if _, err := toml.Decode(string(data), &raw); err != nil {
		return cfg, raw, configError(fmt.Sprintf("invalid database config: %v", err))
	}
	return cfg, raw, nil
}

func sourcePath() (string, error) {
	cfg, _, err := loadDBConfig()
	if err != nil {
		return "", err
	}
	if cfg.ConnectionsDir != "" {
		return expandHome(cfg.ConnectionsDir), nil
	}
	return filepath.Join(configBase(), "db", "connections"), nil
}

func initializeSource(path string) error {
	absolute, err := filepath.Abs(expandHome(path))
	if err != nil {
		return err
	}
	if _, err := catalog.ReadGroups(absolute); err != nil {
		return err
	}
	_, raw, err := loadDBConfig()
	if err != nil {
		return err
	}
	raw["connections_dir"] = absolute
	delete(raw, "tool")
	delete(raw, "connection")
	data, err := storage.EncodeTOML(raw)
	if err != nil {
		return err
	}
	return storage.WritePrivate(defaultConfigPath(), data)
}
