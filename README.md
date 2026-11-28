# NixOS CN Live

**中文优先的 NixOS Live ISO：Niri + Noctalia + Fcitx5/Rime + PipeWire + NetworkManager。**

这个仓库的目标不是提供几份零散 dotfiles，而是通过 GitHub Actions 在云端把系统、桌面、中文输入法、常用工具和运行时依赖构建进一个可启动 ISO。下载 ISO 后，Live 桌面中的主要软件不需要在启动时从 GitHub 下载。

> 当前仓库是完整的项目配置和 CI 构建定义，但本次交付环境没有 Nix CLI / 外网，故没有在这里实际执行 NixOS ISO 构建，也没有伪称已经通过真实构建测试。第一次 GitHub Actions 构建是必要的 Nix 求值与构建验证。

项目自身的配置、脚本与工作流采用 GNU AGPL-3.0；随 Live ISO 分发的第三方软件和词库仍分别适用其上游许可证，尤其 `rime-moegirl` 词库受 CC BY-NC-SA 3.0 限制。详见 `LICENSE` 与 `docs/THIRD-PARTY-NOTICES.md`。

## 功能清单

### 系统与部署

- NixOS Flakes；输入由 `flake.lock` 固定。当前源码包未预置锁文件，第一次 GitHub Actions 构建会生成锁文件，需从构建 Artifact 下载并提交回仓库。
- GitHub Actions 构建 x86_64-linux ISO。
- 通用镜像 `iso`。
- ASUS/ROG 选配镜像 `iso-rog`，额外启用 `asusd`、ROG Control Center、主线 `asus-armoury` 内核模块和 NVIDIA 开源内核模块，并关闭与 asusd 有平台电源配置竞争的 `power-profiles-daemon`。
- 通用版和 ROG 版均固定在 Linux 7.3 内核系列（`linuxPackages_7_3`），不跟随 `linuxPackages_latest` 自动跳到后续系列。Nixpkgs 会从同一内核 package set 选择对应的 NVIDIA 内核驱动。
- 因当前 OpenZFS 对 Linux 7.3 的支持状态不满足本镜像要求，配置只关闭 ZFS 文件系统支持，其余安装介质文件系统继续保留。需要 ZFS 的用户应另行构建与 ZFS 版本兼容的内核变体，不要直接把本镜像用于 ZFS 根分区。
- 默认构建 ROG 版本；可在手动运行 Actions 时选择 `generic`。
- 使用官方 `installation-cd-minimal.nix` Live CD 模块；当前 Nixpkgs 的安装介质配置会通过 `installation-device.nix` 间接导入 `channel.nix`，因此不重复导入。
- 将仓库源文件复制进 ISO 的 `/etc/nixos-cn-live`，便于离线查看。
- 国内 Nix Binary Cache 优先，官方缓存作为回退；Noctalia 使用上游指定 Cachix。

### 桌面

- Niri Wayland compositor。
- Noctalia Shell：面板、启动器、控制中心、通知等。
- greetd + tuigreet；Live 环境默认进入 Niri 会话。
- Kitty、Foot、Thunar（含卷管理、缩略图和归档插件）、Yazi。
- `Mod+Shift+D` 打开仓库预装的 Niri 原生显示设置 GUI，可调整分辨率、刷新率、缩放、旋转和多屏位置；应用前提供实时预览与倒计时回滚，确认后备份并校验 `config.kdl`，再写入持久配置。
- `Mod+Shift+C` 打开 GNOME Calculator；`Mod+Shift+Space` 切换 Fcitx5 输入法开关。MPV 配有中文右键菜单、固定菜单字号和退出进程设置。
- xwayland-satellite，补足 XWayland 应用兼容。
- GTK 与 GNOME XDG Desktop Portal；文件选择器明确指定 GTK Portal。
- Polkit GNOME Agent（systemd user service）、GNOME Keyring、Swaylock、Swayidle。

### 中文

