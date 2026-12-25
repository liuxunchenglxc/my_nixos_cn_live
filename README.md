# NixOS CN Live

**中文优先、面向个人日常使用的 NixOS 桌面环境**

本项目通过 GitHub Actions 构建可启动的 NixOS Live ISO，并以 SSD 上的 ISO 启动、独立持久化 HOME 与 SHARED 分区的方式作为个人主力桌面环境。它不再只是临时救援或备份系统：桌面应用、中文输入、开发工具、硬件支持和用户配置都按长期日常使用的要求维护。

系统根文件系统仍来自 ISO；用户数据和可写应用配置保存在独立的持久化 HOME 分区。更换 ISO 时，持久化 HOME 中的用户文件和应用配置继续保留。相关挂载和启动顺序见 `modules/core/persistent-storage.nix`。

## 系统完整性审查

当前系统基础设施、启动链路、自动启动服务及实机验收清单见 [PRIMARY-DESKTOP-AUDIT.md](docs/PRIMARY-DESKTOP-AUDIT.md)。

## 已知问题

### 待处理

（暂无）

### 已处理，待验证

* 腾讯会议笔记本摄像头与屏幕共享：保留 Nixpkgs WeMeet 自带的摄像头兼容库和 Wayland 屏幕共享 Hook；启动器改用 XWayland/XCB，EGL 厂商交由 GLVND 自动选择；新增 guvcview，可先独立检查 UVC/V4L2 摄像头采集链路，再分别验证 WeMeet 的摄像头与共享。
* Stellarium DE440：改为在每次启动 Stellarium 前写入可写的用户配置，显式启用 DE440 并设置星历文件绝对路径，保留其他用户配置；仍需确认应用实际加载 DE440。
* qBittorrent 搜索插件：启动初始化任务将 Jackett Nova3 插件、API 配置和搜索开关写入当前用户目录；FlareSolverr 配置失败不再阻止插件安装，仍需在 qBittorrent 中验证搜索。
* Jackett：公共索引器配置任务改为独立等待 Jackett 并以服务账户运行，不再依赖 qBittorrent 初始化；定时器会重试未配置索引器，仍需检查实际启用结果。
* Shift + Super + D 显示器设置：恢复此前使用的 `wdisplays`，移除导致问题的 Niri Display Settings 自定义包与快捷键入口；显示器调整仍需在实机验证。
* VSCode无法正常加载Markdown样式表（似乎是Markdown样式表有问题，Windows下也无法加载）：通过将路径改为CDN下载，Windows验证通过。

## 构建与版本锁定

#### 自动触发规则

| GitHub 事件 | 是否触发工作流 | 是否构建 ISO | 说明 |
|---|---:|---:|---|
| Push 到 `main` | 是 | 是 | 每次正常推送都会构建 ROG 版 ISO |
| Push 到 `v*` 版本分支（例如 `v1.2.3`） | 是 | 是 | 构建该版本分支对应的 ISO，并固定该分支的 `flake.lock` |
| Push `v*` Tag（例如 `v1.2.3`） | 是 | 是 | 构建 ISO，并创建或更新对应 GitHub Release |
| Pull Request 指向 `main` | 是 | 否 | 只执行脚本检查、两个 NixOS 配置求值和 Niri 配置检查 |
| Push 到其他分支 | 否 | 否 | 当前 workflow 的 push 分支过滤器只监听 `main` 和 `v*`；若该分支已有指向 `main` 的 PR，则更新会触发 PR 验证，但仍不构建 ISO |
| Push 不匹配 `v*` 的 Tag | 否 | 否 | 当前 workflow 只监听 `v*` Tag |

普通 push 到 `main`、`v*` 分支和推送 `v*` Tag，都会自动构建 ISO；不需要手动启动工作流。PR 则只做验证，不构建 ISO。

#### 手动触发

在 Actions 页面手动运行工作流时，可以选择 `generic` 或 `rog` 变体、设置 `build_iso`，并指定 `lock_date`：

- `build_iso=false`（默认）：只运行验证，不构建 ISO。
- `build_iso=true`：验证通过后构建所选变体的 ISO。
- `lock_date` 留空：沿用仓库变量 `FLAKE_LOCK_DATE`；未设置变量时默认使用 `20261216`。
- `lock_date=YYYYMMDD`：明确使用 `flake-locks/YYYYMMDD.lock`。
- `lock_date=none`：忽略日期快照，在本次构建前重新解析当前上游输入。

