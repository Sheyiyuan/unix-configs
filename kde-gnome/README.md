# KDE 上模拟 GNOME + 终端配置

本目录把 [Sheyiyuan/unix-configs](https://github.com/Sheyiyuan/unix-configs) 的终端/快捷键思路落到当前
**Arch Linux + KDE Plasma 6 (Wayland)** 环境中：

- 终端：Kitty + 系统 zsh（默认登录 shell）+ Starship + 语法高亮/自动建议 + Fastfetch
- 主题：Adwaita Dark 配色、Adwaita 图标/光标/字体、GNOME 壁纸
- 行为：GNOME 风格顶栏、Super 单击 / 左上角热区打开 Overview、Caps 映射为 F13、Ctrl+Alt+A 快速截图复制（无编辑器）；Ctrl+Shift+A 截图 + 标注
- Starship / zsh 插件安装在 `~/.local`，其余配置写入用户目录

## 一键应用

```bash
bash ~/unix-configs/kde-gnome/install.sh
```

脚本会先备份现有配置到 `kde-gnome/backups/`，然后依次执行：

0. `apply-locale.sh`：生成 `zh_CN.UTF-8`，系统/root 保持 `en_US.UTF-8`
1. `install-terminal.sh`：配置系统 zsh、starship、zsh 插件并写入终端配置
2. `apply-theme.sh`：应用 Adwaita 主题、字体、图标、光标、窗口装饰、壁纸
3. `apply-panel.py`：把底部浮动面板改成 GNOME 风格顶部栏
4. `ensure-desktops.py`：确保有 4 个虚拟桌面
5. `gnome_shortcuts.py`：通过 D-Bus 立即应用全局快捷键

如果某些快捷键没有立即生效，注销并重新登录一次即可（KGlobalAccel 的持久化配置已写入
`~/.config/kglobalshortcutsrc`）。

## 本地化

| 范围 | 语言 |
| --- | --- |
| 系统 / root / TTY / 服务 | `en_US.UTF-8`（`/etc/locale.conf`） |
| Plasma 桌面与用户界面 | `zh_CN.UTF-8`（`~/.config/plasma-localerc`） |
| 家目录名 | 英文（`~/.config/user-dirs.dirs`） |

`apply-locale.sh` 负责启用并生成 `zh_CN.UTF-8`，同时确保系统级仍是英文。
**必须生成中文 locale**，否则只设置 `plasma-localerc` 会出现界面部分中文、命令行仍英文的情况。
可用 `locale -a` 检查是否包含 `zh_CN.utf8`。

## 终端

| 项目 | 位置 / 说明 |
| --- | --- |
| Kitty 主配置 | `~/.config/kitty/kitty.conf` |
| Kitty 主题 | `~/.config/kitty/current-theme.conf`（Adwaita Dark 调色板） |
| Zsh | `/usr/bin/zsh`（系统包，同时作为默认登录 shell） |
| Zsh 配置 | `~/.zshrc` + `~/.zshenv` |
| Starship | `~/.local/bin/starship`，配置 `~/.config/starship.toml` |
| Kitty 集成 | `.zshrc` 显式加载（exec zsh / tmux 也生效） |
| 插件 | `~/.local/share/zsh/plugins/{zsh-syntax-highlighting,zsh-autosuggestions}` |
| Fastfetch | `~/.config/fastfetch/config.jsonc` |

默认登录 shell 通过 `chsh` 设为 `/usr/bin/zsh`，Kitty 也在 `kitty.conf` 中显式使用该
zsh。首次迁移后如果还没有切换，可执行：

```bash
sudo chsh -s /usr/bin/zsh "$USER"
```

## 主题

| 项目 | 值 |
| --- | --- |
| Plasma 配色 | `AdwaitaGnomish`（`~/.local/share/color-schemes/`） |
| 图标 | `Adwaita-Breeze`（Adwaita 为主，Breeze 补齐 KDE 专属图标） |
| 光标 | `Adwaita-Cursors`（`~/.icons/`） |
| UI 字体 | Adwaita Sans 10（GTK 侧 11） |
| 等宽字体 | Adwaita Mono 10 |
| 窗口装饰 | Breeze，无边框，右侧按钮顺序 `IAX` = 最小化 / 最大化 / 关闭 |
| GTK | Adwaita + `prefer-dark` |
| 壁纸 | GNOME `adwaita-d`，保存为 `~/Pictures/Wallpapers/gnome-adwaita-dark.jpg` |

窗口装饰使用 Breeze 而不是真正的 Adwaita 装饰，因为当前系统没有安装
`qadwaita-decorations`，而 Breeze + Adwaita 配色/图标已经能获得非常接近的观感。

## GNOME 风格行为

- 顶部全宽 34px 顶栏：左侧应用网格、中央时钟、右侧系统托盘
- `Super` 单击：打开 / 关闭 Overview
- 左上角热区：打开 Overview
- 4 个虚拟桌面，支持 GNOME 常见的工作区切换快捷键
- 焦点策略为 `ClickToFocus`（与 GNOME 一致），浏览器认证等被其他程序调用/激活的
  已有窗口会正常获得键盘焦点；焦点窃取防护保持 `Low`
- 顶栏右侧显示 CPU / 内存 / 磁盘 IO 实时预览，数据来自 KSystemStats，每秒刷新；
  悬停查看已用内存和读写明细，点击展开完整数据

### 快捷键

| 快捷键 | 功能 |
| --- | --- |
| `Super` | Overview（左上角热区同样可用） |
| `Ctrl + Alt + A` | 区域截图，直接复制到剪贴板，**不打开后续编辑器** |
| `Ctrl + Shift + A` | 区域截图 + Spectacle 编辑器（标注 / 圈画 / 文字） |
| `Super + T` | Kitty 终端 |
| `Super + E` | Dolphin 文件管理器 |
| `Super + B` | Microsoft Edge 浏览器 |
| `Super + I` | 系统设置 |
| `Super + Q` | 关闭窗口 |
| `Super + F` | 最大化 / 还原窗口 |
| `Super + H` | 最小化窗口 |
| `Super + D` | 显示桌面 |
| `Super + PageUp/PageDown` | 上一个 / 下一个工作区 |
| `Ctrl + Super + ←/→` | 向左 / 向右切换工作区 |
| `Super + Shift + 1..4` | 把当前窗口移到工作区 1..4 |
| `Alt + Tab` / `Alt + Shift + Tab` | 切换窗口 |

> **快速截图**：`Ctrl+Alt+A` 启动 Spectacle 区域选择，截图后通过后台模式直接复制到
> 剪贴板，不打开编辑器窗口。首次冷启动约 0.8 秒。
>
> **截图 + 标注**：`Ctrl+Shift+A` 打开 Spectacle 编辑器，提供画笔、矩形、椭圆、
> 箭头、文字、模糊等工具；保存后会通过 `wl-copy` 自动放入剪贴板，保存路径为
> `~/Pictures/Screenshots/`。优先使用系统包 `spectacle`；只有在系统没有安装时，
> `apply-screenshot.sh` 才会回退到用户级安装。

> **Caps 说明**：Caps Lock 已通过 XKB 自定义映射改为发送 `F13`，不再触发大小写锁定，
> 也不会误触发 Overview，可以安全地保留“单击 Super 打开 Overview”。该 XKB 映射需要
> 注销并重新登录后才会在当前 Wayland 会话生效。应用命令：
>
> ```bash
> bash ~/unix-configs/kde-gnome/apply-caps-remap.sh
> ```

> `Super + B` 原本被 PowerDevil 的电池模式切换占用，脚本已解除该占用；如果需要恢复，
> 在系统设置 → 快捷键里重新绑定“切换电源管理方案”即可。

> `Super + Q` 原本也会被 Plasma 的“显示活动切换器”抢占（默认同为 `Meta+Q`），导致
> 关闭窗口失败；脚本已解除该绑定，`Super+Q` 现在只触发 KWin 的“关闭窗口”。

> 自定义命令快捷键（Kitty / Edge）通过 `.desktop` + KGlobalAccel 实现。设置时使用了
> `SetPresent` 标志；如果只用 `setForeignShortcut`，键位虽然能在设置里看到，但不会被
> 真正抓取，按 `Super+T` / `Super+B` 不会有反应。

## 目录

```
kde-gnome/
├── install.sh              # 一键安装
├── install-terminal.sh     # 终端依赖 + 配置
├── apply-theme.sh          # Adwaita 主题
├── apply-panel.py          # GNOME 风格顶栏
├── panel-gnome.js          # Plasma 面板脚本
├── apply-sysmonitor-preview.sh  # 安装顶栏 CPU / 内存 / IO 预览
├── systemmonitor-preview/  # 本地 Plasma applet（系统资源预览）
├── ensure-desktops.py      # 4 个虚拟桌面
├── apply-caps-remap.sh     # Caps -> F13（需重新登录）
├── apply-screenshot.sh     # 安装 Spectacle + 剪贴板工具
├── install-spectacle.sh    # 用户级安装 KDE Spectacle
├── spectacle-screenshot.sh # Ctrl+Alt+A 快速截图复制
├── spectacle-screenshot-edit.sh # Ctrl+Shift+A 标注编辑器
├── install-wl-clipboard.sh  # 校验 SHA-256 后安装 wl-copy/wl-paste
├── gnome_shortcuts.py      # KGlobalAccel 快捷键
├── AdwaitaGnomish.colors   # Plasma 配色
├── restore.sh              # 恢复最近一次备份
└── backups/                # 自动备份
```

## 恢复

```bash
bash ~/unix-configs/kde-gnome/restore.sh
```

`install.sh` 首次运行会把原始配置保存到 `backups/original/`。`restore.sh`
优先用这份原始配置还原 `kglobalshortcutsrc`、Plasma 面板、`kdeglobals`、
`kwinrc`、`kcminputrc`，并恢复 Breeze 配色/图标；如果没有原始备份，则回退到
最近一次备份。最后会重载 KWin 并重启 plasmashell。
