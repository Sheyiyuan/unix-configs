# Snapper 快照保留策略

目标：只保留 **最近 4 小时、最近 3 天、最近 1 周** 的自动时间线快照，避免快照长期堆积把磁盘吃满。

## 策略

| 配置项 | 值 | 含义 |
| --- | ---: | --- |
| `TIMELINE_CLEANUP` | `yes` | 启用时间线清理 |
| `TIMELINE_LIMIT_HOURLY` | `4` | 保留最近 4 个小时快照 |
| `TIMELINE_LIMIT_DAILY` | `3` | 保留最近 3 天每日快照 |
| `TIMELINE_LIMIT_WEEKLY` | `1` | 保留最近 1 周每周快照 |
| `TIMELINE_LIMIT_MONTHLY` | `0` | 不保留每月快照 |
| `TIMELINE_LIMIT_QUARTERLY` | `0` | 不保留每季度快照 |
| `TIMELINE_LIMIT_YEARLY` | `0` | 不保留每年快照 |

> Snapper 会同时保留 hourly / daily / weekly 各档位的“锚点”快照。例如只有一天历史时，
> 除了最近 4 个小时快照，还会额外保留当天的一个 daily/weekly 锚点，这是正常行为。

## 一键应用

```bash
bash ~/unix-configs/system/snapper/apply.sh
```

脚本会处理本机存在的 `root`、`home` 两个配置，并立即执行一次 `cleanup timeline`。

也可以只处理指定配置：

```bash
bash ~/unix-configs/system/snapper/apply.sh root
bash ~/unix-configs/system/snapper/apply.sh home
```

## 手动设置

```bash
sudo snapper -c root set-config \
  TIMELINE_CLEANUP=yes \
  TIMELINE_LIMIT_HOURLY=4 \
  TIMELINE_LIMIT_DAILY=3 \
  TIMELINE_LIMIT_WEEKLY=1 \
  TIMELINE_LIMIT_MONTHLY=0 \
  TIMELINE_LIMIT_QUARTERLY=0 \
  TIMELINE_LIMIT_YEARLY=0

sudo snapper -c home set-config \
  TIMELINE_CLEANUP=yes \
  TIMELINE_LIMIT_HOURLY=4 \
  TIMELINE_LIMIT_DAILY=3 \
  TIMELINE_LIMIT_WEEKLY=1 \
  TIMELINE_LIMIT_MONTHLY=0 \
  TIMELINE_LIMIT_QUARTERLY=0 \
  TIMELINE_LIMIT_YEARLY=0
```

## 清理与验证

```bash
# 立即清理一次
sudo snapper -c root cleanup timeline
sudo snapper -c home cleanup timeline

# 查看保留结果
sudo snapper -c root list
sudo snapper -c home list

# 查看磁盘占用
btrfs filesystem usage /
df -h /
```

定时任务由系统自带：

```bash
systemctl list-timers --all | grep snapper
# snapper-timeline.timer  每小时创建时间线快照
# snapper-cleanup.timer   每小时按上面的策略清理
```

## 其他保护

Snapper 配置里还有两项磁盘保护：

```ini
SPACE_LIMIT="0.5"
FREE_LIMIT="0.2"
```

- `SPACE_LIMIT=0.5`：磁盘使用超过 50% 时开始清理快照；
- `FREE_LIMIT=0.2`：剩余空间低于 20% 时清理快照。

这两项保持默认即可，作为时间线策略之外的第二道保险。

## 回滚

```bash
sudo cp -a /etc/snapper/configs/root /etc/snapper/configs/root.bak
# 恢复成旧策略示例（10 小时 / 10 天 / 10 月 / 10 年）
sudo snapper -c root set-config \
  TIMELINE_LIMIT_HOURLY=10 \
  TIMELINE_LIMIT_DAILY=10 \
  TIMELINE_LIMIT_WEEKLY=0 \
  TIMELINE_LIMIT_MONTHLY=10 \
  TIMELINE_LIMIT_QUARTERLY=0 \
  TIMELINE_LIMIT_YEARLY=10
```

## 注意

- 该策略只控制 **自动时间线快照**；手动创建的 snapshot 不会被自动删除。
- 如果之后安装 `snap-pac`，pacman 的 pre/post 快照由 `NUMBER_CLEANUP` 管理，
  默认 `NUMBER_LIMIT=50`。如担心占用过多，可另外调小 `NUMBER_LIMIT`。
- `@tmp` 和 `@swap` 位于 Btrfs 顶层，不属于 `/`、`/home` 快照范围。
