# 配置清单与取舍说明

这份清单记录当前项目实际启用的内容，以及为什么采用这些组件。目标是提供一个完整、可用、但避免同类常驻服务重复运行的中文 Wayland Live 桌面。

## 1. 系统和构建

| 组件 | 配置位置 | 作用 / 依据 |
|---|---|---|
| NixOS Flakes | `flake.nix` | 锁定输入、导出两个 ISO 构建目标 |
| Nixpkgs unstable | `flake.nix` | Niri、Noctalia 和新桌面组件跟进较快；用 `flake.lock` 固定每次构建版本 |
| Home Manager | `flake.nix`, `hosts/live.nix` | 把 Noctalia、终端和用户 dotfiles 纳入声明式配置 |
| NixOS 官方 Live CD 模块 | `hosts/live.nix` | 基础启动、安装工具、自动识别硬件和安装介质支持 |
| Linux 7.3.y | `modules/core/base.nix` | 两种镜像统一固定内核系列；避免 latest 别名未来跳转到 7.4 |
| ZFS 禁用 | `modules/core/base.nix` | 当前 OpenZFS 与 7.3 内核支持范围不匹配；保留其他文件系统 |
| 本地源码副本 | `hosts/live.nix` | `/etc/nixos-cn-live` 可在启动后离线查看项目源文件 |
| CI | `.github/workflows/build-iso.yml` | Actions 获取 Flake 输入、验证、构建、上传 ISO、校验和与 lock 文件 |

## 2. Niri 桌面栈

| 组件 | 配置位置 | 采用理由 |
|---|---|---|
| Niri | `modules/desktop/niri.nix` | Wayland 合成器；使用滚动式平铺工作区 |
| Noctalia | `home/default.nix`, `hosts/live.nix` | Home Manager 管理设置；同一 Flake 包同时进入系统 profile，确保 Niri 的启动项和 IPC 命令在无登录 Shell 的会话里也能找到 |
| greetd + tuigreet | `modules/desktop/niri.nix` | Live 环境直接进入 Niri；退出后回到终端登录界面 |
| Kitty / Foot | `home/default.nix`, `modules/tools/live-tools.nix` | Home Manager 管理用户配置；可执行文件同时进入系统 profile，确保 Niri 快捷键可直接调用 |
| Thunar | `modules/tools/live-tools.nix` | 图形文件管理器 |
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
| Fcitx5 图形配置工具 | NixOS `i18n.inputMethod` 模块提供的 `qt6Packages.fcitx5-with-addons` | 当前 Nixpkgs 的 Fcitx5 模块默认将 Qt 6 配置工具集成进 `fcitx5-with-addons`；不再单独引用已移除的旧属性名 |
| fcitx5-rime | `modules/chinese/fcitx5.nix` | Rime 引擎 |
| Rime Ice | `modules/chinese/fcitx5.nix`, `home/default.nix` | 雾凇全拼为默认方案；小鹤双拼作为可切换方案 |
| 中文维基数据包 | `modules/chinese/fcitx5.nix` | 扩展中文词条；采用 FDL 1.3+ / CC-BY-SA 4.0 授权 |
| 萌娘百科数据包 | `modules/chinese/fcitx5.nix` | 词条数据受 CC BY-NC-SA 3.0 约束；只对 `rime-moegirl` 单包放行 Nixpkgs unfree 检查 |
| Fcitx5 profile | `home/default.nix` | 默认输入法设为 Rime，同时保留 US 键盘；Niri 会话启动时以 `fcitx5 -d` 启动守护进程 |
| Rime data + schemas | `modules/chinese/fcitx5.nix` | 显式把基础 Rime 数据与 Rime Ice/附加词库编进镜像 |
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

- `rime_ice`：雾凇拼音全拼，本项目默认使用。
- `double_pinyin_flypy`：雾凇拼音提供的小鹤双拼，可在 Fcitx5 方案切换中选择。
- 小鹤音形：不是小鹤双拼的别名；若需要完整形码/辅码输入，应单独集成其 schema、词库和所需脚本。本项目默认不宣称包含该方案。

