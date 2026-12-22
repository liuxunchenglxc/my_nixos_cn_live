# 系统基础设施与启动链路审查

## 审查范围

本审查只覆盖操作系统基础设施、桌面会话依赖、启动顺序和自动启动服务。应用软件是否齐全不属于本文件范围。

目标形态：从 SSD 启动 ISO 根文件系统，使用独立持久化 `/home` 和 `/shared`，以 Niri + Noctalia 作为长期主力桌面。结论来自当前仓库的 NixOS / Home Manager 配置及 Nixpkgs 模块源码；尚未在目标笔记本上完成新 ISO 的启动日志和硬件实测。

## 关键问题：登录管理器与启动闪屏

### 当前配置的问题

原配置使用：

- greetd：登录会话管理守护进程，本身不提供图形登录界面。
- tuigreet：命令行 greeter。
- `initial_session`：启动时自动以 `nixos` 用户运行 `niri-session`。
- `default_session`：自动会话退出后回退到 tuigreet。
- `services.greetd.useTextGreeter = true`：明确告诉 NixOS 这是文本 greeter，并启用 tty1 的 TTY 标准输入/输出、TTYReset、TTYVHangup 和 TTYVTDisallocate 等配置。

因此，命令行登录界面并不是 greetd 的固有限制，而是仓库主动选择 tuigreet 并启用了文本 greeter 模式。若初始 Niri 会话退出，greetd 会进入这个命令行回退界面。文本 greeter 的 TTY 切换也会让启动画面显得突兀。

### 本次修复

改用 NixOS 26.11+ 的 `services.displayManager.regreet` 模块：

- 保留 `initial_session`，正常启动仍然自动进入 Niri，不增加日常登录步骤。
- ReGreet 作为 `default_session` 的图形化回退界面；只有自动会话退出时才显示。
- 关闭文本 greeter 专用 TTY 模式，避免主动执行 TTY reset / hangup / disallocate。
- ReGreet 使用 Adwaita Dark、Sarasa UI SC、Adwaita 图标和光标主题。
- 删除仓库中重复声明的 greeter 用户和组；greetd 模块已经负责创建它们。

这解决的是“回退登录界面是命令行”的配置问题。它不能单凭静态审查证明 Niri 首次启动一定成功，也不能完全消除固件、内核和显示驱动初始化时的画面切换。若新 ISO 仍出现明显闪烁，应结合 greetd、Niri 和 systemd 日志定位；Plymouth 启动画面是另一个独立选项，本次不为掩盖启动错误而默认启用。

### 自动登录与安全边界

当前 Live 用户继承官方安装介质的空密码行为，`wheelNeedsPassword = false`，并由 greetd 自动登录；SSH 明确关闭。这意味着本镜像是物理访问可信的单用户工作站配置，而不是具备账户隔离的多用户安装系统。屏幕锁定不能替代登录认证。若要作为可携带或可能被他人接触的日常系统，应另行设置真实用户密码，并重新评估自动登录和 sudo 策略。本次不擅自生成或设置用户密码。

## 基础设施盘点

### 1. 启动、内核与硬件

| 项目 | 当前配置 | 审查结论 |
|---|---|---|
| 启动介质 | 官方 graphical Calamares installation CD 模块；EFI / USB boot | 已有 |
| 内核 | `pkgs.linuxPackages_latest` | 已有，跟随当前 nixpkgs 解析结果 |
| 可再发行固件 | `hardware.enableRedistributableFirmware = true` | 已有 |
| 图形栈 | `hardware.graphics.enable` 和 32-bit 支持 | 已有 |
| ZFS | 当前强制关闭 | 与 latest 内核兼容性取舍一致 |
| ROG 内核支持 | ROG 变体启用 asusd、asus-armoury | 已有，需实机验证 |
| NVIDIA | ROG 变体启用稳定驱动、open kernel module、modesetting | 已有；PRIME/MUX 路由仍需按设备拓扑配置 |
| SSD TRIM | NixOS `services.fstrim.enable` 默认开启，默认每周运行 | 已有，不需要重复添加 |

没有发现通用镜像缺少基本显卡固件或图形栈声明。目标设备的 Wi-Fi、声卡、亮度、休眠、NVIDIA 恢复等仍属于硬件实测项目，不能仅凭模块声明判定正常。

### 2. systemd、用户会话与桌面启动

