#!/usr/bin/env python3
"""Build the hover map for a dungeon note.

usage: python3 -I interactive_map.py "<Dungeon>" [--slug SLUG]

Dungeon folder layout: <Dungeon>/<Dungeon>.md (main note: TLDR, map embed, frontmatter pins/route/map),
map/ (<Dungeon> map data.md = boss/trash source, map image, the generated (interactive).md), notes/
(<Dungeon> quests.md, <Dungeon> loot.md), art/.
Reads map/<Dungeon> map data.md (boss sections: TLDR line, ability icons - red border = ej-important,
role badges; `## Pulls` kill order; `## Trash` mob lines; legacy name <Dungeon> tactics.md), the W/P upgrade
lines in it (boss cards: loot) and the main note's frontmatter `pins:` (quest pins with
their text, extra/override boss pins). Boss pins + portraits + clean map come from foreverchanges.pro.
Writes map/<Dungeon> (interactive).md (one HTML block, images inlined as data: URIs) and makes the main
note's `## Map` embed it.
Styles: .wowmap rules in gaming/.obsidian/snippets/wow.css.

frontmatter pins (x/y = % of the map image):
  pins:
    - {kind: quest, name: Blueleaf Tubers, x: 43, y: 54, guess: true,
       text: ["Dig 6 Blueleaf Tubers (snuffling snout)", "→ Mebok Mizzyrix, Ratchet: Rogue's Pants"]}
    - {kind: boss, name: Aggem Thorncurse, x: 70, y: 50, guess: true}   # adds/moves a boss pin
`text` = the quest pin card lines (string or list): objective, turn-in, reward. Without it,
older notes: `match` (default: name) picks the quest's lines from `### Inside`.
`guess: true` -> dashed ring + "approx. position" in the card.
frontmatter `map: <file in the dungeon folder>` (multi-floor dungeons: floors stitched into one image)
-> used instead of the site's first floor; site boss pins are then dropped, give every boss a `kind: boss` pin.
frontmatter `route:` = the run path, entrance first, then every turn / boss in kill order (x/y = % of the map):
  route:
    - [50, 95]                          # entrance (green "Start" dot)
    - [48, 70]
    - {x: 30, y: 52, label: drop down}   # optional short label at that point
    - [22, 40]                          # last point = arrow end
Drawn as a dashed red line with direction arrows under the pins. `--preview PNG` writes the map with
route + pin dots burnt in (to Read and check positions).
"""
import os
import argparse
import json
import base64
import html
import re
import subprocess
import urllib.request

import yaml
from pathlib import Path

VAULT = Path("~/Documents/obsidian/gaming/Wow_FOREVER").expanduser()
FDJ_DUNGEONS = Path(os.environ.get("WOW_REPO", "~/repositories/wow-forever-addon-settings")).expanduser() / \
    "Interface/AddOns/ForeverDungeonJournal/Data/Dungeons.lua"
SITE = "https://foreverchanges.pro"
UA = {"User-Agent": "Mozilla/5.0 (X11; Linux x86_64) wow-cheatsheet"}
CACHE = Path("~/.cache/wow-bosses").expanduser()
BIG = 40  # "Big drops" in the TLDR: upgrade % worth picking the group around (any weapon upgrade counts too)


def get(url, binary=False):
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=25) as r:
        d = r.read()
    return d if binary else d.decode("utf-8", "replace")


def data_uri(raw: bytes, conv: str, quality=80, resize=None):
    """Convert any image bytes to a compact jpg/webp data URI via ImageMagick."""
    cmd = ["magick", "-", "-strip"] + (["-resize", resize] if resize else []) + ["-quality", str(quality), f"{conv}:-"]
    out = subprocess.run(cmd, input=raw, capture_output=True, check=True).stdout
    return f"data:image/{conv};base64,{base64.b64encode(out).decode()}"


def parse_bosses(note: str):
    """Boss sections of the map data (`## N. Name — lvl (tag)`, `> **TLDR:**` line,
    `- ![[icon|inline]] [[Ability]]` lines, loot checkboxes); old notes: `### ` under `## Bosses`."""
    if "[!boss]" in note:
        blocks = [b for b in re.split(r"\n## ", "\n" + note)[1:] if "[!boss]" in b or b.startswith("Trash")]
    else:
        sec = note.split("## Bosses", 1)[1].split("\n## ", 1)[0]
        blocks = re.split(r"\n### ", "\n" + sec)[1:]
    bosses = []
    for blk in blocks:
        head, *lines = blk.strip().splitlines()
        if head.startswith("Trash") and "[!boss]" in note:
            bosses += parse_trash(lines)
            continue
        m = re.match(r"(?:(\d+)\.\s*)?(.+?)(?:\s+—\s+(\d+))?(\s*\(.*\))?\s*$", head)
        num, name, lvl, tag = m.group(1), m.group(2).strip(), m.group(3), (m.group(4) or "").strip()
        mech, loot, abil, roles, sub, role = [], [], [], [], "", None
        for l in lines:
            l = l.strip()
            rm = re.match(r"> > \[!(tank|healer|dps)\]", l)
            if rm:
                role = rm.group(1)
            elif role and l.startswith("> > - "):
                roles.append((role, l[6:]))
            elif l.startswith("> [!boss]"):
                sub = l[len("> [!boss]"):].strip()
            lm = re.match(r"- \[[ x]\] ([WP]) — !\[\[([^|\]]+)\|inline\]\] \[\[([^\]|]+)(?:\|[^\]]+)?\]\](?: — (.*))?", l)
            am = re.match(r"- !\[\[([^|\]]+)\|inline\]\] \[\[([^\]|]+)\]\]", l)
            if lm:
                loot.append(dict(who=lm.group(1), icon=lm.group(2), item=lm.group(3), why=lm.group(4) or ""))
            elif l.startswith("> **TLDR:**"):
                mech.append(l[len("> **TLDR:**"):].strip())
            elif am and "[!boss]" in blk:
                abil.append(dict(icon=am.group(1), name=am.group(2), imp="ej-important" in l,
                                 roles=[r for r in ROLES if f"ej-{r}.png" in l], raw=l[2:]))
            elif l.startswith("- ") and "[!boss]" not in blk:
                mech.append(re.sub(r"!\[\[[^\]]+\]\]\s*|\[\[|\]\]|\*\*", "", l[2:]))
        bosses.append(dict(num=num, name=name, lvl=lvl, tag=tag, mech=mech, loot=loot, abil=abil, roles=roles, sub=sub))
    return bosses


