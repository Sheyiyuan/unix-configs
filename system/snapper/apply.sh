#!/usr/bin/env bash
# 设置 Snapper 时间线快照保留策略：
#   最近 4 小时（hourly）
#   最近 3 天（daily）
#   最近 1 周（weekly）
#   不留 monthly / quarterly / yearly
#
# 用法：
#   bash ~/unix-configs/system/snapper/apply.sh              # 自动处理 root/home
#   bash ~/unix-configs/system/snapper/apply.sh root home    # 指定配置
set -euo pipefail

if [ "$(id -u)" -eq 0 ]; then
    SUDO=()
else
    SUDO=(sudo)
fi
run_root() { "${SUDO[@]}" "$@"; }

CONFIGS=("$@")
if [ "${#CONFIGS[@]}" -eq 0 ]; then
    for c in root home; do
        [ -f "/etc/snapper/configs/$c" ] && CONFIGS+=("$c")
    done
fi
if [ "${#CONFIGS[@]}" -eq 0 ]; then
    echo "没有找到 Snapper 配置（/etc/snapper/configs/*）" >&2
    exit 1
fi

for cfg in "${CONFIGS[@]}"; do
    [ -f "/etc/snapper/configs/$cfg" ] || { echo "跳过不存在的配置: $cfg" >&2; continue; }
    echo "== 配置 snapper: $cfg =="
    run_root cp -a "/etc/snapper/configs/$cfg" \
        "/etc/snapper/configs/$cfg.bak.$(date +%Y%m%d-%H%M%S)"
    run_root snapper -c "$cfg" set-config \
        TIMELINE_CLEANUP=yes \
        TIMELINE_LIMIT_HOURLY=4 \
        TIMELINE_LIMIT_DAILY=3 \
        TIMELINE_LIMIT_WEEKLY=1 \
        TIMELINE_LIMIT_MONTHLY=0 \
        TIMELINE_LIMIT_QUARTERLY=0 \
        TIMELINE_LIMIT_YEARLY=0

    echo "== 立即执行一次 timeline 清理: $cfg =="
    run_root snapper -c "$cfg" cleanup timeline || true

    echo "== 当前保留 =="
    run_root snapper -c "$cfg" list
    echo
done
