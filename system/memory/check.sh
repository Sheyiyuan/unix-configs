#!/usr/bin/env bash
# 只读检查：/tmp、Swap、earlyoom、sysctl、cgroup MemoryLow。
set -uo pipefail

if [ "$(id -u)" -eq 0 ]; then SUDO=(); else SUDO=(sudo); fi
run_root() { "${SUDO[@]}" "$@"; }

pass() { printf '  \033[1;32mPASS\033[0m %s\n' "$*"; }
warn() { printf '  \033[1;33mWARN\033[0m %s\n' "$*"; }

echo "== /tmp =="
SRC="$(findmnt -no SOURCE /tmp 2>/dev/null || true)"
FSTYPE="$(findmnt -no FSTYPE /tmp 2>/dev/null || true)"
echo "  source=$SRC fstype=$FSTYPE"
df -h /tmp 2>/dev/null | sed 's/^/  /'
if [ "$FSTYPE" = "btrfs" ]; then
    pass "/tmp 已落盘到 Btrfs"
else
    warn "/tmp 仍是 $FSTYPE（改造后需重启才会切换到 @tmp）"
fi

echo "== Swap & zswap & THP =="
swapon --show | sed 's/^/  /'
swapon --show=NAME --noheadings | grep -q '/swap/swapfile' \
    && pass "swapfile 已启用" || warn "未检测到 /swap/swapfile"
if swapon --show=NAME --noheadings | grep -q '/dev/zram0'; then
    warn "检测到 zram0 仍在运行（使用 zswap 时建议停用 zram0 避免冷热页反转）"
else
    pass "zram0 未启用（避免与 zswap 叠加）"
fi
ZSWAP_EN="$(cat /sys/module/zswap/parameters/enabled 2>/dev/null || echo N)"
ZSWAP_COMP="$(cat /sys/module/zswap/parameters/compressor 2>/dev/null || echo unknown)"
ZSWAP_POOL="$(cat /sys/module/zswap/parameters/max_pool_percent 2>/dev/null || echo 0)"
THP_MODE="$(cat /sys/kernel/mm/transparent_hugepage/enabled 2>/dev/null || echo unknown)"
echo "  zswap: enabled=$ZSWAP_EN compressor=$ZSWAP_COMP max_pool_percent=$ZSWAP_POOL"
echo "  THP: $THP_MODE"
[ "$ZSWAP_EN" = "Y" ] && pass "zswap 已启用 ($ZSWAP_COMP, ${ZSWAP_POOL}%)" || warn "zswap 未启用"
echo "$THP_MODE" | grep -q '\[madvise\]' && pass "THP 已设为 madvise" || warn "THP 非 madvise ($THP_MODE)"

echo "== earlyoom =="
if systemctl is-active --quiet earlyoom.service; then
    pass "earlyoom 正在运行"
    run_root journalctl -u earlyoom.service -n 4 --no-pager 2>/dev/null | sed 's/^/  /'
else
    warn "earlyoom 未运行"
fi

echo "== sysctl =="
sysctl vm.swappiness vm.page-cluster vm.watermark_boost_factor \
       vm.watermark_scale_factor vm.min_free_kbytes kernel.sysrq 2>/dev/null | sed 's/^/  /'

echo "== cgroup MemoryLow =="
UID_NUM="$(id -u)"
for p in "/sys/fs/cgroup/user.slice/user-${UID_NUM}.slice" \
         "/sys/fs/cgroup/user.slice/user-${UID_NUM}.slice/user@${UID_NUM}.service" \
         "/sys/fs/cgroup/user.slice/user-${UID_NUM}.slice/user@${UID_NUM}.service/session.slice"; do
    v="$(cat "$p/memory.low" 2>/dev/null || echo missing)"
    echo "  $p/memory.low = $v"
    [ "$v" = "1073741824" ] && pass "$(basename "$p") 已保护 1 GiB" || warn "$(basename "$p") 未设置 MemoryLow"
done

echo "== tmpfiles /tmp =="
systemd-tmpfiles --cat-config 2>/dev/null | grep -E ' /tmp | /var/tmp ' | sed 's/^/  /'

echo "== fstab =="
awk '/# >>> unix-configs memory stability >>>/{f=1} f{print} /# <<< unix-configs memory stability <<</{f=0}' /etc/fstab | sed 's/^/  /'

echo "== fstab 校验 =="
run_root findmnt --verify 2>&1 | tail -3 | sed 's/^/  /'
