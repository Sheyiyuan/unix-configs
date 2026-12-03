#!/usr/bin/env bash
# Install and configure the terminal stack without root:
#   - static zsh in ~/.local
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
# Static zsh (no root needed)
# ---------------------------------------------------------------------------
if [ ! -x "$HOME/.local/bin/zsh" ]; then
    log "installing static zsh 5.8"
    TMP_DIR="$(mktemp -d)"
    URL="https://github.com/romkatv/zsh-bin/releases/download/v6.1.1/zsh-5.8-linux-x86_64.tar.gz"
    ZSH_SHA256="6df668fb6e9a12874e0d80518d582f2e99e512d4a4532fa73d938360aaddc838"
    curl -fsSL "$URL" -o "$TMP_DIR/zsh.tar.gz"
    printf '%s  %s\n' "$ZSH_SHA256" "$TMP_DIR/zsh.tar.gz" | sha256sum -c - >/dev/null
    tar -xzf "$TMP_DIR/zsh.tar.gz" -C "$TMP_DIR"
    cp -f "$TMP_DIR/bin/zsh" "$HOME/.local/bin/zsh"
    mkdir -p "$HOME/.local/share/zsh"
    cp -a "$TMP_DIR/share/zsh/." "$HOME/.local/share/zsh/"
    rm -rf "$TMP_DIR"
fi
"$HOME/.local/bin/zsh" --version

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
# 让 kitty 使用当前用户目录下的静态 zsh
sed -i "s|^shell .*|shell $HOME/.local/bin/zsh|" "$HOME/.config/kitty/kitty.conf"
cp -f "$REPO_DIR/starship/starship.toml" "$HOME/.config/starship.toml"
cp -f "$REPO_DIR/fastfetch/config.jsonc" "$HOME/.config/fastfetch/config.jsonc"

# 让 KDE 的“打开终端”使用 kitty
if command -v kitty >/dev/null 2>&1; then
    kwriteconfig6 --file kdeglobals --group General --key TerminalApplication kitty
    kwriteconfig6 --file kdeglobals --group General --key TerminalService kitty.desktop
fi

# Make interactive bash sessions switch to zsh (no chsh / /etc/shells needed).
if ! grep -q 'unix-configs-zsh-switch' "$HOME/.bashrc" 2>/dev/null; then
    cp -f "$HOME/.bashrc" "$BACKUP_DIR/bashrc" 2>/dev/null || true
    cat >> "$HOME/.bashrc" <<'EOF'

# unix-configs-zsh-switch: 交互式 bash 自动切换到用户级 zsh
export PATH="$HOME/.local/bin:$PATH"
if [[ $- == *i* ]] && [[ -z "$ZSH_VERSION" ]] && [[ -x "$HOME/.local/bin/zsh" ]]; then
    exec "$HOME/.local/bin/zsh" -i
fi
EOF
fi

log "backup: $BACKUP_DIR"
log "done. Open a new terminal or run: exec ~/.local/bin/zsh -l"
