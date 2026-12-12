#!/usr/bin/env bash
# 一键应用国内镜像：Arch / ArchLinuxCN / npm / Go / Rust / Maven / Gradle / pip / Dart
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_HOME="$SCRIPT_DIR/home"
STAMP="$(date +%Y%m%d-%H%M%S)"
# 备份放到用户状态目录，避免把 .npmrc token 等敏感信息带进仓库
BACKUP_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/unix-configs/mirrors-$STAMP"
mkdir -p "$BACKUP_DIR"

log() { printf '\n\033[1;35m== %s ==\033[0m\n' "$*"; }

sudo_run() {
    if [ "$(id -u)" -eq 0 ]; then
        "$@"
    else
        sudo "$@"
    fi
}

backup_file() {
    local src="$1"
    [ -e "$src" ] || return 0
    local rel="${src#/}"
    mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
    cp -a "$src" "$BACKUP_DIR/$rel"
}

log "Arch Linux pacman 镜像"
backup_file /etc/pacman.d/mirrorlist
sudo_run install -Dm644 "$SCRIPT_DIR/arch/mirrorlist" /etc/pacman.d/mirrorlist

log "ArchLinuxCN 镜像"
backup_file /etc/pacman.conf
tmp_pacman="$(mktemp)"
trap 'rm -f "$tmp_pacman"' EXIT
python3 - /etc/pacman.conf "$SCRIPT_DIR/arch/archlinuxcn.conf" "$tmp_pacman" <<'PY'
import sys

conf_path, section_path, out_path = sys.argv[1:4]
lines = open(conf_path, encoding="utf-8").read().splitlines()
section = open(section_path, encoding="utf-8").read().rstrip().splitlines()

start = next((i for i, l in enumerate(lines) if l.strip() == "[archlinuxcn]"), None)
if start is None:
    new_lines = lines + ([""] if lines and lines[-1].strip() else []) + section
else:
    end = len(lines)
    for i in range(start + 1, len(lines)):
        if lines[i].lstrip().startswith("["):
            end = i
            break
    tail = lines[end:]
    new_lines = lines[:start] + section
    if tail:
        new_lines += [""] + tail

with open(out_path, "w", encoding="utf-8") as f:
    f.write("\n".join(new_lines).rstrip() + "\n")
PY
sudo_run install -Dm644 "$tmp_pacman" /etc/pacman.conf

log "用户级镜像配置"
while IFS= read -r -d '' src; do
    rel="${src#$REPO_HOME/}"
    dest="$HOME/$rel"
    backup_file "$dest"
    mkdir -p "$(dirname "$dest")"

    if [ "$rel" = ".npmrc" ]; then
        # 保留已有的 npmjs 认证信息，只替换 registry
        auth="$(grep -E '^[^#].*(_authToken|_auth|always-auth)' "$dest" 2>/dev/null || true)"
        cp -f "$src" "$dest"
        if [ -n "$auth" ]; then
            printf '\n%s\n' "$auth" >> "$dest"
        fi
        chmod 600 "$dest"
    else
        cp -f "$src" "$dest"
    fi
done < <(find "$REPO_HOME" -type f -print0)

log "校验"
printf 'pacman  : '; grep -m1 '^Server' /etc/pacman.d/mirrorlist
printf 'archcn  : '; awk '/^\[archlinuxcn\]/{f=1;next} /^\[/{f=0} f&&/^Server/{print;exit}' /etc/pacman.conf
printf 'npm     : '; (npm config get registry 2>/dev/null || grep -m1 '^registry=' "$HOME/.npmrc")
printf 'go      : '; (go env GOPROXY 2>/dev/null || grep -m1 '^GOPROXY=' "$HOME/.config/go/env")
printf 'cargo   : '; grep -m1 'registry = "sparse' "$HOME/.cargo/config.toml" 2>/dev/null || true
printf 'pip     : '; grep -m1 '^index-url' "$HOME/.config/pip/pip.conf"
printf 'maven   : '; grep -m1 '<url>' "$HOME/.m2/settings.xml"

cat <<'EOF'

完成。建议：
  - 注销/重新登录或重启终端，使 environment.d 中的镜像变量生效；
  - 如需刷新 Arch 数据库：sudo pacman -Syy
  - npm 发布到官方仓库：npm publish --registry=https://registry.npmjs.org/
EOF
