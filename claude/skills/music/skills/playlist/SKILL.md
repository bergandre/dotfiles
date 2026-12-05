---
name: playlist
description: Build or edit Spotify playlists for the user from a description or from their Last.fm history - "my top 50 of autumn", "all the techno I played this year", "a version of my gym list without the slow ones". Every playlist Claude creates is named "AI: <name>". Use when the user asks to make, fill, extend, reorder, clean up or delete a playlist (/music:playlist).
argument-hint: "<what the playlist should be>"
---

# Music: playlists

Read `~/.claude/skills/music/rules.md` first - it decides what may be changed
without asking. `AI: discover` and `AI: deep cuts` belong to their own skills.

## 1. Which playlist

- **New** -> `create_playlist`, name `AI: <name>`: the user's wording if they gave
  one, otherwise a plain name from the request (`AI: Autumn 2026 top 50`). Put the
  request in the description. Before creating, check `list_playlists` for an `AI:`
  playlist of the same name and reuse it.
- **Existing `AI:` playlist** -> edit freely.
- **Existing playlist of the user's** -> use it as input only. To change it the user
  must have asked for that change on that playlist; then show what will be removed
  or moved and wait for "ok" before removing or reordering (adding needs no second
  ok). There is no undo and a bulk edit can stop halfway.
- **Delete** -> only on the user's explicit request for that playlist; confirm the
  name and track count first, then `unfollow_playlist`.

## 2. Tracks

- **From history** ("top 50 of autumn", "this year's techno"): `get_weekly_track_chart`
  with the `from`/`to` range (`date -d` for the Unix timestamps), or `get_top_tracks`
  for a standard period. For a genre, keep tracks whose artist carries the tag
  (`get_artist_info`).
- **From a description** ("for coding", "slow sad k-pop"): start from the user's own
  listening that fits, then widen with `get_similar_tracks` / `get_similar_artists`.
  Say which part is theirs and which is new.
- **From another playlist**: `get_playlist_tracks`, then filter.

Resolve names on Spotify as in the rules. No duplicates; when adding to an existing
playlist skip what is already in it.

## 3. Write

`add_tracks_to_playlist` (up to 100 per call). Order by what the request implies
(play count for a "top", otherwise group by artist or mood).

## 4. Report

Short: playlist name and link, how many tracks, and what did not resolve on Spotify.
