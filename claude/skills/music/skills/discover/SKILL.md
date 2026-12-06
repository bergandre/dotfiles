---
name: discover
description: Find artists that are new to the user in one musical direction, from their Last.fm listening, put about 20 tracks into the rolling Spotify playlist "AI: discover" and log the picks with verdicts on the /mu board. Use when the user asks for new music, recommendations, "something like X", to explore a genre, or what to listen to next (/music:discover).
argument-hint: "[genre, mood or 'like <artist>']"
---

# Music: discover new artists

Read `~/.claude/skills/music/rules.md` first: what Claude may change in Spotify, and
what "new to the user" and the verdicts mean.

Only new artists here. Unheard tracks from artists the user already plays is the
`deep-cuts` skill.

## 1. Update old verdicts

In every note under `mu/discover/`, for each pick whose verdict is empty, `ignored`
or `tried`: count the plays and likes since that section's date (see "Verdict" in
the rules - never the all-time play count), then write the verdict. `hit` and
`rejected` stay as they are.

Likes from the same window that are not by a picked artist go under the section as
a `Found on the way:` line - they show where the direction pulled the user.

## 2. Pick one direction

One session is one direction; never mix them in a playlist.

- **Argument is a genre or mood** -> that is the direction.
- **Argument is "like <artist>"** -> the direction is that artist's main Last.fm tag;
  the artist is the seed.
- **No argument** -> `get_top_artists` (period `1month`, limit 30), tag the top ~15
  with `get_artist_info`, group by tag, take the group with the most plays. Say in
  one line which direction was picked and that a topic redirects it.

## 3. Candidates

- `get_music_recommendations` with `genre` = the direction, `limit` 15, `exclude` =
  artists already in the discover notes (up to 50, this direction's first).
- For "like <artist>": `get_similar_artists` on the seed instead.
- Fewer than 8 survive step 4 -> top up with `get_similar_artists` on this
  direction's `hit` artists, or on the user's top artists in it.

Lean towards what earlier hits in this direction have in common; stay away from
what the rejected ones share. When the request names a mood, search every discover
note for that mood first: what was a hit or rejected under it counts across
directions (e.g. "no vocals when ...").

## 4. Keep only artists new to the user

Apply the three checks from the rules. Aim for 8-10 artists.

## 5. Tracks

Two tracks per artist: `get_artist_top_tracks` (limit 5), resolve on Spotify in that
order, keep the first two that resolve. An artist with none on Spotify is dropped.

## 6. Playlist

Replace the contents of `AI: discover` (see the rules). About 20 tracks, the two
tracks of one artist next to each other.

## 7. Note

`mu/discover/<direction>.md` (lowercase, e.g. `hard techno.md`); create it with a
`# <Direction>` title if missing. Add a section at the top, under the title:

```markdown
## 2026-12-05

Seed: last month's top artists (KRAZKA, Marie Vaunt, T78)
Mood: driving, rainy day

| Artist | Why | Tracks | Verdict |
|---|---|---|---|
| Name | one phrase from the Last.fm reason | [Track](https://open.spotify.com/track/<id>), [Track](...) | |
```

The verdict stays empty until the next session fills it. `Mood:` is what the user
said they were doing or feeling; leave the line out when they named none, don't
guess one.

## 8. Report

Short: the direction, the artists with the one-phrase why, the playlist link. If the
user reacts to a pick ("X is awful"), write `rejected` in the note straight away.
