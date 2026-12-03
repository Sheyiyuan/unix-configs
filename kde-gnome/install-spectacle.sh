#!/usr/bin/env bash
# Install KDE Spectacle into a user-local prefix without root.
#
# It uses `pacman -Sp` to obtain the package URLs (Spectacle + its missing
# dependencies), downloads them, and extracts them into ~/.local/opt/spectacle.
# The launcher sets LD_LIBRARY_PATH/QT_PLUGIN_PATH/QML2_IMPORT_PATH so the
# local copy is used without affecting the system.
set -euo pipefail

PREFIX="$HOME/.local/opt/spectacle"
BIN="$HOME/.local/bin/spectacle"

if [ -x "$PREFIX/usr/bin/spectacle" ] && [ -x "$BIN" ]; then
    echo "[spectacle] already installed: $PREFIX"
    "$BIN" --version | head -1
    exit 0
fi

command -v pacman >/dev/null 2>&1 || { echo "pacman is required" >&2; exit 1; }
command -v curl >/dev/null 2>&1 || { echo "curl is required" >&2; exit 1; }
command -v bsdtar >/dev/null 2>&1 || { echo "bsdtar is required" >&2; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/pkgs" "$PREFIX" "$HOME/.local/bin"

mapfile -t URLS < <(pacman -Sp spectacle 2>/dev/null || true)
if [ "${#URLS[@]}" -eq 0 ]; then
    echo "could not resolve Spectacle package URLs" >&2
    exit 1
fi

for url in "${URLS[@]}"; do
    base="$(basename "$url")"
    file="$TMP/pkgs/$base"
    pkg="$(awk -F- 'NF > 3 { for (i = 1; i <= NF - 3; i++) printf "%s%s", $i, (i < NF - 3 ? "-" : ""); print "" }' <<< "${base%.pkg.tar.zst}")"
    expected="$(pacman -Sii "$pkg" 2>/dev/null | awk -F': ' '/SHA-256/{gsub(/ /,"",$2); print $2; exit}')"
    if [ -z "$pkg" ] || [ -z "$expected" ]; then
        echo "[spectacle] cannot resolve checksum for $base" >&2
        exit 1
    fi
    echo "[spectacle] downloading $base"
    curl -fsL --max-time 180 "$url" -o "$file"
    printf '%s  %s\n' "$expected" "$file" | sha256sum -c - >/dev/null
    bsdtar -xf "$file" -C "$PREFIX"
done

cat > "$BIN" <<'EOF'
#!/usr/bin/env bash
ROOT="$HOME/.local/opt/spectacle"
export LD_LIBRARY_PATH="$ROOT/usr/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export QT_PLUGIN_PATH="$ROOT/usr/lib/qt6/plugins:/usr/lib/qt6/plugins${QT_PLUGIN_PATH:+:$QT_PLUGIN_PATH}"
export QML2_IMPORT_PATH="$ROOT/usr/lib/qt6/qml:/usr/lib/qt6/qml${QML2_IMPORT_PATH:+:$QML2_IMPORT_PATH}"
export XDG_DATA_DIRS="$ROOT/usr/share:/usr/share:/usr/local/share${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
export TESSDATA_PREFIX="$ROOT/usr/share/tessdata"
exec "$ROOT/usr/bin/spectacle" "$@"
EOF
chmod +x "$BIN"

echo "[spectacle] installed: $BIN"
"$BIN" --version | head -1
