#!/usr/bin/env bash
# Apply a GNOME/Adwaita-like look to KDE Plasma 6.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$SCRIPT_DIR/backups/theme-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP_DIR"

log() { printf '\033[1;34m[theme]\033[0m %s\n' "$*"; }

# ---------------------------------------------------------------------------
# 0. Backups
# ---------------------------------------------------------------------------
for f in "$HOME/.config/kdeglobals" "$HOME/.config/kwinrc" "$HOME/.config/kcminputrc"; do
    [ -f "$f" ] && cp -f "$f" "$BACKUP_DIR/" || true
done
log "backup: $BACKUP_DIR"

# ---------------------------------------------------------------------------
# 1. Fonts (fall back gracefully if Adwaita fonts are unavailable)
# ---------------------------------------------------------------------------
if fc-list 2>/dev/null | grep -i 'Adwaita Sans' >/dev/null; then UI_FONT='Adwaita Sans'; else UI_FONT='Noto Sans'; fi
if fc-list 2>/dev/null | grep -i 'Adwaita Mono' >/dev/null; then MONO_FONT='Adwaita Mono'; else MONO_FONT='Noto Sans Mono'; fi

kwriteconfig6 --file kdeglobals --group General --key font "$UI_FONT,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1,,0,0"
kwriteconfig6 --file kdeglobals --group General --key fixed "$MONO_FONT,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1,,0,0"
kwriteconfig6 --file kdeglobals --group General --key menuFont "$UI_FONT,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1,,0,0"
kwriteconfig6 --file kdeglobals --group General --key toolBarFont "$UI_FONT,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1,,0,0"
kwriteconfig6 --file kdeglobals --group General --key smallestReadableFont "$UI_FONT,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1,,0,0"
kwriteconfig6 --file kdeglobals --group WM --key activeFont "$UI_FONT,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1,,0,0"
kwriteconfig6 --file kdeglobals --group WM --key inactiveFont "$UI_FONT,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1,,0,0"
log "fonts: $UI_FONT / $MONO_FONT"

# ---------------------------------------------------------------------------
# 2. Color scheme
# ---------------------------------------------------------------------------
mkdir -p "$HOME/.local/share/color-schemes"
cp -f "$SCRIPT_DIR/AdwaitaGnomish.colors" "$HOME/.local/share/color-schemes/AdwaitaGnomish.colors"
if command -v plasma-apply-colorscheme >/dev/null 2>&1; then
    plasma-apply-colorscheme AdwaitaGnomish || true
else
    kwriteconfig6 --file kdeglobals --group General --key ColorScheme AdwaitaGnomish
fi
log "color scheme: AdwaitaGnomish"

# ---------------------------------------------------------------------------
# 3. Icon theme: Adwaita, with Breeze as fallback for KDE-only icons
# ---------------------------------------------------------------------------
ICON_DIR="$HOME/.local/share/icons/Adwaita-Breeze"
mkdir -p "$ICON_DIR"
cat > "$ICON_DIR/index.theme" <<'EOF'
[Icon Theme]
Name=Adwaita-Breeze
Comment=Adwaita icons with Breeze fallback for KDE applications
Inherits=Adwaita,breeze,hicolor
EOF
kwriteconfig6 --file kdeglobals --group Icons --key Theme Adwaita-Breeze
log "icon theme: Adwaita-Breeze"

# ---------------------------------------------------------------------------
# 4. Cursor theme: Adwaita (KDE needs the theme under ~/.icons)
# ---------------------------------------------------------------------------
if [ -d /usr/share/icons/Adwaita/cursors ]; then
    mkdir -p "$HOME/.icons/Adwaita-Cursors"
    ln -sfn /usr/share/icons/Adwaita/cursors "$HOME/.icons/Adwaita-Cursors/cursors"
    cat > "$HOME/.icons/Adwaita-Cursors/index.theme" <<'EOF'
[Icon Theme]
Name=Adwaita Cursors
Comment=GNOME Adwaita cursor theme for KDE
Inherits=Adwaita
EOF
    if command -v plasma-apply-cursortheme >/dev/null 2>&1; then
        plasma-apply-cursortheme Adwaita-Cursors || true
    fi
    kwriteconfig6 --file kcminputrc --group Mouse --key cursorTheme Adwaita-Cursors
    log "cursor theme: Adwaita-Cursors"