- `zh_CN.UTF-8`，同时保留 `en_US.UTF-8`。
- Fcitx5 Wayland frontend；图形配置工具由当前 NixOS Fcitx5 模块生成的 `qt6Packages.fcitx5-with-addons` 提供（不单独引用已移除的 `fcitx5-configtool` 旧属性名）。
- Fcitx5 Rime，显式提供 Rime 基础数据、Rime Ice、中文维基和萌娘百科词库；Niri 会话启动时执行 `fcitx5 -d`，并保留 Wayland 原生输入路径。`Mod+Shift+Space` 可切换输入法开关。萌娘百科词库采用 CC BY-NC-SA 3.0，项目仅对 `rime-moegirl` 单独放行 Nixpkgs 的 unfree 检查。
- 默认 Rime schema 为雾凇全拼 `rime_ice`，并额外提供 `double_pinyin_flypy`（小鹤双拼）供切换。
- **小鹤双拼不等于小鹤音形**：本镜像不声称预装了完整的小鹤音形形码/辅码方案；需要该方案时应单独选定并集成对应 Rime schema 与词库。
- `rime-moegirl` 在 Nixpkgs 中被标记为 unfree，因为其中的萌娘百科数据采用 CC BY-NC-SA 3.0。项目通过 `allowUnfreePredicate` 仅允许 `rime-moegirl` 这一包，不全局开启 `allowUnfree`；使用、修改或再分发该词库时必须遵守非商业、署名和相同方式共享条款。详见 `docs/THIRD-PARTY-NOTICES.md`。
- Noto CJK Sans/Serif、Noto Color Emoji、JetBrainsMono Nerd Font。
- Wayland 环境变量按 Fcitx5/Niri 配置方式设置；保留 GTK 原生 Wayland text-input 路径，不全局强制 `GTK_IM_MODULE=fcitx`。
- Niri 启动时启动 Fcitx5、文本/图片剪贴板监听与 Swayidle；15 分钟无操作或系统休眠前锁屏。

### 网络、音频、设备和工具

- NetworkManager、BlueZ、Blueman（备用独立管理器；Noctalia 提供主桌面控制）。
- PipeWire、WirePlumber、PulseAudio 兼容层。
- UPower、power-profiles-daemon（通用镜像）。
- Clash Verge Rev 客户端预装，但默认不自动启动、不启用 TUN；不包含私人订阅。
- Firefox、MPV（中文右键菜单、固定字号、退出后结束进程）、imv、GNOME Calculator、文件归档工具。
- GParted、GNOME Disks、Btrfs/NTFS/exFAT/LVM/加密磁盘工具。
- NVMe/SMART、PCI/USB、硬件信息和传感器诊断工具。
- Git、Neovim、btop、fastfetch、fzf、ripgrep、fd、bat、eza 等。

## 两种镜像

| 镜像 | 适用范围 | 额外内容 |
|---|---|---|
| `rog`（默认） | ASUS ROG / 部分 ASUS 笔记本 | Linux 7.3、asusd、ROG Control Center、asus-armoury、NVIDIA 稳定版驱动（开源内核模块） |
| `generic` | 通用 x86_64 PC / 笔记本 | Linux 7.3、Niri 桌面、中文、网络、音频、维护工具；不启用 ASUS/NVIDIA 特定模块 |

ISO 文件名采用 `nixos-cn-live-<variant>-<nixos-label>-<architecture>.iso`，例如 `nixos-cn-live-rog-26.11.20261121.2786a2a-x86_64-linux.iso`。文件名直接区分 ROG 与通用版，不再使用容易混淆的 `nixos-minimal` 名称。

ROG 镜像启用 NVIDIA 稳定版驱动与 Ada 支持的开源内核模块，但不预设 PRIME Offload/Sync、独显直连或 BIOS MUX。不同 Zephyrus 子型号的 PCI Bus ID 和显示连接拓扑不同；要配置 PRIME，仍需在目标机器用 `lspci -nn` 确认实际 Bus ID。驱动已纳入系统与 PRIME 显示输出路由是两件事。

## 如何让 GitHub Actions 构建

