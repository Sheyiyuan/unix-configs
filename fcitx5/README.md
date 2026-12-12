# Fcitx5 皮肤与 ClassicUI 配置

本目录提供自制的 **Adwaita GNOME Dark** 风格 Fcitx5 ClassicUI 皮肤与配套配置，适配 KDE Plasma / Niri / 各类使用 Fcitx5 ClassicUI 的桌面环境。

## 主题风格：`adwaita-gnome-dark`

配色对齐 `kde-gnome/AdwaitaGnomish.colors`（GNOME Libadwaita Dark 浮层风格）：
- 候选面板：`#262626`（97% 不透明）+ 12px 圆角 + 1px 微亮描边 + 柔和阴影
- 选中胶囊：`#3584E4`（Adwaita 焦点蓝）+ 7px 同心圆角
- 字体：`MiSans 11`（横排候选，滚轮翻页）
- 图标：Adwaita 细线翻页/子菜单箭头（`#9A9996`）

## 一键安装并热重载

```bash
bash ~/unix-configs/fcitx5/install.sh
```

脚本会把主题安装到 `~/.local/share/fcitx5/themes/`、写入 `~/.config/fcitx5/conf/classicui.conf`，并通过 DBus `ReloadAddonConfig("classicui")` 立即生效（无需重启 Fcitx5）。
