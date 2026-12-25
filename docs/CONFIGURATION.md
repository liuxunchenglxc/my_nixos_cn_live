# 配置清单与取舍说明

这份清单记录当前项目实际启用的内容，以及为什么采用这些组件。目标是提供一个完整、可用、但避免同类常驻服务重复运行的中文 Wayland Live 桌面。

## 1. 系统和构建

| 组件 | 配置位置 | 作用 / 依据 |
|---|---|---|
| NixOS Flakes | `flake.nix` | 声明系统输入和两个 ISO 构建目标 |
| Nixpkgs unstable | `flake.nix` | main 每次构建重新解析上游版本；`vX.Y.Z` 版本分支使用各自保存的 `flake.lock` |
| Home Manager | `flake.nix`, `hosts/live.nix` | 把 Noctalia、终端和用户 dotfiles 纳入声明式配置 |
| NixOS 官方 Live CD 模块 | `hosts/live.nix` | 基础启动、安装工具、自动识别硬件和安装介质支持 |
| 本地源码副本 | `hosts/live.nix` | `/etc/nixos-cn-live` 可在启动后离线查看项目源文件 |
| CI | `.github/workflows/build-iso.yml` | PR 默认只做 Nix 配置验证；main/版本分支和 Tag 仍构建 ISO；手动运行可选择是否构建 ISO |

### Flake lock 与个人版本

`main` 不跟踪 `flake.lock`。每次 main、PR 或临时构建都会从 `flake.nix` 重新解析上游输入，锁文件只在本次构建中使用并作为短期 Actions Artifact 留档。

`vX.Y.Z` 版本分支保存该版本第一次构建生成的 `flake.lock`。后续构建直接复用它，并检查 Nix 是否试图改变锁文件；普通构建不会更新版本锁。推送同名 Tag 后，发布 Job 将锁文件写入同名版本分支，并在 GitHub Release 附上独立的 `flake.lock` 和包含同一锁文件的源码归档。ISO 仅作为临时 Actions Artifact，不上传到 Release。

## 2. Niri 桌面栈

| 组件 | 配置位置 | 采用理由 |
|---|---|---|
| Niri | `modules/desktop/niri.nix` | Wayland 合成器；使用滚动式平铺工作区 |
| Noctalia | `home/default.nix`, `hosts/live.nix` | Home Manager 和系统 profile 显式使用同一个锁定 Flake 包，避免从根 Nixpkgs 再安装第二个版本 |
| greetd + tuigreet | `modules/desktop/niri.nix` | Live 环境直接进入 Niri；退出后回到终端登录界面 |
| Kitty / Foot | `home/default.nix`, `modules/tools/live-tools.nix` | Home Manager 管理用户配置；可执行文件同时进入系统 profile，确保 Niri 快捷键可直接调用 |
| Thunar | `modules/tools/live-tools.nix` | 图形文件管理器 |
| FeatherPad | `modules/tools/live-tools.nix` | 轻量级 Qt 纯文本编辑器，适合快速查看和编辑普通文本及配置文件 |
| Yazi | `home/default.nix` | TUI 文件管理器 |
| xwayland-satellite | `modules/desktop/niri.nix` | 提供 Niri 的 XWayland 应用兼容 |
| xdg-desktop-portal-gtk | `modules/desktop/niri.nix` | 文件选择器等通用桌面 Portal |
| xdg-desktop-portal-gnome | `modules/desktop/niri.nix` | 截屏、屏幕共享等额外 Portal 实现 |
| Polkit GNOME Agent | `modules/desktop/niri.nix` | 通过 systemd user service 从明确的 `libexec` Store 路径启动；需要管理员授权的图形程序可弹出认证窗口 |
| GNOME Keyring | `modules/desktop/niri.nix` | Secret Service / 密钥环接口；同时为 greetd PAM 启用 hook，并显式将 Secret Portal 指向 `gnome-keyring` |
| dconf | `modules/desktop/niri.nix` | 为 Noctalia 同步 GNOME/GTK 暗色主题等桌面偏好提供后端 |
| Swaylock + Swayidle | `modules/desktop/niri.nix`, `home/niri/config.kdl` | 屏幕锁定和闲置后自动锁屏 |

Noctalia 官方 Niri 文档使用 `spawn-at-startup "noctalia"`，并给出 Launcher、Control Center、Settings、音量和亮度的 IPC 快捷键。本项目直接沿用这些公开命令。

### 为什么默认不装 Waybar / Mako / Wofi

