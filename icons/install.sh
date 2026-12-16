#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HICOLOR_DIR="$HOME/.local/share/icons/hicolor"
APPS_DIR="$HOME/.local/share/applications"

mkdir -p "$HICOLOR_DIR" "$APPS_DIR"

# 1. 渲染并安装圆角图标到用户级 hicolor 主题（优先覆盖 /usr/share/icons/hicolor）
python3 "$DIR/render_icons.py" "$DIR/src" "$HICOLOR_DIR" dsh chatgpt cursor antigravity claude-code

# 2. 移除旧版 scalable dsh.svg 与不需要的 codex.desktop
rm -f "$HICOLOR_DIR/scalable/apps/dsh.svg" "$APPS_DIR/codex.desktop"

# 3. 安装/同步各应用的 .desktop 文件（替换 __HOME__ / __ANTIGRAVITY_BIN__ 占位符）
ANTIGRAVITY_BIN="$(command -v antigravity 2>/dev/null || true)"
if [[ -z "$ANTIGRAVITY_BIN" ]]; then
  for cand in \
    "$HOME/.local/opt/antigravity/antigravity" \
    "$HOME/.local/share/antigravity/antigravity" \
    /opt/antigravity/antigravity \
    /usr/bin/antigravity; do
    if [[ -x "$cand" ]]; then ANTIGRAVITY_BIN="$cand"; break; fi
  done
fi
: "${ANTIGRAVITY_BIN:=$HOME/.local/share/antigravity/antigravity}"

shopt -s nullglob
for f in "$DIR"/desktop/*.desktop; do
  base="$(basename "$f")"
  sed \
    -e "s|__HOME__|$HOME|g" \
    -e "s|__ANTIGRAVITY_BIN__|$ANTIGRAVITY_BIN|g" \
    "$f" > "$APPS_DIR/$base"
  chmod 644 "$APPS_DIR/$base"
done
shopt -u nullglob

# 同步 dsh.desktop（与 ../dsh/desktop/dsh.desktop 保持一致）
if [[ -f "$DIR/../dsh/desktop/dsh.desktop" ]]; then
  sed "s|__HOME__|$HOME|g" "$DIR/../dsh/desktop/dsh.desktop" > "$APPS_DIR/dsh.desktop"
  chmod 644 "$APPS_DIR/dsh.desktop"
elif [[ -f "$APPS_DIR/dsh.desktop" ]]; then
  sed -i 's|^Icon=.*|Icon=dsh|' "$APPS_DIR/dsh.desktop"
fi

# 4. 隐藏不需要的库/工具/命令行 .desktop 入口（用户级覆盖，pacman 更新不还原）
# 注意：KDE Plasma 6 (KService) 要求覆盖文件必须包含合法的 Name/Exec，
# 且只能写 NoDisplay=true（不能写 Hidden=true，否则 KService 会把覆盖文件当作已删除而回退加载 /usr/share/applications/ 里的系统原文件！）
if [[ -f "$DIR/hidden-desktops.txt" ]]; then
  while IFS= read -r line; do
    entry="${line%%#*}"
    entry="${entry#"${entry%%[![:space:]]*}"}"
    entry="${entry%"${entry##*[![:space:]]}"}"
    [[ -z "$entry" ]] && continue
    sys_file="/usr/share/applications/$entry"
    if [[ -f "$sys_file" ]]; then
      python3 - "$sys_file" "$APPS_DIR/$entry" <<'PYEOF'
import sys
src, dst = sys.argv[1], sys.argv[2]
lines = open(src, encoding="utf-8", errors="ignore").read().splitlines()
out = []
in_main = False
inserted = False
for l in lines:
    s = l.strip()
    if s.startswith("[") and s.endswith("]"):
        in_main = (s == "[Desktop Entry]")
        out.append(l)
        if in_main and not inserted:
            out.append("NoDisplay=true")
            inserted = True
        continue
    if in_main and (s.startswith("NoDisplay=") or s.startswith("Hidden=")):
        continue
    out.append(l)
open(dst, "w", encoding="utf-8").write("\n".join(out) + "\n")
PYEOF
    else
      cat > "$APPS_DIR/$entry" <<EOF
[Desktop Entry]
Type=Application
Name=${entry%.desktop}
Exec=true
NoDisplay=true
EOF
    fi
    chmod 644 "$APPS_DIR/$entry"
  done < "$DIR/hidden-desktops.txt"
fi

# 5. 刷新图标与桌面数据库缓存
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f -t "$HICOLOR_DIR" 2>/dev/null || true
fi
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$APPS_DIR" 2>/dev/null || true
fi
rm -f "$HOME/.cache/icon-cache.kcache" 2>/dev/null || true
if command -v kbuildsycoca6 >/dev/null 2>&1; then
  kbuildsycoca6 --noincremental 2>/dev/null || true
fi
if command -v dbus-send >/dev/null 2>&1; then
  for g in 0 1 2 3 4 5; do
    dbus-send --session --type=signal /KIconLoader org.kde.KIconLoader.iconChanged "int32:$g" 2>/dev/null || true
  done
fi
if command -v qdbus6 >/dev/null 2>&1; then
  qdbus6 org.kde.KWin /KWin reconfigure 2>/dev/null || true
fi
if command -v systemctl >/dev/null 2>&1; then
  systemctl --user try-restart plasma-krunner.service 2>/dev/null || true
fi

echo "完成: 图标、桌面入口与隐藏清单已全部同步并刷新缓存"
