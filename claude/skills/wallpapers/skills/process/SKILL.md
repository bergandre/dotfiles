---
name: process
description: Turn the pictures waiting in ~/repositories/wallpapers/to-be-processed (put there by the user's `pickwp` picker, from any source - kpop, games, cities) into finished wallpapers - sorted into ultrawide / 4K / portrait, cropped around faces, resized to the exact monitor resolution, AI-upscaled only when the original is too small - then committed to the wallpapers repo. Use when the user says they picked wallpapers, asks to process / sort / crop / resize / upscale wallpapers, or to add pictures to the wallpaper collection (/wallpapers:process).
---

# to-be-processed/ → finished wallpapers

`pickwp` (zsh function: nsxiv thumbnails, `m` marks, `q` copies) fills
`~/repositories/wallpapers/to-be-processed` and remembers the picks in the folder's `.picked`
(`pickwp-status` lists which folders are done). If to-be-processed is empty, tell the user to run `pickwp` in a
picture folder and stop. If the user names another folder, use that as the source.

| Photo | Goes to | Size |
|---|---|---|
| landscape | `ultrawide/3440x1440/` **and** `3840x2160/` (duplicates are wanted) | 3440x1440, 3840x2160 |
| vertical | `portrait/2560x1440/` | 1440x2560 |

Inside each: `kpop/<group>/<album>/`, `cities/`, `gaming/<game>/`, … — `find` the existing folders
first and reuse them. `gaming` and `archive` are skipped by the colour matcher (`wallpaper-match.py`).
`render` writes to one destination per run. For a mixed batch keep one `crops.txt` for preview and
upscale, then `grep` it into one crops file per album for `render`.

## Steps

`WORK` = `~/.cache/wallpapers-process/<date>`, script = [scripts/wp.sh](scripts/wp.sh). Never the
scratchpad: `/tmp` is in memory, and a reboot once wiped two hours of upscaling.

0. **Snapshot:** copy to-be-processed to `$WORK/src` and use that as `SRC`. The user keeps picking while
   a batch runs, and trims must not touch their files. Then weed it:
   - already a wallpaper (same name in the destination album) → drop from crops.txt, tell the user;
   - promo logo, slogan or sticker on the photo → the user prefers clean ones. Trim it if it sits in a
     strip at the edge, otherwise ask whether to drop the photo;
   - white borders (collages, scans) → trim. They hardly show in a preview sheet, so look for them.
   Trim the copy in `$WORK/src` (`magick -chop` / `-shave`) **before** upscaling.
1. **Crops:** `wp.sh list $SRC > $WORK/crops.txt`, then `wp.sh preview $SRC $WORK/crops.txt $WORK`.
   Read every preview sheet (bright = kept, dark = cut off) and fix `pos` in crops.txt: 0 keeps the
   top/left, 1 the bottom/right. No cut foreheads or chins; if ultrawide cannot hold the whole head,
   keep the eyes and mouth. `pos4k` when 4K wants another position. Preview again until all are good.
2. **Scans** (a photographed or printed page, `-S<N>` names from `wallpapers:kpop`): set the flag to
   `scan`, otherwise the print dots turn into a mesh.
3. **Upscale:** `scripts/setup.sh` if `~/.local/share/wallpaper-upscale` is missing (~6 GB, 4 min).
   Run it as a user service: a background job of Claude dies when the session closes.
   ```
   systemd-run --user --collect --unit=wallpapers-batch -p StandardOutput=append:$WORK/run.log -p StandardError=append:$WORK/run.log <full path>/wp.sh upscale $SRC $WORK/crops.txt $WORK
   ```
   - Time on the 4090: about 2 min per photo, 3 or more while a game runs. Tell the user the total up
     front and that closing the game helps.
   - Finished photos are kept in `$WORK/up`. After a reboot run the same command again, it continues.
     Fixing a crop later costs nothing either.
   - Progress: tell the user to run `pickwp-progress` (live bar with the end time, `scripts/progress.sh`);
     for yourself count `$WORK/up/*.png`. To wait for the end, loop on
     `systemctl --user is-active -q wallpapers-batch`, not `pgrep -f`: that matches its own command
     line and waits forever.
4. **Render:** `wp.sh render $SRC $WORK/crops.txt $WORK <subdir>` writes to `$WORK/out`, not the repo.
   Check the count and sizes, then Read a montage of all results, edges included.
5. **Check sheet:** for 2-4 upscaled photos `wp.sh check … <subdir> <file> <x> <y>` (x y = top left of a
   700x450 window in the finished wallpaper, put it on a face). Give the user the full paths and say
   to view them at 100%. Wait for their OK before installing.
6. **Install:** `cp -rvn $WORK/out/. ~/repositories/wallpapers/`. `-n` never overwrites; if a name is
   already taken, ask.
7. **Commit** when the user is happy: `feat: add <what> wallpapers`, on `main`. Push only if asked.
8. **Empty to-be-processed:** only the files of this batch, newer picks stay. `cmp` each one against
   its original in `/dataHDD/Pictures` and delete the ones with an identical copy there. For the rest,
   ask where the original should be kept first. Keep the folder itself, `pickwp` copies into it. Then
   delete `$WORK` (several GB).

Report: count per folder, how many were upscaled, which look weak (blurry source), which crops lost
something. Say which ones were checked at full size and which only as previews.

## Decisions already made

- **HAT-L + light grain, not waifu2x.** The user found waifu2x uncanny. Grain hides the plastic skin.
- **Upscale only above 1.2x stretch** (`MAX_STRETCH`). Larger originals get a plain Lanczos resize:
  AI on a good original only adds fake sharpness.
- A source that is blurry itself gains nothing from the model — say so instead of re-running.
