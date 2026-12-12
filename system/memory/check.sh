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

echo "== Swap =="
swapon --show | sed 's/^/  /'
zramctl 2>/dev/null | sed 's/^/  /'
ZRAM_SIZE="$(zramctl --noheadings --output DISKSIZE /dev/zram0 2>/dev/null || true)"
[ -n "$ZRAM_SIZE" ] && pass "zram0 已启用 ($ZRAM_SIZE)" || warn "未检测到 zram0"
swapon --show=NAME --noheadings | grep -q '/swap/swapfile' \
    && pass "swapfile 已启用" || warn "未检测到 /swap/swapfile"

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
