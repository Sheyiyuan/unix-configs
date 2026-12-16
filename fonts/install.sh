#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

WINFONTS_URL="${WINFONTS_URL:-https://mirrors.sdu.edu.cn/spark-store/amd64-store/themes/winfonts/winfonts_1.4_all.deb}"
FZ_URL="${FZ_URL:-https://github.com/Universebenzene/wps-office-fonts/archive/v1.0.tar.gz}"

FONT_ROOT="$HOME/.local/share/fonts"
WINFONTS_DST="$FONT_ROOT/winfonts"
FZ_DST="$FONT_ROOT/wps-fz"
EMOJI_SRC="/usr/share/fonts/noto/NotoColorEmoji.ttf"
EMOJI_DST="$FONT_ROOT/NotoColorEmoji-NoAsciiDigits.ttf"
CONF_DST="$HOME/.config/fontconfig/fonts.conf"

ONLY_CONFIG=0
WITH_FZ=0
FORCE=0
UNINSTALL_WINFONTS=0

usage() {
  cat <<'EOF'
用法: bash install.sh [选项]

选项:
  --only-config         仅同步 fonts.conf 与 NotoColorEmoji 补丁，不下载 Windows 字体
  --with-fz             额外下载并安装方正公文字体包 (wps-office-fonts)
  --force               强制重新下载/覆盖已存在的字体目录与 emoji 补丁
  --uninstall-winfonts  删除 ~/.local/share/fonts/{winfonts,wps-fz} 并刷新缓存
  -h, --help            显示此帮助信息

环境变量:
  WINFONTS_URL          自定义 spark-winfonts .deb 下载地址
  FZ_URL                自定义 wps-office-fonts .tar.gz 下载地址
EOF
}

for arg in "$@"; do
  case "$arg" in
    --only-config) ONLY_CONFIG=1 ;;
    --with-fz) WITH_FZ=1 ;;
    --force) FORCE=1 ;;
    --uninstall-winfonts) UNINSTALL_WINFONTS=1 ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "未知参数: $arg" >&2
      usage >&2
      exit 1
      ;;
  esac
done

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "错误: 缺少命令 $1，请先安装对应软件包" >&2
    exit 1
  fi
}

if [[ "$UNINSTALL_WINFONTS" == 1 ]]; then
  rm -rf "$WINFONTS_DST" "$FZ_DST"
  if command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f "$FONT_ROOT"
  fi
  echo "完成: 已卸载 $WINFONTS_DST 与 $FZ_DST 并刷新字体缓存"
  exit 0
fi

require_cmd python3
mkdir -p "$FONT_ROOT" "$(dirname "$CONF_DST")"

# 1. Patch NotoColorEmoji (strip ASCII digits/#/* keycap bases)
if [[ -f "$EMOJI_SRC" ]]; then
  if [[ "$FORCE" == 1 || ! -f "$EMOJI_DST" ]]; then
    python3 "$DIR/patch-emoji.py" "$EMOJI_SRC" "$EMOJI_DST"
  else
    echo "跳过 emoji 补丁: 已存在 $EMOJI_DST（如需重建请加 --force）"
  fi
else
  echo "提示: 未检测到 $EMOJI_SRC，跳过 NotoColorEmoji 补丁"
fi

# 2. Deploy fontconfig (backup existing if different)
if [[ -f "$CONF_DST" ]] && ! cmp -s "$DIR/fonts.conf" "$CONF_DST"; then
  backup="$CONF_DST.bak.$(date +%Y%m%d-%H%M%S)"
  cp -f "$CONF_DST" "$backup"
  echo "已备份原有配置: $backup"
fi
install -m 644 "$DIR/fonts.conf" "$CONF_DST"
echo "已部署 fontconfig: $CONF_DST"

TMPDIR_WORK=""
cleanup() {
  if [[ -n "$TMPDIR_WORK" && -d "$TMPDIR_WORK" ]]; then
    rm -rf "$TMPDIR_WORK"
  fi
}
trap cleanup EXIT