1. 在 GitHub 新建一个空仓库，例如 `nixos-cn-live`。
2. 解压本项目 ZIP，将文件提交到仓库根目录，默认分支设为 `main`。
3. 打开仓库的 **Actions** 标签页，启用 Actions。
4. 选择 **Build NixOS CN Live ISO**，点击 **Run workflow**。
5. 手动运行时默认选择 `rog`；需要通用镜像时再切换为 `generic`。
6. 构建完成后，在该次 workflow run 的 **Artifacts** 区域会看到两个独立项目：
   - `nixos-cn-live-<variant>-...iso`：单独上传的原始 ISO 文件，直接下载即可，不需要解压额外 ZIP。
   - `nixos-cn-live-<variant>-metadata-....zip`：包含 `BUILD-INFO.txt`、`SHA256SUMS`，以及带有 `flake.lock`、LICENSE、README、完整配置模块、脚本和 Actions 工作流的构建源代码快照。

ISO 内部的 Nix Store 使用 SquashFS 压缩；Actions 使用 `actions/upload-artifact@v7.0.2`，并对 ISO 设置 `archive: false`，让 Artifact 直接保存原始 ISO，不再套一层 ZIP（单文件直传能力从该 Action 的 v7 开始提供）。除 ISO 外的构建资料和完整源代码快照单独打成一个 ZIP，再以单文件直传方式上传。推送到 `main`、Pull Request 和创建 `v*` 标签时均默认构建 `rog`。如需通用镜像，可在手动运行工作流时选择 `generic`。版本标签还会尝试发布 Release；如果 ISO 超过约 1.9 GB，则只发布元数据 ZIP，原始 ISO 仍保留在 Actions Artifacts。

### 第一次构建后的重要步骤：保存 flake.lock

ZIP 未附带 `flake.lock`，因为 lock 文件必须由 Nix 根据实际解析到的输入修订和内容哈希生成，手工编造哈希不可靠。第一次 Actions 会执行 `nix flake lock`，并把生成的 `flake.lock` 一并放进 Artifact。

**请将第一次成功构建 Artifact 中的 `flake.lock` 下载并提交回仓库。** 后续构建就会使用固定输入版本；只有主动运行 `nix flake update` 才更新依赖。不要长期依赖每次 CI 自动生成一个全新的 lock 文件。

## 本地构建

在已安装 Nix、支持 Flakes 的 Linux 环境中：

```bash
# 默认构建 ASUS/ROG 选配镜像
./scripts/build-iso.sh

# 如需通用镜像
./scripts/build-iso.sh generic
```

构建产物在 `result/iso/`，名称以 `nixos-cn-live-rog-` 或 `nixos-cn-live-generic-` 开头。也可以直接运行：

```bash
# 默认输出 ROG 镜像
nix build .# -L

# 显式选择通用镜像
nix build .#iso -L
```

首次使用会自动生成 `flake.lock`。如需可重复构建，请提交它。

## 写入 U 盘

先核实目标设备名称，再写入。下面操作会彻底覆盖整个目标设备：

```bash
lsblk -o NAME,SIZE,MODEL,TYPE,MOUNTPOINTS
sha256sum -c SHA256SUMS
sudo ./scripts/write-usb-linux.sh ./nixos-cn-live-*.iso /dev/sdX
```

将 `/dev/sdX` 换成实际整块 U 盘设备，**不要填分区**（例如 `/dev/sdX1`）。也可以使用 Rufus、balenaEtcher 或 Fedora Media Writer。

## Live 登录与安全说明

- Live 用户：`nixos`。
- 临时 `nixos` 账户密码为空；官方安装介质配置还将 `root` 的初始密码设为空。主要桌面会由 greetd 自动进入。这沿用 NixOS 官方 `installation-device.nix` 的安装介质行为。
- `wheel` 用户在 Live 环境免密码 sudo，便于分区、挂载和诊断；Live 镜像默认关闭 SSH，降低空密码账户暴露风险。
- 这是方便现场使用的临时 Live 账户，不是安全的多用户系统。不要在公开环境中长期运行它；安装后的系统应创建自己的用户和密码。
- 代理客户端已安装但不会自动连接。首次启动后导入自己的配置/订阅；不要把订阅 URL、UUID、密码、API token 放入公开 Git 仓库或公开 ISO。
- Live 环境的用户目录和运行时修改不应被视为持久化存储；需要保留的数据请保存到外部磁盘。

## 网络依赖边界

