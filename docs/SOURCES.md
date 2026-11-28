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

- [NixOS Wiki — Fcitx5](https://wiki.nixos.org/wiki/Fcitx5)：NixOS `i18n.inputMethod` 配置、Wayland 输入法说明，以及 Fcitx5 add-on 管理注意事项；文档指出图形配置工具由 Fcitx5 模块集成。
- [Yinr/dotfiles — Fcitx5 profile](https://github.com/Yinr/dotfiles/blob/master/config/fcitx5/profile)：真实 Fcitx5 `profile` 文件的 Group/Items/GroupOrder 格式参考。
- [Nixpkgs — Fcitx5 NixOS module（构建日志对应的 commit）](https://github.com/NixOS/nixpkgs/blob/2786a2a72088ecf32aea5b3ec52099e6a7cff78f/nixos/modules/i18n/input-method/fcitx5.nix)：确认该版本模块使用 `pkgs.qt6Packages.fcitx5-with-addons`，并支持 `fcitx5-rime.override { rimeDataPkgs = [...] ; }`。
- [Nixpkgs — Fcitx5 with-addons wrapper（同一 commit）](https://github.com/NixOS/nixpkgs/blob/2786a2a72088ecf32aea5b3ec52099e6a7cff78f/pkgs/tools/inputmethods/fcitx5/with-addons.nix)：`withConfigtool` 默认值为 `true`，因此图形配置工具已随模块生成的 `fcitx5-with-addons` 一并安装；无需再把旧的 `pkgs.fcitx5-configtool` 添加到系统包列表。
- [MiyakoMeow/nixos-config — fcitx5.nix](https://github.com/MiyakoMeow/nixos-config/blob/main/modules-desktop/fcitx5.nix)：Rime Ice / 萌娘百科 / 中文维基数据包的 `fcitx5-rime.override { rimeDataPkgs = [...] }` 示例，以及 Wayland 环境变量。**注意：该仓库已于 2026-06-10 归档；只将其作为可核对的配置示例，不把它当作活跃维护项目。**
- [Nixpkgs — rime-ice package (pinned build commit)](https://github.com/NixOS/nixpkgs/blob/2786a2a72088ecf32aea5b3ec52099e6a7cff78f/pkgs/by-name/ri/rime-ice/package.nix)：该版本标注 GPL-3.0-only。
- [Nixpkgs — rime-zhwiki package (pinned build commit)](https://github.com/NixOS/nixpkgs/blob/2786a2a72088ecf32aea5b3ec52099e6a7cff78f/pkgs/by-name/ri/rime-zhwiki/package.nix)：该版本标注 FDL-1.3+ 与 CC-BY-SA-4.0。
- [Nixpkgs — rime-moegirl package (pinned build commit)](https://github.com/NixOS/nixpkgs/blob/2786a2a72088ecf32aea5b3ec52099e6a7cff78f/pkgs/by-name/ri/rime-moegirl/package.nix)：该版本的包元数据声明 MIT（打包工具）与 CC BY-NC-SA 3.0（萌娘百科数据）。非商业与相同方式共享条件使 Nixpkgs 将该包识别为 unfree。本项目接受该限制，并通过 `allowUnfreePredicate` 精确放行 `rime-moegirl`；ROG 版另对专有驱动包 `nvidia-x11` 单独放行，不全局允许所有 unfree 包。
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

- [asusctl — NixOS installation guide](https://opengamingcollective.github.io/asusctl/distributions/nixos.html)：`services.asusd.enable = true;` 与 `power-profiles-daemon` 不应同时管理 platform profile/EPP；当前指南推荐 Linux 6.19+。
- [Linux 7.3 kernel package set in Nixpkgs](https://github.com/NixOS/nixpkgs/blob/master/pkgs/top-level/linux-kernels.nix)：核对 `linuxPackages_7_3` 与维护中的 Linux 7.3 内核系列。
- [NixOS NVIDIA module](https://github.com/NixOS/nixpkgs/blob/master/nixos/modules/hardware/video/nvidia.nix)：驱动包应从 `config.boot.kernelPackages.nvidiaPackages` 中选取，以匹配所选内核；RTX 40 系列使用 NVIDIA open kernel modules。
- [NixOS NVIDIA Wiki](https://wiki.nixos.org/wiki/NVIDIA)：Wayland、开源内核模块及 PRIME 配置说明。
- [Niri output configuration](https://github.com/niri-wm/niri/wiki/Configuration%3A-Outputs)：持久配置输出分辨率、刷新率和缩放；Niri 也支持 wlr-output-management 客户端。


## 配置原则

1. 官方 NixOS Wiki / 上游项目文档优先于博客摘录。
2. 个人配置仓库用于核对真实用法，不把仓库的每个选择都当成通用最佳实践。
3. 中文输入法不全局强制 `GTK_IM_MODULE=fcitx`，优先保留 Wayland text-input-v3 原生路径；针对 Electron 程序逐个处理 text-input-v3 参数。
4. 雾凇全拼作为默认输入方案，小鹤双拼作为可选方案；不将其错误标注为小鹤音形。
5. 非自由软件仅按包名放行：`rime-moegirl`（词条数据 CC BY-NC-SA 3.0）及 ROG 版的 `nvidia-x11` 驱动；不全局开启 `allowUnfree`。
6. Noctalia 已提供面板、启动器和通知，不在默认配置中再叠加 Waybar/Mako 等重复常驻组件。
7. NVIDIA PRIME 的 PCI Bus ID 与机型相关，不凭型号猜测。

## Build validation

- Niri configuration syntax is checked in CI with `niri validate --config`, following the NixOS Wiki's Niri/Home Manager example.
- GitHub Actions uses `cachix/install-nix-action`, then evaluates the selected NixOS configuration and builds the Flake ISO output.
