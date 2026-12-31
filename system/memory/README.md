# 内存稳定性：/tmp、Swap 与 OOM 防护

本目录把「Arch Linux OOM / 桌面假死」的治理方案固化成可重复执行的配置，适用于
**Btrfs 根分区（可选 Snapper）** 的 Arch 桌面机。

相关文章：<https://blog.sheyiyuan.com/posts/arch-linux-oom-freeze-postmortem/>

## 解决什么问题

默认 Arch 桌面常见的三个隐患：

1. `/tmp` 挂在 `tmpfs`（通常是内存的一半），编译缓存、模拟器镜像等会直接吃掉物理内存；
2. `zram-generator` 默认只给 `min(ram/2, 4096 MiB)`，写满后没有磁盘 Swap 兜底；
3. 没有 `earlyoom`，内核 OOM Killer 容易误杀桌面渲染进程，导致桌面假死。

## 五层防线

| 层 | 内容 | 本仓库配置 |
| --- | --- | --- |
| 1 | `/tmp` 落到独立 Btrfs 子卷 `@tmp`，不再占 RAM，也不污染 Snapper 快照 | `files/tmp.conf` + fstab |
| 2 | LRU 分级 Swap：内核 `zswap`（`lz4`，25% 内存池）+ NVMe swapfile（prio 10），停用 `zram` 避免冷热页反转 | `files/99-memory-tuning.conf` + `files/zram-generator.conf` + fstab |
| 3 | `earlyoom` 精准优先清理编译器 / 测试 / Node / 模拟器 | `files/earlyoom` |
| 4 | `session.slice` 及祖先链 `MemoryLow=1G`，保护 Wayland 桌面 | `files/*memory-protect.conf` |
| 5 | 温和 VM 参数调优（`swappiness=30`、`watermark_scale_factor=25`、`THP=madvise`）+ `SysRq` 逃生门 | `files/99-memory-stability.conf` + `files/99-memory-tuning.conf` |

## 一键应用

```bash
bash ~/unix-configs/system/memory/apply.sh

# 自定义 swapfile 大小（默认 8g）
SWAP_SIZE=16g bash ~/unix-configs/system/memory/apply.sh
```

脚本会：

- 检查根分区是否为 Btrfs；
- 在 Btrfs 顶层创建 `@tmp`、`@swap` 子卷；
- 挂载 `@swap` 并用 `btrfs filesystem mkswapfile` 创建 swapfile；
- 写入 `/etc/fstab` 标记块（可重复执行，不会重复追加）；
- 停用 `zram0`，通过 `/etc/tmpfiles.d/99-memory-tuning.conf` 启用内核 `zswap`（`lz4` + 25% RAM 压缩池）与 `THP=madvise`；
- 安装并启用 `earlyoom`；
- 写入 sysctl、tmpfiles、cgroup drop-in；
- 输出验收信息。

> **`/tmp` 不会在线切换。** 当前桌面、输入法、D-Bus 都在旧 `/tmp` 里打开着 socket，
> 在线覆盖挂载会导致会话崩溃。脚本只写 fstab，**重启后**才切到 `@tmp`。

## 本机实际结果（16 GB 内存）

| 指标 | 改造前 | 改造后 |
| --- | --- | --- |
| `/tmp` | tmpfs 7.6 GiB，占 RAM | Btrfs `@tmp`（重启后生效） |
| zram | 4 GiB | **7.6 GiB**，prio 100 |
| 磁盘 swapfile | 无 | **8 GiB**，prio 10 |
| 总 Swap | 4 GiB | **15 GiB** |
| `earlyoom` | 未安装 | enabled + active |
| `vm.swappiness` | 60 | 100 |
| `kernel.sysrq` | 16 | 244 |
| `session.slice memory.low` | 0 | 1 GiB |

## 重启后验收

也可以直接运行只读检查脚本（重启前 `/tmp` 会显示 WARN，属正常）：

```bash
bash ~/unix-configs/system/memory/check.sh
```

完整手动验收：

