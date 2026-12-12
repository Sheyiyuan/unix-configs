#!/usr/bin/env bash
# Spectacle (KDE native) region screenshot + annotation editor, with auto clipboard.
set -euo pipefail

SAVE_DIR="$HOME/Pictures/Screenshots"
SPECTACLE="$HOME/.local/bin/spectacle"
WL_COPY="$HOME/.local/bin/wl-copy"
# 优先使用系统包提供的 spectacle / wl-copy
if [ ! -x "$SPECTACLE" ] && command -v spectacle >/dev/null 2>&1; then
    SPECTACLE="$(command -v spectacle)"
fi
if [ ! -x "$WL_COPY" ] && command -v wl-copy >/dev/null 2>&1; then
    WL_COPY="$(command -v wl-copy)"
fi
mkdir -p "$SAVE_DIR"

if [ ! -x "$SPECTACLE" ]; then
    echo "Spectacle not installed; run apply-screenshot.sh first" >&2
    exit 1
fi

before="$(mktemp)"
after="$(mktemp)"
trap 'rm -f "$before" "$after"' EXIT

find "$SAVE_DIR" -maxdepth 1 -type f -name '*.png' -printf '%T@ %p\n' \
    | sort > "$before"

# -r = region, -i = new instance (so the wrapper can wait for this editor)
"$SPECTACLE" -r -i 2>/dev/null &
pid=$!

copied=""
while kill -0 "$pid" 2>/dev/null; do
    find "$SAVE_DIR" -maxdepth 1 -type f -name '*.png' -printf '%T@ %p\n' \
        | sort > "$after"
    saved="$(comm -13 "$before" "$after" | tail -n 1 | cut -d' ' -f2- || true)"
    if [ -n "$saved" ] && [ -f "$saved" ] && [ "$saved" != "$copied" ]; then
        size1="$(stat -c %s "$saved" 2>/dev/null || echo 0)"
        sleep 0.2
        size2="$(stat -c %s "$saved" 2>/dev/null || echo 0)"
        if [ "$size1" = "$size2" ] && [ "$size1" -gt 0 ]; then
            [ -x "$WL_COPY" ] && "$WL_COPY" -t image/png < "$saved"
            command -v notify-send >/dev/null 2>&1 \
                && notify-send -i camera-photo "截图已保存并复制到剪贴板" "$saved"
            copied="$saved"
            printf '%s\n' "$saved"
        fi
    fi
    sleep 0.7
done
wait "$pid" 2>/dev/null || true

# Final check in case the file appeared just before Spectacle exited.
find "$SAVE_DIR" -maxdepth 1 -type f -name '*.png' -printf '%T@ %p\n' \
    | sort > "$after"
saved="$(comm -13 "$before" "$after" | tail -n 1 | cut -d' ' -f2- || true)"
if [ -n "$saved" ] && [ -f "$saved" ] && [ "$saved" != "$copied" ]; then
    [ -x "$WL_COPY" ] && "$WL_COPY" -t image/png < "$saved"
    command -v notify-send >/dev/null 2>&1 \
        && notify-send -i camera-photo "截图已保存并复制到剪贴板" "$saved"
    printf '%s\n' "$saved"
fi
