#!/usr/bin/env bash
# Install the local Plasma applet that shows CPU / memory / disk I/O in the panel.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="$HOME/.local/share/plasma/plasmoids/org.cf.sysmonitorpreview"

mkdir -p "$(dirname "$DEST")"
rm -rf "$DEST"
cp -a "$SCRIPT_DIR/systemmonitor-preview" "$DEST"

kbuildsycoca6 >/dev/null 2>&1 || true

# Plasma scans applet packages at startup. Restarting is safe here because the
# panel layout is regenerated afterwards by apply-panel.py.
systemctl --user restart plasma-plasmashell.service 2>/dev/null || true
sleep 2

echo "[sysmonitor] installed $DEST"
