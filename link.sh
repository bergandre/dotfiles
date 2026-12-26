#!/bin/bash
# Symlink dotfiles into $HOME on a fresh machine. Safe to re-run.
# Real files/dirs in the way are moved to <name>.bak.<timestamp> first.

# repo = directory of this script, wherever it was cloned
DOTFILES="$(dirname "$(realpath "$0")")"
OS="$(uname)"

link() {
  SRC="$DOTFILES/$1"
  DST="$2"
  if [ ! -e "$SRC" ]; then
    echo "skip $DST ($1 missing, gitignored?)"
    return
  fi
  mkdir -p "$(dirname "$DST")"
  if [ -e "$DST" ] && [ ! -L "$DST" ]; then
    mv "$DST" "$DST.bak.$(date +%s)"
    echo "backup $DST"
  fi
  # -n: replace an existing link to a dir instead of creating a link inside it
  ln -sfn "$SRC" "$DST"
  echo "link $DST -> $SRC"
}

## zsh
link zsh/.zshrc "$HOME/.zshrc"
link zsh/.zshenv "$HOME/.zshenv"
link zsh/.zprofile "$HOME/.zprofile"
link zsh/.aliases "$HOME/.aliases"

## ~/.config
DIRS="ghostty lsd matugen nvim"
[ "$OS" = Linux ] && DIRS="$DIRS hypr mako uwsm waybar wl-kbptr"
[ "$OS" = Darwin ] && DIRS="$DIRS borders karabiner sketchybar"
for DIR in $DIRS; do
  link "$DIR" "$HOME/.config/$DIR"
done

## claude
for ITEM in agents commands settings.json skills statusline.sh themes; do
  link "claude/$ITEM" "$HOME/.claude/$ITEM"
done

## macos: everything below this block is linux only
# git is not linked on the mac, that is the work one there
if [ "$OS" = Darwin ]; then
  link mac_stuff/.skhdrc "$HOME/.skhdrc"
  link mac_stuff/.yabairc "$HOME/.yabairc"
  link hammerspoon "$HOME/.hammerspoon"
  link ../qutebrowser "$HOME/.qutebrowser"
  link kiro/hooks/claude-waiting.json "$HOME/.kiro/hooks/claude-waiting.json"
  # bitwarden: keyctl on the keychain, and qute-bitwarden (v3.7.0, the mac app does not ship its userscripts)
  # qute-bitwarden-work runs it on the work vault, the local Vaultwarden
  link mac_stuff/keyctl "$HOME/.local/bin/keyctl"
  link mac_stuff/qute-bitwarden "$HOME/Library/Application Support/qutebrowser/userscripts/qute-bitwarden"
  link mac_stuff/qute-bitwarden-work "$HOME/Library/Application Support/qutebrowser/userscripts/qute-bitwarden-work"
  link mac_stuff/com.user.random-wallpaper.plist "$HOME/Library/LaunchAgents/com.user.random-wallpaper.plist"
  echo
  echo "# qute-bitwarden needs tldextract, pyperclip in the venv qutebrowser puts first on PATH, run once:"
  echo "python3 -m venv ~/.local/share/qute-venv && ~/.local/share/qute-venv/bin/pip install tldextract pyperclip"
  echo
  echo "# wallpaper every 4h, run once:"
  echo "launchctl bootstrap gui/\$UID ~/Library/LaunchAgents/com.user.random-wallpaper.plist"
  exit
fi

## git
link git/.gitconfig "$HOME/.gitconfig"
link git/ignore "$HOME/.config/git/ignore"

## own repos, cloned next to this one
link ../qutebrowser "$HOME/.config/qutebrowser"
link ../newsboat "$HOME/.config/newsboat"

## keyd per-window bindings (the device configs in keyd/*.conf go to /etc, see below)
link keyd/app/app.conf "$HOME/.config/keyd/app.conf"

## pipewire
link pipewire/client.conf.d/app-routing.conf "$HOME/.config/pipewire/client.conf.d/app-routing.conf"
link pipewire/pipewire.conf.d/music-sink.conf "$HOME/.config/pipewire/pipewire.conf.d/music-sink.conf"
link pipewire/pipewire-pulse.conf.d/app-routing.conf "$HOME/.config/pipewire/pipewire-pulse.conf.d/app-routing.conf"

