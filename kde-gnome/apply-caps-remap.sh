#!/usr/bin/env bash
# Map Caps Lock to Ctrl+Shift+Alt (a "Hyper-like" modifier without Super),
# while keeping the normal `us` layout.
#
# Note: KWin reads its XKB keymap when the compositor starts.  The new mapping
# becomes active after logging out and back in (or restarting KWin).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
XKB_DIR="$HOME/.config/xkb"
BACKUP_DIR="$SCRIPT_DIR/backups/caps-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$XKB_DIR/symbols" "$XKB_DIR/rules" "$BACKUP_DIR"

log() { printf '\033[1;34m[caps]\033[0m %s\n' "$*"; }

[ -f "$HOME/.config/kxkbrc" ] && cp -f "$HOME/.config/kxkbrc" "$BACKUP_DIR/kxkbrc"

# ---------------------------------------------------------------------------
# 1. Custom XKB symbol: Caps -> SetMods(Shift+Control+Alt), no keysym
# ---------------------------------------------------------------------------
cat > "$XKB_DIR/symbols/capsalt" <<'EOF'
default partial modifier_keys
xkb_symbols "ctrl_shift_alt" {
    replace key <CAPS> {
        type[Group1] = "ONE_LEVEL",
        symbols[Group1] = [ VoidSymbol ],
        actions[Group1] = [ SetMods(modifiers=Shift+Control+Alt) ]
    };
};
EOF

# ---------------------------------------------------------------------------
# 2. User rules: add caps:ctrl_shift_alt and keep system rules as base
# ---------------------------------------------------------------------------
SYSTEM_RULES=""
for d in /usr/share/xkeyboard-config-2/rules /usr/share/X11/xkb/rules; do
    if [ -f "$d/evdev" ]; then
        SYSTEM_RULES="$d"
        break
    fi
done
if [ -z "$SYSTEM_RULES" ]; then
    echo "cannot find system evdev XKB rules" >&2
    exit 1
fi

# Start from the system rules the first time; do not clobber later user edits.
if [ ! -f "$XKB_DIR/rules/evdev" ]; then
    cp -f "$SYSTEM_RULES/evdev" "$XKB_DIR/rules/evdev"
fi
if [ ! -f "$XKB_DIR/rules/evdev.lst" ] && [ -f "$SYSTEM_RULES/evdev.lst" ]; then
    cp -f "$SYSTEM_RULES/evdev.lst" "$XKB_DIR/rules/evdev.lst"
fi

python3 - <<'PY'
from pathlib import Path
base = Path.home() / '.config/xkb/rules'
p = base / 'evdev'
s = p.read_text()
if 'caps:ctrl_shift_alt' not in s:
    needle = '  caps:ctrl_modifier\t\t\t=\t+capslock(ctrl_modifier)\n'
    if needle not in s:
        raise SystemExit('cannot find caps:ctrl_modifier in evdev rules')
    s = s.replace(needle, needle + '  caps:ctrl_shift_alt\t\t\t=\t+capsalt(ctrl_shift_alt)\n')
    p.write_text(s)

p = base / 'evdev.lst'
if p.exists():
    s = p.read_text()
    if 'caps:ctrl_shift_alt' not in s:
        needle = '  caps:ctrl_modifier   Make Caps Lock act as an additional Ctrl modifier, but keep identifying as Caps Lock\n'
        if needle in s:
            s = s.replace(needle, needle + '  caps:ctrl_shift_alt  Make Caps Lock act as Ctrl+Shift+Alt\n')
            p.write_text(s)
print('xkb rules updated')
PY

# ---------------------------------------------------------------------------
# 3. Make KWin see ~/.config/xkb (it does not use the user path by default)
# ---------------------------------------------------------------------------
mkdir -p "$HOME/.config/environment.d" "$HOME/.config/plasma-workspace/env"
cat > "$HOME/.config/environment.d/10-xkb-user.conf" <<EOF
XKB_CONFIG_EXTRA_PATH=$XKB_DIR
EOF
cat > "$HOME/.config/plasma-workspace/env/xkb-user.sh" <<'EOF'
export XKB_CONFIG_EXTRA_PATH="$HOME/.config/xkb"
EOF
systemctl --user set-environment XKB_CONFIG_EXTRA_PATH="$XKB_DIR" 2>/dev/null || true

# 确保 KWin 的 systemd 服务也继承该变量（比 environment.d 更直接）
mkdir -p "$HOME/.config/systemd/user/plasma-kwin_wayland.service.d"
cat > "$HOME/.config/systemd/user/plasma-kwin_wayland.service.d/xkb-user.conf" <<EOF
[Service]
Environment=XKB_CONFIG_EXTRA_PATH=$XKB_DIR
EOF
systemctl --user daemon-reload 2>/dev/null || true

# ---------------------------------------------------------------------------
# 4. Keep layout "us", apply only the Caps option
# ---------------------------------------------------------------------------
kwriteconfig6 --file kxkbrc --group Layout --key LayoutList us
kwriteconfig6 --file kxkbrc --group Layout --key VariantList ''
kwriteconfig6 --file kxkbrc --group Layout --key Options caps:ctrl_shift_alt

# ---------------------------------------------------------------------------
# 5. Verify that the keymap compiles
# ---------------------------------------------------------------------------
if command -v xkbcli >/dev/null 2>&1; then
    XKB_CONFIG_EXTRA_PATH="$XKB_DIR" xkbcli compile-keymap --layout us \
        --options caps:ctrl_shift_alt > "$BACKUP_DIR/keymap.xkb"
    if grep -q 'SetMods(modifiers=Shift+Control+Alt)' "$BACKUP_DIR/keymap.xkb"; then
        log "XKB keymap OK: Caps = Shift+Control+Alt"
    else
        log "warning: custom Caps mapping not found in compiled keymap"
    fi
fi

log "backup: $BACKUP_DIR"
log "已写入配置；当前 Wayland 会话需要注销并重新登录后生效。"
