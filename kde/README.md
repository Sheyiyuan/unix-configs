# KDE Plasma 配置快照

本目录保存当前 **KDE Plasma 6 (Wayland)** 会话的主要配置，便于换机或重装后快速恢复。

它不是一份“从零生成”的脚本，而是当前实际配置的快照；生成主题/顶栏/快捷键的脚本在
[`../kde-gnome/`](../kde-gnome/)。

## 目录结构

```
kde/
├── collect.sh          # 从当前 ~/.config / ~/.local 重新采集快照
├── install.sh          # 应用 home/ 快照（会先备份）
├── README.md
└── home/               # 与 $HOME 对应的文件树
    ├── .config/...
    ├── .local/...
    └── .icons/...
```

快照中的路径使用 `@HOME@` 占位符，安装时替换成当前用户的 `$HOME`，所以不绑定
`/home/cf`。

## 已包含

- Plasma：`kdeglobals`、`plasmarc`、`plasmashellrc`、面板布局
  `plasma-org.kde.plasma.desktop-appletsrc`
- 顶栏系统资源预览 applet（CPU / 内存 / 磁盘 IO）：源码在
  `../kde-gnome/systemmonitor-preview/`，`install.sh` 会自动安装并注册
- KWin：`kwinrc`（窗口行为、装饰、热区、虚拟桌面）、`kwinrulesrc`
  （普通窗口默认 1600×900，即 16:9 初始尺寸）
- 快捷键：`kglobalshortcutsrc`
- 输入：`kcminputrc`、`kxkbrc`
- 输入法：`~/.config/fcitx5/`（当前双拼配置与快捷键，不含用户词库/输入历史）
- 输入法环境：`GTK_IM_MODULE`、`QT_IM_MODULE`、`XMODIFIERS`、`SDL_IM_MODULE`
- 主题资源：`AdwaitaGnomish.colors`、`Adwaita-Breeze` 图标主题、
  `Adwaita-Cursors` 光标主题
- GTK：`gtk-3.0/settings.ini`、`gtk-4.0/settings.ini`
- 截图：`spectaclerc`
- 键盘重映射：`~/.config/xkb/`、`environment.d`、`plasma-workspace/env`、
  KWin 的 systemd drop-in
- 自定义快捷键 `.desktop` 文件

## 未包含

以下内容通常和机器/账号/隐私相关，故意不放入快照：

- `kwinoutputconfig.json`（显示器 EDID、连接器、缩放）
- KScreen 显示器布局
- KWallet、SSH、GitHub token、浏览器/应用数据
- KDE 缓存、Balo 索引、最近文件、活动统计
- 截图历史、Trash、剪贴板历史
- 壁纸图片（配置中的壁纸引用会在采集时移除，恢复后使用系统默认壁纸）
- Fcitx5 用户词库与输入历史（`~/.local/share/fcitx5/pinyin/user.*`）

## 恢复

```bash
bash ~/unix-configs/kde/install.sh
```

脚本会：

1. 将现有文件备份到
   `~/.local/state/unix-configs/kde-backup-YYYYmmdd-HHMMSS/`
2. 按 `home/` 树复制配置，并把 `@HOME@` 替换成 `$HOME`
3. 重建 Adwaita 光标主题软链接
4. 重新生成 KDE 服务缓存并重载 KWin
5. 重启 `plasmashell` 以应用面板/主题

**KWin 快捷键、键盘 XKB 映射、Fcitx5 输入法环境需要注销并重新登录后完全生效。**

Fcitx5 本体和中文输入法插件由软件包清单恢复（`fcitx5`、`fcitx5-chinese-addons`、
`fcitx5-qt`、`fcitx5-gtk` 等）。

## 截图快捷键

快照中的 `Ctrl+Alt+A` 使用 Spectacle 后台模式区域截图并直接复制到剪贴板，
不打开编辑器；`Ctrl+Shift+A` 才打开 Spectacle 标注编辑器。

Spectacle 和 wl-copy 都是用户级安装的，不包含在配置快照里；
迁移后安装：

```bash
bash ~/unix-configs/kde-gnome/apply-screenshot.sh
```

## 重新采集

在当前会话调整完 KDE 后，可以刷新快照：

```bash
bash ~/unix-configs/kde/collect.sh
```

采集脚本会重建 `home/`，并将当前 `$HOME` 路径替换为 `@HOME@`。
