package main

import (
	"strings"

	tea "github.com/charmbracelet/bubbletea"
	twitch "github.com/gempir/go-twitch-irc/v4"
)

// newIRCClient builds a Twitch IRC client using the account info from
// ex-chat's config. Event handlers are wired separately (see wireIRCHandlers)
// since they need the *tea.Program, which can't exist until the model
// (which needs client.Say) already exists.
func newIRCClient(cfg Config) *twitch.Client {
	oauthToken := cfg.Token
	if !strings.HasPrefix(oauthToken, "oauth:") {
		oauthToken = "oauth:" + oauthToken
	}
	return twitch.NewClient(cfg.Username, oauthToken)
}

// wireIRCHandlers forwards IRC events into the bubbletea program as messages.
func wireIRCHandlers(client *twitch.Client, program *tea.Program) {
	client.OnPrivateMessage(func(msg twitch.PrivateMessage) {
		program.Send(ircMessage{
			timestamp: msg.Time,
			username:  msg.User.DisplayName,
			color:     msg.User.Color,
			badges:    badgeList(msg.User),
			text:      msg.Message,
		})
	})

	client.OnConnect(func() {
		program.Send(ircConnected{})
	})

	client.OnNoticeMessage(func(msg twitch.NoticeMessage) {
		program.Send(ircSystem{text: msg.Message})
	})
}

func badgeList(u twitch.User) []string {
	var out []string
	if u.IsBroadcaster {
		out = append(out, "Broadcaster")
	}
	if u.IsMod {
		out = append(out, "Mod")
	}
	if u.IsVip {
		out = append(out, "VIP")
	}
	if _, ok := u.Badges["subscriber"]; ok {
		out = append(out, "Sub")
	}
	if _, ok := u.Badges["founder"]; ok {
		out = append(out, "Founder")
	}
	return out
}
