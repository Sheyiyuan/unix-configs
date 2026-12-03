# 静态 zsh 的默认 fpath 指向 /usr/local，这里提前补上用户目录。
# 必须放在 .zshenv：kitty shell integration 在 .zshenv 阶段就会加载，
# 否则它会因为找不到 is-at-least 而误判 zsh 版本过旧。
typeset -U fpath
for _zsh_fn_dir in "$HOME"/.local/share/zsh/*/functions; do
  [[ -d "$_zsh_fn_dir" ]] && fpath=("$_zsh_fn_dir" $fpath)
done
unset _zsh_fn_dir

# 用户级程序目录
export PATH="$HOME/.local/bin:$PATH"
