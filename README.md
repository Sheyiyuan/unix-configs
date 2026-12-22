# unix-configs

本仓库用于存放我在 *Unix（如 macOS / Linux）上的各种配置与自动化脚本，**以自用为主**，不定期更新维护。

## 仓库结构

- `dsh/`：DeepSeek Harness (`@deepseek-ai/dsh`) 插件清单、systemd 服务与桌面快捷方式
- `icons/`：自定义 AI 娘仿 GrokBot 风格应用图标（dsh / chatgpt / cursor / antigravity / claude-code）、桌面入口与杂项图标隐藏清单
- `fastfetch/`：Fastfetch 系统信息工具配置
- `fcitx5/`：Fcitx5 ClassicUI 自制皮肤（Adwaita GNOME Dark）与配置
- `fish/`：Fish 配置与函数
- `fonts/`：WPS / Windows 常用字体一键补全脚本、NotoColorEmoji 补丁与防默认字体被抢的 Fontconfig 配置
- `git/`：Git 全局配置
- `gnome-shortcuts-backup/`：GNOME 快捷键配置备份
- `kde-gnome/`：在 KDE Plasma 上模拟 GNOME 行为（终端、顶栏、Adwaita 主题、快捷键）
- `kde/`：当前 KDE Plasma 配置快照，便于迁移/重装恢复
- `packages/`：当前主要软件包清单（官方仓库 + AUR/yay）
- `system/`：系统级配置（内存稳定性 / OOM 防护 / Snapper 快照保留 / SDDM NumLock）
- `kitty/`：Kitty 终端配置与主题
- `matugen/`：Matugen 主题生成工具配置
- `mirrors/`：Arch / npm / Go / Rust / Java / Dart 等国内镜像配置
- `niri/`：Niri 窗口管理器配置
- `nvim/`：Neovim 配置
- `vim/`：Vim 配置
- `waybar/`：Waybar 状态栏配置
- `waypaper/`：Waypaper 壁纸管理工具配置
- `zsh/`：Zsh 配置

## 快速开始

各子目录内通常会有更详细的 `README.md`，请优先参考。本仓库按模块化方式组织（“散装 NixOS”），新机按需组合即可：

| 层级 | 模块 | 说明 |
| --- | --- | --- |
| **Base（必选）** | `mirrors/` → `packages/` → `system/{memory,snapper,sddm}` | 国内镜像、软件包清单、内存稳定性 / Snapper / NumLock |
| **CLI（通用）** | `fish/`、`zsh/`、`git/`、`kitty/`、`starship/`、`nvim/`、`vim/`、`fastfetch/` | Shell、终端、编辑器与 Git 高级别名 |
| **Desktop（按需多选一）** | `kde/` + `kde-gnome/` **或** `niri/` + `waybar/` + `waypaper/` + `matugen/` **或** `gnome-*` | 不同桌面环境 / 窗口管理器配置相互独立 |
| **Apps（按需）** | `dsh/`、`icons/`、`fcitx5/`、`fonts/` | DeepSeek Harness 插件/桌面集成、AI 娘自定义应用图标、Fcitx5 自制皮肤、WPS/Windows 字体补全与 Fontconfig 配置 |

### Git 配置

推荐在本机 `~/.gitconfig` 顶部通过 `[include]` 引入（公共配置与高级别名随仓库更新，本机私有 `includeIf` / `credential` 留在 `~/.gitconfig` 覆盖生效）：

```ini
[include]
    path = ~/unix-configs/git/.gitconfig
```

如无需区分私有配置，也可直接复制：`cp -f ~/unix-configs/git/.gitconfig ~/.gitconfig`。

### Fish 配置

```sh
sudo pacman -S fish
mkdir -p ~/.config/fish/functions
cp -f ~/unix-configs/fish/config.fish ~/.config/fish/config.fish
cp -f ~/unix-configs/fish/functions/c.fish ~/.config/fish/functions/c.fish
fish -c 'fish_update_completions'
```

建议保持系统登录 shell 为 bash/zsh，通过 `kitty/kitty.conf` 的 `shell /usr/bin/fish` 启用；本机私有环境变量放 `~/.config/fish/local.fish`。详见 [`fish/README.md`](fish/README.md)。

### Zsh 配置

```sh
cp -f ~/unix-configs/zsh/.zshenv ~/.zshenv
cp -f ~/unix-configs/zsh/.zshrc ~/.zshrc
sudo chsh -s /usr/bin/zsh "$USER"
```

### DeepSeek Harness (`dsh`)

