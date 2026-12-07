# CLAUDE.md — dotfiles

Personal dotfiles for Arch Linux (Hyprland/Wayland) and macOS (skhd + yabai).
Content is mostly shell scripts and config files — no build, no tests.

## Workflow rules

- **Agree on approach first.** Before editing or creating anything, propose what
  you plan to do and why, and wait for confirmation. No unrequested changes.
- For non-trivial plans or design decisions, use the `grilling` skill to
  stress-test the idea before implementing (the user may also trigger it
  manually via `/grill-me`).
- ask before deleting files not managed by version control
## Repo layout

- `zsh/` — zsh config: `.zshrc`, `.zshenv`, `.zprofile`, `.aliases`,
  `.functions`; prompt is starship (`starship/starship.toml`).
- `hypr/` — Hyprland configs for the Arch machine (`hyprland.lua`, `wow.lua`,
  `hypridle.conf`, `hyprlock.conf`).
- `waybar/` — bar for the Arch machine; `waybar/scripts/` holds its modules.
- `nvim/` — Neovim config (lazy.nvim, `init.lua`).
- `mac_stuff/` — macOS hotkeys/tiling: one `.skhdrc` and `.yabairc`, plus mac
  scripts (wallpaper, media toasts, audio output).
- `sketchybar/` — the mac bar, laid out like waybar; its plugins are bash 3.2
  ports of `waybar/scripts/`. `sketchybar/env.local` (gitignored) holds the
  work proxy for scripts started by sketchybar/skhd.
- `hammerspoon/` — only draws toasts (the mac stand-in for mako).
- `borders/`, `karabiner/` — window borders and the caps → hyper remap.
- `matugen/` — wallpaper colours; `config.toml` is linux, `config-mac.toml` mac.
- `link.sh` — symlinks everything into place; branches on `uname` (the mac
  skips git, that is the work one there).
- `browser-app-shortcuts/` — script launching chromium instances as app windows
  with separate profiles.
- `claude/` — Claude Code global config mirrored into the repo.
- `kiro/` — global Kiro CLI hooks (the mac, linked into `~/.kiro/hooks`); the rest of
  `~/.kiro` is work config and stays out of this repo.

## Conventions

- **Consistency over preference:** when editing a file, match its existing
  style — comment density, naming, indentation, quoting. Don't reformat or
  "clean up" surrounding code.
- Shell scripts use `#!/bin/bash`, are short and imperative; keep new ones in
  the same spirit.
- Arch package management is `pacman`/`yay`; the Hyprland config is Lua
  (`hyprland.lua`).
- Mac scripts must run on `/bin/bash` 3.2: no `mapfile`, `EPOCHREALTIME`,
  `date -d`, `stat -c`, `flock`.
- Configs reference absolute paths (`/home/supernova/...`, `$HOME/...`) — keep
  whichever form the surrounding file already uses.
- Machine- and work-specific files are gitignored (see `.gitignore`, e.g.
  `zsh/.work*`). Before adding a new file, check it doesn't belong in that
  category, and never commit secrets or work-related config.
