#!/usr/bin/env bash
# Spectacle quick region screenshot: copy directly to the clipboard,
# without opening the editor window.
set -euo pipefail

SPECTACLE="$HOME/.local/bin/spectacle"
# 优先使用系统包的 spectacle（已安装则无需用户级副本）
if [ ! -x "$SPECTACLE" ] && command -v spectacle >/dev/null 2>&1; then
    SPECTACLE="$(command -v spectacle)"
fi
if [ ! -x "$SPECTACLE" ]; then
    echo "Spectacle not installed; run apply-screenshot.sh first" >&2
    exit 1
fi

# -r region, -b background mode (exit after capture), -c copy image,
# -n suppress Spectacle's own notification. No GUI editor is opened.
"$SPECTACLE" -r -b -c -n 2>/dev/null || true
