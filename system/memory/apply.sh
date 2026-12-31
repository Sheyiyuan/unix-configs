#!/usr/bin/env bash
# 内存稳定性五层防线：/tmp 落盘、两级 Swap、earlyoom、cgroup 保护、sysctl。
#
# 适用：Arch Linux + Btrfs 根分区（可选 Snapper）。
# 用法：
#   bash ~/unix-configs/system/memory/apply.sh
#   SWAP_SIZE=16g bash ~/unix-configs/system/memory/apply.sh   # 自定义 swapfile 大小
#
# 注意：/tmp 的新挂载需要重启后才会生效，脚本不会在线覆盖挂载 /tmp。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FILES="$SCRIPT_DIR/files"
SWAP_SIZE="${SWAP_SIZE:-8g}"
SWAPFILE="/swap/swapfile"
TOP_MOUNT="/mnt/btrfs-top"

log() { printf '\n\033[1;35m== %s ==\033[0m\n' "$*"; }
warn() { printf '\033[1;33m[!] %s\033[0m\n' "$*"; }

if [ "$(id -u)" -eq 0 ]; then
    SUDO=()
else
    SUDO=(sudo)
fi
run_root() { "${SUDO[@]}" "$@"; }

# ---------- 0. 环境检查 ----------
[ "$(findmnt -no FSTYPE /)" = "btrfs" ] || {
    echo "当前根文件系统不是 Btrfs，本脚本不适用。" >&2
    exit 1
}
ROOT_DEV="$(findmnt -no SOURCE / | sed 's/\[.*//')"
ROOT_UUID="$(lsblk -no UUID "$ROOT_DEV" | head -n1)"
[ -n "$ROOT_UUID" ] || { echo "无法获取根分区 UUID" >&2; exit 1; }
log "根分区 $ROOT_DEV (UUID=$ROOT_UUID)，swapfile=$SWAP_SIZE"

# ---------- 1. 创建 @tmp / @swap 子卷 ----------
log "创建独立 Btrfs 子卷 @tmp / @swap"
run_root mkdir -p "$TOP_MOUNT"
if ! mountpoint -q "$TOP_MOUNT"; then
    run_root mount -o subvolid=5 "$ROOT_DEV" "$TOP_MOUNT"
fi
for sv in @tmp @swap; do
    if ! run_root btrfs subvolume show "$TOP_MOUNT/$sv" >/dev/null 2>&1; then
        run_root btrfs subvolume create "$TOP_MOUNT/$sv"
    else
        echo "子卷 $sv 已存在"
    fi
done
run_root chmod 1777 "$TOP_MOUNT/@tmp"
run_root umount "$TOP_MOUNT"
run_root rmdir "$TOP_MOUNT"

# ---------- 2. 挂载 /swap 并创建 swapfile ----------
log "创建并启用 $SWAPFILE"
run_root mkdir -p /swap
if ! mountpoint -q /swap; then
    run_root mount -o rw,noatime,nodatacow,subvol=/@swap "$ROOT_DEV" /swap
fi
if [ ! -f "$SWAPFILE" ]; then
    run_root btrfs filesystem mkswapfile --size "$SWAP_SIZE" --uuid clear "$SWAPFILE"
else
    echo "swapfile 已存在：$SWAPFILE"
fi
if ! swapon --show=NAME --noheadings | grep -qx "$SWAPFILE"; then
    run_root swapon -p 10 "$SWAPFILE"
fi

# ---------- 3. 写入 fstab ----------
log "更新 /etc/fstab"
fstab_tmp="$(mktemp)"
trap 'rm -f "$fstab_tmp"' EXIT
cp /etc/fstab "$fstab_tmp"
python3 - "$fstab_tmp" "$ROOT_UUID" <<'PY'
import sys

path, uuid = sys.argv[1], sys.argv[2]
marker_start = "# >>> unix-configs memory stability >>>"
marker_end = "# <<< unix-configs memory stability <<<"

out, skip = [], False
for line in open(path, encoding="utf-8").read().splitlines():
    stripped = line.strip()
    if stripped == marker_start:
        skip = True
        continue
    if stripped == marker_end:
        skip = False
        continue
    if skip:
        continue
    parts = line.split()
    if parts and not parts[0].startswith("#") and len(parts) >= 2:
        if parts[1] in ("/tmp", "/swap", "/swap/swapfile"):
            continue
    out.append(line)

while out and not out[-1].strip():
    out.pop()

