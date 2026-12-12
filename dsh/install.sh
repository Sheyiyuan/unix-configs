#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WITH_PLUGINS=0
FORCE_PROFILE=0
ENABLE_SERVICE=1

for arg in "$@"; do
  case "$arg" in
    --with-plugins) WITH_PLUGINS=1 ;;
    --force-profile) FORCE_PROFILE=1; WITH_PLUGINS=1 ;;
    --no-enable) ENABLE_SERVICE=0 ;;
    -h|--help)
      echo "用法: bash install.sh [--with-plugins] [--force-profile] [--no-enable]"
      echo "  --with-plugins   若 ~/.dsh/profiles/web/package.json 不存在则写入插件清单并运行 pnpm install"
      echo "  --force-profile  覆盖已有 ~/.dsh/profiles/web/package.json 并运行 pnpm install"
      echo "  --no-enable      只安装文件，不自动启用/重启 dsh.service"
      exit 0
      ;;
  esac
done

DSH_BIN="$(command -v dsh 2>/dev/null || true)"
if [[ -z "$DSH_BIN" ]]; then
  for cand in "$HOME/.vite-plus/bin/dsh" "$HOME/.local/share/vite-plus/bin/dsh" /usr/bin/dsh; do
    if [[ -x "$cand" ]]; then DSH_BIN="$cand"; break; fi
  done
fi
if [[ -z "$DSH_BIN" ]]; then
  echo "警告: 未检测到 dsh 可执行文件，默认写入 /usr/bin/dsh（请先 npm install -g @deepseek-ai/dsh）"
  DSH_BIN="/usr/bin/dsh"
fi

# 1. Scripts
mkdir -p "$HOME/.local/bin"
install -m 755 "$DIR/bin/dsh-url" "$HOME/.local/bin/dsh-url"
install -m 755 "$DIR/bin/dsh-open" "$HOME/.local/bin/dsh-open"

# 2. Desktop entry & icon
mkdir -p "$HOME/.local/share/icons/hicolor/scalable/apps" "$HOME/.local/share/applications"
if [[ -f "$DIR/../icons/src/dsh.png" && -x "$DIR/../icons/render_icons.py" ]]; then
  python3 "$DIR/../icons/render_icons.py" "$DIR/../icons/src" "$HOME/.local/share/icons/hicolor" dsh
  rm -f "$HOME/.local/share/icons/hicolor/scalable/apps/dsh.svg"
else
  install -m 644 "$DIR/desktop/dsh.svg" "$HOME/.local/share/icons/hicolor/scalable/apps/dsh.svg"
fi
sed "s|__HOME__|$HOME|g" "$DIR/desktop/dsh.desktop" > "$HOME/.local/share/applications/dsh.desktop"
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
kbuildsycoca6 --noincremental 2>/dev/null || true

# 3. User systemd service
mkdir -p "$HOME/.config/systemd/user"
sed "s|__DSH_BIN__|$DSH_BIN|g" "$DIR/systemd/dsh.service" > "$HOME/.config/systemd/user/dsh.service"
systemctl --user daemon-reload

# 4. Optional web profile plugins
PROFILE_DIR="$HOME/.dsh/profiles/web"
if [[ "$WITH_PLUGINS" == 1 ]]; then
  mkdir -p "$PROFILE_DIR"
  if [[ "$FORCE_PROFILE" == 1 || ! -f "$PROFILE_DIR/package.json" ]]; then
    cp -f "$DIR/profile/package.json" "$PROFILE_DIR/package.json"
    cp -f "$DIR/profile/pnpm-workspace.yaml" "$PROFILE_DIR/pnpm-workspace.yaml"
  else
    echo "跳过覆盖已有 $PROFILE_DIR/package.json（如需覆盖请加 --force-profile）"
  fi
  if command -v pnpm >/dev/null 2>&1; then
    (cd "$PROFILE_DIR" && pnpm install)
  else
    echo "警告: 未找到 pnpm，请手动在 $PROFILE_DIR 执行 pnpm install"
  fi
fi

# 5. Enable service
if [[ "$ENABLE_SERVICE" == 1 ]]; then
  systemctl --user enable --now dsh.service
fi

echo "完成: dsh 桌面快捷方式与服务已部署 (ExecStart=$DSH_BIN)"
