# music: rules shared by every skill

Tools are `mcp__spotify__*` and `mcp__lastfm__*` (load with ToolSearch). If a server
is not connected, say so in one line and point at `~/.claude/skills/music/README.md`.

Board: `~/Documents/obsidian/supernova-reborn/boards/mu/` - `discover/` and `reviews/`
belong to these skills; anything else at the board root is the user's own, leave it.
Notes are in English.

## What Claude may change in Spotify

- **`AI:` playlists** (name starts with `AI: `) are Claude's: add, reorder and remove
  tracks freely. Every playlist Claude creates gets this prefix and is private.
- **The user's playlists** (no prefix) are read-only. Change one only when the user
  asks for that change on that playlist.
- **Deleting a playlist** (`unfollow_playlist`), `AI:` or not: only with the user's
  explicit permission for that playlist.
- **Likes, saved albums, follows:** read freely, never write unless the user asks
  for that specific item. Likes are how the user rates picks; Claude adding them
  would make the signal useless.
- **Playback:** fill the playlist and stop. Start playing only when asked.

## Words

- **New to the user:** an artist with fewer than 5 scrobbles ever
  (`get_artist_info`, the personal play count), not named in any note under
  `mu/discover/`, and not followed on Spotify (`check_following_artists`).
- **Known artist:** 30 or more scrobbles ever.
- **Verdict** on a pick, from what happened between the day it was suggested (the
  date of its section in the note) and now. All-time numbers are never used here:
  they count listening from before the pick.
  - Plays in the window: `get_weekly_track_chart` with `from` = the section date,
    `to` = now, `limit` 1000 (one call covers every pick of that section; match
    artist names loosely, "Franky Jones" is "Jones & Stephenson").
  - Likes in the window: `get_saved_tracks`, newest first, down to the section date
    (`added_at`). A like of any track by the artist counts, not only the picked one.
  - `hit` - a track by the artist was liked in the window, or 10+ plays in it, or
    the user said they liked it
  - `tried` - 1-9 plays in the window
  - `ignored` - 0 plays in the window
  - `rejected` - the user said so; never overwritten by the others
- **Mood:** what the user was doing or feeling when they asked or reacted ("driving,
  rainy day", "gym", "coding at night"). A direction is not good or bad on its own,
  it works or fails for a mood, so a verdict the user gives is written with its mood
  when they name one ("rejected (mood: ...)"), and each session records its mood.

## Replacing the contents of a rolling playlist

`AI: discover` and `AI: deep cuts` are replaced on every run. Find the playlist by
exact name (`list_playlists`, page until found); create it if missing. Then: read the
old tracks, add the new ones, remove the old ones - in that order, so a failure
halfway leaves extra tracks rather than an empty playlist.

## Turning Last.fm names into Spotify tracks

Last.fm gives names, Spotify needs ids: `search_music` with the track name as `query`
and the `artist` filter. Take a result only when the artist name matches; a track
that does not resolve is skipped, not replaced by a guess. Search returns at most 10
per page for this app.
