# 启动与验证

## 第一次启动

1. 使用 UEFI 从 U 盘启动；镜像支持 EFI 和 USB boot。
2. Live 系统默认由 greetd 自动进入 `nixos` 用户的 Niri 会话。官方安装介质配置还会给 `root` 设置空初始密码；该镜像关闭 SSH，只应作为临时本地 Live 环境使用。
3. Noctalia 应显示面板；`Mod+Space` 打开 Launcher，`Mod+S` 打开 Control Center。
4. Fcitx5 应在会话启动后运行，默认 Rime 输入法为薄荷拼音全拼（`rime_mint`）；按 `Mod+Shift+Space` 切换输入法开关，按 F4 或 Ctrl+` 打开 Rime 方案菜单，可切换小鹤双拼。
5. 按 `Mod+Shift+D` 打开 wdisplays，核对分辨率、刷新率和缩放。应用前先确认选中的输出和模式；wdisplays 修改当前会话的显示布局，不会自动写入 Niri 配置文件。
6. `Mod+Shift+C` 打开 GNOME Calculator。MPV 右键菜单应显示中文并在窗口/全屏模式保持固定字号，选择“退出”应结束 MPV 进程；之后应能正常再次启动 MPV。
7. 通过 NetworkManager 连接网络；需要代理时手动打开 Clash Mi 并导入个人配置。
8. 若 SHARED 分区已连接，检查 `findmnt /data` 是否显示 UUID 对应的 NTFS3 文件系统；未连接时不应阻止桌面启动。
9. 若通过 Ventoy 启动且其数据分区映射可用，检查 `findmnt /ventoy`；该挂载使用 `/dev/mapper/VentoyPart`，独立于桌面服务启动。

## 首轮功能核查

检查 Stellarium 的 DE440 配置：

```bash
grep -A5 '^\[astro\]' ~/.stellarium/config.ini
readlink -f ~/.stellarium/config.ini
```

启动 Stellarium 后，在信息/天文设置中确认 DE440 已启用；仅看到文件存在并不足以证明应用正在使用它。

检查 Jackett 与 qBittorrent 自动配置：

```bash
systemctl status jackett jackett-qbittorrent-bootstrap jackett-public-indexers
journalctl -u jackett-qbittorrent-bootstrap -b
journalctl -u jackett-public-indexers -b
ls -l ~/.local/share/qBittorrent/nova3/engines/jackett.py ~/.local/share/qBittorrent/nova3/engines/jackett.json
grep -A3 '^\[Preferences\]' ~/.config/qBittorrent/qBittorrent.conf
```

在 qBittorrent 搜索选项卡中执行一次实际搜索，并分别测试 Jackett 索引器与 FlareSolverr。服务启动成功不等于索引器站点当前可用。

腾讯会议需要分别测试内置摄像头预览、会议中的摄像头采集及共享整个屏幕/单个窗口；检查 `/dev/video*` 和桌面 Portal/PipeWire 日志只能帮助定位，不能替代实际通话验证。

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