| 项目 | 当前配置 | 审查结论 |
|---|---|---|
| 默认启动目标 | greetd 模块将 systemd 默认目标设为 graphical.target | 已有 |
| 登录会话 | greetd + niri-session | 已有 |
| 图形回退 greeter | 本次改为 ReGreet | 原先使用文本界面，已修正 |
| Niri systemd 环境 | `niri.enableDefaultPath = false` | 正确，保留 niri-session 导入的 PATH |
| D-Bus | 由 NixOS 桌面与 Portal 模块集成 | 已有 |
| Polkit | polkit + polkit-gnome user service | 已有 |
| 密钥环 | GNOME Keyring + greetd PAM hook | 已有 |
| Home Manager | 开机时激活 nixos 用户配置 | 已有 |
| 持久化挂载 | greetd 等待 home/shared mount 尝试及 HM 激活 | 已有 |

Niri 应通过 `niri-session` 启动，而不是直接运行 `niri`；前者负责导入会话环境并连接 systemd user session。当前配置符合 Niri 的 NixOS 集成建议。

### 3. Wayland 桌面集成

- Niri：主 Wayland compositor。
- xwayland-satellite：XWayland 应用兼容。
- XDG Desktop Portal：已启用 GTK 与 GNOME 两个后端，并为 Niri 指定默认实现。
- FileChooser：指定 GTK 后端。
- ScreenCast / Screenshot：由 GNOME Portal 后端提供，需实机验证屏幕共享和截图授权。
- GTK/dconf：dconf 已启用。
- Qt：NixOS Qt 模块已提供 qt5ct、qt6ct、Adwaita Qt 样式及插件发现；系统级配置将标准文件对话框委托给 Portal。
- Fcitx5：NixOS Fcitx5 聚合包已包含 Qt 5、Qt 6 和 GTK 插件；Rime、Wayland frontend 与环境变量已配置。
- Polkit Agent：通过 graphical-session.target 启动，避免依赖 shell 启动脚本。

没有发现需要再安装第二套 compositor、状态栏、通知守护进程或第二套 Portal 的依据。

### 4. 网络、音频、电源和设备管理

| 子系统 | 当前配置 | 结论 |
|---|---|---|
| 网络 | NetworkManager | 已有 |
| 音频服务 | PipeWire + WirePlumber | 已有 |
| PulseAudio 兼容 | PipeWire Pulse | 已有 |
| ALSA | 启用，含 32-bit 支持 | 已有 |
| 实时调度 | RTKit | 已有 |
| 蓝牙 | BlueZ + Blueman | 已有 |
| 电池状态 | UPower | 已有 |
| 通用电源策略 | power-profiles-daemon | 通用版启用 |
| ROG 电源策略 | ROG 版关闭 power-profiles-daemon，交由 asusd 管理 | 避免双重管理 |
| 可移动磁盘 | UDisks2 + GVFS | 已有 |
| SSD TRIM | NixOS 默认每周定时任务 | 已有 |

NetworkManager、PipeWire、BlueZ、UPower、UDisks2 等已覆盖普通笔记本桌面所需的核心服务。没有必要为了“完整”再并行启用传统 PulseAudio、另一套网络管理器或 TLP；尤其 ROG 版不应让 TLP / power-profiles-daemon 与 asusd 同时控制平台功耗策略。

### 5. 持久化 HOME 与启动顺序

当前设计顺序为：

1. systemd 尝试挂载可选 `/home` 与 `/shared`。
2. Home Manager 在 HOME 挂载尝试之后激活。
3. greetd 等待挂载尝试和 Home Manager 激活。
4. greetd 启动 Niri 用户会话。
5. Niri 启动 Noctalia、swayidle，并触发 XDG autostart 目标。

挂载使用 `nofail` 和 5 秒设备超时；磁盘不存在时不应阻止系统继续启动。这里的关键验收条件是：HOME 盘存在时绝不能在挂载前运行 HM 并向临时 HOME 写配置；HOME 盘不存在时系统仍能进入临时会话。

## 开机自动启动审查

### 系统级服务

| 服务 | 启动方式 | 判断 |
|---|---|---|
| greetd | graphical.target | 必需 |
| NetworkManager | 系统服务 | 必需 |
| PipeWire / WirePlumber | 用户音频会话 | 必需 |
| Bluetooth / UPower / UDisks2 | 系统服务或 D-Bus 激活 | 桌面基础设施 |
| Jackett | 系统服务，开机启动 | 应用级后台服务，不属于系统基础设施 |
| FlareSolverr | 系统服务，开机启动 | 应用级后台服务，不属于系统基础设施 |
| asusd | ROG 版系统服务 | ROG 必需 |
| 电池上限 / 键盘灯 | ROG 版 oneshot，multi-user.target | 按当前硬件偏好执行 |

