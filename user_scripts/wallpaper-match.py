#!/usr/bin/python3
"""Pick a set of wallpapers that share their main colors.

Prints four paths, one per line: ultrawide, ultrawide, portrait, 4k.
One random ultrawide is the seed, the others are picked from those closest to it.
Recently shown wallpapers are skipped.

Folders can be switched off on this machine only (the list lives in ~/.config/wallpaper-off):
  wallpaper-match.py off kpop     skip every folder named kpop, in all three pools
  wallpaper-match.py on kpop      use it again
  wallpaper-match.py folders      what is on and off, with the number of wallpapers
  wallpaper-match.py skipped      the names being skipped, one per line (for scripts)
"""

import json
import math
import os
import random
import sys
from pathlib import Path

from PIL import Image

ROOT = Path.home() / "repositories/wallpapers"
# slot -> (directory, how many wallpapers the set takes from it)
POOLS = {
    "ultrawide": (ROOT / "ultrawide/3440x1440", 2),
    "portrait": (ROOT / "portrait/2560x1440", 1),
    "tv": (ROOT / "3840x2160", 1),
}
# never shown: this is where rejected wallpapers go
ALWAYS_SKIP = {"archive"}
# off until this machine says otherwise
DEFAULT_OFF = {"gaming"}
# folder names switched off on this machine, one per line; not in any repo, so every machine has its own
OFF_FILE = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config")) / "wallpaper-off"
EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp"}
CACHE = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "wallpaper-palettes.json"
HISTORY = CACHE.with_name("wallpaper-history.json")
# a wallpaper rests until this share of its folder has been shown after it
REST = 1 / 3
PALETTE_SIZE = 6
# a match is drawn from this many closest wallpapers, so one seed does not always give the same set
CHOICES = 3
# ...but only those nearly as close as the best one: a clear winner is taken as is
TOLERANCE = 1.3
# lightness counts for less than hue: a dark red and a bright red go together, a dark red and a dark blue do not
LIGHTNESS_WEIGHT = 0.3
# extra distance between a grey wallpaper and a colored one: dark colors sit close to grey in Oklab,
# so without this a black-and-white picture passes as a match for a dark teal one
GREY_GAP = 3


def oklab(r, g, b):
    """sRGB 0-255 -> Oklab (lightness scaled down), where plain distance matches how different colors look."""
    r, g, b = (c / 255 for c in (r, g, b))
    r, g, b = (c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in (r, g, b))
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    return (
        LIGHTNESS_WEIGHT * (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s),
        1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
        0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
    )


def palette(path):
    """Main colors of an image as [share, L, a, b] entries."""
    with Image.open(path) as image:
        image = image.convert("RGB")
        image.thumbnail((96, 96))
        quantized = image.quantize(PALETTE_SIZE)
    colors = quantized.getpalette()
    total = quantized.width * quantized.height
    return [
        [count / total, *oklab(*colors[index * 3 : index * 3 + 3])]
        for count, index in quantized.getcolors()
    ]


def colorfulness(colors):
    return sum(share * math.hypot(a, b) for share, _, a, b in colors)


def distance(a, b):
    """How much color has to move, and how far, to turn palette a into palette b."""
    pairs = sorted(
        (math.dist(x[1:], y[1:]), i, j) for i, x in enumerate(a) for j, y in enumerate(b)
    )
    left_a = [x[0] for x in a]
    left_b = [y[0] for y in b]
    cost = 0.0
    # closest colors are paired first, each pair moves as much share as both sides still have
    for gap, i, j in pairs:
        moved = min(left_a[i], left_b[j])
        cost += moved * gap
        left_a[i] -= moved
        left_b[j] -= moved
    return cost + GREY_GAP * abs(colorfulness(a) - colorfulness(b))


def switched_off():
    try:
        return set(OFF_FILE.read_text().split())
    except OSError:
        return set(DEFAULT_OFF)


def wallpapers(directory, skip=None):
    skip = ALWAYS_SKIP | switched_off() if skip is None else skip
    return sorted(
        path
        for path in directory.rglob("*")
        if path.suffix.lower() in EXTENSIONS and not skip & set(path.relative_to(directory).parts[:-1])
    )


def switch(state, names):
    off = switched_off()
    off = off | set(names) if state == "off" else off - set(names)
    OFF_FILE.parent.mkdir(parents=True, exist_ok=True)
    OFF_FILE.write_text("".join(f"{name}\n" for name in sorted(off)))


