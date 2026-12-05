---
name: review
description: Write a listening review of a month (or a year) from the user's Last.fm history into the /mu board - top artists and tracks with play counts, what was new, what dropped out. Use when the user asks for a listening review, digest, recap or summary of a month or year, or "what did I listen to in <month>" as something to keep (/music:review).
argument-hint: "[month like 2026-11, or a year]"
---

# Music: listening review

Read `~/.claude/skills/music/rules.md` first. This skill only reads Last.fm and
writes a note; it changes nothing in Spotify.

## 1. Period

- **Argument is a month** (`2026-11`, "November") or **a year** -> that.
- **No argument** -> the last full month.

A month that is not over yet: say so and ask whether to write it anyway.
Unix timestamps for the range: `date -d '2026-11-01' +%s` and the first day of the
next month (local time).

## 2. Data

- Top 10 artists: `get_weekly_artist_chart` (`from`, `to`, limit 10).
- Top 10 tracks: `get_weekly_track_chart` (`from`, `to`, limit 10).
- Total scrobbles and number of artists: the same artist chart with limit 1000, summed.
- **New this period:** artists with 5+ plays in the period and none before it -
  for each, `get_weekly_artist_chart` with `artist` set over account start
  (`get_user_info`) to the period's start; empty means new.
- **Dropped out:** artists in the previous period's top 10 that have under a fifth
  of those plays now.

## 3. Note

`mu/reviews/2026-11.md` (a year: `mu/reviews/2026.md`). If it exists, rewrite it.

```markdown
# November 2026

1 480 scrobbles, 535 artists (October: 1 210, 498)

## Top artists
| # | Artist | Plays | vs October |
|---|---|---|---|
| 1 | KRAZKA | 185 | new |

## Top tracks
| # | Track | Artist | Plays |
|---|---|---|---|

## New this month
- Artist (42 plays) - one phrase: genre, how it relates to the rest

## Dropped out
- Artist (93 -> 4)

## In short
Two or three sentences on how the month differed from the one before.
```

`vs` is the change in rank (`+2`, `-1`, `=`, `new`). No charts unless asked.

## 4. Report

Short: the "In short" lines and the note's path.
