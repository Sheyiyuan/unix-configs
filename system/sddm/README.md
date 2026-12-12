# 登录界面与桌面 NumLock

本目录负责让 **SDDM 登录界面**和 **KDE Plasma 桌面**默认开启 NumLock。

## 当前配置

| 位置 | 配置文件 | 值 |
| --- | --- | --- |
| SDDM 登录界面 | `/etc/sddm.conf.d/10-numlock.conf` | `[General] Numlock=on` |
| KDE 桌面 | `~/.config/kcminputrc` | `[Keyboard] NumLock=1` |

`NumLock` 取值：

- `0`：登录后关闭
- `1`：登录后打开
- `2`：保持不变

## 应用

```bash
# SDDM
sudo mkdir -p /etc/sddm.conf.d
printf '[General]\nNumlock=on\n' | sudo tee /etc/sddm.conf.d/10-numlock.conf

# KDE
kwriteconfig6 --file kcminputrc --group Keyboard --key NumLock 1
```

## 生效时机

- **SDDM**：下次 SDDM 启动 / 重启后生效，重启系统最稳妥。
- **KDE**：下次登录 Plasma 后生效。当前会话可以手动按一次 NumLock，或注销重登。

## 验证

```bash
cat /etc/sddm.conf.d/10-numlock.conf
kreadconfig6 --file kcminputrc --group Keyboard --key NumLock
```

KDE 应输出 `1`。

## 说明

- SDDM 默认 `Numlock=none`，即“不改变固件状态”，所以不写配置时并不能保证亮起。
- KDE 的 `kcminputrc` 由系统设置 → 输入设备 → 键盘 → “NumLock 在开机时的状态”写入。
