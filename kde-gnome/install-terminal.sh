#!/usr/bin/env bash
# Install and configure the terminal stack:
#   - system zsh as the default login shell
#   - starship in ~/.local/bin
#   - zsh-syntax-highlighting + zsh-autosuggestions
#   - kitty / zsh / starship / fastfetch configs
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BACKUP_DIR="$SCRIPT_DIR/backups/terminal-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP_DIR" "$HOME/.local/bin" "$HOME/.local/share/zsh/plugins"

log() { printf '\033[1;34m[terminal]\033[0m %s\n' "$*"; }

# ---------------------------------------------------------------------------
# System zsh (default login shell)
# ---------------------------------------------------------------------------
if ! command -v zsh >/dev/null 2>&1; then
    echo "zsh is not installed; install it first (e.g. pacman -S zsh)" >&2
    exit 1
fi
ZSH_BIN="$(command -v zsh)"
"$ZSH_BIN" --version

# Remove the old user-local static zsh so we always run the system zsh.
rm -f "$HOME/.local/bin/zsh"
rm -rf "$HOME/.local/share/zsh/5.8"

if [ "$(getent passwd "$USER" | cut -d: -f7)" != "$ZSH_BIN" ]; then
    log "current login shell is not $ZSH_BIN"
    log "set it once with: sudo chsh -s $ZSH_BIN $USER"
fi

# ---------------------------------------------------------------------------
# starship
# ---------------------------------------------------------------------------
if [ ! -x "$HOME/.local/bin/starship" ]; then
    log "installing starship 1.27.0"
    TMP_DIR="$(mktemp -d)"
    STARSHIP_VERSION="v1.27.0"
    STARSHIP_ASSET="starship-x86_64-unknown-linux-gnu.tar.gz"
    STARSHIP_SHA256="3b94758850901717eb36aa1b53f8492c1322506ec6d41273bc6151e79ed8e4a1"
    curl -fsSL "https://github.com/starship/starship/releases/download/${STARSHIP_VERSION}/${STARSHIP_ASSET}" \
        -o "$TMP_DIR/$STARSHIP_ASSET"
    printf '%s  %s\n' "$STARSHIP_SHA256" "$TMP_DIR/$STARSHIP_ASSET" | sha256sum -c - >/dev/null
    tar -xzf "$TMP_DIR/$STARSHIP_ASSET" -C "$TMP_DIR"
    cp -f "$TMP_DIR/starship" "$HOME/.local/bin/starship"
    rm -rf "$TMP_DIR"
fi
"$HOME/.local/bin/starship" --version | head -1

# ---------------------------------------------------------------------------
# zsh plugins
# ---------------------------------------------------------------------------
if [ ! -d "$HOME/.local/share/zsh/plugins/zsh-syntax-highlighting" ]; then
    git clone --depth 1 https://github.com/zsh-users/zsh-syntax-highlighting.git \
        "$HOME/.local/share/zsh/plugins/zsh-syntax-highlighting"
fi
if [ ! -d "$HOME/.local/share/zsh/plugins/zsh-autosuggestions" ]; then
    git clone --depth 1 https://github.com/zsh-users/zsh-autosuggestions.git \
        "$HOME/.local/share/zsh/plugins/zsh-autosuggestions"
fi
log "zsh plugins ready"

# ---------------------------------------------------------------------------
# Configs (back up existing files)
# ---------------------------------------------------------------------------
mkdir -p "$HOME/.config/kitty" "$HOME/.config/fastfetch"
for f in "$HOME/.zshrc" "$HOME/.zshenv" "$HOME/.config/kitty/kitty.conf" \
         "$HOME/.config/kitty/current-theme.conf" "$HOME/.config/starship.toml" \
         "$HOME/.config/fastfetch/config.jsonc"; do
    [ -f "$f" ] && cp -f "$f" "$BACKUP_DIR/$(basename "$f")" || true
done

cp -f "$REPO_DIR/zsh/.zshrc" "$HOME/.zshrc"
cp -f "$REPO_DIR/zsh/.zshenv" "$HOME/.zshenv"
cp -f "$REPO_DIR/kitty/kitty.conf" "$HOME/.config/kitty/kitty.conf"
cp -f "$REPO_DIR/kitty/current-theme.conf" "$HOME/.config/kitty/current-theme.conf"
# kitty 使用系统 zsh（与默认登录 shell 保持一致）
sed -i "s|^shell .*|shell $ZSH_BIN|" "$HOME/.config/kitty/kitty.conf"
cp -f "$REPO_DIR/starship/starship.toml" "$HOME/.config/starship.toml"
cp -f "$REPO_DIR/fastfetch/config.jsonc" "$HOME/.config/fastfetch/config.jsonc"

# 让 KDE 的“打开终端”使用 kitty
if command -v kitty >/dev/null 2>&1; then
    kwriteconfig6 --file kdeglobals --group General --key TerminalApplication kitty
    kwriteconfig6 --file kdeglobals --group General --key TerminalService kitty.desktop
fi

# Remove the old bash -> user-local zsh workaround; zsh is now the login shell.
if grep -q 'unix-configs-zsh-switch' "$HOME/.bashrc" 2>/dev/null; then
    cp -f "$HOME/.bashrc" "$BACKUP_DIR/bashrc" 2>/dev/null || true
    python3 - "$HOME/.bashrc" <<'PY'
import sys
from pathlib import Path
p = Path(sys.argv[1])
text = p.read_text()
marker = '\n# unix-configs-zsh-switch:'
if marker in text:
    text = text[:text.index(marker)].rstrip() + '\n'
    p.write_text(text)
PY
fi

log "backup: $BACKUP_DIR"
log "done. Open a new terminal or log in again to use zsh."
