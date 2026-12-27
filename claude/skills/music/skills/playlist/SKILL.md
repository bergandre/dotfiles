---
name: playlist
description: Build or edit Spotify playlists for the user from a description or from their Last.fm history - "my top 50 of autumn", "all the techno I played this year", "a version of my gym list without the slow ones". Also refreshes the permanent playlists ("refresh hypnotic"): new likes move to the keeper playlist, the "AI:" discovery one gets new picks. Use when the user asks to make, fill, extend, refresh, reorder, clean up or delete a playlist (/music:playlist).
argument-hint: "<what the playlist should be>"
---

# Music: playlists

Read `~/.claude/skills/music/rules.md` first - it decides what may be changed
without asking. `AI: discover` and `AI: deep cuts` belong to their own skills.

## 1. Which playlist

- **"Refresh <name>"** -> step 5, skip the rest.
- **New** -> `create_playlist`, name `AI: <name>` (no prefix only for a keeper, see the rules): the user's wording if they gave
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

## 5. Refresh a permanent playlist

For a pair from "Keeper and discovery pairs" in the rules. Only when the user asks.

1. **Likes since the last section date** in the direction's note: `get_saved_tracks`,
   down to that date. Every like that fits the direction counts, wherever it was
   found (the `AI:` playlist, Smart Shuffle, elsewhere). Unsure whether one fits ->
   ask, don't guess.
2. **Keeper:** add those likes, skipping what is already in it.
3. **Verdicts:** fill them in the note; fitting likes that were not picks go under the
   section as `Found on the way:`.
4. **New picks:** 30 tracks, at most 2 per artist. Seeds are the artists liked since
   the last refresh, then their `get_similar_artists`; artists the user already knows
   are fine here, unlike in `discover`. Skip tracks that are liked, in any earlier
   section of the note, or already played. Check plays with one
   `get_weekly_track_chart` over the last month (limit 1000; it is cut off
   alphabetically among the 1-play tracks) and compare each artist's total from
   `get_artist_history`: a higher total means older plays you cannot see.
5. **Discovery playlist:** replace everything (see the rules), one track per artist in
   the first half, the second ones in the other half.
6. **Note:** a new section on top with seed, mood, both playlist links and the list.

A permanent playlist without a keeper: same steps, but its liked tracks stay in it
and only the rest is swapped.