构建阶段由 GitHub Actions 获取 Flake 输入和软件包，依赖海外 CI 的网络可达性。ISO 启动后，预装进 ISO 闭包的软件可离线启动，但以下行为仍然需要网络：访问网站、更新 Flake、安装未预装软件、下载新的软件包或代理订阅。仓库配置了 MirrorZ/CERNET、USTC 与官方 NixOS 缓存作为 substituters；镜像可用性和同步延迟会变化。

Flake 输入最初仍通过 GitHub 获取；第一次成功构建后，应将 `flake.lock` 保存到仓库，并保留 ISO Artifact。若未来 GitHub 无法访问，已经下载的 ISO 不受影响；重建则需要本地保留完整源代码、Flake 输入和 Nix Store 闭包，或使用自己的 Git/二进制缓存镜像。

## 主要模块位置

```text
hosts/live.nix                 Live CD 入口
modules/core/                  基础系统、语言、字体
modules/chinese/fcitx5.nix     Fcitx5 + Rime
modules/desktop/               Niri、Portal、音频、蓝牙
modules/network/               代理客户端
modules/tools/                 Live 维护和开发工具
modules/hardware/asus.nix      ASUS/ROG、asus-armoury、ROG Control Center
modules/hardware/nvidia.nix    NVIDIA 稳定版驱动（ROG 变体）
home/                          Home Manager 用户环境
home/niri/config.kdl           Niri 键位与启动项
home/mpv/                      MPV 中文右键菜单与播放配置
.github/workflows/             GitHub Actions
```

## 修改建议

- 更改时区：`modules/core/locale.nix`。
- 更换/追加 Rime 词库：`modules/chinese/fcitx5.nix`；`rime-moegirl` 仅通过包级 `allowUnfreePredicate` 放行，使用和再分发受 CC BY-NC-SA 3.0 约束；切换默认方案：`home/default.nix` 中的 `schema_list`。
- Niri 快捷键和启动项：`home/niri/config.kdl`。
- Noctalia 主题和设置：`home/default.nix` 中 `programs.noctalia.settings`，具体键名以当前 Noctalia 文档/版本为准。
- 自定义订阅：启动后在 Clash Verge Rev UI 导入，不应写入仓库。
- NVIDIA：`modules/hardware/nvidia.nix` 仅由 ROG 变体启用；PRIME Bus ID 必须按具体硬件填写，不要猜测。

## 第三方词库授权

Live ISO 默认包含 `rime-moegirl`。Nixpkgs 在当前锁定版本的包元数据中为它声明了两项授权：MIT（打包/转换工具）以及 CC BY-NC-SA 3.0（萌娘百科词条数据）。本项目没有将整套 Nixpkgs 的 unfree 检查关闭，而是只通过 `nixpkgs.config.allowUnfreePredicate` 对 `rime-moegirl` 单独放行。

萌娘百科数据的使用和再分发须遵守 CC BY-NC-SA 3.0：署名、非商业使用，并在分享基于该材料制作的改编材料时采用相同或兼容的许可。公开提供免费 ISO 不等于自动取得商业使用权；请勿将包含该词库的镜像用于商业发行、付费产品或其他不符合该许可证“非商业”定义的用途。许可证详情及上游来源见 [`docs/THIRD-PARTY-NOTICES.md`](docs/THIRD-PARTY-NOTICES.md)。这不是法律意见；有商业用途需求时应移除该词库或另行取得授权。

## 重要限制

本项目面向 x86_64-linux。Nixpkgs `nixos-unstable`、Noctalia `cachix` 分支和部分包的接口会变化；仓库刻意选用上游公开文档所示的模块/API，但仍需要依赖实际的 `flake.lock` 和 CI 构建验证。第一次运行若有包属性或模块选项变化，应根据 Actions 日志与上游文档修正，而不是盲目替换为猜测的选项。

当前默认 Rime 方案是雾凇全拼，另附小鹤双拼。若需要的是“小鹤音形”（包含形码/辅码编码规则），应另行集成完整方案；不要把双拼方案误称为音形。


## Build caches: GitHub Actions vs Live CD

GitHub-hosted Actions use upstream binary caches; the generated Live system uses domestic mirrors with upstream fallbacks. See [docs/BUILD-CACHES.md](docs/BUILD-CACHES.md) for the separation and verification commands.
