# Fish 配置说明

本目录包含个人 `fish` 配置文件：

- `config.fish`：主配置（PATH、编辑器、Starship、ANSI 语义语法高亮、Kitty shell integration、常用别名与缩写）
- `functions/c.fish`：终端颜色色卡函数 `c`（自动按需加载）

> **推荐启动方式**
> - 保持系统登录 shell 为 `/usr/bin/bash`（或 `zsh`），**不做 `chsh`**，避免桌面会话或非 POSIX 脚本受影响。
> - 在终端模拟器（如 `kitty/kitty.conf` 中的 `shell /usr/bin/fish`）里直接启动 fish。

## 安装与部署（Arch Linux）

```sh
sudo pacman -S fish
mkdir -p ~/.config/fish/functions
cp -f ~/unix-configs/fish/config.fish ~/.config/fish/config.fish
cp -f ~/unix-configs/fish/functions/c.fish ~/.config/fish/functions/c.fish
```

首次安装后建议在 fish 中运行一次，从系统 man 手册自动生成命令参数补全：

```fish
fish_update_completions
```

## 本机私有配置

不同机器专属的环境变量或别名放到 `~/.config/fish/local.fish`（不入仓库），`config.fish` 会在末尾自动加载，确保优先级最高。