```bash
npm install -g @deepseek-ai/dsh
bash ~/unix-configs/dsh/install.sh --with-plugins
```

包含 Web Profile 插件清单、用户级 `dsh.service`、`dsh-url`/`dsh-open` 与桌面图标。详见 [`dsh/README.md`](dsh/README.md)。

### 自定义 AI 娘应用图标（`icons`）

```bash
bash ~/unix-configs/icons/install.sh
```

安装仿 GrokBot 风格多尺寸圆角图标（`dsh` / `chatgpt` / `cursor` / `antigravity` / `claude-code`）、同步 `.desktop` 快捷方式，并隐藏 CMake/Qt/CLI 等杂项菜单入口。详见 [`icons/README.md`](icons/README.md)。

### 内存稳定性（/tmp、Swap、OOM）

```bash
bash ~/unix-configs/system/memory/apply.sh
bash ~/unix-configs/system/memory/check.sh
```

包含 `/tmp` 落盘、两级 Swap、earlyoom、cgroup 内存保护与 sysctl 调优，
**`/tmp` 的切换需要重启后生效**。详见 [`system/memory/README.md`](system/memory/README.md)。

### Snapper 快照保留

```bash
bash ~/unix-configs/system/snapper/apply.sh
```

默认只保留最近 **4 小时 / 3 天 / 1 周** 的自动快照，避免快照吃满磁盘。
详见 [`system/snapper/README.md`](system/snapper/README.md)。

### NumLock（SDDM + KDE）

```bash
sudo mkdir -p /etc/sddm.conf.d
printf '[General]\nNumlock=on\n' | sudo tee /etc/sddm.conf.d/99-numlock.conf
kwriteconfig6 --file kcminputrc --group Keyboard --key NumLock 0
```

让登录界面和桌面默认开启 NumLock。详见 [`system/sddm/README.md`](system/sddm/README.md)。

### 国内镜像

```bash
bash ~/unix-configs/mirrors/apply.sh
```

包含 Arch / ArchLinuxCN / npm / Go / Rust / Maven / Gradle / pip / Dart 等镜像。
详见 [`mirrors/README.md`](mirrors/README.md)。

### Fcitx5 皮肤

```bash
bash ~/unix-configs/fcitx5/install.sh
```

安装自制 `adwaita-gnome-dark` ClassicUI 皮肤并热重载生效。详见 [`fcitx5/README.md`](fcitx5/README.md)。

### WPS / Windows 字体与 Fontconfig（`fonts`）

```bash
bash ~/unix-configs/fonts/install.sh
```

按需从镜像下载并去重安装 Windows / Office / WPS 符号字体至 `~/.local/share/fonts/winfonts`，生成 `NotoColorEmoji-NoAsciiDigits.ttf`（修复 Chromium 数字变全角），并同步 `~/.config/fontconfig/fonts.conf` 保住系统默认字体（`MiSans VF` / `Noto Sans Mono`）。可选 `--only-config` 仅同步配置、`--with-fz` 额外补装方正公文字体。详见 [`fonts/README.md`](fonts/README.md)。

### Kitty 配置

```sh
mkdir -p ~/.config/kitty
cp -f ~/unix-configs/kitty/kitty.conf ~/.config/kitty/kitty.conf
```

### Neovim 配置

```sh
mkdir -p ~/.config/nvim
cp -f ~/unix-configs/nvim/init.lua ~/.config/nvim/init.lua
cp -rf ~/unix-configs/nvim/lua ~/.config/nvim/lua
```

### Vim 配置

```sh
# 当前用户
cp -f ~/unix-configs/vim/vimrc ~/.vimrc

# root 用户
sudo cp -f ~/unix-configs/vim/vimrc /root/.vimrc

# Debian/Ubuntu 可选设置系统默认编辑器：
# sudo update-alternatives --set editor /usr/bin/vim.basic
# Arch Linux 通过 ~/.zshenv 中的 EDITOR=nvim/vim 设置
```

### Waybar 配置

```sh
mkdir -p ~/.config/waybar
cp -rf ~/unix-configs/waybar/* ~/.config/waybar/
```

### Niri 配置

```sh
mkdir -p ~/.config/niri
cp -f ~/unix-configs/niri/config.kdl ~/.config/niri/config.kdl
cp -rf ~/unix-configs/niri/scripts ~/.config/niri/
```

### Matugen 配置

```sh
mkdir -p ~/.config/matugen
cp -rf ~/unix-configs/matugen/* ~/.config/matugen/
```

### Fastfetch 配置

