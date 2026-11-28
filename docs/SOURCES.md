# 实现依据与上游参考

本项目尽量直接采用上游公开文档和现有配置仓库中可核对的写法。以下参考用于说明每个选择的依据；并非把某个用户仓库整体复制过来。

## NixOS Live ISO 与 Flakes

- [NixOS Wiki — Creating a NixOS live CD](https://wiki.nixos.org/wiki/Creating_a_NixOS_live_CD/en)：使用 `installation-cd-minimal.nix`、`channel.nix`，通过 `system.build.isoImage` 构建并在 `result/iso/` 取回 ISO。
- [nix.dev — Building a bootable ISO image](https://nix.dev/tutorials/nixos/building-bootable-iso-image)：Flake / ISO 的构建过程与输出路径。

## Niri、桌面 Portal 和 Noctalia

- [NixOS Wiki — Niri](https://wiki.nixos.org/wiki/Niri)：`programs.niri.enable`、greetd、Polkit、Secret Service、Swaylock/Swayidle、XWayland 等配套组件。
- [Niri Wiki — Important Software](https://github.com/niri-wm/niri/wiki/Important-Software)：Niri 并不是完整桌面，列出常见通知、启动器、锁屏、Portal、Secret Service 和 XWayland 配套；当前配置显式指定 GTK 文件选择器和 `gnome-keyring` Secret Portal。
- [NixOS Wiki — Niri](https://wiki.nixos.org/wiki/Niri)：包括 greetd 示例、Niri 会话环境与 `niri validate` 构建时校验示例。
- [Nixpkgs — greetd module](https://github.com/NixOS/nixpkgs/blob/nixos-unstable/nixos/modules/services/display-managers/greetd.nix)：`useTextGreeter` 负责把 stdin/stdout/tty1 配置交给 tuigreet 这类文本 greeter；Live 会话通过 greetd 进入，因此密钥环 PAM hook 也显式应用于 `greetd` 服务。
- [Niri default config](https://github.com/niri-wm/niri/blob/main/resources/default-config.kdl)：Niri 配置语法参考。
- [Noctalia — NixOS setup](https://docs.noctalia.dev/noctalia/getting-started/nixos/)：官方 Home Manager / NixOS 模块、Cachix 缓存配置、推荐的 `cachix` 分支，以及不要对 Noctalia nixpkgs 输入使用 `follows` 的说明。
- [Noctalia — Niri integration](https://docs.noctalia.dev/noctalia/compositor-settings/niri/)：`spawn-at-startup "noctalia"`、圆角窗口规则、Noctalia IPC 启动器/控制中心/音量/亮度快捷键。

## Fcitx5 / Rime

- [NixOS Wiki — Fcitx5](https://wiki.nixos.org/wiki/Fcitx5)：NixOS `i18n.inputMethod` 配置、Wayland 输入法说明，以及 Fcitx5 add-on 管理注意事项；示例区分 GTK 前端与 Wayland frontend。
- [Yinr/dotfiles — Fcitx5 profile](https://github.com/Yinr/dotfiles/blob/master/config/fcitx5/profile)：真实 Fcitx5 `profile` 文件的 Group/Items/GroupOrder 格式参考。
- [Nixpkgs — Fcitx5 NixOS module](https://github.com/NixOS/nixpkgs/blob/master/nixos/modules/i18n/input-method/fcitx5.nix)：当前模块支持 `fcitx5-rime.override { rimeDataPkgs = [...] ; }`，Rime 数据包通过该选项选择；Wayland frontend 开启时不应强制覆盖 GTK 的原生 Wayland 输入路径。
- [MiyakoMeow/nixos-config — fcitx5.nix](https://github.com/MiyakoMeow/nixos-config/blob/main/modules-desktop/fcitx5.nix)：Rime Ice / 萌娘百科 / 中文维基数据包的 `fcitx5-rime.override { rimeDataPkgs = [...] }` 示例，以及 Wayland 环境变量。**注意：该仓库已于 2026-06-10 归档；只将其作为可核对的配置示例，不把它当作活跃维护项目。**
- [Nixpkgs — Rime package definitions](https://github.com/NixOS/nixpkgs/tree/master/pkgs/by-name/ri)：Rime Ice、中文维基和萌娘百科词库由 Nixpkgs 打包；项目单独对 `rime-moegirl` 放行 unfree 检查，具体词库授权以当前 Nixpkgs 包元数据和上游词库许可证为准。
- [iDvel/rime-ice — default.yaml](https://github.com/iDvel/rime-ice/blob/main/default.yaml)：当前雾凇拼音的 schema 列表，包含全拼 `rime_ice` 与小鹤双拼 `double_pinyin_flypy`。
- [iDvel/rime-ice — double_pinyin_flypy.schema.yaml](https://github.com/iDvel/rime-ice/blob/main/double_pinyin_flypy.schema.yaml)：小鹤双拼 schema 的标识和实现；它是双拼，不是完整“小鹤音形”。
- [Glomzzz/nixos-config](https://github.com/Glomzzz/nixos-config)：可参考现代 Niri/Wayland 下 Fcitx5 的启动管理和环境变量处理。需要按当前仓库具体分支核验；该项目的 IME 方案可能随版本变化。

## 中文社区配置样本

- [NixOS-CN/NixOS-CN-telegram](https://github.com/NixOS-CN/NixOS-CN-telegram)：中文用户配置索引。
- [lihaoze123/nixos-config](https://github.com/lihaoze123/nixos-config)：当前仓库 README 展示的是模块化 NixOS + Home Manager、多主机 profile、Disko 和独立 installer ISO；本项目借鉴其“安装介质与日常主机配置分离”的思路，不把它当作 Niri/Noctalia 配置来源。
- [niii-san/nixos-config](https://github.com/niii-san/nixos-config)：明确采用 Niri + Noctalia、Flakes + Home Manager、Foot、Fish/Starship、PipeWire、XWayland satellite；可直接核对这套桌面栈的实际组织。
- [Glomzzz/nixos-config](https://github.com/Glomzzz/nixos-config)：模块化 Home Manager / NixOS 配置，含 Zephyrus 专用硬件目录、Cachix、测试与检查命令；适合参考笔记本配置分层。仓库 README 并不保证每个当前分支的输入法设置与本项目相同。
- [ryan4yin/nix-config](https://github.com/ryan4yin/nix-config)：多主机、NixOS + macOS + Home Manager 配置；当前主线包括 Niri 和 Noctalia，也有 homelab 与安装器目录。
- [xddxdd/nixos-config](https://github.com/xddxdd/nixos-config)：多主机、NixOS 模块、Home Manager、Nixpkgs patching、root-on-tmpfs、SOPS 和自定义 flake modules 的架构参考。

## 国内缓存与代理

- [MirrorZ — Nix Channels](https://help.mirror.nju.edu.cn/nix-channels/)：Nixpkgs binary cache 和 channel 镜像配置说明。
- [USTC — Nix Channels mirror](https://mirrors.ustc.edu.cn/nix-channels/)：USTC Nix mirror 入口。
- [Nixpkgs — Clash Verge module](https://github.com/NixOS/nixpkgs/blob/nixos-unstable/nixos/modules/programs/clash-verge.nix)：核对 `enable`、`autoStart`、`tunMode`、`serviceMode` 等当前模块选项及其副作用。

## ASUS / ROG

- [asusctl — NixOS installation guide](https://opengamingcollective.github.io/asusctl/distributions/nixos.html)：`services.asusd.enable = true;` 和 asusd 与 power-profiles-daemon 不应同时管理 platform profile/EPP 的注意事项；当前完整支持指南建议 Linux 6.19+，尤其是 `asus-armoury`/TDP 功能。
- [Linux on ASUS — FAQ](https://asus-linux.org/faq/)：传统键盘/电源接口的历史最低版本要求，以及独立自定义风扇曲线仅支持 Ryzen ROG 笔记本的限制。
- [NixOS Manual — Linux Kernel](https://nixos.org/manual/nixos/unstable/index.html#sec-kernel-config)：`boot.kernelPackages` 不仅选择内核，也同步选择与内核版本相关的包（例如 NVIDIA 驱动）。
- [Nixpkgs — kernel package aliases](https://github.com/NixOS/nixpkgs/blob/master/pkgs/top-level/aliases.nix)：`linuxPackages_7_3` 指向 Linux 7.3 系列；项目显式指定系列，而不是使用会向未来内核系列滚动的 `linuxPackages_latest`。
- [OpenZFS 2.4.4 release notes](https://github.com/openzfs/zfs/releases/tag/zfs-2.4.4)：官方支持的 Linux 内核范围止于 7.2。
- [OpenZFS issue #19032](https://github.com/openzfs/zfs/issues/19032)：跟踪 2.4.4 与 Linux 7.3 内核 API 变更导致的构建问题；即使上游已有 backport 测试，也不代表当前 Nixpkgs 包已发布兼容补丁。
- [NixOS Wiki — NVIDIA](https://wiki.nixos.org/wiki/NVIDIA)：驱动包应从 `config.boot.kernelPackages.nvidiaPackages` 选择；RTX 40 系列使用 open kernel module。
- [Niri Display Settings](https://github.com/SHORiN-KiWATA/niri-display-settings)：Niri 原生显示设置界面；通过 `niri msg outputs` 获取输出状态，以 `niri msg output` 进行临时预览，确认后备份、运行 `niri validate` 并安全修改 KDL 配置。上游采用 MIT License。
- [MPV — Context menu script](https://mpv.io/manual/master/#context-menu)：`context_menu.conf` 里的 `font_size`、`padding_x/y`、`scale_with_window` 等选项以及 `menu.conf` 自定义菜单格式。
- [MPV upstream menu.conf](https://github.com/mpv-player/mpv/blob/master/etc/menu.conf)：Tab 分隔的菜单项、子菜单缩进及内置命令参考。
- [ROG Control Center dGPU notification toggle](https://github.com/OpenGamingCollective/asusctl/blob/main/rog-control-center/src/ui/mod.rs)：App Settings 的 `Enable dGPU Notifications` 回调将 `notifications.enabled` 写入 `~/.config/rog/rog-control-center.cfg`；本项目把该项设为 `false`，保留控制中心其他功能。
- [Nixpkgs — ROG Control Center module](https://github.com/NixOS/nixpkgs/blob/master/nixos/modules/programs/rog-control-center.nix)：`programs.rog-control-center.enable` 安装控制中心；默认不自动启动。
- [Linux kernel — ASUS WMI / Armoury Kconfig](https://github.com/torvalds/linux/blob/master/drivers/platform/x86/Kconfig)：`ASUS_ARMOURY` 是依赖 `ASUS_WMI` 的内核模块，模块名为 `asus-armoury`。

## 配置原则

1. 官方 NixOS Wiki / 上游项目文档优先于博客摘录。
2. 个人配置仓库用于核对真实用法，不把仓库的每个选择都当成通用最佳实践。
3. 中文输入法不全局强制 `GTK_IM_MODULE=fcitx`，优先保留 GTK/Wayland 原生 text-input 路径；针对 Electron 程序逐个处理 text-input 参数。
4. 雾凇全拼作为默认输入方案，小鹤双拼作为可选方案；不将其错误标注为小鹤音形。
5. `rime-moegirl` 仅单包放行，并明确记录 CC BY-NC-SA 3.0 的署名、非商业和相同方式共享要求。
6. Noctalia 已提供面板、启动器和通知，不在默认配置中再叠加 Waybar/Mako 等重复常驻组件。
7. ROG 版预装 NVIDIA 稳定驱动，但 PRIME PCI Bus ID 与机型相关，不凭型号猜测。
8. 显示器使用 Niri 原生 `niri-display-settings`；通过 Niri IPC 预览变更，确认后经 `niri validate` 持久化到 KDL 配置。

## Build validation

- Niri configuration syntax is checked in CI with `niri validate --config`, following the NixOS Wiki's Niri/Home Manager example.
- GitHub Actions uses `cachix/install-nix-action`, then evaluates the selected NixOS configuration and builds the Flake ISO output.
