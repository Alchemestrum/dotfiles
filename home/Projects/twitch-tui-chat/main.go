// twitch-tui-chat is a terminal Twitch chat client, using the account info
// (client ID + OAuth token) already stored by ex-chat.
package main

import (
	"flag"
	"fmt"
	"os"

	tea "github.com/charmbracelet/bubbletea"
)

func main() {
	channelFlag := flag.String("channel", "", "channel to join (defaults to your own channel from ex-chat config)")
	flag.Parse()

	cfg, path, err := loadConfig()
	if err != nil {
		fmt.Fprintln(os.Stderr, "twitch-tui-chat:", err)
		os.Exit(1)
	}

	channel := *channelFlag
	if channel == "" {
		channel = cfg.Username // your own channel by default
	}

	fmt.Fprintf(os.Stderr, "loaded account info from %s (as %s)\n", path, cfg.Username)

	client := newIRCClient(cfg)
	m := newModel(cfg, channel, client.Say)
	program := tea.NewProgram(m, tea.WithAltScreen())

	wireIRCHandlers(client, program)
	client.Join(channel)

	go func() {
		if err := client.Connect(); err != nil {
			program.Send(ircSystem{text: "connection error: " + err.Error()})
		}
	}()

	if _, err := program.Run(); err != nil {
		fmt.Fprintln(os.Stderr, "twitch-tui-chat:", err)
		os.Exit(1)
	}
}
