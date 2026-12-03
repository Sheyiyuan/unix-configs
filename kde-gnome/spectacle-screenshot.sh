#!/usr/bin/env bash
# Fast region screenshot: slurp + KWin ScreenShot2 + wl-copy.
# No Spectacle editor, notification, or file save.
set -euo pipefail
exec "$HOME/.local/bin/fast-screenshot"
