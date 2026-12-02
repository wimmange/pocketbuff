# Pocketbuff

**把 Freebuff CLI 在 Android 上装好、配好、以后也不用管。**

一条命令安装，一条命令修复，更新之后不会再失效。

```bash
pkg install curl
curl -fsSL https://raw.githubusercontent.com/wimmange/pocketbuff/main/install.sh | bash
```

之后在 Termux 里进入任意项目，运行 `freebuff` 即可。

[![License: Apache 2.0](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)
[![Platform: Termux](https://img.shields.io/badge/platform-Termux%20%2F%20Android-3ddc84.svg)](docs/install.md)
[![Status: v0.1.0](https://img.shields.io/badge/status-v0.1.0-orange.svg)](CHANGELOG.md)

> **非官方项目。** Pocketbuff 是社区维护的 [Freebuff CLI](https://freebuff.com/cli) 安装与维护工具，
> 与 Freebuff, Inc. 没有隶属、背书或支持关系。Freebuff 靠广告免费提供，本项目
> 不屏蔽广告、不合并账号、不转售其服务。

---

## 为什么做这个

Freebuff CLI 是一个 glibc 编译的二进制，套在只面向桌面系统的 npm 包里。Android
不在支持列表里，于是想在 Termux 上跑起来要依次解决五个问题：

1. `package.json` 的 `os` 字段不接受 `android`（`EBADPLATFORM`）；
2. 平台映射表里没有 `android-arm64`；
3. 二进制的解释器要改成 glibc 的 `ld.so`；
4. Termux 的 glibc 把 `libc.so` 之类的文件发成了 ASCII 链接脚本，`dlopen` 会报 `invalid ELF header`；
5. Android 11+ 禁止读取 `/proc/stat`，libuv 取 CPU 信息时直接崩溃。

这些修法网上都有。真正缺的是**修好之后怎么保持住**：Freebuff 自动更新会把打过
补丁的二进制换成新的，安装就悄悄失效了，只能手动重来一遍。

Pocketbuff 补的就是这一环 —— 启动器自己会发现二进制变了，并在启动前重新打补丁。

## 具体做了什么

| 问题 | 你会看到的报错 | Pocketbuff 的处理 |
|---|---|---|
| npm 拒绝 android | `EBADPLATFORM` | 对打包后的 tarball 打补丁再本地安装 |
| 没有 android-arm64 | `Unsupported platform` | 往平台表里加映射 |
| 二进制是 glibc 链接的 | `not executable` / loader 报错 | 用 `patchelf` 改解释器 |
| `.so` 是链接脚本 | `invalid ELF header` | 转成指向真实库文件的软链接 |
| Android 11+ 禁 `/proc/stat` | `Failed to get CPU information` | 启动器用 `proot` 喂一份合成文件 |
| `LD_*` 环境污染 | 各种 `cannot open shared object` | 启动前清空 `LD_*` |
| **更新冲掉补丁** | 今天能用，明天不能用 | **启动器检测到二进制变化后自动重打** |

## 常用命令

```bash
freebuff                  # CLI 本体（经由 Pocketbuff 启动）
pocketbuff doctor         # 体检，每个问题都给出修复提示
pocketbuff doctor --fix   # 体检并修复
pocketbuff repair         # 重新打 Android 补丁
pocketbuff upgrade        # 升级 Freebuff，补丁自动重打
pocketbuff uninstall      # 卸载，保留项目和登录状态
```

## 环境要求

- Termux 请从 **[F-Droid](https://f-droid.org/packages/com.termux/)** 安装（应用商店那版太旧，装包会失败）。
- Android 8 及以上，`arm64-v8a` 或 `armeabi-v7a`。
- 预留约 400 MB：glibc 和 Node 约 250 MB，runner 约 125 MB。
- 不需要 root，不需要 Magisk，Termux 目录和家目录之外不改任何东西。

## 本项目明确不做的事

- **不屏蔽广告、不绕过时长限制。** Freebuff 靠广告支撑，按账号计小时数。改了也
  没用，而且违反其服务条款，代价是封号。
- **不共享账号。** 一人一号。"一个账号铺一批测试机"这种做法不行，也不该做。
- **不支持 iPad / iSH。** iSH 是 32 位 x86 模拟，而 runner 是 64 位 ARM 程序，
  没有可行路径，所以不在路线图里。
- **不重写 TUI。** 界面属于上游。Pocketbuff 优化的是它周围的终端（附加按键、字号、
  分屏），见 [docs/touch.md](docs/touch.md)。

## 当前状态

`v0.1.0`。安装流程已经全自动，脚本通过 CI 的静态检查和试运行，但**尚未在真机上
从本仓库完整验证过一遍** —— Android 相关的修法沿自
[Hope2333/freebuff-termux](https://github.com/Hope2333/freebuff-termux)（其文档称在
Android 11+ 上通过）。你如果装了，欢迎[登记你的机型](docs/devices.md)，这张表现在
是这个仓库最有价值的东西。

## 文档

| | |
|---|---|
| [docs/install.md](docs/install.md) | 分步安装，含手动安装方法 |
| [docs/updating.md](docs/updating.md) | 更新机制，与旧做法对比 |
| [docs/touch.md](docs/touch.md) | 手机键盘下怎么用得顺手 |
| [docs/troubleshooting.md](docs/troubleshooting.md) | 已知报错与对应修复 |
| [docs/devices.md](docs/devices.md) | 机型与 Android 版本登记表 |
| [docs/faq.md](docs/faq.md) | 账号、授权、"安全吗" |

## 致谢

- [CodebuffAI/freebuff](https://github.com/CodebuffAI/freebuff) —— CLI、agents 与 SDK（Apache-2.0）。
- [Hope2333/freebuff-termux](https://github.com/Hope2333/freebuff-termux) —— 最早的 Termux 适配，
  `/proc/stat` 与 `patchelf` 的思路来源。
- [termux/proot](https://github.com/termux/proot) —— 免 root 的路径重定向。

完整署名见 [NOTICE](NOTICE)。

## 许可证

Apache-2.0，条款见 [LICENSE](LICENSE)，署名见 [NOTICE](NOTICE) 与 [COPYRIGHT](COPYRIGHT)。

---

© 2026 Wim Mangé。Freebuff 是 Freebuff, Inc. 的商标，本项目为社区非官方项目。
