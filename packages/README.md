# 软件包清单

本目录记录当前系统的主要软件包，便于重装/迁移时快速恢复。

| 文件 | 内容 | 数量 |
| --- | --- | ---: |
| `pacman-explicit.txt` | 官方仓库中显式安装的包（`pacman -Qen`，另补 fcitx5-qt、python-dbus、imagemagick） | 89 |
| `yay-explicit.txt` | AUR / 外来源中显式安装的主要包（`yay -Qme`） | 11 |
| `yay-all.txt` | 所有外来源包，包括依赖与 debug 包（`yay -Qm`） | 15 |

格式为：

```text
包名 版本
```

## 恢复

先检查系统基础环境，再按需安装。

### 官方仓库包

```bash
cd ~/unix-configs/packages
awk '{print $1}' pacman-explicit.txt | xargs sudo pacman -S --needed
```

### AUR / 外来源主要包

```bash
cd ~/unix-configs/packages
awk '{print $1}' yay-explicit.txt | xargs yay -S --needed
```

`yay-all.txt` 中包含 `dsh-debug`、`libdshconfig` 等依赖/调试包，一般不需要恢复；
需要完整复刻时可以使用：

```bash
awk '{print $1}' yay-all.txt | xargs yay -S --needed
```

## 当前主要 AUR 软件

- ChatGPT Desktop
- Cursor AppImage
- dsh
- 飞书
- Microsoft Edge
- MiSans 字体
- Visual Studio Code
- Winboat
- WPS Office CN / 中文语言包
- Zero Beat

## 重新生成

```bash
cd ~/unix-configs/packages
pacman -Qen | sort > pacman-explicit.txt
pacman -Q fcitx5-qt >> pacman-explicit.txt 2>/dev/null || true
pacman -Q python-dbus >> pacman-explicit.txt 2>/dev/null || true
pacman -Q imagemagick >> pacman-explicit.txt 2>/dev/null || true
sort -u -o pacman-explicit.txt pacman-explicit.txt
yay -Qme | sort > yay-explicit.txt
yay -Qm | sort > yay-all.txt
```

> 这些清单只记录包名和版本，不包含 AUR 的 PKGBUILD、密钥、账号或应用数据。