ROLES = ("tank", "healer", "dps")  # ej-<role> flag on an ability line = who must react (journal convention)


ABIL = r"!\[\[([^|\]]+)\|inline\]\] \[\[([^\]|]+)\]\]"


def parse_trash(lines):
    """`## Trash` of the map data -> one banner per mob line (`- [ej-important] **Mob** — point, point → do`),
    dangerous ones (ej-important) first, plus a "Trash loot" chip for the W/P loot lines."""
    mobs, loot, rest = [], [], []
    for l in (l.strip() for l in lines):
        mm = re.match(r"- (.*?)\*\*([^*]+)\*\*\s*—\s*(.*)", l)
        lm = re.match(r"- (?:\[[ x]\] )?([WP]) — !\[\[([^|\]]+)\|inline\]\] \[\[([^\]|]+)(?:\|[^\]]+)?\]\](?: — (.*))?", l)
        if mm:
            imp = "ej-important" in mm.group(1)
            abil = [dict(icon=i, name=n) for i, n in re.findall(ABIL, mm.group(3)) if not i.startswith("ej-")]
            text = re.sub(r"\s*!\[\[[^\]]+\]\]\s*", " ", mm.group(3)).replace("[[", "").replace("]]", "")
            mobs.append(dict(num=None, name=mm.group(2).strip(), lvl=None, tag="dangerous trash" if imp else "trash", raw=mm.group(3),
                             mech=[re.sub(r"\s+([,.])", r"\1", re.sub(r"\s+", " ", text)).strip()], loot=[], abil=abil, trash=True, imp=imp))
        elif lm:
            loot.append(dict(who=lm.group(1), icon=lm.group(2), item=lm.group(3), why=lm.group(4) or ""))
    mobs.sort(key=lambda m: not m["imp"])
    if loot:
        mobs.append(dict(num=None, name="Trash loot", lvl=None, tag="BoE, random", mech=rest, loot=loot, abil=[]))
    return mobs


def parse_stages(text):
    """`## Stages` of the map data -> the run as chapters, in walking order:
    `### N. Title`, story lines, `- bosses: A, B`, `- mobs: X, Y` (trash banner names), `- quest: <Quest> — what to do`,
    `- kill: A → B → C` (the chapter's kill order, adds included), other bullets = notes."""
    sec = re.search(r"\n## Stages[^\n]*\n(.*?)(?=\n## |\Z)", text, re.S)
    stages = []
    for blk in re.split(r"\n### ", "\n" + sec.group(1))[1:] if sec else []:
        head, *lines = blk.strip().splitlines()
        m = re.match(r"(\d+)\.\s*(.+)$", head)
        st = dict(num=m.group(1), title=m.group(2).strip(), story=[], bosses=[], mobs=[], quests=[], notes=[], kill=[])
        for l in (l.strip() for l in lines if l.strip()):
            km = re.match(r"- (bosses|mobs|quest): (.*)", l)
            if km and km.group(1) == "quest":
                st["quests"].append(km.group(2))
            elif l.startswith("- kill: "):
                st["kill"] += [x.strip() for x in l[8:].split(" → ") if x.strip()]
            elif km:
                st[km.group(1)] += [x.strip() for x in km.group(2).split(",") if x.strip()]
            elif l.startswith("- "):
                st["notes"].append(l[2:])
            else:
                st["story"].append(l)
        stages.append(st)
    return stages


def method_art(folder, name):
    """art/method/<tile>.jpg (tactics.py) for a mob/boss name: the tile sharing the most words
    ("Dragonmaw Warder" -> "Dragonmaw Saboteur and Dragonmaw Warder"; plural s ignored)."""
    words = lambda t: {w.rstrip("s") for w in re.findall(r"[a-z']+", t.lower())} - {"and", "the", "of"}
    want, best, top = words(name), None, 0
    for f in (folder / "art" / "method").glob("*.jpg"):
        n = len(want & words(f.stem))
        if n > top:
            best, top = f, n
    return best if best and top >= min(2, len(want)) else None


def md_inline(t, icons, flags):
    """Note text -> HTML: `![[ej-x.png|inline]]` -> flag icon, `![[icon|inline]] [[Ability]]` -> hover icon + name
    (role flags right after it -> corner badges); the text between is escaped (names like Death's stay raw)."""
    out = []
    for tok in re.split(r"(!\[\[[^\]]+\]\](?: \[\[[^\]]+\]\])?)", t):
        fm, am = re.fullmatch(r"!\[\[ej-([a-z]+)\.png\|inline\]\]", tok), re.fullmatch(ABIL, tok)
        if fm:
            out.append(f'<img class="wm-flag" src="{flags.get(fm.group(1), "")}">')
        elif am:
            ic, name = icons.get(am.group(1), ""), am.group(2)
            if not (VAULT / "abilities" / f"{name}.md").exists() and (VAULT / "items" / f"{name}.md").exists():
                # an item (key, quest item): quality-coloured name, click opens its card (wowmap-jump plugin)
                out.append(f'<a class="wm-ab wm-item-ref" tabindex="0" data-wm-open="{html.escape(name)}"><img src="{ic}">'
                           f'{item_tip(name, ic)}<span class="wm-q-{item_quality(name)}">{html.escape(name)}</span></a>')
                continue
            out.append(f'<span class="wm-ab" tabindex="0"><img src="{ic}">'
                       f'{item_tip(name, ic, "abilities")}</span> {html.escape(re.sub(r" [(]\\d+[)]$", "", name))}')
        else:
            out.append(html.escape(tok))
    return "".join(out)