fi

# ---------------------------------------------------------------------------
# 5. Window decorations: right-side minimize/maximize/close, thin border
# ---------------------------------------------------------------------------
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.breeze
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme Breeze
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key BorderSize None
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft ''
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight 'IAX'
kwriteconfig6 --file kwinrc --group Windows --key TitlebarDoubleClickCommand Maximize
log "window decoration: Breeze, buttons IAX"

# ---------------------------------------------------------------------------
# 6. GNOME-like behavior: hot corner opens Overview
# ---------------------------------------------------------------------------
kwriteconfig6 --file kwinrc --group ElectricBorders --key TopLeft Overview
log "hot corner: top-left -> Overview"

# ---------------------------------------------------------------------------
# 7. GTK / Libadwaita applications
# ---------------------------------------------------------------------------
gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita' 2>/dev/null || true
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true
gsettings set org.gnome.desktop.interface icon-theme 'Adwaita' 2>/dev/null || true
gsettings set org.gnome.desktop.interface cursor-theme 'Adwaita' 2>/dev/null || true
gsettings set org.gnome.desktop.interface cursor-size 24 2>/dev/null || true
gsettings set org.gnome.desktop.interface font-name "$UI_FONT 11" 2>/dev/null || true
gsettings set org.gnome.desktop.interface document-font-name "$UI_FONT 11" 2>/dev/null || true
gsettings set org.gnome.desktop.interface monospace-font-name "$MONO_FONT 10" 2>/dev/null || true
gsettings set org.gnome.desktop.wm.preferences button-layout ':minimize,maximize,close' 2>/dev/null || true
gsettings set org.gnome.desktop.interface enable-hot-corners true 2>/dev/null || true

mkdir -p "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0"
cat > "$HOME/.config/gtk-3.0/settings.ini" <<EOF
[Settings]
gtk-theme-name=Adwaita
gtk-icon-theme-name=Adwaita
gtk-font-name=$UI_FONT 11
gtk-cursor-theme-name=Adwaita
gtk-cursor-theme-size=24
gtk-application-prefer-dark-theme=1
EOF
cp -f "$HOME/.config/gtk-3.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"
log "GTK: Adwaita dark"

# ---------------------------------------------------------------------------
# 8. GNOME default wallpaper (optional, requires curl + ImageMagick)
# ---------------------------------------------------------------------------
WALLPAPER="$HOME/Pictures/Wallpapers/gnome-adwaita-dark.jpg"
if [ ! -f "$WALLPAPER" ] && command -v curl >/dev/null 2>&1; then
    mkdir -p "$(dirname "$WALLPAPER")"
    TMP_JXL="$(mktemp --suffix=.jxl)"
    if curl -fsSL --max-time 60 -o "$TMP_JXL" \
        'https://gitlab.gnome.org/GNOME/gnome-backgrounds/-/raw/main/backgrounds/adwaita-d.jxl'; then
        if command -v magick >/dev/null 2>&1; then
            magick "$TMP_JXL" -resize 2560x2560 -quality 92 "$WALLPAPER" || true
        elif command -v convert >/dev/null 2>&1; then
            convert "$TMP_JXL" -resize 2560x2560 -quality 92 "$WALLPAPER" || true
        fi
    fi
    rm -f "$TMP_JXL"
fi
if [ -f "$WALLPAPER" ]; then
    if command -v plasma-apply-wallpaperimage >/dev/null 2>&1; then
        plasma-apply-wallpaperimage "$WALLPAPER" || true
    fi
    gsettings set org.gnome.desktop.background picture-uri "file://$WALLPAPER" 2>/dev/null || true
    gsettings set org.gnome.desktop.background picture-uri-dark "file://$WALLPAPER" 2>/dev/null || true
    gsettings set org.gnome.desktop.background picture-options 'zoom' 2>/dev/null || true
    log "wallpaper: $WALLPAPER"
fi

# ---------------------------------------------------------------------------
# 9. Reload
# ---------------------------------------------------------------------------
kbuildsycoca6 >/dev/null 2>&1 || true
qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
log "done"