```bash
# /tmp 应显示 btrfs 的 @tmp，而不是 tmpfs
findmnt /tmp
df -h /tmp

# Swap：zram ~7.6G prio100 + swapfile 8G prio10
free -h
swapon --show
zramctl

# earlyoom 正在运行，正则里没有多余单引号
systemctl status earlyoom --no-pager
journalctl -u earlyoom -n 10 --no-pager

# VM 参数
sysctl vm.swappiness vm.page-cluster vm.watermark_boost_factor \
       vm.watermark_scale_factor vm.min_free_kbytes kernel.sysrq

# cgroup 三级保护链都应为 1073741824
cat /sys/fs/cgroup/user.slice/user-1000.slice/memory.low \
    /sys/fs/cgroup/user.slice/user-1000.slice/user@1000.service/memory.low \
    /sys/fs/cgroup/user.slice/user-1000.slice/user@1000.service/session.slice/memory.low

# /tmp 开机清空规则
systemd-tmpfiles --cat-config | grep -E ' /tmp | /var/tmp '

# fstab 语法（swapfile 的“常规文件”警告属正常）
sudo findmnt --verify
```

## 手动操作要点

如果不想跑脚本，核心步骤等价于：

```bash
# 1. 创建独立子卷
sudo mkdir -p /mnt/btrfs-top
sudo mount -o subvolid=5 /dev/nvme0n1p2 /mnt/btrfs-top
sudo btrfs subvolume create /mnt/btrfs-top/@tmp
sudo btrfs subvolume create /mnt/btrfs-top/@swap
sudo chmod 1777 /mnt/btrfs-top/@tmp
sudo umount /mnt/btrfs-top && sudo rmdir /mnt/btrfs-top

# 2. /etc/fstab 追加（UUID 用 lsblk -f 查）
# UUID=<ROOT_UUID>  /tmp   btrfs  rw,relatime,nosuid,nodev,compress=zstd:1,discard=async,space_cache=v2,subvol=/@tmp  0 0
# UUID=<ROOT_UUID>  /swap  btrfs  rw,noatime,nodatacow,subvol=/@swap  0 0
# /swap/swapfile  none  swap  defaults,pri=10  0 0

# 3. swapfile
sudo mkdir -p /swap
sudo mount -o rw,noatime,nodatacow,subvol=/@swap /dev/nvme0n1p2 /swap
sudo btrfs filesystem mkswapfile --size 8g --uuid clear /swap/swapfile
sudo swapon -p 10 /swap/swapfile

# 4. 其余配置见 files/ 目录
```

> 手写 fstab 后执行 `sudo systemctl daemon-reload && sudo findmnt --verify`，
> 但**不要**在当前桌面执行 `sudo mount /tmp`。

## 回滚

```bash
# 先停 swap 和 earlyoom
sudo swapoff /swap/swapfile
sudo umount /swap
sudo systemctl disable --now earlyoom.service

# 删除 fstab 标记块
sudo sed -i '/# >>> unix-configs memory stability >>>/,/# <<< unix-configs memory stability <<</d' /etc/fstab

# 删除新增配置
sudo rm -f /etc/tmpfiles.d/tmp.conf /etc/tmpfiles.d/99-memory-tuning.conf /etc/sysctl.d/99-memory-stability.conf
sudo rm -rf /etc/systemd/system/user-.slice.d/50-memory-protect.conf \
            /etc/systemd/system/user@.service.d/50-memory-protect.conf \
            /etc/systemd/user/session.slice.d/50-memory-protect.conf
sudo rm -f /etc/systemd/zram-generator.conf
sudo systemctl daemon-reload
systemctl --user daemon-reload
sudo sysctl --system

# 删除子卷（需先确保 /tmp 已不在 @tmp 上，通常重启到旧配置后再做）
sudo mount -o subvolid=5 /dev/nvme0n1p2 /mnt
sudo btrfs subvolume delete /mnt/@tmp /mnt/@swap
sudo umount /mnt
```

## 注意事项

- `zram-generator` 不写 `zram-size` 时默认是 `min(ram/2, 4096 MiB)`，这是 4 GiB 的来源。
- `earlyoom` 的 `EARLYOOM_ARGS` 正则**不要**再套单引号，systemd 不会帮你剥离。
- Linux 的进程名 `comm` 最多 15 字符，所以 `dart:.*`、`qemu-system-x86.*` 要留通配。
- `vm.swappiness=100` 是为高速 zram 设计的；如果以后去掉 zram，请改回 60 左右。
- `kernel.sysrq=244` 开启后：
  - `Alt + SysRq + f`：手动召唤 OOM Killer；
  - `Alt + SysRq + R/E/I/S/U/B`：安全重启（REISUB）。
- 若使用 Snapper，`@tmp` / `@swap` 位于 Btrfs 顶层，不会进入 `@`、`@home` 的快照。
