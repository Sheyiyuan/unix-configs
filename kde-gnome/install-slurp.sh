#!/usr/bin/env bash
# Install slurp (fast Wayland region selector) with SHA-256 verification.
set -euo pipefail

BIN="$HOME/.local/bin"
mkdir -p "$BIN"

if [ -x "$BIN/slurp" ]; then
    echo "[slurp] already installed"
    exit 0
fi

command -v pacman >/dev/null 2>&1 || { echo "pacman is required" >&2; exit 1; }
command -v bsdtar >/dev/null 2>&1 || { echo "bsdtar is required" >&2; exit 1; }
command -v sha256sum >/dev/null 2>&1 || { echo "sha256sum is required" >&2; exit 1; }

url="$(pacman -Sp slurp 2>/dev/null | head -n1 || true)"
expected="$(pacman -Sii slurp 2>/dev/null | awk -F': ' '/SHA-256/{gsub(/ /,"",$2); print $2; exit}')"
if [ -z "$url" ] || [ -z "$expected" ]; then
    echo "could not resolve slurp package/checksum" >&2
    exit 1
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
pkg="$tmp/$(basename "$url")"
echo "[slurp] downloading $(basename "$url")"
curl -fsL --max-time 120 "$url" -o "$pkg"
echo "$expected  $pkg" | sha256sum -c - >/dev/null

mkdir -p "$tmp/root"
bsdtar -xf "$pkg" -C "$tmp/root" usr/bin/slurp
cp -f "$tmp/root/usr/bin/slurp" "$BIN/slurp"
chmod +x "$BIN/slurp"
echo "[slurp] installed to $BIN/slurp"
