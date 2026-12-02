package main

import (
	"fmt"
	"strings"
	"time"

	"github.com/charmbracelet/bubbles/textinput"
	"github.com/charmbracelet/bubbles/viewport"
	tea "github.com/charmbracelet/bubbletea"
	"github.com/charmbracelet/lipgloss"
)

type chatMessage struct {
	timestamp time.Time
	username  string
	color     string
	badges    []string
	text      string
	system    bool
}

// bubbletea messages fed in from the IRC goroutine.
type ircMessage chatMessage
type ircConnected struct{}
type ircSystem struct{ text string }

var (
	timestampStyle = lipgloss.NewStyle().Foreground(lipgloss.Color("240"))
	systemStyle    = lipgloss.NewStyle().Foreground(lipgloss.Color("214")).Italic(true)
	badgeStyle     = lipgloss.NewStyle().Foreground(lipgloss.Color("129")).Bold(true)
	headerStyle    = lipgloss.NewStyle().Bold(true).Foreground(lipgloss.Color("15")).Background(lipgloss.Color("54")).Padding(0, 1)
	fallbackName   = lipgloss.NewStyle().Bold(true)
)

type model struct {
	cfg      Config
	channel  string
	viewport viewport.Model
	input    textinput.Model
	messages []chatMessage
	say      func(channel, text string)
	ready    bool
}

func newModel(cfg Config, channel string, say func(string, string)) model {
	ti := textinput.New()
	ti.Placeholder = "message #" + channel
	ti.Prompt = "> "
	ti.CharLimit = 500
	ti.Focus()

	return model{
		cfg:      cfg,
		channel:  channel,
		input:    ti,
		say:      say,
	}
}

func (m model) Init() tea.Cmd {
	return textinput.Blink
}

func (m model) Update(msg tea.Msg) (tea.Model, tea.Cmd) {
	var cmds []tea.Cmd

	switch msg := msg.(type) {
	case tea.KeyMsg:
		switch msg.Type {
		case tea.KeyCtrlC, tea.KeyEsc:
			return m, tea.Quit
		case tea.KeyEnter:
			text := strings.TrimSpace(m.input.Value())
			if text != "" {
				if m.say != nil {
					m.say(m.channel, text)
				}
				m.messages = append(m.messages, chatMessage{
					timestamp: time.Now(),
					username:  m.cfg.Username,
					color:     "#FF69B4",
					text:      text,
				})
				m.input.SetValue("")
				m.trimMessages()
				m.viewport.SetContent(m.renderMessages())
				m.viewport.GotoBottom()
			}
			return m, nil
		case tea.KeyPgUp:
			m.viewport.LineUp(m.viewport.Height / 2)
			return m, nil
		case tea.KeyPgDown:
			m.viewport.LineDown(m.viewport.Height / 2)
			return m, nil
		}

	case tea.WindowSizeMsg:
		headerHeight := 1
		inputHeight := 1
		vpHeight := msg.Height - headerHeight - inputHeight
		if vpHeight < 3 {
			vpHeight = 3
		}
		if !m.ready {
			m.viewport = viewport.New(msg.Width, vpHeight)
			m.ready = true
		} else {
			m.viewport.Width = msg.Width
			m.viewport.Height = vpHeight
		}
		m.input.Width = msg.Width - 3
		m.viewport.SetContent(m.renderMessages())
		m.viewport.GotoBottom()

	case ircMessage:
		m.messages = append(m.messages, chatMessage(msg))
		m.trimMessages()
		wasAtBottom := m.viewport.AtBottom()
		m.viewport.SetContent(m.renderMessages())
		if wasAtBottom {
			m.viewport.GotoBottom()
		}

	case ircConnected:
		m.messages = append(m.messages, chatMessage{
			timestamp: time.Now(),
			text:      "connected to #" + m.channel,
			system:    true,
		})
		m.viewport.SetContent(m.renderMessages())
		m.viewport.GotoBottom()

	case ircSystem:
		m.messages = append(m.messages, chatMessage{
			timestamp: time.Now(),
			text:      msg.text,
			system:    true,
		})
		m.viewport.SetContent(m.renderMessages())
		m.viewport.GotoBottom()
	}

	var cmd tea.Cmd
	m.input, cmd = m.input.Update(msg)
	cmds = append(cmds, cmd)

	m.viewport, cmd = m.viewport.Update(msg)
	cmds = append(cmds, cmd)

	return m, tea.Batch(cmds...)
}

func (m *model) trimMessages() {
	max := m.cfg.MaxMessages
	if max <= 0 {
		max = 2000
	}
	if len(m.messages) > max {
		m.messages = m.messages[len(m.messages)-max:]
	}
}

func (m model) renderMessages() string {
	var b strings.Builder
	for _, msg := range m.messages {
		if msg.system {
			b.WriteString(systemStyle.Render("* " + msg.text))
			b.WriteString("\n")
			continue
		}
		ts := ""
		if m.cfg.ShowTimestamps {
			format := m.cfg.TimestampFmt
			if format == "" {
				format = "15:04"
			}
			ts = timestampStyle.Render(msg.timestamp.Format(format)) + " "
		}
		badges := ""
		if m.cfg.ShowBadges && len(msg.badges) > 0 {
			badges = badgeStyle.Render("["+strings.Join(msg.badges, "][")+"]") + " "
		}
		nameStyle := fallbackName
		if msg.color != "" {
			nameStyle = lipgloss.NewStyle().Bold(true).Foreground(lipgloss.Color(msg.color))
		}
		name := nameStyle.Render(msg.username)
		b.WriteString(fmt.Sprintf("%s%s%s: %s", ts, badges, name, msg.text))
		b.WriteString("\n")
	}
	return b.String()
}

func (m model) View() string {
	if !m.ready {
		return "connecting…"
	}
	header := headerStyle.Render(fmt.Sprintf(" #%s — twitch-tui-chat ", m.channel))
	return fmt.Sprintf("%s\n%s\n%s", header, m.viewport.View(), m.input.View())
}
