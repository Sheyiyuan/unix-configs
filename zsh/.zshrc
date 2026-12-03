# =============================================================================
# Zsh 配置
# 参考：https://github.com/Sheyiyuan/unix-configs
# 适配：Arch Linux + KDE Plasma (Wayland) + GNOME/Adwaita 风格
# =============================================================================

# 用户级二进制目录（静态 zsh、starship 等安装在这里）
export PATH="$HOME/.local/bin:$PATH"

# 静态 zsh 的 fpath 默认指向 /usr/local，需要手动补上用户目录
# （.zshenv 已做一次，这里再补一次以兼容直接 source .zshrc 的场景）
typeset -U fpath
for _zsh_fn_dir in "$HOME"/.local/share/zsh/*/functions; do
  [[ -d "$_zsh_fn_dir" ]] && fpath=("$_zsh_fn_dir" $fpath)
done
unset _zsh_fn_dir

# ===== Kitty shell integration =====
# 直接从 kitty 启动的 zsh 会通过 ZDOTDIR 自动加载；
# 这里再显式加载一次，以覆盖 exec zsh / tmux 等场景（重复调用有内部保护）。
if [[ -n "${KITTY_INSTALLATION_DIR:-}" ]]; then
  [[ -n "${KITTY_SHELL_INTEGRATION:-}" ]] || export KITTY_SHELL_INTEGRATION="enabled"
  if [[ -r "$KITTY_INSTALLATION_DIR/shell-integration/zsh/kitty-integration" ]]; then
    autoload -Uz -- "$KITTY_INSTALLATION_DIR/shell-integration/zsh/kitty-integration"
    kitty-integration
    unfunction kitty-integration
  fi
fi

# ===== 历史记录 =====
HISTSIZE=10000
SAVEHIST=10000
HISTFILE="$HOME/.zsh_history"
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_SAVE_NO_DUPS
setopt SHARE_HISTORY
setopt APPEND_HISTORY
setopt INC_APPEND_HISTORY

# ===== 补全 =====
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
autoload -Uz compinit
compinit -u

# ===== 提示符（存在时启用 starship）=====
if command -v starship >/dev/null 2>&1; then
  eval "$(starship init zsh)"
else
  PROMPT='%F{blue}%n@%m%f %F{cyan}%~%f %# '
fi

# ===== 语法高亮 / 自动建议 =====
if [ -r "$HOME/.local/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]; then
  source "$HOME/.local/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
elif [ -r /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]; then
  source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
fi

if [ -r "$HOME/.local/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh" ]; then
  source "$HOME/.local/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"
  ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#5e5c64'
fi

# ===== 通用环境变量（存在时加载）=====
if [ -r "$HOME/.local/bin/env" ]; then
  . "$HOME/.local/bin/env"
fi

# ===== 编辑器 =====
if command -v nvim >/dev/null 2>&1; then
  export EDITOR=nvim
  alias vim='nvim'
elif command -v vim >/dev/null 2>&1; then
  export EDITOR=vim
else
  export EDITOR=vi
fi
export VISUAL="$EDITOR"

# ===== 常用别名 =====
alias ls='ls --color=auto'
alias ll='ls -lh'
alias la='ls -A'
alias l='ls -CF'
alias grep='grep --color=auto'
alias ..='cd ..'
alias ...='cd ../..'
alias f='fastfetch'

# 仅在对应命令存在时才覆盖，避免别名失效
command -v pnpm >/dev/null 2>&1 && {
  alias npm='pnpm'
  alias npx='pnpm exec'
}
command -v cursor >/dev/null 2>&1 && alias code='cursor --classic'

# c —— 终端颜色色卡（需要 pastel；没有则给一个简单的 ANSI 预览）
if command -v pastel >/dev/null 2>&1; then
  c() { pastel color "$@"; }
else
  c() {
    if [ $# -eq 0 ]; then
      print -P '%F{red}red%f %F{green}green%f %F{yellow}yellow%f %F{blue}blue%f %F{magenta}magenta%f %F{cyan}cyan%f %F{white}white%f'
    else
      for color in "$@"; do
        print -P "%F{$color}$color%f"
      done
    fi
  }
fi

# ===== 杂项 =====
setopt AUTO_CD
setopt INTERACTIVE_COMMENTS
KEYTIMEOUT=1