```sh
mkdir -p ~/.config/fastfetch
cp -f ~/unix-configs/fastfetch/config.jsonc ~/.config/fastfetch/
```

### Waypaper 配置

```sh
mkdir -p ~/.config/waypaper
cp -f ~/unix-configs/waypaper/config.ini ~/.config/waypaper/
```

### GNOME 快捷键

```sh
cd ~/unix-configs/gnome-shortcuts-backup
dconf load /org/gnome/settings-daemon/plugins/media-keys/ < media-keys.ini
dconf load /org/gnome/desktop/wm/keybindings/ < wm-keybindings.ini
```

## KDE 上模拟 GNOME（当前环境）

```bash
bash ~/unix-configs/kde-gnome/install.sh
```

详见 [`kde-gnome/README.md`](kde-gnome/README.md)。

### KDE 配置快照

```bash
bash ~/unix-configs/kde/install.sh
```

包含 Plasma、KWin、快捷键、面板、输入、主题资源与 XKB 键盘映射。
详见 [`kde/README.md`](kde/README.md)。

### 系统本地化

约定：**系统与 root 保持英文，桌面与用户界面使用中文，家目录保持英文**。

1. 系统级保持英文（root、TTY、服务）：

   ```bash
   sudo tee /etc/locale.conf >/dev/null <<'EOF'
   LANG=en_US.UTF-8
   EOF
   ```

2. 生成英文与中文 locale：

   ```bash
   sudo sed -i 's/^#zh_CN.UTF-8 UTF-8/zh_CN.UTF-8 UTF-8/' /etc/locale.gen
   sudo grep -q '^en_US.UTF-8 UTF-8' /etc/locale.gen || \
     sudo sed -i 's/^#en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
   sudo locale-gen
   ```

3. 用户级中文由 Plasma 的 `~/.config/plasma-localerc` 提供（见 `kde/home/.config/`），
   同时 `~/.config/user-dirs.dirs` 显式使用英文目录名（Desktop/Downloads/…）。

4. 终端里想临时切换语言可直接：

   ```bash
   LANG=zh_CN.UTF-8 LC_ALL=zh_CN.UTF-8 <命令>
   ```

> 只修改 `plasma-localerc` 而不生成 `zh_CN.UTF-8`，会出现“界面部分中文、命令行仍英文”
> 的现象。`locale -a` 中必须能看到 `zh_CN.utf8`。

### 软件包清单

```bash
cat ~/unix-configs/packages/yay-explicit.txt
```

详见 [`packages/README.md`](packages/README.md)。

## 自定义路径

配置文件中部分路径需要根据实际情况调整：

1. **GNOME 快捷键**：`gnome-shortcuts-backup/media-keys.ini` 中的应用程序路径
2. **Git 配置**：`.gitconfig` 中的用户名和邮箱
3. **Niri 配置**：`niri/config.kdl` 中的脚本路径
4. **Waybar 配置**：`waybar/scripts/` 中的脚本路径
5. **Matugen 配置**：`matugen/config.toml` 中的壁纸命令路径

批量替换路径示例：

```sh
# 替换快捷键配置中的用户路径
cd ~/unix-configs/gnome-shortcuts-backup
sed -i "s|/home/syy|$HOME|g" media-keys.ini
```

## 维护说明

- 这是个人配置仓库，随使用需求变化更新
- 可能包含平台/终端/字体等环境依赖
- 不保证稳定性或向后兼容

## 常见问题

### 1. 字体显示为方块或乱码

确保已安装 Nerd Font 并在终端设置中启用：

```sh
# 安装字体后刷新缓存
fc-cache -fv ~/.local/share/fonts
```

### 2. Zsh 主题不显示

确保已安装 Starship：

```sh
curl -sS https://starship.rs/install.sh | sh
```

### 3. Neovim 配置不生效

确保使用 Neovim 0.5+ 版本：

```sh
nvim --version  # 检查版本
```

### 4. GNOME 快捷键不生效

1. 确保在 GNOME 桌面环境中运行
2. 注销并重新登录
3. 检查应用程序路径是否正确

### 5. Waybar 图标显示为方块

确保已安装 Nerd Font 并在 Waybar 配置中指定：

```sh
# 安装 Nerd Font
yay -S ttf-jetbrains-mono-nerd
```

### 6. Niri 配置路径调整

Niri 配置中部分脚本路径可能需要根据实际情况调整，修改 `config.kdl` 中的 `Spawn` 命令路径。
---

欢迎按需参考或 Fork 使用。