out += [
    "",
    marker_start,
    f"UUID={uuid}  /tmp   btrfs  rw,relatime,nosuid,nodev,compress=zstd:1,discard=async,space_cache=v2,subvol=/@tmp  0 0",
    f"UUID={uuid}  /swap  btrfs  rw,noatime,nodatacow,subvol=/@swap  0 0",
    "/swap/swapfile  none  swap  defaults,pri=10  0 0",
    marker_end,
]
open(path, "w", encoding="utf-8").write("\n".join(out) + "\n")
PY
run_root cp -a /etc/fstab "/etc/fstab.bak.$(date +%Y%m%d-%H%M%S)"
run_root install -Dm644 "$fstab_tmp" /etc/fstab
run_root systemctl daemon-reload

# ---------- 4. 停用 zram，切换至 zswap (lz4) + THP=madvise ----------
log "停用 zram0 并启用内核 zswap（lz4，25% 内存池）+ THP=madvise"
run_root install -Dm644 "$FILES/zram-generator.conf" /etc/systemd/zram-generator.conf
run_root install -Dm644 "$FILES/99-memory-tuning.conf" /etc/tmpfiles.d/99-memory-tuning.conf
run_root systemd-tmpfiles --create /etc/tmpfiles.d/99-memory-tuning.conf
run_root systemctl daemon-reload
run_root systemctl stop dev-zram0.swap 2>/dev/null || true

# ---------- 5. earlyoom ----------
log "安装并启用 earlyoom"
run_root pacman -S --needed --noconfirm earlyoom
run_root install -Dm644 "$FILES/earlyoom" /etc/default/earlyoom
run_root systemctl enable --now earlyoom.service

# ---------- 6. sysctl ----------
log "应用 sysctl 内存参数"
run_root install -Dm644 "$FILES/99-memory-stability.conf" /etc/sysctl.d/99-memory-stability.conf
run_root sysctl --system >/dev/null

# ---------- 7. tmpfiles ----------
log "配置 /tmp 开机清空"
run_root install -Dm644 "$FILES/tmp.conf" /etc/tmpfiles.d/tmp.conf

# ---------- 8. cgroup MemoryLow 保护链 ----------
log "配置 session.slice MemoryLow=1G 保护链"
run_root install -Dm644 "$FILES/user-slice-memory-protect.conf" \
    /etc/systemd/system/user-.slice.d/50-memory-protect.conf
run_root install -Dm644 "$FILES/user-service-memory-protect.conf" \
    /etc/systemd/system/user@.service.d/50-memory-protect.conf
run_root install -Dm644 "$FILES/session-slice-memory-protect.conf" \
    /etc/systemd/user/session.slice.d/50-memory-protect.conf
run_root systemctl daemon-reload
systemctl --user daemon-reload 2>/dev/null || true

UID_NUM="$(id -u)"
run_root systemctl set-property --runtime "user-${UID_NUM}.slice" MemoryLow=1G 2>/dev/null || true
run_root systemctl set-property --runtime "user@${UID_NUM}.service" MemoryLow=1G 2>/dev/null || true
systemctl --user set-property --runtime session.slice MemoryLow=1G 2>/dev/null || true

# ---------- 9. 验收 ----------
log "验收"
echo "--- swap ---"
swapon --show
zramctl
echo "--- 内存 ---"
free -h
echo "--- earlyoom ---"
systemctl is-enabled earlyoom.service
systemctl is-active earlyoom.service
echo "--- sysctl ---"
sysctl vm.swappiness vm.page-cluster vm.watermark_boost_factor \
    vm.watermark_scale_factor vm.min_free_kbytes kernel.sysrq
echo "--- /tmp 规则 ---"
systemd-tmpfiles --cat-config 2>/dev/null | grep -E ' /tmp | /var/tmp '
echo "--- cgroup memory.low ---"
for p in "/sys/fs/cgroup/user.slice/user-${UID_NUM}.slice" \
         "/sys/fs/cgroup/user.slice/user-${UID_NUM}.slice/user@${UID_NUM}.service" \
         "/sys/fs/cgroup/user.slice/user-${UID_NUM}.slice/user@${UID_NUM}.service/session.slice"; do
    printf '%s = ' "$p/memory.low"
    cat "$p/memory.low" 2>/dev/null || echo "(不存在，重启后生成)"
done
echo "--- fstab ---"
awk '/# >>> unix-configs memory stability >>>/{f=1} f{print} /# <<< unix-configs memory stability <<</{f=0}' /etc/fstab

cat <<'EOF'

完成。
- /tmp 的新挂载与开机清空规则将在下次重启后生效；
- 现在不要执行 mount /tmp，否则会盖住正在使用的临时 socket；
- 重启后可用：findmnt /tmp && df -h /tmp 验证已落到 @tmp。
EOF
