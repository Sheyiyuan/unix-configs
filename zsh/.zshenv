# 用户级程序目录
export PATH="$HOME/.local/bin:$PATH"

# Cargo 用户级安装目录（cargo install）
export PATH="$HOME/.cargo/bin:$PATH"

# 国内镜像环境变量（Dart/Flutter/Rustup/Electron 等）
if [ -r "$HOME/.config/environment.d/10-mirrors.conf" ]; then
    set -a
    . "$HOME/.config/environment.d/10-mirrors.conf"
    set +a
fi