def show_folders():
    """Every top folder of the pools and every folder switched off, then what is left per pool."""
    off = switched_off()
    counts = {}
    for directory, _ in POOLS.values():
        for path in wallpapers(directory, ALWAYS_SKIP):
            parts = path.relative_to(directory).parts[:-1]
            for name in set(parts[:1]) | (set(parts) & off):
                counts[name] = counts.get(name, 0) + 1
    for name in sorted(counts.keys() | off):
        print(f"{'off' if name in off else 'on':4}{name:20}{counts.get(name, 0):4}")
    print()
    for slot, (directory, needed) in POOLS.items():
        left = len(wallpapers(directory))
        print(f"{slot:10}{left:4} left{'' if left >= needed else f', needs {needed}'}")


def load_palettes(paths):
    try:
        cache = json.loads(CACHE.read_text())
    except (OSError, ValueError):
        cache = {}
    palettes = {}
    for path in paths:
        key = f"{path}:{path.stat().st_mtime_ns}"
        if key not in cache:
            cache[key] = palette(path)
        palettes[path] = cache[key]
    # only current files are written back, so replaced and deleted ones drop out
    fresh = {f"{path}:{path.stat().st_mtime_ns}": colors for path, colors in palettes.items()}
    CACHE.parent.mkdir(parents=True, exist_ok=True)
    CACHE.write_text(json.dumps(fresh))
    return palettes


def load_history():
    """Shown wallpapers per slot, oldest first."""
    try:
        return json.loads(HISTORY.read_text())
    except (OSError, ValueError):
        return {}


def rested(pools, history):
    """The pools without the wallpapers shown recently."""
    result = {}
    for slot, paths in pools.items():
        recent = set(history.get(slot, [])[-int(len(paths) * REST) :])
        fresh = [path for path in paths if str(path) not in recent]
        result[slot] = fresh if len(fresh) >= POOLS[slot][1] else paths
    return result


def pick_seed(paths):
    """Album (folder) first, then a wallpaper in it, so big albums do not win by size."""
    albums = {}
    for path in paths:
        albums.setdefault(path.parent, []).append(path)
    return random.choice(random.choice(list(albums.values())))


def pick_set(pools, palettes):
    """A wallpaper list per slot; every wallpaper is close to all the ones picked before it."""
    seed = pick_seed(pools["ultrawide"])
    chosen = [seed]
    result = {}
    # the seed's own folder goes first, the others are matched against what it gave
    for slot in sorted(pools, key=lambda slot: seed not in pools[slot]):
        picked = [seed] if seed in pools[slot] else []
        while len(picked) < POOLS[slot][1]:
            # far from any one already picked = bad match, so the worst pair is what counts
            closest = sorted(
                (max(distance(palettes[path], palettes[other]) for other in chosen), path)
                for path in pools[slot]
                if path not in chosen
            )
            limit = closest[0][0] * TOLERANCE
            pick = random.choice([path for gap, path in closest[:CHOICES] if gap <= limit])
            picked.append(pick)
            chosen.append(pick)
        random.shuffle(picked)
        result[slot] = picked
    return result


def main():
    command, names = (sys.argv[1:2] or [""])[0], sys.argv[2:]
    if command in ("on", "off") and names:
        switch(command, names)
        return show_folders()
    if command == "folders":
        return show_folders()
    if command == "skipped":
        return print(*sorted(ALWAYS_SKIP | switched_off()), sep="\n")
    if command:
        sys.exit(__doc__)
    pools = {slot: wallpapers(directory) for slot, (directory, _) in POOLS.items()}
    for slot, paths in pools.items():
        if len(paths) < POOLS[slot][1]:
            sys.exit(f"not enough wallpapers in {POOLS[slot][0]}")
    palettes = load_palettes([path for paths in pools.values() for path in paths])
    history = load_history()
    result = pick_set(rested(pools, history), palettes)
    for slot in POOLS:
        shown = history.get(slot, []) + [str(path) for path in result[slot]]
        history[slot] = shown[-len(pools[slot]) :]
    HISTORY.write_text(json.dumps(history))
    for slot in POOLS:
        for path in result[slot]:
            print(path)


if __name__ == "__main__":
    main()
