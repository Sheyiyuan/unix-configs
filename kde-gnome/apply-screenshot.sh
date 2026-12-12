#!/usr/bin/env bash
# Install Spectacle (KDE native screenshot tool) + the Ctrl+Alt+A wrapper.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$SCRIPT_DIR/backups/spectacle-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$HOME/.local/bin" "$HOME/Pictures/Screenshots" "$HOME/.config" "$BACKUP_DIR"

if command -v spectacle >/dev/null 2>&1; then
    echo "[screenshot] using system spectacle: $(command -v spectacle)"
else
    bash "$SCRIPT_DIR/install-spectacle.sh"
fi
if command -v wl-copy >/dev/null 2>&1; then
    echo "[screenshot] using system wl-clipboard: $(command -v wl-copy)"
else
    bash "$SCRIPT_DIR/install-wl-clipboard.sh"
fi

cp -f "$SCRIPT_DIR/spectacle-screenshot.sh" "$HOME/.local/bin/spectacle-screenshot"
cp -f "$SCRIPT_DIR/spectacle-screenshot-edit.sh" "$HOME/.local/bin/spectacle-screenshot-edit"
chmod +x "$HOME/.local/bin/spectacle-screenshot" "$HOME/.local/bin/spectacle-screenshot-edit"

[ -f "$HOME/.config/spectaclerc" ] \
    && cp -f "$HOME/.config/spectaclerc" "$BACKUP_DIR/spectaclerc"

cat > "$HOME/.config/spectaclerc" <<EOF
[ImageSave]
imageSaveLocation[\$e]=file://$HOME/Pictures/Screenshots/
imageFilenameTemplate=Screenshot_<yyyy><MM><dd>_<HH><mm><ss>
preferredImageFormat=PNG
EOF

echo "[screenshot] Spectacle: $(command -v spectacle || echo "$HOME/.local/bin/spectacle")"
rm -f "$HOME/.config/autostart/spectacle-daemon.desktop"
pkill -f "^$HOME/.local/opt/spectacle/usr/bin/spectacle -s$" 2>/dev/null || true

echo "[screenshot] Ctrl+Alt+A: region -> clipboard (no editor)"
echo "[screenshot] Ctrl+Shift+A: region -> Spectacle editor / annotation"