Noctalia 已经提供面板、通知和启动器。再启动 Waybar、Mako 或另一套 Shell 会引入重复通知守护进程、重复托盘宿主或重复状态栏。若要替换 Noctalia，可以再建立一个单独 profile，而不是在默认配置中并行启动所有组件。

## 3. 中文输入和字体

| 组件 | 配置位置 | 作用 |
|---|---|---|
| zh_CN.UTF-8 + en_US.UTF-8 | `modules/core/locale.nix` | 中文 UI/英文环境兼容 |
| Fcitx5 Wayland frontend | `modules/chinese/fcitx5.nix` | 输入法守护进程和 Wayland 输入协议 |
| fcitx5-gtk | `modules/chinese/fcitx5.nix` | GTK/Fcitx5 集成 |
| Fcitx5 图形配置工具 | `modules/chinese/fcitx5.nix` | 使用 NixOS Fcitx5 模块默认集成的 `fcitx5-configtool`，用于检查输入法与 Rime 配置 |
| fcitx5-rime | `modules/chinese/fcitx5.nix` | Rime 引擎 |
| Oh My Rime | `flake.nix`, `modules/chinese/fcitx5.nix`, `home/default.nix` | 薄荷拼音 `rime_mint` 为默认全拼方案；`double_pinyin_flypy` 等 schema 作为可选方案 |
| Wanxiang 语法模型 | `modules/chinese/fcitx5.nix` | 通过固定版本的 `.gram` 文件扩展 Rime 语法；文件来自本人的发布仓库 |

| Fcitx5 profile | `home/default.nix` | 默认输入法设为 Rime，同时保留 US 键盘 |
| Noto CJK Sans/Serif | `modules/core/fonts.nix` | 中文界面和文档 |
| Noto Color Emoji | `modules/core/fonts.nix` | Emoji 字形 |
| JetBrainsMono Nerd Font | `modules/core/fonts.nix` | 终端和图标字形 |

### 输入法环境变量

- `XMODIFIERS=@im=fcitx`：X11/XWayland 应用的输入法兼容。
- `QT_IM_MODULES=wayland;fcitx`：较新的 Qt 版本优先 Wayland text-input，再回退 Fcitx。
- `SDL_IM_MODULE=fcitx`：SDL 应用。
- `GLFW_IM_MODULE=ibus`：部分 GLFW 程序的兼容入口。
- `ELECTRON_OZONE_PLATFORM_HINT=auto`、`NIXOS_OZONE_WL=1`：Electron/Chromium 的 Wayland 选择提示。

本项目不全局设置 `GTK_IM_MODULE=fcitx`。GTK 的原生 Wayland text-input 支持应优先使用；对特定旧应用若仍无法输入，再单独为该应用设置兼容变量或启动参数。Niri 不支持 text-input-v1；部分 Electron/Chromium 程序可能还需要 `--wayland-text-input-version=3`，应按具体应用单独包装，不宜对所有应用盲目追加参数。

Rime schema 区分如下：

- `rime_mint`：薄荷拼音全拼，当前 `oh-my-rime` 锁定版本的默认方案。
- `double_pinyin_flypy`：薄荷方案提供的小鹤双拼，可在 Fcitx5 方案切换中选择。
- 小鹤音形：不是小鹤双拼的别名；若需要完整形码/辅码输入，应单独集成其 schema、词库和所需脚本。本项目默认不宣称包含该方案。

当前 `modules/core/base.nix` 设置 `nixpkgs.config.allowUnfree = true`，因此 Nixpkgs 的非自由软件检查是全局放行，而不是按包名精确筛选。ROG 版的 NVIDIA 驱动以及 WPS、微信、Steam 等软件按各自上游/软件包许可使用；真实的第三方来源清单见 `docs/THIRD-PARTY-NOTICES.md`。

## 4. 网络、音频和外设

