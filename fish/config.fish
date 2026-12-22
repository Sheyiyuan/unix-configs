# =============================================================================
# Fish 配置
# 参考：https://github.com/Sheyiyuan/unix-configs
# 适配：Arch Linux + KDE Plasma (Wayland) + Kitty
# =============================================================================

# 关闭默认欢迎语
set -g fish_greeting

# ===== 用户级二进制目录 =====
# 使用 -P 直接操作当前会话 PATH（自动去重且仅添加存在的目录，不写入 fish_variables）
fish_add_path -P "$HOME/.local/bin"

# Cargo 安装的可执行文件
set -l _cargo_home "$HOME/.cargo"
if set -q CARGO_HOME; and test -n "$CARGO_HOME"
    set _cargo_home "$CARGO_HOME"
end
fish_add_path -P "$_cargo_home/bin"

# ===== 通用环境变量（存在 fish 版本时加载）=====
if test -r "$HOME/.local/bin/env.fish"
    source "$HOME/.local/bin/env.fish"
end

# ===== 编辑器 =====
if type -q nvim
    set -gx EDITOR nvim
else if type -q vim
    set -gx EDITOR vim
else
    set -gx EDITOR vi
end
set -gx VISUAL "$EDITOR"

# ===== 交互式配置 =====
if status is-interactive
    # 提示符（存在时启用 starship；fish 自带自动建议、语法高亮、彩色补全与目录直达）
    if type -q starship
        starship init fish | source
    end

    # 语法高亮（fish 4.x 默认主题把合法命令设为无色、错误设为暗 brred；
    # 这里改用终端 ANSI 语义色，对齐 zsh-syntax-highlighting 手感并自动跟随 Kitty/matugen 配色）
    set -g fish_color_command green
    set -g fish_color_keyword blue
    set -g fish_color_error red
    set -g fish_color_param normal
    set -g fish_color_option cyan
    set -g fish_color_quote yellow
    set -g fish_color_redirection magenta
    set -g fish_color_end magenta
    set -g fish_color_operator cyan
    set -g fish_color_escape blue
    set -g fish_color_comment brblack
    set -g fish_color_autosuggestion brblack
    set -g fish_color_valid_path --underline

    # Kitty shell integration（补上从 zsh/bash 手动敲 fish 或 tmux 内启动的场景）
    if set -q KITTY_INSTALLATION_DIR; and not functions -q __ksi_schedule; and not functions -q clone-in-kitty
        if not set -q KITTY_SHELL_INTEGRATION
            set -gx KITTY_SHELL_INTEGRATION no-cursor
        end
        set -l _kitty_integration "$KITTY_INSTALLATION_DIR/shell-integration/fish/vendor_conf.d/kitty-shell-integration.fish"
        if test -r "$_kitty_integration"
            source "$_kitty_integration"
        end
    end

    # 编辑器与常用别名
    if type -q nvim
        alias vim='nvim'
    end
    alias nano='vim'
    alias ls='ls --color=auto'
    alias ll='ls -lh'
    alias la='ls -A'
    alias l='ls -CF'
    alias grep='grep --color=auto'
    alias f='fastfetch'
    alias vscode='command code'

    # 目录上跳用 fish 原生缩写（按空格或回车自动展开，历史记录更干净）
    abbr -a -- .. 'cd ..'
    abbr -a -- ... 'cd ../..'

    # 仅在对应命令存在时才覆盖，避免别名失效
    if type -q pnpm
        alias npm='pnpm'
        alias npx='pnpm exec'
    end
    if type -q cursor
        alias code='cursor --classic'
    end
end

# Vite+ bin (https://viteplus.dev)
if test -r "$HOME/.config/vite-plus/env.fish"
    source "$HOME/.config/vite-plus/env.fish"
end

# ===== 本机私有补充配置（不入库，放在最后以保持最高 PATH 优先级）=====
if test -r "$HOME/.config/fish/local.fish"
    source "$HOME/.config/fish/local.fish"
end
