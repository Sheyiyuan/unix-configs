#!/usr/bin/env bash
# 生成中英文 locale：系统/root 保持英文，用户桌面使用中文。
#
# 约定：
#   - /etc/locale.conf    -> en_US.UTF-8（root、TTY、服务保持英文）
#   - zh_CN.UTF-8         -> 生成，供 Plasma 的 plasma-localerc 使用
#   - 家目录名            -> 由 user-dirs.dirs 固定为英文
set -euo pipefail

run_sudo() {
    if [ "$(id -u)" -eq 0 ]; then
        "$@"
    else
        sudo "$@"
    fi
}

echo "== 启用 zh_CN.UTF-8 / en_US.UTF-8 =="
run_sudo sed -i 's/^#zh_CN\.UTF-8 UTF-8/zh_CN.UTF-8 UTF-8/' /etc/locale.gen
run_sudo sed -i 's/^#en_US\.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen

echo "== 生成 locale =="
run_sudo locale-gen

echo "== 系统级语言保持英文 =="
printf 'LANG=en_US.UTF-8\n' | run_sudo tee /etc/locale.conf >/dev/null

echo "== 当前可用 locale =="
locale -a

cat <<'EOF'

完成。用户级中文由 ~/.config/plasma-localerc 控制：
  [Formats]     LANG=zh_CN.UTF-8 ...
  [Translations] LANGUAGE=zh_CN:en_US
重新登录 Plasma 会话后生效。
EOF