推送到 `main` 或创建指向 `main` 的 PR 时，默认也使用 `FLAKE_LOCK_DATE`；未设置时使用 `20261216`。可以在 **Settings → Secrets and variables → Actions → Variables** 中修改 `FLAKE_LOCK_DATE`，无需修改 workflow。

上述日期选择只作用于 `main`、PR 和其他未单独固定版本锁文件的构建。版本分支及其对应 Tag 始终使用版本分支自己的 `flake.lock`，不会被 `lock_date` 或 `FLAKE_LOCK_DATE` 覆盖。

#### Tag 构建产物与 Release

推送 `v1.2.3` 这类 Tag 时，ISO **会正常构建**，但不会作为 Release 附件上传：

- ISO 作为 Actions Artifact 保存 30 天，可从对应 workflow run 下载。
- GitHub Release 只发布本次构建使用的 `flake.lock` 和匹配的源码归档，不发布 ISO。
- 如果存在同名版本分支，Tag 构建使用该分支的 `flake.lock`；如果不存在，则从当前输入生成锁文件，并在发布流程中创建对应版本分支。

#### BuzzHeavier 自动上传

ISO 构建完成后，workflow 会将镜像上传到 BuzzHeavier，并把下载链接写入本次 Actions run 的 Summary。原有 GitHub Actions Artifact 仍会保留 30 天，作为备用下载方式。

ISO 文件名会在原始 variant、commit 和架构信息前加入可排序的构建时间戳，例如：

`nixos-cn-live-rog-73877696-26122303-9522ea7-x86_64.iso`

其中 `26122303` 表示新加坡时间 2026-12-23 03 时开始构建；前面的 `73877696` 是对每一位数字执行 `9 - digit` 得到的补数。由于 Ventoy 默认按文件名升序排列，越新的构建反转时间戳越小，因此会排在前面。时间戳在 `nix build` 开始前生成一次，并在 Artifact、SHA256SUMS 和 BuzzHeavier 上传中保持一致。


首次使用前，在仓库 **Settings → Secrets and variables → Actions → Repository secrets** 中配置：

- `BUZZHEAVIER_ID`：BuzzHeavier 账户 ID（作为 Bearer Token 使用）。
- `DIR`：目标 BuzzHeavier 文件夹的 Directory ID。

普通 Push 和版本构建会自动上传；手动运行 workflow 时，只有选择 `build_iso=true` 才会上传。Pull Request 仍只执行验证。BuzzHeavier 上传失败会在 Summary 中显示错误，但不会影响已经完成的 ISO 构建、Artifact 保存或版本源码发布。

#### 版本锁定策略

本仓库不在 `main` 分支保存根目录的 `flake.lock`，但会把经过验证的依赖快照按日期保存在 `flake-locks/YYYYMMDD.lock`。这样可以在滚动更新与可复现构建之间选择，不必把某一份锁文件永久固定在 `main`。

当前默认快照是 `flake-locks/20261216.lock`，来自成功的 Actions 构建 #101（Nixpkgs revision `23bf3288d87fd6d46b0f2ef6e7050b770839f5d6`）。构建前，`scripts/select-flake-lock.sh` 会根据选择将该快照复制为根目录 `flake.lock`；选择 `none` 时则删除根目录锁文件，再由 `nix flake lock` 解析当前上游输入。根目录生成的 `flake.lock` 仍被 Git 忽略，不会进入 `main` 的提交历史。

锁文件选择规则：

- `main`、指向 `main` 的 PR 及本地构建，默认读取仓库变量 `FLAKE_LOCK_DATE`；变量未设置时默认使用 `20261216`。
- 手动运行 workflow 时，`lock_date` 输入可覆盖默认值：填写日期使用相应快照，填写 `none` 则重新解析上游输入；留空则继承默认值。
- 将仓库变量 `FLAKE_LOCK_DATE` 设置为 `none`，即可让后续普通 Push 默认采用最新上游输入。也可以在单次手动运行中选择 `none`。
- 本地运行 `scripts/build-iso.sh [generic|rog] [YYYYMMDD|none]` 时可显式指定锁。省略第二个参数时使用环境变量 `FLAKE_LOCK_DATE`，未设置时默认使用 `20261216`。例如：`scripts/build-iso.sh rog 20261216` 或 `scripts/build-iso.sh rog none`。
- 新快照应将确认过的根目录 `flake.lock` 复制到 `flake-locks/YYYYMMDD.lock` 并提交。保留旧快照，不覆盖历史日期；切换默认快照只需修改仓库变量。

