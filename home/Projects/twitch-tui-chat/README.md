# twitch-tui-chat

A terminal Twitch chat client — read chat and send messages without leaving
the terminal. Handy for a small pane on stream.

## Credentials

This reads the same account info ex-chat already has (`client_id`, `token`,
`username`) straight out of `~/.config/ex-chat/config.toml` (falls back to
`~/.config/exhachat/config.toml`). Nothing is duplicated into a second
plaintext file — if you rotate the token in ex-chat, this picks it up too.

## Build

```sh
go build -o twitch-tui-chat .
```

## Run

```sh
./twitch-tui-chat                  # joins your own channel (exhahe)
./twitch-tui-chat -channel piratesoftware   # joins any channel
```

- `Enter` sends the message in the input box
- `PgUp` / `PgDn` scroll the backlog
- `Esc` / `Ctrl+C` quits

## Notes

- The OAuth token in ex-chat's config is a chat-scoped token (works for
  reading + `PRIVMSG`/sending). If Twitch ever rejects it as expired, ex-chat's
  own re-auth flow is the place to refresh it — this tool doesn't do OAuth
  itself.
- Colors/badges come from IRC tags Twitch sends per-message (broadcaster,
  mod, VIP, sub, founder).
