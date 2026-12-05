---
name: notes
description: Record research results, fixes, decisions or keybinds into the Obsidian vault.
disable-model-invocation: true
argument-hint: [what to record / which note]
---

Record into the vault `~/Documents/obsidian/setup/` what the user asks: $ARGUMENTS
(if empty — the non-obvious results of this session; list them and confirm first).

## Where
- Note named by the user (e.g. "kd83a note") → find it with `find -iname`, use that.
- Keybinds → `hotkeys/<tool>.md` (nvim, arch, mac…); device-specific → `devices/<device>.md`
- Arch/system how-tos → `arch/`, shell → `shell/`, nvim config → `nvim/`, macOS → `macos/`
- Nothing fits → ask; don't invent folders.

## Style — short reminders, not a report
Notes are cheatsheets for future me: what a thing is for and how to use it.
Model: `hotkeys/nvim.md` — `#` title, `##`/`###` topic sections, one-line bullets.

- Answer only what was asked. "How do I do X" → the one copy-paste command for X in a
  code block, nothing else. No sections for neighbouring topics (finding, progress,
  viewing, variants) unless the user asked for them.
- `##` sections only when the note really covers several topics. A single how-to is
  a title plus the command.
- A bullet needs a description that adds something the command doesn't already say.
  If the text would just restate the command or explain its flags, drop the bullet and
  put the bare command in a code block. Never split one command into per-flag bullets.
- Commands carry only the options that are needed or clearly worth it (e.g. a big
  speed-up). Strip flags that restate defaults, were added out of caution, or only
  mattered for this session (logging, retries, custom output names). If unsure whether
  a flag is needed, leave it out.
- Where a description does add something: `- \`key/command\` — what it does` or
  `- tool — what it's for`, one fact per bullet.
- Description ≤ ~8 words. No prose paragraphs, no intros, no explanations of why.
- Never write: problem descriptions, troubleshooting history, causes, diagnostics
  narrative, "next steps", "untested"/verification notes, sources, hardware IDs.
- Leave out anything that only mattered for this session's debugging.

Example (how-to note — the whole note):
````
# Kick VOD download

```sh
yt-dlp -N 8 "<vod-url>"
```
````

Example (device note):
```
## Tools
- `sudo keyd monitor` — see which key is pressed
- `wev` — see what Hyprland receives

## Keybinds
- `Fn + W` — Win mode
- `Fn + M` — Mac mode
```

## How
- Read the target first; match its bullet format and language, append under the
  fitting section, skip duplicates. The style rules above win over an existing verbose note.
- Only record what was actually established in the conversation — don't fill gaps.
- Finish with one line per file: what was added, where.