需要固定某个发布版本时，使用与 Tag 同名的版本分支，例如 `v1.2.3`：

- 版本分支第一次构建时若没有 `flake.lock`，CI 会生成它；即使 ISO 构建失败，只要锁文件已经成功生成，也会由独立发布 Job 提交到该版本分支。
- 之后该版本分支的构建，以及推送同名 Tag 的构建，都会读取版本分支已有的 `flake.lock`。普通构建不会更新它；若 Nix 发现锁文件需要变化，构建会明确失败，而不是悄悄改变版本依赖。
- 推送 `vX.Y.Z` Tag 会创建或更新同名 GitHub Release。Release 只包含本次使用的 `flake.lock` 和包含该锁文件的源码归档，不上传 ISO。ISO 仍作为 30 天保留期的 Actions Artifact，供个人测试和临时取回。
- 同一个 Tag 对应同一个 Release。再次发布时会替换同名的 `flake.lock` / 源码资产，而不是创建第二个同名 Release。

## 主要模块位置

```text
hosts/live.nix                 Live CD 入口
modules/core/                  基础系统、语言、字体
modules/chinese/fcitx5.nix     Fcitx5 + Rime
modules/desktop/               Niri、Portal、音频、蓝牙
modules/network/               代理客户端
modules/tools/                 Live 维护和开发工具
modules/hardware/asus.nix      ASUS/ROG 选配（Armoury / NVIDIA）
home/                          Home Manager 用户环境
home/niri/config.kdl           Niri 键位与启动项
.github/workflows/             GitHub Actions
```

## 预装软件与系统配置

### 1. 桌面环境

| 软件 | 用途 |
|---|---|
| Niri | Wayland 平铺式窗口管理器 |
| Noctalia Shell | 桌面面板、应用启动器、控制中心、通知、系统托盘 |
| greetd + tuigreet | 登录管理器，默认自动进入 Live 桌面 |
| Kitty | GPU 加速终端模拟器 |
| Thunar | 文件管理器 |
| Yazi | 终端文件管理器 |
| Waterfox | Web 浏览器（保留自带的Firefox） |
| GNOME Calculator | 计算器 |
| FeatherPad | 轻量级图形文本编辑器 |
| wdisplays | 使用 wlr-output-management 协议调整当前会话的显示器布局 |

桌面辅助组件：
- xwayland-satellite：XWayland 应用兼容。
- xdg-desktop-portal-gtk：GTK 文件选择器。
- xdg-desktop-portal-gnome：GNOME Portal 集成。
- Polkit GNOME Agent：图形化权限认证。
- GNOME Keyring：密钥与凭据管理。
- Swaylock：屏幕锁定。
- Swayidle：空闲检测与自动锁屏。

国产软件或替代或Linux生态：
- WPS
- PDF4QT + PDF Arranger + Okular PDF文档阅读批注与处理
- 微信
- 腾讯会议
- GIMP、Inkscape、Krita、darktable、digiKam 普通图片编辑、矢量设计、数字绘画、摄影工作流和照片管理
- fooyin、MusicBrainz Picard、Audacity、Rosegarden 类Foobar2000音乐播放器、专辑信息、音频编辑、Midi编辑（但有完整作曲环境）
- FDM、qBittorrent-Enhanced、Jackett、FlareSolverr FDM下载器、种子搜索与做种全套
- Steam
- Stellarium + DE440 星历表
- TexLive Full + TexStudio
- KDE Connect

### 2. 中文输入与字体

**输入法：Fcitx5 + Rime**

- Fcitx5 GTK：GTK 应用输入法支持。
- Fcitx5 Rime：Rime 输入引擎。
- 薄荷输入法方案：默认输入方案。

