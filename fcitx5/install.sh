#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
THEMES_DST="$HOME/.local/share/fcitx5/themes"
CONF_DST="$HOME/.config/fcitx5/conf"

mkdir -p "$THEMES_DST" "$CONF_DST"

# 1. Install themes
for theme in "$DIR"/themes/*; do
  [ -d "$theme" ] || continue
  name="$(basename "$theme")"
  rm -rf "$THEMES_DST/$name"
  cp -a "$theme" "$THEMES_DST/$name"
  echo "installed theme: $name"
done

# 2. Install classicui.conf (backup existing if different)
if [ -f "$CONF_DST/classicui.conf" ] && ! cmp -s "$DIR/conf/classicui.conf" "$CONF_DST/classicui.conf"; then
  cp -f "$CONF_DST/classicui.conf" "$CONF_DST/classicui.conf.bak.$(date +%Y%m%d-%H%M%S)"
fi
install -m 600 "$DIR/conf/classicui.conf" "$CONF_DST/classicui.conf"

# 3. Hot-reload classicui addon via DBus if fcitx5 is running
if command -v dbus-send >/dev/null 2>&1; then
  dbus-send --session --dest=org.fcitx.Fcitx5 --type=method_call     /controller org.fcitx.Fcitx.Controller1.ReloadAddonConfig string:"classicui"     >/dev/null 2>&1 || true
fi

echo "完成: Fcitx5 皮肤与 ClassicUI 配置已应用并热重载"