| 组件 | 配置位置 | 作用 |
|---|---|---|
| NetworkManager | `modules/core/base.nix` | 有线/Wi-Fi 统一网络管理 |
| Clash Mi | `modules/network/proxy.nix` | 使用固定版本 AppImage 包装；默认不自动启动，不启用 TUN |
| MirrorZ/CERNET + USTC | `flake.nix`, `modules/core/base.nix` | Nix Binary Cache 加速 |
| cache.nixos.org | 同上 | 官方缓存回退 |
| Noctalia Cachix | 同上 | 复用 Noctalia 官方预构建包 |
| PipeWire + WirePlumber | `modules/desktop/audio-bluetooth.nix` | 音频服务和会话管理；启用 rtkit 以支持实时音频调度 |
| PulseAudio compatibility | 同上 | 兼容 PulseAudio 客户端 |
| BlueZ + Blueman Manager | 同上 | BlueZ 服务由系统启用；Blueman 仅作为备用独立管理器，不启动重复托盘 Applet；Noctalia 提供主桌面侧蓝牙控制 |
| UPower | 同上 | 电池状态接口 |
| power-profiles-daemon | 同上 | 通用镜像电源模式；ROG 镜像关闭，改由 asusd 管理平台策略 |
| UDisks2 + GVFS | 同上 | 可移动磁盘挂载和桌面文件访问 |

代理配置不包含任何用户订阅、服务器地址、认证信息或 API token。导入订阅应在 Live 会话里由使用者完成。

## 5. Live 维护和诊断工具

| 用途 | 包 |
|---|---|
| 浏览器 | Firefox |
| 文件、压缩、媒体 | Thunar、Thunar Archive Plugin、File Roller、MPV、imv |
| 桌面辅助 | GNOME Calculator、wdisplays（通过 wlr-output-management 调整当前显示布局） |
| 分区和磁盘 | GParted、GNOME Disks、parted、gptfdisk |
| 文件系统 | e2fsprogs、dosfstools、btrfs-progs、exfatprogs、ntfs3g |
| 存储管理 | cryptsetup、lvm2、mdadm |
| SSD/NVMe | smartmontools、nvme-cli |
| 硬件识别 | pciutils、usbutils、lshw、dmidecode、lm_sensors |
| Wayland 截图/剪贴板 | grim、slurp、wl-clipboard；剪贴板历史由 Noctalia 原生提供 |
| 开发和诊断 | Git、Neovim、curl、wget、jq、btop、fastfetch、fzf、ripgrep、fd、bat、eza、Yazi |

## 6. ASUS / ROG 变体

`iso-rog` 启用 `services.asusd.enable`、`programs.rog-control-center.enable` 和 `asusctl`，并停用 power-profiles-daemon。参考 asusctl 官方 NixOS 指南：asusd 自己管理 ACPI `platform_profile` 和 CPU EPP，不应让另一个电源配置 daemon 同时写入。

Generic 与 ROG 两个变体当前都使用 `pkgs.linuxPackages_latest`。main 每次构建选取当次解析到的 Nixpkgs 修订；`vX.Y.Z` 版本分支则使用其固定的 Flake lock。ROG 版显式加载主线 `asus-armoury`，安装 NVIDIA 稳定驱动和开源内核模块，但不启用 PRIME Offload/Sync。实际设备必须先读取 `lspci -nn`，再根据显示连接拓扑和 NixOS 官方 NVIDIA 文档填写 PCI Bus ID；不应根据“RTX 4060 Laptop”这个商品名推断 Bus ID。通用版不安装 NVIDIA 专有驱动。

## 7. 刻意不放入默认镜像的东西

- 完整 KDE/GNOME 桌面：与 Niri 桌面栈重复，增加 ISO 体积。
- Waybar、Mako、Wofi：Noctalia 已经覆盖相同职责。
- CUDA、Docker：面向日常安装后的主机，不属于默认 Live 维护环境的基础需求。
- NVIDIA PRIME Offload / Sync：必须按目标笔记本 PCI 拓扑配置；ROG 版已预装稳定驱动。
- 个人代理订阅和密钥：绝不写进公开仓库和公开构建产物。
- 自动分区/一键安装器：当前镜像是可用桌面型 Live 环境，不会自动格式化硬盘。


## ROG image, NVIDIA, Armoury, and ZFS

Both variants currently use `pkgs.linuxPackages_latest` from the locked Nixpkgs revision. The kernel series therefore changes only when the lock file is intentionally updated; it is not separately pinned to Linux 7.3. The in-tree `asus-armoury` module is explicitly loaded by the ROG module.

The ROG image enables the proprietary NVIDIA stable driver with the open kernel module. The package is selected from `config.boot.kernelPackages.nvidiaPackages.stable`, so it is built against the same kernel package set. PRIME Offload/Sync is deliberately left unconfigured until the actual laptop's PCI Bus IDs are measured.

`modules/core/base.nix` disables the ZFS filesystem for both variants with `lib.mkForce false`; this is not an ROG-only difference. Other filesystem support is inherited from the selected NixOS installation profile and package set. See `docs/ROG-HARDWARE.md`.