**字体：**
- Noto Sans CJK：思源黑体系列兼容字体。
- Noto Serif CJK：思源宋体系列兼容字体。
- Noto Color Emoji：彩色 Emoji。
- JetBrainsMono Nerd Font：编程字体及 Nerd Font 图标。
- Alibaba PuHuiTi 3.0 阿里巴巴普惠体3.0
- Win兼容字体包 corefonts + winePackages.fonts + vista-fonts-chs + texlivePackages.fandol 其中宋体等字体需要换成 fandol 开源兼容字体，原生宋体等专有字体包 NixOS 并没有，请手动从 Windows 系统复制。
- sarasa-gothic、lxgw-wenkai、lxgw-fusionkai、smiley-sans 优秀的开源中文字体包

默认配置中文无衬线、中文衬线、等宽及 Emoji 字体。

### 3. 网络与蓝牙

| 软件 / 服务 | 用途 |
|---|---|
| NetworkManager | 网络连接管理 |
| BlueZ | 蓝牙协议栈 |
| Blueman | 蓝牙图形管理工具 |
| Clash Mi | 网络代理客户端 |

### 4. 音频与电源管理

**音频系统：**
- PipeWire：音频服务。
- WirePlumber：音频会话管理。
- PulseAudio 兼容层。
- ALSA：音频设备支持。
- Pavucontrol：音量及音频设备管理。
- Playerctl：媒体播放控制。

**电源与设备管理：**
- UPower：电源状态管理。
- power-profiles-daemon：电源性能模式管理（通用版）。
- UDisks2：磁盘设备管理。
- GVfs：桌面文件系统集成。
- RTKit：实时调度权限支持。

### 5. 多媒体与桌面工具

| 软件 | 用途 |
|---|---|
| MPV | 视频播放器 |
| imv | 图片查看器 |
| guvcview | UVC/V4L2 摄像头实时预览与拍摄，用于独立验证摄像头设备 |
| File Roller | 压缩文件管理 |
| Tumbler | 文件缩略图生成 |
| Grim | Wayland 截图 |
| Slurp | 截图区域选择 |
| wl-clipboard | Wayland 剪贴板 |
| Brightnessctl | 屏幕亮度控制 |

### 6. 磁盘与文件系统维护

**图形化工具：**
- GParted：磁盘分区管理。
- GNOME Disks：磁盘及存储设备管理。
- Thunar Volume Manager：文件管理器中的卷管理。

**文件系统与磁盘工具：**
- Parted、GPT fdisk：分区管理。
- dosfstools：FAT 文件系统。
- e2fsprogs：Ext 文件系统。
- btrfs-progs：Btrfs 文件系统。
- exfatprogs：exFAT 文件系统。
- ntfs3g：NTFS 文件系统。
- cryptsetup：磁盘加密管理。
- lvm2：逻辑卷管理。
- mdadm：软件 RAID 管理。
- smartmontools：磁盘 SMART 检测。
- nvme-cli：NVMe 设备管理。

### 7. 硬件检测与诊断

| 软件 | 用途 |
|---|---|
| pciutils | PCI 设备信息 |
| usbutils | USB 设备信息 |
| lshw | 硬件信息查询 |
| dmidecode | BIOS / SMBIOS 信息 |
| lm_sensors | 温度、电压及风扇传感器 |
| brightnessctl | 屏幕亮度管理 |

### 8. 终端与开发工具

| 软件 | 用途 |
|---|---|
| Fish | 交互式 Shell，提供命令解析、补全及历史记录 |
| Starship | 跨 Shell 的可定制命令行提示符 |
| Neovim | 文本编辑器 |
| Git | 版本控制 |
| btop | 系统资源监控 |
| fastfetch | 系统信息展示 |
| fzf | 模糊搜索 |
| ripgrep | 高性能文本搜索 |
| fd | 文件搜索 |
| bat | 增强型文件查看器 |
| eza | 增强型目录列表 |
| jq | JSON 处理 |
| curl / wget | 网络下载工具 |
| zip / unzip | 压缩文件处理 |
| file | 文件类型识别 |
| VSCode | 代码编辑器，默认安装中文环境、常见插件与Python环境，自定义Markdown主题 |

### 9. 系统与硬件配置

