# DeepSeek Harness (`dsh`) 模块

本目录保存 `dsh`（`@deepseek-ai/dsh`）的通用部署文件、Web Profile 插件清单与桌面快捷方式，**不包含任何密钥、会话历史或私有中转商配置**。

## 目录内容

- `profile/package.json` + `profile/pnpm-workspace.yaml`：Web Profile 插件与内置 bundle 清单
- `systemd/dsh.service`：用户级 systemd 后台服务模板
- `bin/dsh-url`：从 `journalctl --user -u dsh` 提取实时带 token 的 Web UI 地址
- `bin/dsh-open`：确保服务运行并用独立应用窗口（Edge / Chrome / Chromium `--app`）打开 Web UI
- `desktop/dsh.desktop` + `desktop/dsh.svg`：KDE / 桌面应用菜单快捷方式与圆角蓝底图标（右键支持「在浏览器标签页打开」「重启服务并打开」）
- `install.sh`：一键部署脚本

## 当前插件清单（`profile/package.json`）

| 包名 | 版本范围 | 说明 |
| --- | --- | --- |
| `@deepseek-ai/dsh-subagent-codex` | `0.2.2-rc.1` | Codex 子代理集成 |
| `cursor-to-dsh` | `^0.2.0` | Cursor 模型/能力桥接 |
| `ds-harness-remote` | `^0.6.5` | 远程控制与多端桥接 |
| `dsh-reversume` | `^0.1.1` | Reversume 插件 |
| `dsh-whale-widget` | `^0.4.2` | 看板娘挂件 |
| `dshmarket` | `^1.86.1` | 插件市场 |

启用的内置/扩展 bundles：`@deepseek-ai/dsh-base`、`@deepseek-ai/dsh-web-app`、`@deepseek-ai/dsh-experimental-cot-translation-bundle` 以及上述外部插件。

## 安装与恢复

1. 安装主程序（需 Node.js + pnpm）：
   ```bash
   npm install -g @deepseek-ai/dsh
   ```
   > 注意：Arch AUR 中的 `dsh` 是 Dancer's Shell，**不是** DeepSeek Harness。

2. 部署服务、快捷方式与插件：
   ```bash
   bash ~/unix-configs/dsh/install.sh --with-plugins
   ```
   如果已有从私密备份恢复的 `~/.dsh/profiles/web/package.json`，直接跑 `bash ~/unix-configs/dsh/install.sh` 即可，不会覆盖已有清单。

3. 如需注销后后台常驻：
   ```bash
   sudo loginctl enable-linger "$USER"
   ```

## 未纳入仓库的私密项（请自行私密备份）

- `~/.dsh/.credentials.yaml`、`~/.dsh/.anonymous-user-id`（登录凭据）
- `~/.dsh/profiles/web/cordis.patch.yml`（自定义 provider `baseURL` 与模型参数）
- `~/.dsh/sessions/`、`~/.dsh/storages/`、`~/.dsh/attachments/`、`~/.dsh/ds-harness-remote/`（会话历史与工作区状态）
