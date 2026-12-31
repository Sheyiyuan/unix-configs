#!/usr/bin/env bash
# Snapshot the current KDE Plasma configuration into ./home/
# User-specific paths are stored as @HOME@ so the snapshot is portable.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="$SCRIPT_DIR/home"

FILES=(
    # Core KDE / Plasma
    .config/kdeglobals
    .config/kwinrc
    .config/kwinrulesrc
    .config/kglobalshortcutsrc
    .config/kcminputrc
    .config/kxkbrc
    .config/plasmashellrc
    .config/plasmarc
    .config/plasma-org.kde.plasma.desktop-appletsrc
    .config/plasma-localerc
    .config/kaccessrc
    .config/kactivitymanagerdrc
    .config/krunnerrc
    .config/baloofilerc
    .config/dolphinrc
    .config/ksplashrc
    .config/ksmserverrc
    .config/kscreenlockerrc
    .config/plasmanotifyrc
    .config/ktimezonedrc
    .config/powerdevilrc
    .config/powermanagementprofilesrc
    .config/mimeapps.list
    .config/user-dirs.dirs
    .config/user-dirs.locale
    .config/spectaclerc

    # GTK / theme integration
    .config/gtk-3.0/settings.ini
    .config/gtk-4.0/settings.ini

    # Fcitx5 input method (config only; learned user dict/history excluded)
    .config/fcitx5/config
    .config/fcitx5/profile
    .config/fcitx5/conf/chttrans.conf
    .config/fcitx5/conf/pinyin.conf
    .config/fcitx5/conf/punctuation.conf
    .config/fcitx5/conf/notifications.conf

    # Keyboard / XKB user overrides
    .config/environment.d/10-xkb-user.conf
    .config/environment.d/10-fcitx.conf
    .config/environment.d/10-cargo.conf
    .config/plasma-workspace/env/xkb-user.sh
    .config/plasma-workspace/env/fcitx5.sh
    .config/systemd/user/plasma-kwin_wayland.service.d/xkb-user.conf
    .config/xkb/rules/evdev
    .config/xkb/rules/evdev.lst
    .config/xkb/symbols/capsf13

    # User-local KRunner plugins & theme / shortcut resources
    .local/share/krunner/dbusplugins/rakka-runner.desktop
    .local/share/applications/gnome-terminal-shortcut.desktop
    .local/share/applications/gnome-browser-shortcut.desktop
    .local/share/applications/spectacle-screenshot.desktop
    .local/share/applications/spectacle-screenshot-edit.desktop
    .local/share/applications/net.local.kitty.desktop
    .local/share/color-schemes/AdwaitaGnomish.colors
    .local/share/icons/Adwaita-Breeze/index.theme
    .icons/Adwaita-Cursors/index.theme
)

rm -rf "$DEST"
mkdir -p "$DEST"

for rel in "${FILES[@]}"; do
    src="$HOME/$rel"
    dst="$DEST/$rel"
    [ -f "$src" ] || continue
    mkdir -p "$(dirname "$dst")"
    cp -f "$src" "$dst"

    # Keep binary assets untouched; substitute the home path in text files.
    if grep -Iq '@HOME@' "$dst" 2>/dev/null || grep -Iq "$HOME" "$dst" 2>/dev/null; then
        if grep -Iq . "$dst" 2>/dev/null; then
            sed -i "s|$HOME|@HOME@|g" "$dst"
        fi
    fi
    printf '  %s\n' "$rel"
done

# Wallpapers are intentionally not stored in the snapshot. Remove references
# so a migrated system falls back to its own/default wallpaper.
[ -f "$DEST/.config/plasmarc" ] && sed -i '/^usersWallpapers=/d' "$DEST/.config/plasmarc"
[ -f "$DEST/.config/plasma-org.kde.plasma.desktop-appletsrc" ] \
    && sed -i '/^Image=file:\/\/@HOME@\/Pictures\//d' "$DEST/.config/plasma-org.kde.plasma.desktop-appletsrc"
[ -f "$DEST/.config/kscreenlockerrc" ] \
    && sed -i -e '/^Image=file:\/\/@HOME@\/Pictures\//d' \
             -e '/^PreviewImage=file:\/\/@HOME@\/Pictures\//d' "$DEST/.config/kscreenlockerrc"
[ -f "$DEST/.config/spectaclerc" ] \
    && sed -i -e '/^lastImageSaveLocation=/d' -e '/^lastImageSaveAsLocation=/d' "$DEST/.config/spectaclerc"

# Normalize text files: strip trailing whitespace and extra blank lines at EOF.
while IFS= read -r -d '' f; do
    if grep -Iq . "$f" 2>/dev/null; then
        perl -0pi -e 's/[ \t]+(?=\n)/\n/g; s/\n+\z/\n/' "$f"
    fi
done < <(find "$DEST" -type f -print0)

# Keep the cursor symlink reproducible instead of storing an absolute symlink.
rm -f "$DEST/.icons/Adwaita-Cursors/cursors"

echo
echo "snapshot written to: $DEST"
echo "review with: git status --short kde/"
