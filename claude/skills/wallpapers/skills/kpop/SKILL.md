---
name: kpop
description: Download the official concept photos / teaser images of a K-pop album or comeback (every look and photo session posted during the promo cycle) in original resolution into the user's wallpaper collection at /dataHDD/Pictures/kpop, from kpopping.com galleries via Claude in Chrome + curl. Use when the user asks to download, collect or grab concept photos, teasers, album art, photoshoot pictures or wallpapers of a K-pop group's album or era (e.g. "aespa Lemonade", "i-dle We are"), or to add an album to the kpop pictures folder (/wallpapers:kpop).
---

# K-pop album concept photos → /dataHDD/Pictures/kpop

What the user wants: **all the concept looks / photo sessions of the promo cycle** in original
resolution — group and member teasers of every concept version. Album scans are optional (nice to
have, not important). Behind-the-scenes sets are extra: offer them, don't grab by default.

## Layout and naming (match what is already there)

```
/dataHDD/Pictures/kpop/<group>/<group>-<album>/<album>-T<N>.<ext>   concept teasers
                                              <album>-S<N>.<ext>   scans (optional)
                                              <album>-B<N>.<ext>   behind the scenes (only if asked)
```

- `<group>`/`<album>`: lowercase, no spaces/punctuation: `aespa/aespa-richman`, `gidle/gidle-weare`.
- `N` = 1-based position in the kpopping gallery, so a re-run or a later top-up maps 1:1.
- Keep the original extension (`.jpeg`, `.jpg`, `.png`). Example: `aespa/aespa-whiplash/whiplash-T1.jpeg`.
- `ls /dataHDD/Pictures/kpop` first — reuse an existing group folder.

## 1. Find the galleries

1. Find the kpopping album page: `WebSearch` with `allowed_domains: ["kpopping.com"]`, e.g.
   `kpopping <group> "<album>" concept teasers`. The album page is
   `https://kpopping.com/musicalbum/<year>-<Album-Title>` (e.g. `2025-Rich-Man`, `2026-lemonade`,
   `2024-Armageddon`); its links are rendered client-side, so open it in Chrome and read
   `a[href^="/kpics/"]` with the javascript tool. It usually lists `...-concept-teasers`,
   `...-concept-teasers-behind-the-scenes` and sometimes `...-scans`.
2. If the album page shows nothing (happened for i-dle "We Are"), search for the gallery directly
   (`kpopping i-dle "We are" concept photo`). Old slugs redirect to the new ones.
3. Watch for name collisions: "We are" (8th mini) ≠ "We are i-dle" (special album). Check the gallery
   title and photo count before downloading.
4. A teaser gallery can include a pre-release / other-version set (the i-dle "We are" gallery begins with
   the "for (G)" concept). That is part of the same promo cycle — keep it.

## 2. Fast way: all galleries at once (try this first)

Open one kpopping page in Chrome, run [scripts/galleries.js](scripts/galleries.js) with every slug filled in, move
`~/Downloads/kp-galleries.tsv` to the scratchpad, then `scripts/dl-galleries.sh <tsv>` (`run_in_background`), then
section 4. Single-track teaser galleries of the same comeback go into the same folder with their own prefix
(`revive-bangbang-T3.jpg`). A slug that search shows can be a 404: the album page (section 1) has the real
one. Sections 2b-3 are the fallback when a count does not match.

## 2b. Extract the original-file URLs one gallery at a time (Claude in Chrome)

- Load the Chrome tools in one ToolSearch, `tabs_context_mcp`, then work in the session tab.
- Cookie banner on first visit: **Advanced Settings → Reject all**.
- Do NOT use the site's "Download all (ZIP)" — it requires a kpopping login. "Download single" too.
- `curl` on kpopping.com pages gets Cloudflare 403, but the image hosts (`legacy.kpopping.com`,
  `cdn.kpopping.com`) serve originals to curl fine. So: browser for the list, curl for the files.

Per gallery: `navigate` to it, then run [scripts/extract.js](scripts/extract.js) — Read it and pass its
full text to `javascript_exec`. It returns `title | n=… missing=…` (n should equal the photo count shown
on the page; missing should be 0) and:

1. Tries to save the full list as `~/Downloads/kp-list.txt` (one URL per line, gallery order).
   Chrome allows only the **first** automatic download per site per session, later ones are silently
   blocked. If the file is there: `mv ~/Downloads/kp-list.txt <scratchpad>/lists/<album>-T.txt`.
   If the user wants it smoother, they can allow *Automatic downloads* for kpopping.com in Chrome site
   settings themselves (do not change Chrome settings yourself).
2. Replaces the page body with a compact list. When the file did not arrive, call `get_page_text`
   and pipe its text (everything from the `SLUGS` line on) through
   [scripts/expand.awk](scripts/expand.awk) with a heredoc (`<<'EOF'` — quoted, because of `$0`):
   `awk -f scripts/expand.awk > lists/<album>-T.txt <<'EOF' … EOF`. Check `wc -l` = n.

Why not just return the list from the javascript tool: its output is capped at ~1000 chars and any
text containing `?query` strings is blocked; `get_page_text` has neither limit.

## 3. Download

```bash
scripts/dl.sh <scratchpad>/lists/<album>-T.txt /dataHDD/Pictures/kpop/<group>/<group>-<album> <album>-T
```

8 parallel curls, skips files that exist (safe to re-run), prints `FAIL <n> <url>` lines. Run big
galleries (200+ photos, ~300 MB) with `run_in_background` and extract the next gallery meanwhile.

## 4. Verify and report

```bash
d=/dataHDD/Pictures/kpop/<group>/<group>-<album>
ls $d | wc -l; du -sh $d
file --mime-type -b $d/* | grep -vc '^image/'          # must be 0
identify -format '%w\n' $d/* | sort -n | sed -n '1p;$p'  # min / max width
```

Report in a few lines: folder, count, size, any FAIL/MISSING, which extra sets exist (scans,
behind-the-scenes) that were not downloaded. Close the tab you opened.

## Reference galleries (worked 2026-11)

| Album | Gallery slug | Photos |
|---|---|---|
| aespa Whiplash | already in the collection (54 picked); scans `aespa-5th-Mini-Album-Whiplash-Scans` | – / 195 |
| aespa Armageddon | `aespa-armageddon-the-1st-album-concept-teasers` (+ `-behind-the-scenes` 21), scans `aespa-1st-Full-Album-Armageddon-SCANS` | 283 / 4 |
| aespa Rich Man | `aespa-rich-man-the-6th-mini-album-concept-teasers` (+ `-behind-the-scenes` 53) | 123 |
| aespa LEMONADE | `aespa-lemonade-the-2nd-album-concept-teasers`, scans `aespa-2nd-album-lemonade-scans` | 214 / 143 |
| i-dle We are | `i-dle-8th-mini-album-we-are-concept-photo` | 163 |
