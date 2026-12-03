# 桌面应用兼容性与持久化说明

本文记录 Live 镜像中几个容易被误认为“应用本身损坏”的桌面集成问题。

## Niri、X.Org 与 xterm

本镜像以 Niri 为 Wayland 合成器。Live 安装器的图形基础模块默认启用 X.Org；本项目关闭该 X.Org 服务和 xterm 桌面会话，传统 X11 应用通过 Niri 的 xwayland-satellite 运行。关闭 X.Org 服务并不等于关闭 XWayland。

## VS Code 与 Markdown Preview

VS Code 的 settings.json 必须由当前用户写入。Home Manager 的 userSettings 声明会将文件链接到只读 Nix store，因此此镜像改为首次激活时复制默认设置和 Morandi CSS 到用户配置目录。已有普通文件保留，用户可直接在 VS Code 中修改设置。

Markdown Preview 使用 CSS 文件的绝对路径；Markdown PDF Plus 继续使用同一份 CSS。

## WPS 与 Fcitx5

WPS Linux 包内置 Qt 5，而系统的 Wayland 输入法配置主要面向较新的 Qt 版本。WPS 启动器单独设置 QT_IM_MODULE=fcitx，并将 Qt 5 版本的 Fcitx platform-input-context 插件加入 QT_PLUGIN_PATH。此设置限定在 WPS 进程，不改变其他 Qt/Wayland 应用的输入法选择。

## 音频空闲挂起

WirePlumber 对 ALSA 输入和输出节点设置 session.suspend-timeout-seconds = 0，避免设备在短暂无声时被挂起。这样可以减少耳机/耳放重新上电时的继电器声或 pop/click；代价是音频设备保持活动状态，待机功耗可能略有增加。

## 腾讯会议、Wayland 与摄像头

Nixpkgs 的 WeMeet 包已经包含 Wayland 屏幕共享 Hook 和摄像头 EGL 兼容层。本项目的默认启动器显式选择 Mesa EGL vendor，同时保留原有 Hook。Niri 使用 GNOME 与 GTK Desktop Portal，并通过 PipeWire 提供屏幕共享；不要额外并行启动 wlroots Portal 实现来替换 Niri 的 GNOME 截屏路径。

摄像头能否工作仍取决于内核是否识别摄像头、设备节点权限和具体硬件。可在 Live 会话中用 v4l2-ctl --list-devices 或 ls -l /dev/video* 检查。GitHub Passkey/WebAuthn 登录本身不会调用普通笔记本摄像头：安全密钥、TPM/平台验证器和手机扫码属于不同认证路径；出现跨设备 QR 码时应由手机扫描。

## Stellarium 与 DE440

Stellarium Linux 用户配置位于 ~/.stellarium/config.ini。初始化脚本将该文件转换为用户可写文件，并显式写入 DE440 文件绝对路径及 flag_use_de440=true；不会覆盖 [init_location] 中用户自己保存的地点。

地点需要在 Stellarium 的 Location 窗口中设置，并使用 “Set as default” 保存；若启用自动 IP 定位，无法定位时会回退到巴黎。Live ISO 的用户家目录属于临时会话数据，真正重启 Live 系统后不会保留地点、应用偏好或其他用户文件。要跨系统重启保留这些数据，需要使用带持久化层的 Live 介质或将系统安装到有持久化家目录的磁盘。

## qBittorrent、Jackett 与 FlareSolverr

启动后自动配置流程会：

1. 从 Jackett 的 ServerConfig.json 读取 API key。
2. 在每个 /api/v2.0 请求中携带 apikey，将 FlareSolverr URL 设为 http://127.0.0.1:8191。
3. 把 qBittorrent Nova3 的 Jackett 搜索插件与 API 配置安装到用户目录，并启用搜索功能。
4. 将 Jackett 中未配置的公共索引器按默认设置逐个启用。

API key 只在本地服务与用户配置文件之间传递，不写入 Git 仓库。

## ASUS 电池充电上限

ROG 变体在 asusd.service 启动后运行 asusctl battery limit 80，把 EC 充电上限明确设为 80%，而不是只启用 UPower 阈值接口。可以用以下命令检查实际状态：

```sh
asusctl battery info
cat /sys/class/power_supply/BAT*/charge_control_end_threshold
```

电池上限是否生效最终取决于机型固件与内核暴露的 EC 接口；命令执行成功且阈值读回 80 才算验证通过。
