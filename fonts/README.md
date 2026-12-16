# Fonts（WPS / Windows 字体补全与 Fontconfig 配置）

提供 Linux 桌面与 WPS Office 常用字体的一键用户级安装脚本（无需 `sudo`），以及防系统默认字体被 Windows 字体接管的 `fontconfig` 配置。

> 仓库内**不包含任何商业字体二进制文件**，所有字体均在执行脚本时从公开镜像按需下载并安装到 `~/.local/share/fonts/`。

## 文件说明

- `install.sh`：一键安装与更新脚本（幂等，支持备份与卸载）
- `fonts.conf`：部署到 `~/.config/fontconfig/fonts.conf` 的用户级配置
- `patch-emoji.py`：零外部依赖的 Python 脚本，从系统 `/usr/share/fonts/noto/NotoColorEmoji.ttf` 生成去除 ASCII 底座字符（`0-9`、`#`、`*`）的 `NotoColorEmoji-NoAsciiDigits.ttf`

## 依赖工具

- 基础配置与 Emoji 补丁：`python3`、`fontconfig`（`fc-cache` / `fc-match`）
- 下载安装 Windows 字体：`curl`、`bsdtar`（`libarchive`）、`tar`

## 使用方式

```bash
# 默认：同步 fonts.conf + 生成 Emoji 补丁 + 下载并整理安装 Windows/Office/WPS 符号字体
bash ~/unix-configs/fonts/install.sh

# 仅同步 fonts.conf 与 Emoji 补丁（不下载 Windows 字体）
bash ~/unix-configs/fonts/install.sh --only-config

# 额外安装方正公文字体包（wps-office-fonts，直连 GitHub 较慢时可走代理或设置 FZ_URL）
bash ~/unix-configs/fonts/install.sh --with-fz

# 强制重新下载/重建已有字体与 Emoji 补丁
bash ~/unix-configs/fonts/install.sh --force

# 卸载用户目录下的 Windows / 方正字体并刷新缓存
bash ~/unix-configs/fonts/install.sh --uninstall-winfonts
```

如需指定自定义镜像源或代理，可通过环境变量覆盖：

```bash
WINFONTS_URL="https://..." FZ_URL="https://..." bash ~/unix-configs/fonts/install.sh --with-fz
```

## 字体覆盖范围与过滤策略

默认从山东大学星火镜像拉取 `spark-winfonts`（`winfonts_1.4_all.deb`），解压后自动执行整理，保留约 618 个字体文件至 `~/.local/share/fonts/winfonts/`：

- **WPS 必备符号 / 公式字体**：`Symbol`、`Wingdings`、`Wingdings 2`、`Wingdings 3`、`Webdings`、`MT Extra`、`MT Symbol`、`Euclid Symbol`
- **常用中文字体**：宋体 / 新宋体、黑体、仿宋 / `仿宋_GB2312`、楷体 / `楷体_GB2312`、微软雅黑、等线、隶书、幼圆、华文全套、方正舒体 / 姚体、思源黑体 / 思源宋体可变字体
- **Office 常用西文字体**：`Times New Roman`、`Arial`、`Calibri`、`Cambria`、`Consolas`、`Georgia`、`Tahoma`、`Verdana`、`Segoe UI` 等

### 自动剔除的冲突与冗余项

1. **48 组大小写重复副本**：保留体积更大/更新的版本，避免 Linux 大小写敏感文件系统重复索引同一字体。
2. **`.fon` 点阵位图字体（10 个）** 与 **`unifont.ttf`**：避免旧程序或字体兜底时出现马赛克点阵。
3. **`seguiemj.ttf`**：避免干扰 `NotoColorEmoji-NoAsciiDigits.ttf` 的彩色 Emoji 渲染。
4. **`DejaVuMathTeXGyre.ttf`**：WPS 软件包已在 `/usr/share/fonts/wps-office/` 提供同版本。
5. **旧版 `msyh.ttf` / `msyhbd.ttf` / `mtextra_01.ttf`**：已由新版 `msyh.ttc` / `msyhbd.ttc` / `mtextra.ttf` 覆盖。

## Fontconfig 保护机制

`fonts.conf` 同时处理三件事：

1. **合成斜体与加粗 + 渲染参数**：为缺少斜体/粗体的字体启用合成渲染，配置 `hintslight`、`vbgr`、`antialias`。
2. **修复 Chromium 数字全角问题**：通过 `<rejectfont>` 禁用系统原版 `/usr/share/fonts/noto/NotoColorEmoji.ttf`，改用 `patch-emoji.py` 生成的 `~/.local/share/fonts/NotoColorEmoji-NoAsciiDigits.ttf`。
3. **保护系统默认通用字体**：显式固定 `sans-serif` → `MiSans VF`、`serif` → `Noto Serif / Noto Serif SC`、`monospace` → `Noto Sans Mono`（中文回退 `MiSans VF`），防止装入 Windows 字体后被微软雅黑 / 宋体 / 新宋体接管；同时不影响 WPS 等软件显式调用各类 Windows 字体。
