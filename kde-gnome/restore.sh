#!/usr/bin/env bash
# Restore the original KDE configuration saved by install.sh.
# If no "original" copy exists, fall back to the most recent backup.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$SCRIPT_DIR/backups"
ORIGINAL_DIR="$BACKUP_DIR/original"
log() { printf '\033[1;33m[restore]\033[0m %s\n' "$*"; }

restore_one() {
    local name="$1" target="$2" src=""
    if [ -f "$ORIGINAL_DIR/$name" ]; then
        src="$ORIGINAL_DIR/$name"
    else
        src="$(find "$BACKUP_DIR" -maxdepth 2 -type f -name "${name}.*.bak" \
            -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -n1 | cut -d' ' -f2- || true)"
    fi
    if [ -n "$src" ] && [ -f "$src" ]; then
        cp -f "$src" "$target"
        log "$src -> $target"
    fi
}

restore_one 'kglobalshortcutsrc' "$HOME/.config/kglobalshortcutsrc"
restore_one 'plasma-org.kde.plasma.desktop-appletsrc' \
    "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
restore_one 'kdeglobals' "$HOME/.config/kdeglobals"
restore_one 'kwinrc' "$HOME/.config/kwinrc"
restore_one 'kcminputrc' "$HOME/.config/kcminputrc"

# 外观也回到 KDE 默认
if command -v plasma-apply-colorscheme >/dev/null 2>&1; then
    plasma-apply-colorscheme BreezeDark >/dev/null 2>&1 || true
fi
kwriteconfig6 --file kdeglobals --group Icons --key Theme breeze
gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita' 2>/dev/null || true
gsettings set org.gnome.desktop.interface color-scheme 'default' 2>/dev/null || true

# 清掉自定义命令快捷键的 .desktop 文件
for f in gnome-terminal-shortcut.desktop gnome-browser-shortcut.desktop gnome-files-shortcut.desktop; do
    rm -f "$HOME/.local/share/applications/$f"
done

kbuildsycoca6 >/dev/null 2>&1 || true
qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
log "restarting plasmashell to restore the panel layout"
systemctl --user restart plasma-plasmashell.service 2>/dev/null || {
    plasmashell --replace >/dev/null 2>&1 &
}
log "done (建议注销并重新登录以完全恢复快捷键)"