install_winfonts() {
  require_cmd curl
  require_cmd bsdtar
  require_cmd tar

  if [[ "$FORCE" == 0 && -d "$WINFONTS_DST" ]] && [[ -n "$(ls -A "$WINFONTS_DST" 2>/dev/null || true)" ]]; then
    echo "跳过 winfonts: 已存在 $WINFONTS_DST（如需重装请加 --force）"
    return 0
  fi

  TMPDIR_WORK="$(mktemp -d)"
  local deb="$TMPDIR_WORK/winfonts.deb"
  local raw="$TMPDIR_WORK/raw"
  local staged="$TMPDIR_WORK/staged"
  mkdir -p "$raw" "$staged"

  echo "正在下载 Windows / Office 字体合集: $WINFONTS_URL"
  curl -fL --progress-bar -o "$deb" "$WINFONTS_URL"

  echo "正在解压并去重过滤..."
  bsdtar -xOf "$deb" data.tar.xz | tar -xJf - -C "$raw"

  python3 - "$raw/usr/share/fonts/truetype/winfonts" "$staged" <<'PY'
import collections
import os
import shutil
import sys

src_dir, dst_dir = sys.argv[1], sys.argv[2]

skip_lower = {
    "seguiemj.ttf",
    "dejavumathtexgyre.ttf",
    "unifont.ttf",
    "msyh.ttf",
    "msyhbd.ttf",
    "mtextra_01.ttf",
}

by_lower = collections.defaultdict(list)
skipped = 0
for fname in sorted(os.listdir(src_dir)):
    fl = fname.lower()
    if fl.endswith(".fon") or fl in skip_lower:
        skipped += 1
        continue
    by_lower[fl].append(fname)

installed = 0
dedup = 0
for fl, names in sorted(by_lower.items()):
    if len(names) == 1:
        chosen = names[0]
    else:
        chosen = sorted(
            names,
            key=lambda n: (-os.path.getsize(os.path.join(src_dir, n)), n != n.lower(), n),
        )[0]
        dedup += len(names) - 1
    shutil.copy2(os.path.join(src_dir, chosen), os.path.join(dst_dir, chosen))
    installed += 1

print(f"winfonts 整理完成: 保留 {installed} 个字体，跳过 {skipped} 个冲突/位图文件，去重 {dedup} 个旧版副本")
PY

  rm -rf "$WINFONTS_DST"
  mv "$staged" "$WINFONTS_DST"
}

install_fz_fonts() {
  require_cmd curl
  require_cmd tar

  if [[ "$FORCE" == 0 && -d "$FZ_DST" ]] && [[ -n "$(ls -A "$FZ_DST" 2>/dev/null || true)" ]]; then
    echo "跳过方正字体: 已存在 $FZ_DST（如需重装请加 --force）"
    return 0
  fi

  [[ -n "$TMPDIR_WORK" ]] || TMPDIR_WORK="$(mktemp -d)"
  local tgz="$TMPDIR_WORK/wps-office-fonts.tar.gz"
  local raw="$TMPDIR_WORK/fz-raw"
  mkdir -p "$raw"

  echo "正在下载方正公文字体包: $FZ_URL"
  curl -fL --progress-bar -o "$tgz" "$FZ_URL"
  tar -xzf "$tgz" -C "$raw"

  rm -rf "$FZ_DST"
  mkdir -p "$FZ_DST"
  find "$raw" -type f \( -iname '*.ttf' -o -iname '*.otf' -o -iname '*.ttc' \) -exec cp -f {} "$FZ_DST/" \;
  echo "已安装方正字体到 $FZ_DST ($(find "$FZ_DST" -type f | wc -l) 个文件)"
}

if [[ "$ONLY_CONFIG" == 0 ]]; then
  install_winfonts
fi

if [[ "$WITH_FZ" == 1 ]]; then
  install_fz_fonts
fi

# 3. Refresh font cache & verify
if command -v fc-cache >/dev/null 2>&1; then
  fc-cache -f "$FONT_ROOT"
fi

if command -v fc-match >/dev/null 2>&1; then
  echo "--- 默认字体自检 ---"
  for pat in "sans-serif" "serif" "monospace" "emoji"; do
    printf "  %-10s -> %s\n" "$pat" "$(fc-match "$pat")"
  done
  if [[ "$ONLY_CONFIG" == 0 ]]; then
    echo "--- WPS 常用字体自检 ---"
    for pat in "SimSun" "SimHei" "FangSong" "KaiTi" "Microsoft YaHei" "Times New Roman" "Symbol" "Wingdings" "MT Extra"; do
      printf "  %-16s -> %s\n" "$pat" "$(fc-match "$pat")"
    done
  fi
fi

echo "完成: 字体与 Fontconfig 配置已部署（若 WPS 正在运行，请重启生效）"