本项目包含 `rime-moegirl`。在当前锁定的 Nixpkgs 中，该包元数据同时声明 MIT（打包/转换工具）和 CC BY-NC-SA 3.0（萌娘百科词条数据），因此 Nixpkgs 将它标记为 unfree。项目在 `modules/chinese/fcitx5.nix` 中使用 `nixpkgs.config.allowUnfreePredicate` 仅放行 `rime-moegirl`，没有全局开启 `allowUnfree`。请遵守署名、非商业和相同方式共享条件；该词库不得用于商业发行。完整说明见 `docs/THIRD-PARTY-NOTICES.md`。

## 4. 网络、音频和外设

| 组件 | 配置位置 | 作用 |
|---|---|---|
| NetworkManager | `modules/core/base.nix` | 有线/Wi-Fi 统一网络管理 |
| Clash Verge Rev | `modules/network/proxy.nix` | 预装代理 GUI；默认不自动启动，不启用 TUN |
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
| 文件、压缩、媒体 | Thunar、Thunar Archive Plugin、File Roller、MPV、imv、GNOME Calculator |
| 显示器 | Niri Display Settings；通过 Niri IPC 预览并设置分辨率、刷新率、缩放、旋转和多屏位置，确认后安全写入 Niri KDL 配置 |
| MPV | `home/mpv/`、`home/default.nix`；中文右键菜单、窗口/全屏固定字号；`quit` 与 `idle=no` 防止留下空闲实例 |
| 分区和磁盘 | GParted、GNOME Disks、parted、gptfdisk |
| 文件系统 | e2fsprogs、dosfstools、btrfs-progs、exfatprogs、ntfs3g |
| 存储管理 | cryptsetup、lvm2、mdadm |
| SSD/NVMe | smartmontools、nvme-cli |
| 硬件识别 | pciutils、usbutils、lshw、dmidecode、lm_sensors |
| Wayland 截图/剪贴板 | grim、slurp、wl-clipboard、cliphist；Niri 会话启动文本和图片剪贴板监听 |
| 开发和诊断 | Git、Neovim、curl、wget、jq、btop、fastfetch、fzf、ripgrep、fd、bat、eza、Yazi |

## 6. ASUS / ROG 变体

`iso-rog` 启用 `asusd`、ROG Control Center、Linux 7.3 内核内的 `asus-armoury` 模块，以及与当前 kernelPackages 匹配的 NVIDIA 稳定版驱动/开源内核模块。ROG Control Center 的 UI dGPU 提示开关 `notifications.enabled` 被关闭；ROG Control Center 本身仍保留，Noctalia 的桌面通知不受影响。power-profiles-daemon 同时被停用，避免与 asusd 管理相同的 ACPI 平台电源接口。

NVIDIA 驱动包已安装，但 PRIME Offload/Sync、独显直连和 BIOS MUX 未预设。实际设备必须先读取 `lspci -nn`，根据显示连接拓扑填写 PCI Bus ID；不应根据“RTX 4060 Laptop”这个商品名推断 Bus ID。

## 7. 刻意不放入默认镜像的东西

- 完整 KDE/GNOME 桌面：与 Niri 桌面栈重复，增加 ISO 体积。
- Waybar、Mako、Wofi：Noctalia 已经覆盖相同职责。
- Steam、CUDA、Docker：面向日常安装后的主机，不属于通用 Live 维护环境的基础需求。
- PRIME Offload/Sync 与独显直连：必须按目标笔记本 PCI 拓扑配置；ROG 版已预装 NVIDIA 驱动。
- 个人代理订阅和密钥：绝不写进公开仓库和公开构建产物。
- 自动分区/一键安装器：当前镜像是可用桌面型 Live 环境，不会自动格式化硬盘。


## Linux 7.3 kernel and filesystem support

Both ISO variants use `pkgs.linuxPackages_7_3`. `boot.kernelPackages` also selects matching kernel-bound packages such as NVIDIA modules, so the ROG image does not mix driver and kernel package sets. Linux 7.3 does not match the current OpenZFS support range; the configuration disables only ZFS while retaining the other install-media filesystem support. A future kernel-family migration must re-check ASUS Armoury and NVIDIA compatibility.
