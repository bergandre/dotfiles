---
name: explore
description: Explore a topic visually before collecting wallpapers for it - a video game, a mood, a place, an artist, a K-pop group - by finding which distinct styles exist for it (in-game screenshots, official key art, cinematics, fan paintings, minimal; for K-pop the concepts of different eras) and saving a few representative pictures of each style into one sample folder. Use when the user says "explore <topic>", wants to see what kinds of wallpapers exist for something, wants a moodboard or samples of different styles, or asks for more of one style they liked (/wallpapers:explore).
---

# Topic → a folder with samples of every style

For K-pop see the section below, it works differently. Otherwise the result is a **map of styles**, not a collection: breadth first, 3-4 pictures per style, about 6-10
styles. The user looks through it, names the styles they like, and only then do we go deep.

```
/dataHDD/Pictures/explore/<topic>/<style>-<n>.<ext>    e.g. warcraft/ingame-2.jpg
                                  sources.tsv          file, resolution, page it came from
```

One flat folder on purpose: `pickwp` does not look into subfolders, and names sort by style. If the
folder exists, add to it. Styles and topics are kebab-case.

## Games, moods, places, anything general

Script: [scripts/explore.sh](scripts/explore.sh), `WORK` = a folder in the scratchpad.

1. **Think of the styles first**, then search for each. One plain search returns only the most popular
   one. For a game: in-game, cinematics, official key art, fan paintings, spin-offs, minimal/logo, pixel
   art or other oddities. For a mood ("lonely night city"): photo, anime, painting, film still,
   abstract, and different palettes.
2. `explore.sh search "<query>" [pages] [extra]` per angle, all appended to one `candidates.tsv`: the
   topic alone (3 pages), topic + style word ("screen shot", "minimalism", "landscape"), and
   `ratios=portrait` for the vertical monitor. Wallhaven, SFW only.
3. `explore.sh sheets candidates.tsv $WORK`, Read every sheet. **Sort by what you see**, not by tags:
   merge styles that look the same, add ones you did not expect, drop off-topic hits and near-duplicates.
4. A style that should exist but is missing (common for in-game shots and small games): WebSearch or
   Claude in Chrome (Steam store screenshots, the publisher's press kit, ArtStation, Reddit). Add the
   finds to `candidates.tsv` by hand; the format is at the top of the script.
5. Pick 3-4 per style that differ from each other in colour and composition - colours matter, matugen
   themes the whole desktop from the wallpaper. Prefer few big logos and watermarks, and
   high resolution. Write `picks.txt` (`<id> <style>` per line), then
   `explore.sh get picks.txt candidates.tsv /dataHDD/Pictures/explore/<topic>`.

## K-pop groups

Here a style = an **era's concept**, and the user wants **full albums, not samples**: every concept photo of
every era in `/dataHDD/Pictures/kpop/<group>/<group>-<album>/`. No sample folder, no Wallhaven.

1. Pick the eras. A named group: its releases (WebSearch). "What should I collect next?": Last.fm top albums of
   12 months, strictly by plays, minus what is already in `/dataHDD/Pictures/kpop`. Say which were left out and why.
2. Get them all with [the kpop skill](../kpop/SKILL.md), sections 1, 2 and 4.
3. Look at about 30 evenly spread photos per era on a sheet, so the report can describe each concept and say how
   many landscape photos it has (three of the four wallpaper slots are landscape).

## Report

One line per style: name, what it looks like, main colours, count. Then the folder path, styles that were
looked for but not found, and which style you would go deeper on. "Official" or "fan art" judged only by
eye is a guess: say so, or check the source page.

## Next step

- "More of <style>": same steps with narrower searches; `get` continues the numbering.
- Ready to choose → `cd` into the folder, `pickwp`, then `wallpapers:process`. `pickwp` keeps a
  `.picked` file in each folder (state and picks); `pickwp-status` lists what is done, in progress or
  not started.
