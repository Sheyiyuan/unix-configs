# 国内镜像源

本目录集中维护常用开发工具的国内镜像配置，并提供一键应用脚本。

## 已覆盖

| 工具 | 配置文件 | 镜像 |
| --- | --- | --- |
| pacman（Arch） | `/etc/pacman.d/mirrorlist` | 中科大 / 清华 / 阿里 / 上交 / 北外 / 南大 |
| ArchLinuxCN | `/etc/pacman.conf` | 中科大 / 清华 / 官方 |
| npm / pnpm | `~/.npmrc` | `registry.npmmirror.com` |
| Go | `~/.config/go/env` | `goproxy.cn` |
| Rust / Cargo | `~/.cargo/config.toml` | `rsproxy.cn`（sparse） |
| Rustup | 环境变量 | `rsproxy.cn` |
| Maven | `~/.m2/settings.xml` | 阿里云 public |
| Gradle | `~/.gradle/init.gradle` | 阿里云 public / google / gradle-plugin |
| pip | `~/.config/pip/pip.conf` | 清华 PyPI |
| Dart / Flutter | 环境变量 | `pub.flutter-io.cn` |

## 一键应用

```bash
bash ~/unix-configs/mirrors/apply.sh
```

脚本会：

1. 备份已有配置到 `~/.local/state/unix-configs/mirrors-<时间戳>/`；
2. 写入 Arch / ArchLinuxCN 镜像（需要 sudo）；
3. 复制其余用户级配置到 `$HOME`；
4. **保留** `~/.npmrc` 中原有的 npmjs `_authToken`，只替换 registry；
5. 打印当前生效的 registry / GOPROXY 等。

## 说明

- 镜像都是可选项，网络正常时也可以按需删除对应配置。
- npm 发布到官方仓库时请显式指定：

  ```bash
  npm publish --registry=https://registry.npmjs.org/
  ```

- 部分工具（Maven、Gradle、Dart、pip）本机可能尚未安装，配置会提前写好，
  安装后即可生效。
- `apply.sh` 只修改镜像相关配置，不会覆盖其他自定义设置。
