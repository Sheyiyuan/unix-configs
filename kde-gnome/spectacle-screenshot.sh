#!/usr/bin/env bash
# Spectacle quick region screenshot: copy directly to the clipboard,
# without opening the editor window.
set -euo pipefail

SPECTACLE="$HOME/.local/bin/spectacle"
if [ ! -x "$SPECTACLE" ]; then
    echo "Spectacle not installed; run apply-screenshot.sh first" >&2
    exit 1
fi

# -r region, -b background mode (exit after capture), -c copy image,
# -n suppress Spectacle's own notification. No GUI editor is opened.
"$SPECTACLE" -r -b -c -n 2>/dev/null || true
