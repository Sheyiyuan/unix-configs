#!/usr/bin/env bash
# Map Caps Lock to F13, while keeping the normal `us` layout.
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
# 1. Custom XKB symbol: Caps -> F13
# ---------------------------------------------------------------------------
cat > "$XKB_DIR/symbols/capsf13" <<'EOF'
default partial modifier_keys
xkb_symbols "f13" {
    replace key <CAPS> {
        type[Group1] = "ONE_LEVEL",
        symbols[Group1] = [ F13 ]
    };
};
EOF
# Remove the old Ctrl+Shift+Alt mapping if it is still around.
rm -f "$XKB_DIR/symbols/capsalt"

# ---------------------------------------------------------------------------
# 2. User rules: add caps:f13 and keep system rules as base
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
# Drop the old Ctrl+Shift+Alt option; Caps now sends F13.
s = '\n'.join(line for line in s.splitlines()
              if 'caps:ctrl_shift_alt' not in line) + '\n'
if 'caps:f13' not in s:
    needle = '  caps:ctrl_modifier\t\t\t=\t+capslock(ctrl_modifier)\n'
    if needle not in s:
        raise SystemExit('cannot find caps:ctrl_modifier in evdev rules')
    s = s.replace(needle, needle + '  caps:f13\t\t\t\t=\t+capsf13(f13)\n')
p.write_text(s)

p = base / 'evdev.lst'
if p.exists():
    s = p.read_text()
    s = '\n'.join(line for line in s.splitlines()
                  if 'caps:ctrl_shift_alt' not in line) + '\n'
    if 'caps:f13' not in s:
        needle = ('  caps:ctrl_modifier   Make Caps Lock act as an additional '
                  'Ctrl modifier, but keep identifying as Caps Lock\n')
        if needle in s:
            s = s.replace(needle, needle + '  caps:f13             Make Caps Lock send F13\n')
            p.write_text(s)
        else:
            raise SystemExit('cannot find caps:ctrl_modifier in evdev.lst')
    else:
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
kwriteconfig6 --file kxkbrc --group Layout --key Options caps:f13

# ---------------------------------------------------------------------------
# 5. Verify that the keymap compiles
# ---------------------------------------------------------------------------
if command -v xkbcli >/dev/null 2>&1; then
    XKB_CONFIG_EXTRA_PATH="$XKB_DIR" xkbcli compile-keymap --layout us \
        --options caps:f13 > "$BACKUP_DIR/keymap.xkb"
    if grep -q 'F13' "$BACKUP_DIR/keymap.xkb"; then
        log "XKB keymap OK: Caps = F13"
    else
        log "warning: custom Caps mapping not found in compiled keymap"
    fi
fi

log "backup: $BACKUP_DIR"
log "已写入配置；当前 Wayland 会话需要注销并重新登录后生效。"