def mob_points(raw, icons, flags):
    """Mob line text -> ([point html], [(role, action html)]): points split on ", " before the "→", actions
    on ";" after it (leading ej-<role> flag = the role's icon), abilities as hover icons."""
    fmt = lambda t: md_inline(t, icons, flags)
    what, _, do = raw.partition("→")
    pts = [fmt(x.strip()) for x in re.split(r",\s+|;\s+", what) if x.strip()]
    acts = []  # [(role or "", html)] - "→ ![[ej-tank.png|inline]] pull one at a time; ![[ej-healer.png|inline]] ..."
    for x in (x.strip() for x in do.split(";") if x.strip()):
        m = re.match(r"!\[\[ej-(tank|healer|dps)\.png\|inline\]\]\s*(.*)", x)
        acts.append((m.group(1), fmt(m.group(2))) if m else ("", fmt(x)))
    return pts, acts


LOOT = re.compile(r"- (?:\[[ x]\] )?([WP]) — !\[\[([^|\]]+)\|inline\]\] \[\[([^\]|]+)(?:\|[^\]]+)?\]\](?: — (.*))?")


def lkey(name):
    return re.sub(r"[^a-z]", "", name.lower())


def parse_loot(path):
    """W/P upgrade lines per `## ` section of the map data -> {boss key | "trash": [loot dicts]}."""
    out, cur = {}, None
    for l in (path.read_text().splitlines() if path.exists() else []):
        if l.startswith("## "):
            h = re.sub(r"^\d+\.\s*", "", l[3:])
            cur = "trash" if h.startswith("Trash") else lkey(re.split(r"\s+—\s+|\s+\(", h)[0])
        elif cur and (m := LOOT.match(l.strip())):
            out.setdefault(cur, []).append(dict(who=m.group(1), icon=m.group(2), item=m.group(3), why=m.group(4) or ""))
    return out


def kill_order(text):
    """Numbered lines of `## Pulls — kill order` (bold markers stripped)."""
    m = re.search(r"\n## Pulls[^\n]*\n(.*?)(?=\n## |\Z)", text, re.S)
    return [re.sub(r"\*\*", "", x) for x in re.findall(r"^\d+\.\s+(.*)$", m.group(1), re.M)] if m else []


def frontmatter(note: str):
    m = re.match(r"---\n(.*?)\n---\n", note, re.S)
    return (yaml.safe_load(m.group(1)) or {}) if m else {}


def inside_lines(note: str):
    """Bullets of the `### Inside` subsection of `## Quests` (checkbox prefix removed)."""
    m = re.search(r"\n### Inside[^\n]*\n(.*?)(?=\n#{1,3} |\Z)", note, re.S)
    return [re.sub(r"^- (\[[ x]\] )?", "", l.strip()) for l in (m.group(1).splitlines() if m else [])
            if l.strip().startswith("- ")]


def quest_card(pin, lines):
    h = [f'<span class="wm-title wm-qtitle">{html.escape(pin["name"])}</span>',
         f'<span class="wm-sub">Quest{" · approx. position" if pin.get("guess") else ""}</span>']
    text = pin.get("text")
    if text:  # objective / turn-in / reward lines written on the pin itself
        hits = [str(t) for t in (text if isinstance(text, list) else [text])]
    else:     # older notes: lines from `### Inside`
        key = str(pin.get("match") or pin["name"]).lower()
        hits = [l for l in lines if key in l.lower()]
    h += [f'<span class="wm-mech">{html.escape(l)}</span>' for l in hits if l]
    return "".join(h)


def item_quality(item, folder="items"):
    f = VAULT / folder / f"{item}.md"
    m = re.search(r"\[!wow\|(\w+)\]", f.read_text()) if f.exists() else None
    return m.group(1) if m else "rare"


def item_tip(item, icon_uri, folder="items"):
    """Tooltip HTML from an item/ability card note (callout lines -> <br> lines)."""
    f = VAULT / folder / f"{item}.md"
    if not f.exists():
        return ""
    q = item_quality(item, folder)
    lines = [l[2:] if l.startswith("> ") else l[1:] for l in f.read_text().splitlines() if l.startswith(">")]
    body = [l for l in lines[1:] if not l.startswith("![[") and not l.startswith("[Wowhead]")]
    return (f'<span class="wm-tip"><img class="wm-tip-icon" src="{icon_uri}">'
            f'<span class="wm-q-{q} wm-tip-name">{html.escape(item)}</span><br>' + "<br>".join(body) + "</span>")


def route_points(fm):
    """frontmatter `route:` -> [(x, y, label)] in % of the map image."""
    pts = []
    for r in fm.get("route") or []:
        if isinstance(r, dict):
            pts.append((float(r["x"]), float(r["y"]), str(r.get("label") or "")))
        else:
            pts.append((float(r[0]), float(r[1]), ""))
    return pts


def route_svg(pts, w, h):
    """Route overlay in map pixel coords (viewBox = image size, so arrows keep their shape)."""
    xy = [(x * w / 100, y * h / 100, lab) for x, y, lab in pts]
    s = max(w, h) / 1000  # line/arrow size relative to the map
    poly = " ".join(f"{x:.1f},{y:.1f}" for x, y, _ in xy)
    out = [f'<svg class="wm-route" viewBox="0 0 {w} {h}" preserveAspectRatio="none">',
           f'<defs><marker id="wm-arrow" viewBox="0 0 10 10" refX="5" refY="5" markerWidth="3.2" markerHeight="3.2" '
           f'orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#e01b1b"/></marker></defs>',
           f'<polyline points="{poly}" fill="none" stroke="#000" stroke-opacity=".55" stroke-width="{7 * s:.1f}" '
           f'stroke-linejoin="round" stroke-linecap="round"/>',
           f'<polyline points="{poly}" fill="none" stroke="#e01b1b" stroke-width="{3.5 * s:.1f}" '
           f'stroke-dasharray="{12 * s:.1f} {7 * s:.1f}" stroke-linejoin="round" stroke-linecap="round" '
           f'marker-mid="url(#wm-arrow)" marker-end="url(#wm-arrow)"/>',
           f'<circle cx="{xy[0][0]:.1f}" cy="{xy[0][1]:.1f}" r="{9 * s:.1f}" fill="#1eff00" stroke="#000" '
           f'stroke-width="{2 * s:.1f}"/>',
           f'<text class="wm-route-label" x="{xy[0][0]:.1f}" y="{xy[0][1] - 14 * s:.1f}" font-size="{20 * s:.1f}" '
           f'text-anchor="middle">Start</text>']
    for x, y, lab in xy[1:]:
        if lab:
            out.append(f'<text class="wm-route-label" x="{x:.1f}" y="{y - 12 * s:.1f}" font-size="{18 * s:.1f}" '
                       f'text-anchor="middle">{html.escape(lab)}</text>')
    out.append("</svg>")
    return "".join(out)


