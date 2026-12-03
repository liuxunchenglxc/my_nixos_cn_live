# 实现依据与上游参考

以下链接对应当前仓库实际使用的主要组件。输入的具体修订由每次构建所用的 `flake.lock` 确定：`main` 每次构建重新解析上游输入；`vX.Y.Z` 版本分支保存该版本自己的锁文件。核对某次构建时，应使用该次 Actions Artifact 或对应 Release 中的 `flake.lock`，而不是默认分支最新内容。

## 构建与系统

- NixOS Live CD：https://wiki.nixos.org/wiki/Creating_a_NixOS_live_CD
- Nix Flakes：https://nix.dev/concepts/flakes.html
- Nixpkgs：https://github.com/NixOS/nixpkgs
- Home Manager：https://github.com/nix-community/home-manager

## Wayland 桌面

- Niri：https://github.com/niri-wm/niri
- Niri 输出配置：https://github.com/niri-wm/niri/wiki/Configuration%3A-Outputs
- Niri Display Settings：https://github.com/SHORiN-KiWATA/niri-display-settings
- Noctalia：https://github.com/noctalia-dev/noctalia
- xdg-desktop-portal：https://github.com/flatpak/xdg-desktop-portal

## 输入法与字体

- 阿里巴巴普惠体 3.0：字体二进制与许可证文件来自锁定的 flyanx/html-poster-to-psd 仓库 fonts/ 目录；模块复制 Regular、Medium、Bold 三个字重及其原始许可文本。仓库名称看似与字体无关，但锁定提交确实包含这些文件。
- Fcitx5：https://github.com/fcitx/fcitx5
- Oh My Rime：https://github.com/Mintimate/oh-my-rime
- Wanxiang data：https://github.com/amzxyz/rime-wanxiang-data
- Fcitx5 Mint Theme：https://github.com/witt-bit/fcitx5-theme-mint

## 网络和下载

- Clash Mi：https://github.com/KaringX/clashmi
- Jackett：https://github.com/Jackett/Jackett
- FlareSolverr：https://github.com/FlareSolverr/FlareSolverr
- qBittorrent Search Plugins：https://github.com/qbittorrent/search-plugins
- Free Download Manager：https://www.freedownloadmanager.org/

## ASUS / NVIDIA

- asusctl：https://github.com/OpenGamingCollective/asusctl
- NixOS NVIDIA documentation：https://wiki.nixos.org/wiki/NVIDIA
- Nixpkgs NVIDIA module：https://github.com/NixOS/nixpkgs/blob/nixos-unstable/nixos/modules/hardware/video/nvidia.nix

## 构建缓存

- MirrorZ Nix Channels：https://help.mirror.nju.edu.cn/nix-channels/
- USTC Nix Channels Mirror：https://mirrors.ustc.edu.cn/nix-channels/
- Noctalia Cachix：https://app.cachix.org/cache/noctalia

## 配置原则

1. 上游文档和本次构建所用的锁定源码优先于非正式博客或其他人的配置样例。
2. 仅把确实存在于本仓库的功能写入说明；未安装的软件不能列为默认能力。
3. 对硬件相关功能（摄像头、NVIDIA PRIME、ROG EC）区分“安装了相关软件”与“在目标硬件上实际验证通过”。
4. `main` 不保存 `flake.lock`；构建时生成临时锁文件。版本分支的 `flake.lock` 在首次生成后由 CI 保存，普通构建不更新。
