#!/usr/bin/env bash
# One-shot installer for the GNOME-like KDE + terminal setup.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

log() { printf '\n\033[1;35m== %s ==\033[0m\n' "$*"; }

# 首次运行时保存一份“原样”配置，供 restore.sh 完全回退
ORIGINAL_DIR="$SCRIPT_DIR/backups/original"
mkdir -p "$ORIGINAL_DIR"
for rel in \
    .config/kglobalshortcutsrc \
    .config/plasma-org.kde.plasma.desktop-appletsrc \
    .config/kdeglobals \
    .config/kwinrc \
    .config/kcminputrc; do
    src="$HOME/$rel"
    dst="$ORIGINAL_DIR/$(basename "$rel")"
    if [ -f "$src" ] && [ ! -f "$dst" ]; then
        cp -f "$src" "$dst"
    fi
done

log "locale (系统/root 英文，用户界面中文)"
bash "$SCRIPT_DIR/apply-locale.sh"

log "terminal (zsh + starship + kitty + fastfetch)"
bash "$SCRIPT_DIR/install-terminal.sh"

log "theme (Adwaita colors / icons / fonts / decorations / wallpaper)"
bash "$SCRIPT_DIR/apply-theme.sh"

log "system resource preview (CPU / memory / disk IO)"
bash "$SCRIPT_DIR/apply-sysmonitor-preview.sh"

log "panel (GNOME-style top bar)"
python3 "$SCRIPT_DIR/apply-panel.py"

log "virtual desktops"
python3 "$SCRIPT_DIR/ensure-desktops.py"

log "Spectacle screenshot (Ctrl+Alt+A)"
bash "$SCRIPT_DIR/apply-screenshot.sh"

log "shortcuts (GNOME-like)"
python3 "$SCRIPT_DIR/gnome_shortcuts.py"

log "caps lock -> F13 (takes effect after re-login)"
bash "$SCRIPT_DIR/apply-caps-remap.sh"

log "git config"
mkdir -p "$SCRIPT_DIR/backups"
if [ -f "$HOME/.gitconfig" ]; then
    cp -f "$HOME/.gitconfig" "$SCRIPT_DIR/backups/gitconfig.$(date +%Y%m%d-%H%M%S).bak"
fi
cp -f "$SCRIPT_DIR/../git/.gitconfig" "$HOME/.gitconfig"

log "reload KWin"
qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true

log "done"
cat <<'EOF'

建议：
  1. 打开新终端（kitty）确认 zsh / starship 生效。
  2. Super 单击打开 Overview，左上角热区同样打开 Overview。
  3. Ctrl+Alt+A 区域截图并直接复制到剪贴板（无编辑器）。
  4. Ctrl+Shift+A 区域截图并打开 Spectacle 标注编辑器。
  5. Caps Lock 已映射为 F13；如未生效请注销并重新登录。
  3. Super+T 终端，Super+E 文件，Super+B 浏览器，Super+I 设置。
  4. Super+Q 关闭窗口，Super+F 最大化，Super+H 最小化。
  5. Ctrl+Super+←/→ 切换工作区，Super+PageUp/PageDown 也可。
  6. 若快捷键未立即生效，注销并重新登录一次。
EOF
