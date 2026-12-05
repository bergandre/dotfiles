# music plugin - setup on a new machine

The skills need two MCP servers. Neither is in this repo; add them once per machine.

## Spotify (local, community server `spotify-mcp-jamiew`)

Needs Spotify Premium and `uv`.

1. https://developer.spotify.com/dashboard -> the `claude-mcp` app (or Create app:
   redirect URI `http://127.0.0.1:8888` - http, not https - and API "Web API").
2. Settings -> copy Client ID, View client secret.
3. Add the server:

   ```
   mkdir -p ~/.local/state/spotify-mcp
   claude mcp add -s user spotify -e SPOTIFY_CLIENT_ID=<id> -e SPOTIFY_CLIENT_SECRET=<secret> -e SPOTIFY_REDIRECT_URI=http://127.0.0.1:8888 -- uvx --directory ~/.local/state/spotify-mcp spotify-mcp-jamiew
   ```

   `--directory` matters: the server writes its login token to `.cache` in the
   directory it runs from. Without it that is whatever folder Claude Code was
   started in - a new login per project, and a token lying in a git repo.

4. Restart Claude Code. The first Spotify call opens the browser for the login.

The like hotkey (`waybar/scripts/spotify-like.sh`, hyper + B) reads that token and
the client id and secret from `~/.claude.json`.

## Last.fm (hosted, `lastfm-mcp.com`)

Last.fm gives API keys only to Pro subscribers; this server uses its own shared key,
so a normal account is enough. Read-only.

```
claude mcp add -s user -t http lastfm https://lastfm-mcp.com/mcp
```

Restart Claude Code, `/mcp` -> lastfm -> Authenticate, sign in to Last.fm.

Spotify must be connected to Last.fm (Last.fm settings -> Applications), otherwise
nothing is scrobbled and the skills have no history to work from.