Jackett 和 FlareSolverr 当前是开机启动的常驻应用服务。它们不是 Niri 桌面正常运行的依赖；是否继续开机启动，应按是否需要 qBittorrent 搜索后台能力决定。本次保留现有行为，不擅自改变下载工作流。

### 用户会话级服务

| 项目 | 启动方式 | 判断 |
|---|---|---|
| Noctalia | Niri `spawn-at-startup` | 必需；HM systemd 自动启动已关闭，避免重复 |
| swayidle | Niri `spawn-at-startup` | 必需 |
| Fcitx5 | NixOS 输入法模块 / XDG autostart | 必需 |
| Polkit GNOME Agent | graphical-session.target | 必需 |
| KDE Connect | Home Manager user service | 用户功能，按需保留 |
| Thunar 设置初始化 | graphical-session.target oneshot | 一次性用户配置 |

Clash Mi、ROG Control Center 和一般 GUI 应用没有配置为桌面登录时自动启动；这符合按需启动原则。

## 未启用但不应直接判定为缺失的服务

- **Plymouth**：当前没有配置启动动画。它可以遮蔽内核和 systemd 启动阶段的控制台切换，但不是桌面会话的运行依赖。本次先修正文本 greeter；如果实机仍有明显启动画面闪烁，再单独评估 Plymouth 与目标机器 KMS/NVIDIA 的兼容性。
- **fwupd**：当前没有启用固件更新守护进程。它对支持 LVFS 的设备有价值，但固件覆盖率依赖具体机型和厂商；应先检查目标 ASUS 型号的设备支持，再决定是否加入。
- **Avahi / mDNS**：当前没有启用局域网服务发现。NetworkManager 的基本联网和 DNS 不依赖 Avahi；只有需要自动发现局域网打印机、共享服务或其他 mDNS 设备时才需要。
- **systemd-resolved**：没有单独启用。当前由 NetworkManager 负责连接和 DNS 管理，不构成 DNS 服务缺失。
- **传统 Xorg Display Manager / 完整 GNOME 或 KDE 桌面**：当前明确采用 Niri + greetd，不需要再叠加 GDM/SDDM 或另一套桌面会话。

这些项目应按硬件支持和实际工作流决定，不应仅因其他发行版默认启用就全部加入。

## 本轮确认与修复

- [x] 将文本模式 tuigreet 回退界面替换为 ReGreet 图形界面。
- [x] 保留正常自动进入 Niri 的行为。
- [x] 移除 `useTextGreeter = true` 引起的文本 TTY 专用配置。
- [x] 移除重复声明的 greeter 用户和组。
- [x] 保留正确的 niri-session / systemd user PATH 集成。
- [x] 核对 Qt、Fcitx5、Portal、Polkit、Keyring、音频、网络、电源、可移动存储和 TRIM，没有为了凑清单重复安装组件。

## 新 ISO 实机验收

- [ ] 冷启动：观察是否仍出现命令行界面或明显 VT 闪烁。
- [ ] 检查 `systemctl status greetd` 和 `journalctl -b -u greetd`。
- [ ] 检查 `journalctl --user -b -u niri` 与 `systemctl --user is-active graphical-session.target`。
- [ ] 验证 Niri 正常退出后显示 ReGreet，而不是回到命令行。
- [ ] 验证 HOME 盘缺失时仍能启动；盘存在时 HM 在挂载后执行。
- [ ] 验证 Noctalia、Fcitx5、Polkit Agent、Portal 和 KDE Connect 各启动一次，没有重复进程。
- [ ] ROG 版验证 asusd、充电上限、键盘灯、NVIDIA 驱动和休眠恢复。

## 审查结论

当前基础设施总体覆盖完整。最明确的启动体验问题不是缺少一个大型桌面环境，而是原配置主动选择了文本 greeter，并为它启用了文本 TTY 模式。本次保留自动登录，改用图形化 ReGreet 作为失败回退界面。

另一个需要明确记录的长期设计约束是：该镜像仍使用无密码自动登录和免密码 sudo 的 Live 用户策略。它适合可信物理环境中的个人设备，但不等同于安全的多用户安装系统。
