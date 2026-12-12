# icons（自定义 AI 娘仿 GrokBot 风格应用图标与桌面入口整理）

存放自制 / 二创的仿 GrokBot 风格 AI 娘应用图标、对应 `.desktop` 启动器，以及需要隐藏的系统杂项 `.desktop` 清单。所有改动均落在用户级 `~/.local/share/`，不修改 `/usr/`，软件更新后依然保留。

## 包含图标（`src/`）

| 图标名 | 对应应用 | 角色原型 |
| --- | --- | --- |
| `dsh.png` | DeepSeek Harness (`dsh`) | DeepSeek 娘（鲸鱼娘） |
| `chatgpt.png` | ChatGPT（系统 `/usr/share/applications/chatgpt.desktop`，含 `codex` 协议） | GPT 白龙娘（OpenAI 六角结＋小蓝云） |
| `cursor.png` | Cursor / Grok Build | Grok 娘（金发双马尾） |
| `antigravity.png` | Antigravity（反重力） | Gemini 娘 + 反重力彩虹星发夹 |
| `claude-code.png` | Claude Code | Claude 娘（橘发菊花饰） |
| `cursor-classic.png` | Cursor（黑白备选） | 银白发 Cursor 立方体娘 |

## 同步与隐藏规则

- **同步的 `.desktop`**（已为 Electron/Chromium 应用补齐原生 Wayland + Fcitx5 IME 参数 `--ozone-platform-hint=auto --enable-wayland-ime --wayland-text-input-version=3`，让 KWin 窗口/任务栏图标强制读取 `.desktop` 的自定义图标而非 XWayland 内置 `_NET_WM_ICON`）：
  - `desktop/antigravity.desktop` → `~/.local/share/applications/antigravity.desktop`（`Icon=antigravity`）
  - `desktop/chatgpt.desktop` → `~/.local/share/applications/chatgpt.desktop`（`Icon=chatgpt`，补齐 `StartupWMClass=chatgpt`）
  - `desktop/cursor.desktop` → `~/.local/share/applications/cursor.desktop`（`Icon=cursor`）
  - `../dsh/desktop/dsh.desktop` → `~/.local/share/applications/dsh.desktop`（`Icon=dsh`，配合 `dsh-open` 与 `kde/home/.config/kwinrulesrc` 的 KWin 窗口规则绑定图标）
- **隐藏的杂项 `.desktop`**（见 [`hidden-desktops.txt`](hidden-desktops.txt)）：
  - CMake、Qt 工具套件（Assistant / Designer / Linguist / D-Bus Viewer / V4L2）、`lstopo`、Fcitx5 迁移向导，以及 `btop` / `vim` / `nvim` 等命令行入口。
  - 通过写入 `~/.local/share/applications/<name>`（复制系统原文件并设 `NoDisplay=true`）隐藏；若某项想恢复显示，删掉对应行及 `~/.local/share/applications/` 下对应覆盖文件即可。

## 安装与同步

```bash
# 1. 安装用户级图标、.desktop 入口与杂项隐藏清单
bash ~/unix-configs/icons/install.sh

# 2. （可选，需 sudo）同步替换 Cursor 包内窗口/托盘 PNG、DSH Web UI favicon，并安装 pacman 自动钩子
sudo python3 ~/unix-configs/icons/patch-app-icons.py
sudo install -Dm644 ~/unix-configs/icons/pacman/90-cursor-ai-girl-icon.hook /etc/pacman.d/hooks/90-cursor-ai-girl-icon.hook
```
