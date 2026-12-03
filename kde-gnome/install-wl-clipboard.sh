#!/usr/bin/env bash
# Install wl-copy/wl-paste into ~/.local/bin, verifying the package SHA-256
# from the local pacman sync database.
set -euo pipefail

BIN="$HOME/.local/bin"
mkdir -p "$BIN"

if [ -x "$BIN/wl-copy" ] && [ -x "$BIN/wl-paste" ]; then
    echo "[wl-clipboard] already installed"
    exit 0
fi

command -v pacman >/dev/null 2>&1 || { echo "pacman is required" >&2; exit 1; }
command -v bsdtar >/dev/null 2>&1 || { echo "bsdtar is required" >&2; exit 1; }
command -v sha256sum >/dev/null 2>&1 || { echo "sha256sum is required" >&2; exit 1; }

url="$(pacman -Sp wl-clipboard 2>/dev/null | head -n1 || true)"
expected="$(pacman -Sii wl-clipboard 2>/dev/null | awk -F': ' '/SHA-256/{gsub(/ /,"",$2); print $2; exit}')"
if [ -z "$url" ] || [ -z "$expected" ]; then
    echo "could not resolve wl-clipboard package/checksum" >&2
    exit 1
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
pkg="$tmp/$(basename "$url")"
echo "[wl-clipboard] downloading $(basename "$url")"
curl -fsL --max-time 120 "$url" -o "$pkg"
echo "$expected  $pkg" | sha256sum -c - >/dev/null

mkdir -p "$tmp/root"
bsdtar -xf "$pkg" -C "$tmp/root" usr/bin/wl-copy usr/bin/wl-paste
cp -f "$tmp/root/usr/bin/wl-copy" "$BIN/wl-copy"
cp -f "$tmp/root/usr/bin/wl-paste" "$BIN/wl-paste"
chmod +x "$BIN/wl-copy" "$BIN/wl-paste"
echo "[wl-clipboard] installed to $BIN"