## user scripts
link user_scripts/backlog-watcher.py "$HOME/.local/bin/backlog-watcher.py"
link user_scripts/random-wallpaper.sh "$HOME/.local/bin/random-wallpaper.sh"
link user_scripts/wallpaper-match.py "$HOME/.local/bin/wallpaper-match.py"
link user_scripts/led-color.py "$HOME/.local/bin/led-color.py"
link user_scripts/audio-out.sh "$HOME/.local/bin/audio-out.sh"
link user_scripts/rgb-sync.sh "$HOME/.local/bin/rgb-sync.sh"
link user_scripts/lights.sh "$HOME/.local/bin/lights.sh"

## fonts
link waybar/fonts/waybar-icons.otf "$HOME/.local/share/fonts/waybar-icons.otf"

## thunderbird (the profile dir has a random name and exists after the first start)
for PROFILE in "$HOME"/.thunderbird/*.default-release "$HOME"/.config/thunderbird/*.default-release; do
  [ -d "$PROFILE" ] || continue
  link thunderbird/user.js "$PROFILE/user.js"
  link thunderbird/chrome "$PROFILE/chrome"
done

## systemd user units
SYSTEMD_USER="$HOME/.config/systemd/user"
link systemd-services/random-wallpaper.service "$SYSTEMD_USER/random-wallpaper.service"
link systemd-services/random-wallpaper.timer "$SYSTEMD_USER/random-wallpaper.timer"
link systemd-services/random-wallpaper.timer "$SYSTEMD_USER/graphical-session.target.wants/random-wallpaper.timer"
link systemd-services/chip-tool.service "$SYSTEMD_USER/chip-tool.service"
link systemd-services/chip-tool.service "$SYSTEMD_USER/default.target.wants/chip-tool.service"
link systemd-services/openrgb-server.service "$SYSTEMD_USER/openrgb-server.service"
link systemd-services/openrgb-server.service "$SYSTEMD_USER/default.target.wants/openrgb-server.service"
link systemd-services/lights-restore.service "$SYSTEMD_USER/lights-restore.service"
link systemd-services/lights-restore.service "$SYSTEMD_USER/default.target.wants/lights-restore.service"
link systemd-services/wayland-wm@hyprland.desktop.service.d/oom.conf "$SYSTEMD_USER/wayland-wm@hyprland.desktop.service.d/oom.conf"
systemctl --user daemon-reload 2>/dev/null

## /etc (needs root): not run here, copy-paste these
echo
echo "# spotify theme (colors come from matugen), run once:"
echo "spicetify config current_theme matugen color_scheme matugen"
echo "spicetify apply"

echo
echo "# easy effects colors (the scheme comes from matugen), run once with easy effects closed:"
echo "kwriteconfig6 --file easyeffectsrc --group UiSettings --key ColorScheme Matugen"

echo
echo "# keyd, run as root:"
echo "sudo mkdir -p /etc/keyd"
for CONF in "$DOTFILES"/keyd/*.conf; do
  echo "sudo ln -sfn \"$CONF\" /etc/keyd/$(basename "$CONF")"
done
echo "sudo systemctl enable --now keyd"

echo
echo "# tty1 autologin (replaces sddm), run as root:"
echo "sudo install -Dm644 \"$DOTFILES/etc/systemd/system/getty@tty1.service.d/autologin.conf\" /etc/systemd/system/getty@tty1.service.d/autologin.conf"
echo "sudo systemctl disable sddm"

echo
echo "# thunderbird add-ons (tbkeys), run as root:"
echo "sudo mkdir -p /etc/thunderbird/policies"
echo "sudo ln -sfn \"$DOTFILES/thunderbird/policies.json\" /etc/thunderbird/policies/policies.json"

echo
echo "# lact GPU fan curve (copy, lactd rewrites its config), run as root:"
echo "sudo install -Dm644 \"$DOTFILES/lact/config.yaml\" /etc/lact/config.yaml"
echo "sudo systemctl enable --now lactd"

echo
echo "# keep the chip-tool websocket (smart lights) off the LAN, run as root:"
echo "sudo install -Dm644 \"$DOTFILES/etc/systemd/system/chip-tool-firewall.service\" /etc/systemd/system/chip-tool-firewall.service"
echo "sudo systemctl enable --now chip-tool-firewall"
