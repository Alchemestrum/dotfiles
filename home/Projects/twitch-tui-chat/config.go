package main

import (
	"fmt"
	"os"
	"path/filepath"

	"github.com/BurntSushi/toml"
)

// Config mirrors the fields ex-chat already stores in its config.toml.
// We read directly from ex-chat's config so the Twitch OAuth token and
// client ID aren't duplicated into a second plaintext file.
type Config struct {
	ClientID       string   `toml:"client_id"`
	Token          string   `toml:"token"`
	Username       string   `toml:"username"`
	Channels       []string `toml:"channels"`
	MaxMessages    int      `toml:"max_messages"`
	ShowBadges     bool     `toml:"show_badges"`
	ShowTimestamps bool     `toml:"show_timestamps"`
	TimestampFmt   string   `toml:"timestamp_fmt"`
}

// loadConfig looks for ex-chat's config in the locations it's known to use
// and decodes the fields this TUI needs.
func loadConfig() (Config, string, error) {
	home, err := os.UserHomeDir()
	if err != nil {
		return Config{}, "", err
	}

	candidates := []string{
		filepath.Join(home, ".config", "ex-chat", "config.toml"),
		filepath.Join(home, ".config", "exhachat", "config.toml"),
	}

	var path string
	for _, c := range candidates {
		if _, statErr := os.Stat(c); statErr == nil {
			path = c
			break
		}
	}
	if path == "" {
		return Config{}, "", fmt.Errorf("no ex-chat config found (looked in %v)", candidates)
	}

	var cfg Config
	if _, err := toml.DecodeFile(path, &cfg); err != nil {
		return Config{}, "", fmt.Errorf("parsing %s: %w", path, err)
	}
	if cfg.Username == "" || cfg.Token == "" {
		return Config{}, "", fmt.Errorf("%s is missing username or token", path)
	}
	return cfg, path, nil
}
