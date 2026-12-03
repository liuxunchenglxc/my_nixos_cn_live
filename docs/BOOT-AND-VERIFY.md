# 启动与验证

## 第一次启动

1. 使用 UEFI 从 U 盘启动；镜像支持 EFI 和 USB boot。
2. Live 系统默认由 greetd 自动进入 `nixos` 用户的 Niri 会话。官方安装介质配置还会给 `root` 设置空初始密码；该镜像关闭 SSH，只应作为临时本地 Live 环境使用。
3. Noctalia 应显示面板；`Mod+Space` 打开 Launcher，`Mod+S` 打开 Control Center。
4. Fcitx5 应在会话启动后运行，默认 Rime 输入法为薄荷拼音全拼（`rime_mint`）；按 `Mod+Shift+Space` 切换输入法开关，按 F4 或 Ctrl+` 打开 Rime 方案菜单，可切换小鹤双拼。
5. 按 `Mod+Shift+D` 打开 Niri Display Settings，核对分辨率、刷新率和缩放。先预览设置，确认倒计时无误后保存；应用会备份并校验 Niri 配置。
6. `Mod+Shift+C` 打开 GNOME Calculator。MPV 右键菜单应显示中文并在窗口/全屏模式保持固定字号，选择“退出”应结束 MPV 进程；之后应能正常再次启动 MPV。
7. 通过 NetworkManager 连接网络；需要代理时手动打开 Clash Mi 并导入个人配置。

## 首轮功能核查

在终端运行：

```bash
niri --version
fcitx5-remote -n
fcitx5-diagnose
wpctl status
nmcli device status
lsblk -o NAME,SIZE,MODEL,TYPE,MOUNTPOINTS
lspci -nn | grep -E 'VGA|3D|Display'
```

默认 ROG 镜像额外运行：

```bash
systemctl status asusd
asusctl profile list
modinfo asus-armoury
lsmod | grep -E 'asus_armoury|asus_wmi'
rog-control-center --version 2>/dev/null || command -v rog-control-center
nvidia-smi
```

NVIDIA 的 PRIME Offload/Sync 仍须按 `lspci -nn` 的设备地址和显示拓扑单独设置；驱动已安装不等于自动完成 MUX/PRIME 路由。

检查启动日志：

```bash
journalctl -b -p warning
journalctl --user -b | grep -Ei 'niri|noctalia|fcitx|portal|polkit'
```

## 在虚拟机中先验收

推荐先用 QEMU/KVM 或 GNOME Boxes 验证基本桌面和输入法，再在笔记本实机验收 Wi-Fi、音频、亮度和 NVIDIA。虚拟机通常不能覆盖 ROG ACPI、风扇和独显 PRIME 等硬件路径。

## 离线边界

ISO 已将其软件运行时闭包放进镜像，因此桌面本身不需要启动时重新从 GitHub 下载包。离线状态下仍然无法浏览互联网、更新配置、下载订阅或安装镜像中没有的软件。

## 安装到硬盘

此镜像仍然是 NixOS Live / 安装介质，包含 NixOS 安装环境，但仓库没有集成 Calamares 或自动分区脚本。`/etc/nixos-cn-live` 是 Live ISO 配置源，不是经过目标硬件检测、磁盘分区和用户初始化的最终主机配置。安装前必须单独准备目标主机的 `hardware-configuration.nix`、文件系统布局、用户、引导和硬件模块；不要直接把 Live 自动登录配置当作长期系统设置。