**基础系统：**
- NixOS Flakes。
- Home Manager 用户环境管理。
- x86_64-linux 架构。
- Nix Command 与 Flakes 功能启用。
- 国内 Nix Binary Cache 优先，官方缓存作为回退。
- 可分发固件支持。
- OpenGL / Vulkan 图形支持，包含 32-bit 图形库。

**中文与区域设置：**
- 默认语言：zh_CN.UTF-8。
- 保留 en_US.UTF-8。
- 默认时区：Asia/Shanghai。
- 默认键盘布局：US。
- Fcitx5 Wayland 输入法环境配置。

**桌面配置：**
- Niri 窗口间距、窗口宽度及圆角配置。
- 5 个默认工作区。
- Noctalia 深色模式使用壁纸取色，配色方案为 Soft；默认壁纸来自个人壁纸仓库。
- 终端、文件管理器、浏览器快捷键。
- 音量及屏幕亮度快捷键。
- 文本与图片剪贴板历史。
- 15 分钟无操作自动锁屏。
- 系统休眠前自动锁屏。

### 10. 持久化存储

个人使用的 Live SSD 包含 HOME、SHARED 两个可选数据分区，另有 Ventoy 提供的 device-mapper 数据分区映射；系统会自动尝试挂载：

| 卷/设备 | 文件系统 | 设备标识 | 挂载点 |
|---|---|---|---|
| HOME | ext4 | UUID `53fdb4c5-0702-4ccf-b25c-ba6c8c9f1bb8` | `/home` |
| SHARED | NTFS3 | UUID `6E2251F456626BE6` | `/data` |
| Ventoy 数据分区映射 | NTFS3 | `/dev/mapper/VentoyPart` | `/ventoy` |

Live 用户固定为 UID 1000、主组 GID 100（`users`），与 HOME 分区中的文件所有权一致。HOME 会在 Home Manager 激活和 greetd 图形登录之前尝试挂载；它缺席时仍使用 Live 环境的临时家目录。SHARED 与 Ventoy 数据分区也会在开机时自动尝试挂载，但它们不属于 greetd、Home Manager 或其他服务的启动依赖，缺席或挂载失败不应阻止桌面启动。Ventoy 使用 device-mapper 暴露其数据分区，因此这里使用 Ventoy 1.1.18+ 提供的稳定设备路径 `/dev/mapper/VentoyPart`，而不是动态的 `/dev/dm-N` 或文件系统 UUID。重新格式化 HOME 或 SHARED 后，需要同步更新 `modules/core/persistent-storage.nix` 中的 UUID。

SHARED 用于 Windows/Linux 之间的数据交换。使用 Linux 写入前，请先在 Windows 中完整关机，避免快速启动或休眠状态留下未完成的 NTFS 写入。

### 11. ASUS / ROG 专属配置

仅在 ROG 版本中启用：

- asusd：ASUS 笔记本硬件控制服务。
- ROG Control Center：ROG 硬件控制界面。
- asus-armoury：ASUS Armoury 硬件内核模块。
- 禁用 power-profiles-daemon，避免与 asusd 电源管理冲突。

**NVIDIA 显卡配置（ROG 版本）：**
- NVIDIA 开源内核模块。
- NVIDIA Stable 用户空间驱动。
- DRM KMS / Modesetting。
- NVIDIA 电源管理支持。

---

### 镜像差异

| 功能 | Generic | ROG |
|---|:---:|:---:|
| Niri + Noctalia | ✓ | ✓ |
| Fcitx5 + Rime | ✓ | ✓ |
| 中文字体 | ✓ | ✓ |
| Waterfox / MPV | ✓ | ✓ |
| 磁盘维护工具 | ✓ | ✓ |
| 硬件诊断工具 | ✓ | ✓ |
| PipeWire 音频 | ✓ | ✓ |
| NetworkManager / Bluetooth | ✓ | ✓ |
| Clash Mi | ✓ | ✓ |
| ASUS 硬件控制 | — | ✓ |
| ROG Control Center | — | ✓ |
| NVIDIA 驱动 | — | ✓ |

    MY NIXOS CN LIVE
    Copyright (C) 2026 liuxunchenglxc

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU Affero General Public License as published
    by the Free Software Foundation, either version 3 of the License, or
    any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU Affero General Public License for more details.

    You should have received a copy of the GNU Affero General Public License
    along with this program.  If not, see <https://www.gnu.org/licenses/>.