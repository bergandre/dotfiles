---
name: deep-cuts
description: Find tracks the user has never played by artists they already listen to a lot, and put them into the rolling Spotify playlist "AI: deep cuts". Use when the user asks for more from artists they know, deep cuts, unheard tracks or B-sides of an artist, or "what have I missed by X" (/music:deep-cuts).
argument-hint: "[artist(s) or genre]"
---

# Music: deep cuts from known artists

Read `~/.claude/skills/music/rules.md` first.

The opposite of `discover`: only known artists (30+ scrobbles), only tracks with no
scrobbles. Writes no note.

## 1. Artists

- **Argument names artists** -> those, if they are known artists; say so for any that
  is not and suggest `discover`.
- **Argument is a genre** -> the user's known artists carrying that tag.
- **No argument** -> `get_top_artists` (period `3month`, limit 30), keep those with
  30+ scrobbles overall, take the top 10.

## 2. What the user has already heard

Per artist: `get_weekly_track_chart` with `artist` set and a range from the account's
start (`get_user_info`) to now - that lists every track of the artist the user has
scrobbled. Compare names loosely: "Song - Remastered 2011" and "Song" are the same
track; a remix or live version is a different one.

## 3. Unheard tracks

Per artist: `get_artist_top_tracks` (limit 30), drop the heard ones, keep the top two
that resolve on Spotify. An artist with nothing unheard is skipped - say which.

## 4. Playlist

Replace the contents of `AI: deep cuts` (see the rules). About 20 tracks, the two
tracks of one artist next to each other.

## 5. Report

Short: artist -> the two tracks, and the playlist link.
