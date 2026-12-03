#!/usr/bin/env bash
# Install Spectacle (KDE native screenshot tool) + the Ctrl+Alt+A wrapper.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$SCRIPT_DIR/backups/spectacle-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$HOME/.local/bin" "$HOME/Pictures/Screenshots" "$HOME/.config" "$BACKUP_DIR"

bash "$SCRIPT_DIR/install-spectacle.sh"
bash "$SCRIPT_DIR/install-wl-clipboard.sh"

cp -f "$SCRIPT_DIR/spectacle-screenshot.sh" "$HOME/.local/bin/spectacle-screenshot"
chmod +x "$HOME/.local/bin/spectacle-screenshot"

[ -f "$HOME/.config/spectaclerc" ] \
    && cp -f "$HOME/.config/spectaclerc" "$BACKUP_DIR/spectaclerc"

cat > "$HOME/.config/spectaclerc" <<EOF
[ImageSave]
imageSaveLocation[\$e]=file://$HOME/Pictures/Screenshots/
imageFilenameTemplate=Screenshot_<yyyy><MM><dd>_<HH><mm><ss>
preferredImageFormat=PNG
EOF

echo "[screenshot] Spectacle installed: $HOME/.local/bin/spectacle"
echo "[screenshot] shortcut: Ctrl+Alt+A (region / annotation / text, auto clipboard)"