def role_badges(roles, icons):
    """Shield / cross / sword in the icon's corner (like method.gg and the Dungeon Journal)."""
    return "".join(f'<img class="wm-role wm-role-{r}" src="{icons.get("ej-" + r, "")}">' for r in roles or [])


def card(b, icons):
    h = [f'<span class="wm-title">{html.escape(b["name"])}</span>']
    sub = " ".join(x for x in (f'Level {b["lvl"]}' if b["lvl"] else "", b["tag"]) if x)
    if sub:
        h.append(f'<span class="wm-sub">{html.escape(sub)}</span>')
    if b.get("abil"):
        h.append('<span class="wm-abil">' + "".join(
            f'<span class="wm-ab{" wm-imp" if a.get("imp") else ""}" tabindex="0"><span class="wm-abi">'
            f'<img src="{icons.get(a["icon"], "")}">{role_badges(a.get("roles"), icons)}</span>'
            f'{item_tip(a["name"], icons.get(a["icon"], ""), "abilities")}</span>' for a in b["abil"]) + "</span>")
    for m in b["mech"]:
        h.append(f'<span class="wm-mech">{html.escape(m)}</span>')
    for it in b["loot"]:
        ic = icons.get(it["icon"], "")
        h.append(f'<span class="wm-loot"><b class="wm-who wm-{it["who"]}">{it["who"]}</b>'
                 f'<img src="{ic}"><span class="wm-q-{item_quality(it["item"])}">{html.escape(it["item"])}</span>'
                 f'<span class="wm-why">{html.escape(it["why"])}</span>{item_tip(it["item"], ic)}</span>')
    return "".join(h)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dungeon")
    ap.add_argument("--slug")
    ap.add_argument("--preview", help="also write a PNG with the route and pin dots burnt in (for checking)")
    a = ap.parse_args()
    # "Scarlet Monastery/Graveyard" = a wing: folder dungeons/Scarlet Monastery/Graveyard/, files "Graveyard ...";
    # lookups (AtlasLoot, FDJ, site slugs) use the full name
    full, base = a.dungeon.replace("/", " "), Path(a.dungeon).name
    slug = a.slug or re.sub(r"[^a-z0-9]+", "-", full.lower().replace("'", "")).strip("-")
    ddir = VAULT / "dungeons" / a.dungeon                     # one folder per dungeon
    main_note = ddir / f"{base}.md"
    note = main_note.read_text()
    data = next((f for f in (ddir / "map" / f"{base} map data.md", ddir / f"{base} tactics.md")
                 if f.exists()), None)
    data_text = data.read_text() if data else note
    bosses = parse_bosses(data_text)
    trash = [b for b in bosses if b.get("trash")]
    bosses = [b for b in bosses if not b.get("trash") and b["name"] != "Trash loot"]
    loot = parse_loot(data) if data else {}  # W/P upgrade lines under each boss / `## Trash` of the map data
    computed = ddir / "map" / f"{base} upgrades.json"  # loot_note.py's approx % (wins over hand-written lines)
    if computed.exists():
        loot = {k: [dict(who=u["who"], icon=u["icon"], item=u["item"], why=u["why"]) for u in v]
                for k, v in json.loads(computed.read_text()).items()}
    for b in bosses:
        b["loot"] = loot.get(lkey(b["name"]), b["loot"])
    if loot.get("trash"):
        bosses.append(dict(num=None, name="Trash loot", lvl=None, tag="BoE, random", mech=[], loot=loot["trash"], abil=[]))
    order = kill_order(data_text)
    stages = parse_stages(data_text)
    stage_of = {n: st["num"] for st in stages for n in st["bosses"]}  # boss -> chapter number (shown on its pin)
    fm = frontmatter(note)
    extra = fm.get("pins") or []
    local_map = next((f for f in (ddir / str(fm["map"]), ddir / "map" / str(fm["map"])) if f.exists()),
                     None) if fm.get("map") else None  # e.g. stitched floors

    try:
        page = get(f"{SITE}/dungeons/{slug}")
    except Exception as e:  # Forever-only dungeons may have no page: needs frontmatter `map:` + boss pins
        if not local_map:
            raise SystemExit(f"{SITE}/dungeons/{slug}: {e} - set `map:` in the main note's frontmatter")
        print(f"{SITE}/dungeons/{slug}: {e} (no portraits)")
        page = ""
    pins = {} if local_map else {n: (float(x), float(y)) for x, y, n in re.findall(
        r'class="dgx-pin[^"]*" style="left:([\d.]+)%;top:([\d.]+)%" aria-label="([^"]+)"', page)}
    faces = {n: f for f, n in re.findall(r'/wow-ui/bosses/(\d+)\.webp\)[^>]*></span><span[^>]*>([^<]+)</span>', page)}
    guess = set()
    for p in extra:
        if p.get("kind", "quest") == "boss":
            pins[p["name"]] = (float(p["x"]), float(p["y"]))
            if p.get("guess"):
                guess.add(p["name"])
    map_url = None if local_map else SITE + re.search(r'(/dungeons/maps/[^"\')\s]+\.(?:webp|png|jpg))', page).group(1)

    CACHE.mkdir(parents=True, exist_ok=True)

    def face(name):
        fid = faces.get(name)
        if not fid:  # no site portrait (Forever-only dungeon) -> method.gg render, if tactics.py saved one
            f = method_art(main_note.parent, name)
            return data_uri(f.read_bytes(), "jpeg", 85, "96x96") if f else ""
        f = CACHE / f"{fid}.webp"
        if not f.exists():
            f.write_bytes(get(f"{SITE}/wow-ui/bosses/{fid}.webp", binary=True))
        return data_uri(f.read_bytes(), "webp", 85, "64x64")

    icons = {}
    inline = [dict(icon=i) for i, _ in re.findall(ABIL, data_text)]  # icons used in any text (kill order, role lines)
    for b in bosses + trash + [dict(loot=[], abil=inline)]:
        for it in b["loot"] + b["abil"]:
            p = next((d / "icons" / it["icon"] for d in (VAULT / "items", VAULT / "abilities")
                      if (d / "icons" / it["icon"]).exists()), None)
            if p and it["icon"] not in icons:
                icons[it["icon"]] = data_uri(p.read_bytes(), "jpeg", 85, "36x36")

    for r in ROLES:
        f = VAULT / "abilities" / "icons" / f"ej-{r}.png"
        if f.exists():
            icons["ej-" + r] = data_uri(f.read_bytes(), "png", 85, "28x28")

    map_raw = local_map.read_bytes() if local_map else get(map_url, binary=True)
    # click a boss pin -> jump to its banner: data-wm-jump / data-wm-id, handled by the vault plugin
    # .obsidian/plugins/wowmap-jump (notes can't run scripts; Obsidian eats plain #id clicks on images)
    anchor = lambda name: f"wm-{slug}-{re.sub(r'[^a-z0-9]+', '-', name.lower()).strip('-')}"
    has_banner = {b["name"] for b in bosses if b.get("roles") or b.get("abil")}
    out = [f'<div class="wowmap" id="wm-{slug}-map" data-wm-id="wm-{slug}-map">', f'<img class="wm-map" src="{data_uri(map_raw, "jpeg", 78)}">']
    route = route_points(fm)
    svg = ""
    if len(route) >= 2:
        w, h = map(int, subprocess.run(["magick", "identify", "-format", "%w %h", "-"], input=map_raw,
                                       capture_output=True, check=True).stdout.split()[:2])
        svg = route_svg(route, w, h)
        out.append(svg)
    else:
        print("WARNING: no `route:` in the main note's frontmatter - the map has no run path")
    def pin_cls(x, y, *more):
        return " ".join(["wm-pin"] + (["wm-left"] if x > 50 else []) + (["wm-up"] if y > 55 else []) + [m for m in more if m])

    strip = []
    for b in bosses:
        if b["name"] in pins:
            x, y = pins[b["name"]]
            cls = pin_cls(x, y, "wm-rare" if "rare" in b["tag"] else "", "wm-guess" if b["name"] in guess else "")
            c = card(b, icons)
            if b["name"] in guess:
                c = c.replace('</span>', ' <i>(approx. position)</i></span>', 1) if "wm-sub" not in c else c.replace(
                    '<span class="wm-sub">', '<span class="wm-sub">approx. position · ', 1)
            fc = face(b["name"])  # no portrait on the site (some rares) -> number badge only
            img = f'<img class="wm-face" src="{fc}">' if fc else ""
            mark = f'{img}<b class="wm-num">{stage_of.get(b["name"], b["num"] or "") if stages else b["num"] or ""}</b>'
            to = f"wm-{slug}-stage-{stage_of[b['name']]}" if b["name"] in stage_of else anchor(b["name"])
            if b["name"] in has_banner:
                mark = f'<a class="wm-jump" href="#{to}" data-wm-jump="{to}">{mark}</a>'
            out.append(f'<div class="{cls}" tabindex="0" style="left:{x}%;top:{y}%">{mark}'
                       f'<div class="wm-card">{c}</div></div>')
        else:
            strip.append(b)
    lines = inside_lines(note)
    for p in extra:
        if p.get("kind", "quest") != "quest":
            continue
        x, y = float(p["x"]), float(p["y"])
        out.append(f'<div class="{pin_cls(x, y, "wm-quest", "wm-guess" if p.get("guess") else "")}" tabindex="0" '
                   f'style="left:{x}%;top:{y}%"><b class="wm-qmark">!</b>'
                   f'<div class="wm-card">{quest_card(p, lines)}</div></div>')
    out.append("</div>")
    if strip:
        out.append('<div class="wowmap-strip">')
        for b in strip:
            fc = face(b["name"])
            badge = "!" if b.get("imp") else b["name"][:1]
            inner = f'<img class="wm-face" src="{fc}">' if fc else f'<b class="wm-num">{html.escape(badge)}</b>'
            kind = (" wm-trash" if b.get("trash") else "") + (" wm-danger" if b.get("imp") else "")
            out.append(f'<div class="wm-pin wm-inline{kind}" tabindex="0">{inner}<span class="wm-label">{html.escape(b["name"])}</span>'
                       f'<div class="wm-card">{card(b, icons)}</div></div>')
        out.append("</div>")

    flags = {f.stem[3:]: data_uri(f.read_bytes(), "png", 85, "28x28")
             for f in (VAULT / "abilities" / "icons").glob("ej-*.png")}
    sanchor = lambda st: f"wm-{slug}-stage-{st['num']}"
    # quest sub-lines (`  - <Quest> — ...`): hover = pick up / turn in / reward from notes/<Dungeon> quests.md
    quests, qfile = {}, ddir / "notes" / f"{base} quests.md"
    if qfile.exists():
        plain = lambda t: re.sub(r"\[\[(?:[^\]|]*\|)?([^\]]+)\]\]", r"\1", re.sub(r"!\[\[[^\]]+\]\] ?", "", t)).strip()
        sec = place = ""
        for l in qfile.read_text().splitlines():
            if l.startswith("## "):
                sec = l[3:].strip().lower()
            elif l.startswith("### "):
                place = l[4:].strip()
            elif l.startswith("- [") and sec == "pick up" and " — " in l:
                q, rest = plain(l[5:]).split(" — ", 1)
                quests[re.sub(r" [(].*", "", q)] = [("Pick up", f"{place} — {rest}")]
            elif l.startswith("- [") and sec == "turn in":
                for q in quests:
                    if f": {q} →" in plain(l) or plain(l).endswith(f": {q}"):
                        quests[q].append(("Turn in", plain(l[5:]).replace(f": {q}", "", 1)))

    def journal_quest(name):
        """Quest log text from the ForeverDungeonJournal addon (Data/Dungeons.lua): objective, levels, note, rewards."""
        f = FDJ_DUNGEONS
        if not f.exists():
            return {}
        for blk in re.split(r"\n    \},?\s*\{?\n", f.read_text()):
            if f'name = "{name}",' in blk and "objective = " in blk:
                g = lambda k: (re.search(rf'\b{k} = "((?:[^"\\\\]|\\\\.)*)"', blk) or [None, ""])[1].replace('\\"', '"')
                n = lambda k: (re.search(rf"\b{k} = (\d+)", blk) or [None, ""])[1]
                items = re.findall(r'\{\d+, "([^"]+)", \d+', (re.search(r"rewardItems = \{(.*?)\}\}", blk, re.S) or [None, ""])[1])
                return dict(objective=g("objective"), note=g("note"), faction=g("faction"), level=n("level"),
                            requires=n("requires"), xp=n("liveXPFallback"), money=g("rewardSummary"), items=items)
        return {}

    def quest_tip(line):
        q, sep, rest = line.partition(" — ")
        key = re.sub(r" [(].*", "", q)
        if not sep or key not in quests:
            return None
        j, head = journal_quest(key), ""
        if j:  # like the quest log: level line, description, then where / rewards
            lv = " · ".join(x for x in (j["level"] and f'Level {j["level"]}', j["requires"] and f'requires {j["requires"]}',
                                        j["faction"] not in ("", "Both") and j["faction"]) if x)
            head = (f'<span class="wm-q-lv">{html.escape(lv)}</span><br>' if lv else "") + \
                   f'<span class="wm-q-desc">{html.escape(j["objective"])}</span><br>' + \
                   (f'<span class="wm-q-lv">{html.escape(j["note"])}</span><br>' if j["note"] and not j["note"].endswith(":") else "")
        rows_ = [(k, v) for k, v in quests[key]]
        if j and (j["items"] or j["money"] or j["xp"]):
            rows_.append(("Rewards", " · ".join(x for x in (" / ".join(j["items"]), j["money"], j["xp"] and f'{int(j["xp"]):,} XP') if x)))
        tip = "<br>".join(f'<b class="wm-tl-h">{k}:</b> {html.escape(v)}' for k, v in rows_)
        return (f'<span class="wm-ab wm-quest" tabindex="0">{html.escape(q)}<span class="wm-tip">'
                f'<span class="wm-tip-name wm-tl-h">{html.escape(key)}</span><br>{head}{tip}</span></span> — ', rest)


    def boss_banner(b):
        f = method_art(main_note.parent, b["name"])
        src = data_uri(f.read_bytes(), "jpeg", 82, "112x112") if f else face(b["name"])
        img = (f'<span class="wm-mob-facebox">{f'<img class="wm-mob-face" src="{src}">' if src else ""}'
               f'<b class="wm-num">{stage_of.get(b["name"], b["num"] or "")}</b></span>')
        lvl = f' <span class="wm-mob-lvl">{b["lvl"]}</span>' if b["lvl"] else ""
        tag = f' <span class="wm-mob-lvl">{html.escape(b["tag"])}</span>' if b["tag"] else ""
        body = [f'<span class="wm-mob-name">{html.escape(b["name"])}{lvl}{tag}</span>']
        if b.get("sub"):
            body.append(f'<span class="wm-mob-sub">{md_inline(b["sub"], icons, flags)}</span>')
        body += [f'<span class="wm-run"><b>TLDR:</b> {html.escape(m)}</span>' for m in b["mech"][:1]]
        for ab in b["abil"]:
            ic = icons.get(ab["icon"], "")
            name, _, eff = re.sub(ABIL, "", ab["raw"], count=1).partition("—")
            body.append(f'<span class="wm-pt wm-abl"><span class="wm-ab{" wm-imp" if ab["imp"] else ""}" tabindex="0"><span class="wm-abi"><img src="{ic}">'
                        f'{role_badges(ab["roles"], icons)}</span>{item_tip(ab["name"], ic, "abilities")}</span> '
                        f'<b>{html.escape(re.sub(r" [(]\d+[)]$", "", ab["name"]))}</b>'
                        f'{md_inline(re.sub(r"!\[\[ej-(tank|healer|dps)\.png\|inline\]\]", "", name), icons, flags)}'
                        f'{" — " + md_inline(eff.strip(), icons, flags) if eff.strip() else ""}</span>')
        body += [f'<span class="wm-do wm-do-{r}"><img class="wm-roleb" src="{flags.get(r, "")}">'
                 f'{md_inline(t, icons, flags)}</span>' for r, t in b["roles"]]
        return (f'<div class="wm-mob wm-boss" id="{anchor(b["name"])}" data-wm-id="{anchor(b["name"])}">{img}<div class="wm-mob-body">{"".join(body)}'
                   f'</div><a class="wm-up-map" href="#wm-{slug}-map" data-wm-jump="wm-{slug}-map" title="back to the map">↑ map</a></div>')

    def mob_banner(m):
        f = method_art(main_note.parent, m["name"])
        img = f'<img class="wm-mob-face" src="{data_uri(f.read_bytes(), "jpeg", 82, "112x112")}">' if f else ""
        pts, acts = mob_points(m["raw"], icons, flags)
        # plain spans, not <ul>: Obsidian restyles lists (markers, indents) inside notes
        lis = "".join(f'<span class="wm-pt">{p}</span>' for p in pts) + "".join(
            f'<span class="wm-do wm-do-{r}"><img class="wm-roleb" src="{flags.get(r, "")}">{t}</span>' if r
            else f'<span class="wm-do">{t}</span>' for r, t in acts)
        return (f'<div class="wm-mob{" wm-danger" if m["imp"] else ""}" id="{anchor(m["name"])}" '
                   f'data-wm-id="{anchor(m["name"])}">{img}<div class="wm-mob-body">'
                   f'<span class="wm-mob-name">{html.escape(m["name"])}</span>{lis}</div></div>')

    kill_row = ('<div class="wm-order"><b>Kill order</b>' + "".join(
        f'<span class="wm-ord"><i>{i}</i>{md_inline(t, icons, flags)}</span>' for i, t in enumerate(order, 1)) + "</div>") if order else ""
    with_banner = [b for b in bosses if b.get("roles") or b.get("abil")]
    if stages:  # the run as chapters: click a number on the map -> that chapter (its trash, bosses, quests), then "next"
        by_name = {b["name"]: b for b in with_banner}
        mob_by = {m["name"]: m for m in trash}
        for st in stages:
            if not st["kill"]:
                print(f"WARNING: stage {st['num']}: no `- kill:` line")
            for n in st["bosses"] + st["mobs"]:
                if n not in by_name and n not in mob_by:
                    print(f"WARNING: stage {st['num']}: no banner for {n!r}")
        out.append('<div class="wm-toc">' + "".join(
            f'<a class="wm-toc-i" href="#{sanchor(st)}" data-wm-jump="{sanchor(st)}"><b>{st["num"]}</b>{html.escape(st["title"])}</a>'
            for st in stages) + "</div>")
        out.append(kill_row)
        shown = set()
        for i, st in enumerate(stages):
            nav = ""
            if i:
                nav += f'<a href="#{sanchor(stages[i - 1])}" data-wm-jump="{sanchor(stages[i - 1])}">‹ {stages[i - 1]["num"]}</a>'
            nav += f'<a href="#wm-{slug}-map" data-wm-jump="wm-{slug}-map">↑ map</a>'
            if i + 1 < len(stages):
                nav += (f'<a class="wm-next" href="#{sanchor(stages[i + 1])}" data-wm-jump="{sanchor(stages[i + 1])}">'
                        f'next: {stages[i + 1]["num"]} ›</a>')
            out.append(f'<div class="wm-stage" id="{sanchor(st)}" data-wm-id="{sanchor(st)}"><div class="wm-stage-h">'
                       f'<b class="wm-stage-n">{st["num"]}</b><span class="wm-stage-t">{html.escape(st["title"])}</span>'
                       f'<span class="wm-stage-nav">{nav}</span></div>')
            txt = lambda t: re.sub(r"\*\*([^*]+)\*\*", r"<b>\1</b>", md_inline(t, icons, flags))
            out += [f'<div class="wm-stage-story">{txt(t)}</div>' for t in st["story"]]
            out += [f'<div class="wm-stage-note">{txt(t)}</div>' for t in st["notes"]]
            if st["kill"]:  # this chapter's own order, boss adds included (the general row covers any troll pack)
                out.append('<div class="wm-order"><b>Kill order</b>' + "".join(
                    f'<span class="wm-ord"><i>{i}</i>{txt(t)}</span>' for i, t in enumerate(st["kill"], 1)) + "</div>")
            mobs = [mob_by[n] for n in st["mobs"] if n in mob_by]
            fresh = sorted((m for m in mobs if m["name"] not in shown), key=lambda m: not m["imp"])
            again = [m for m in mobs if m["name"] in shown]
            if mobs:
                out.append('<div class="wm-stage-l">Trash here</div>')
            if fresh:
                out.append('<div class="wm-mobs">' + "".join(mob_banner(m) for m in fresh) + "</div>")
            if again:  # met in an earlier chapter: a chip that jumps back to its banner (red = dangerous)
                out.append('<div class="wm-again">again: ' + "".join(
                    f'<a class="wm-ref{" wm-ref-danger" if m["imp"] else ""}" href="#{anchor(m["name"])}" '
                    f'data-wm-jump="{anchor(m["name"])}">{html.escape(m["name"])}</a>' for m in again) + "</div>")
            shown |= {m["name"] for m in mobs}
            bs = [by_name[n] for n in st["bosses"] if n in by_name]
            if bs:
                out.append(f'<div class="wm-stage-l">Boss{"es" if len(bs) > 1 else ""}</div><div class="wm-mobs wm-bosses">'
                           + "".join(boss_banner(b) for b in bs) + "</div>")
            if st["quests"]:
                out.append('<div class="wm-stage-l">Quests done here</div>')
                for q in st["quests"]:
                    qh, rest = quest_tip(q) or ("", q)
                    out.append(f'<div class="wm-stage-q">{qh}{txt(rest)}</div>')
            out.append("</div>")
        left_b = [b for b in with_banner if b["name"] not in stage_of]
        left_m = [m for m in trash if m["name"] not in shown]
        if left_b or left_m:  # nothing gets lost: banners no chapter names
            out.append('<div class="wm-sect">Not in a chapter</div><div class="wm-mobs">'
                       + "".join(boss_banner(b) for b in left_b) + "".join(mob_banner(m) for m in left_m) + "</div>")
    else:
        if with_banner:  # boss banners: same look as the trash ones
            out.append('<div class="wm-sect">Bosses</div><div class="wm-mobs wm-bosses">'
                       + "".join(boss_banner(b) for b in with_banner) + "</div>")
        if trash:  # trash banners: portrait, name, danger points, what to do
            out.append('<div class="wm-sect">Trash</div>' + kill_row + '<div class="wm-mobs">'
                       + "".join(mob_banner(m) for m in trash) + "</div>")

    if a.preview:  # route + boss (red) / quest (yellow) dots on a PNG, to Read and check positions
        dots = [(*pins[b["name"]], "#e00") for b in bosses if b["name"] in pins]
        dots += [(float(p["x"]), float(p["y"]), "#fc0") for p in extra if p.get("kind", "quest") == "quest"]
        w, h = map(int, subprocess.run(["magick", "identify", "-format", "%w %h", "-"], input=map_raw,
                                       capture_output=True, check=True).stdout.split()[:2])
        r = max(w, h) / 100
        dot_svg = "".join(f'<circle cx="{x * w / 100:.1f}" cy="{y * h / 100:.1f}" r="{r:.1f}" fill="{c}" '
                          f'stroke="#000" stroke-width="{r / 4:.1f}"/>' for x, y, c in dots)
        over = (svg or f'<svg class="wm-route" viewBox="0 0 {w} {h}"></svg>').replace(
            '<svg class="wm-route"', f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}"', 1)
        over = over.replace("</svg>", dot_svg + "</svg>").replace(
            'class="wm-route-label"', 'fill="#fff" stroke="#000" stroke-width="1" font-family="sans-serif" font-weight="bold"')
        tmp = Path(a.preview).with_suffix(".svg")
        tmp.write_text(over)
        subprocess.run(["magick", "-", "-background", "none", str(tmp), "-composite", a.preview],
                       input=map_raw, check=True)
        tmp.unlink()
        print(f"preview: {a.preview}")

    # TLDR (map data `## TLDR`) -> map/<Dungeon> tldr.md, embedded under `## TLDR` of the main note:
    # **Mob** = portrait chip that jumps to its banner (wowmap-jump plugin), icon + [[Ability]] = hover icon
    tl = re.search(r"\n## TLDR[^\n]*\n(.*?)(?=\n## |\Z)", data_text, re.S)
    if tl:
        refs = {}
        for b in bosses:
            if b["name"] in has_banner:
                f = method_art(main_note.parent, b["name"])
                refs[b["name"]] = (anchor(b["name"]), data_uri(f.read_bytes(), "jpeg", 82, "40x40") if f else face(b["name"]))
        for m in trash:
            f = method_art(main_note.parent, m["name"])
            refs[m["name"]] = (anchor(m["name"]), data_uri(f.read_bytes(), "jpeg", 82, "40x40") if f else "")
        words = lambda t: {w.rstrip("s") for w in re.findall(r"[a-z']+", t.lower())} - {"and", "the", "of"}

        def ref(name):
            """**Name** -> best banner by shared words (plural s ignored): "Necromancers" -> Kirin Tor Necromancer."""
            want = words(name)
            best = max(refs, key=lambda r: len(want & words(r)), default=None)
            if best and len(want & words(best)) >= min(2, len(want)):
                aid, src = refs[best]
                img = f'<img class="wm-ref-face" src="{src}">' if src else ""
                return f'<a class="wm-ref" data-wm-jump="{aid}" href="#{aid}" title="{html.escape(best)}">{img}{html.escape(name)}</a>'
            return f'<b class="wm-tl-h">{html.escape(name)}</b>' if name.endswith(":") else f"<b>{html.escape(name)}</b>"

        rows = []
        for raw in (l for l in tl.group(1).splitlines() if l.strip().startswith("- ")):
            line, qhtml = raw.strip()[2:], ""
            if raw[0] in " \t" and quest_tip(line):
                qhtml, line = quest_tip(line)
            parts = re.split(r"\*\*([^*]+)\*\*", line)
            sub = " wm-tl-sub" if raw[0] in " \t" else ""  # indented bullet = sub-line (one quest per line)
            rows.append(f'<div class="wm-tl{sub}">' + qhtml + "".join(ref(x) if i % 2 else md_inline(x, icons, flags)
                                                      for i, x in enumerate(parts)) + "</div>")
        # Big drops: boss upgrades >= BIG % (or empty slot) and every weapon upgrade from loot_note.py, + the classes that would roll Need
        # on them -> decides who to invite (a wand you want = no warlock). Trash drops are random, left out.
        if computed.exists():
            names = {lkey(b["name"]): b["name"] for b in bosses}
            big = {}
            for k, ups in json.loads(computed.read_text()).items():
                for u in ups:
                    if k in names and (u["pct"] >= BIG or u.get("weapon")):
                        e = big.setdefault(u["item"], dict(u, boss=names[k], whos=[]))
                        e["whos"].append((u["who"], u["why"]))
                        e["pct"] = max(e["pct"], u["pct"])
            if big:
                bd = []
                for it in sorted(big.values(), key=lambda e: -e["pct"]):
                    ic = icons.get(it["icon"], "")
                    who = "".join(f'<b class="wm-who wm-{c}">{c}</b><span class="wm-why">{html.escape(w)}</span>'
                                  for c, w in it["whos"])
                    riv = ", ".join(it.get("rivals") or []) or "nobody"
                    bd.append(f'<div class="wm-bd"><span class="wm-loot">{who}<img src="{ic}">'
                              f'<span class="wm-q-{item_quality(it["item"])}">{html.escape(it["item"])}</span>'
                              f'{item_tip(it["item"], ic)}</span>{ref(it["boss"])}'
                              f'<span class="wm-riv">rivals: {html.escape(riv)}</span></div>')
                rows.append('<div class="wm-big"><span class="wm-big-h">Big drops — don\'t bring the rivals</span>'
                            + "".join(bd) + "</div>")
        tfile = ddir / "map" / f"{base} tldr.md"
        tfile.write_text('<div class="wowtldr">' + "".join(rows) + "</div>\n")
        tembed = f"![[{tfile.stem}]]"
        if tembed not in note:  # main note: `## TLDR` = the embed (its old bullets now live in the map data)
            note = re.sub(r"## TLDR\n(?:(?!## ).*\n)*", f"## TLDR\n{tembed}\n\n", note, count=1) if "## TLDR\n" in note \
                else note.replace("## Map\n", f"## TLDR\n{tembed}\n\n## Map\n", 1)
            main_note.write_text(note)
            print(f"{main_note.name}: ## TLDR embeds {tembed}")

    target = ddir / "map" / f"{base} (interactive).md"
    target.parent.mkdir(exist_ok=True)
    target.write_text("".join(out) + "\n")  # no title: the note is embedded at the top of the main note
    print(f"{target}  ({target.stat().st_size // 1024} KB, {len(bosses)} bosses, {len(strip)} without pin, "
          f"{sum(1 for p in extra if p.get('kind', 'quest') == 'quest')} quest pins)")

    # main note: `## Map` embeds the interactive note (replaces the old static PNG embed)
    embed = f"![[{target.stem}]]"
    if embed not in note:
        new = re.sub(r"(## Map\n)!\[\[[^\]]+ map\.png\]\]", lambda m: m.group(1) + embed, note, count=1)
        if new == note:  # no `## Map` yet: put it before `## Loot` / `## Notes`, else at the end
            head = next((h for h in ("\n## Loot", "\n## Notes", "\n## Bosses") if h in note), None)
            new = note.replace(head, f"\n## Map\n{embed}\n{head}", 1) if head else note.rstrip() + f"\n\n## Map\n{embed}\n"
        main_note.write_text(new)
        print(f"{main_note.name}: ## Map now embeds {embed}")


if __name__ == "__main__":
    main()
