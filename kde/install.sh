#!/usr/bin/env bash
# Apply the snapshot in ./home/ to the current user's KDE configuration.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SNAPSHOT="$SCRIPT_DIR/home"
BACKUP="$HOME/.local/state/unix-configs/kde-backup-$(date +%Y%m%d-%H%M%S)"

if [ ! -d "$SNAPSHOT" ]; then
    echo "snapshot missing: $SNAPSHOT" >&2
    exit 1
fi

log() { printf '\033[1;34m[kde]\033[0m %s\n' "$*"; }
mkdir -p "$BACKUP"

while IFS= read -r src; do
    rel="${src#"$SNAPSHOT"/}"
    dst="$HOME/$rel"
    mkdir -p "$(dirname "$dst")"

    if [ -f "$dst" ]; then
        mkdir -p "$BACKUP/$(dirname "$rel")"
        cp -f "$dst" "$BACKUP/$rel"
    fi

    if grep -Iq '@HOME@' "$src" 2>/dev/null; then
        sed "s|@HOME@|$HOME|g" "$src" > "$dst"
    else
        cp -f "$src" "$dst"
    fi

    case "$rel" in
        .config/*) chmod 600 "$dst" ;;
        *)         chmod 644 "$dst" ;;
    esac
    printf '  %s\n' "$rel"
done < <(find "$SNAPSHOT" -type f | sort)

# Adwaita cursor theme: recreate the symlink that KDE expects.
if [ -d "$HOME/.icons/Adwaita-Cursors" ] && [ -d /usr/share/icons/Adwaita/cursors ]; then
    ln -sfn /usr/share/icons/Adwaita/cursors "$HOME/.icons/Adwaita-Cursors/cursors"
fi

# Make the local XKB path visible to the current user manager; a re-login is
# still required for KWin to rebuild its keymap.
if [ -d "$HOME/.config/xkb" ]; then
    systemctl --user set-environment XKB_CONFIG_EXTRA_PATH="$HOME/.config/xkb" 2>/dev/null || true
fi

# Install the local panel applet used by the saved panel layout.
PREVIEW_SRC="$SCRIPT_DIR/../kde-gnome/systemmonitor-preview"
if [ -d "$PREVIEW_SRC" ]; then
    PREVIEW_DST="$HOME/.local/share/plasma/plasmoids/org.cf.sysmonitorpreview"
    mkdir -p "$(dirname "$PREVIEW_DST")"
    rm -rf "$PREVIEW_DST"
    cp -a "$PREVIEW_SRC" "$PREVIEW_DST"
fi

log "backup: $BACKUP"
kbuildsycoca6 >/dev/null 2>&1 || true
systemctl --user daemon-reload 2>/dev/null || true
qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true

# Panel/layout changes are safe to apply without closing applications.
systemctl --user restart plasma-plasmashell.service 2>/dev/null || true

cat <<'EOF'

KDE 配置已恢复。
- 面板/主题/字体/图标：已尝试重新加载 plasmashell
- KWin 快捷键、键盘映射：建议注销并重新登录后完全生效
- 截图快捷键需要 Spectacle；如需自动安装，请运行：
    bash ~/unix-configs/kde-gnome/apply-screenshot.sh
EOF
