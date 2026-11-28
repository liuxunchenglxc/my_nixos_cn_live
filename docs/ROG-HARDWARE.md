# ASUS ROG / Zephyrus 硬件说明

ROG 版在通用 Live 镜像基础上启用 ASUS 控制服务、Linux 7.3 内核、内核自带的 Armoury 驱动，以及 NVIDIA 专有驱动。硬件功能仍取决于具体机型、BIOS/EC 固件和显示连接拓扑。

## 已启用内容

- `services.asusd.enable = true` 与 `programs.rog-control-center.enable = true`，提供 `asusctl` / ROG Control Center；控制中心不自动启动，避免在 Live 桌面额外启动常驻托盘进程。
- 固定使用 `pkgs.linuxPackages_7_3`，不会随 `linuxPackages_latest` 的别名变化而意外升级到别的内核系列。
- 显式加载 Linux 6.19+ 主线内核提供的 `asus-armoury` 模块；不依赖已归档的第三方 DKMS 驱动。
- 强制关闭 `services.power-profiles-daemon`，避免它与 `asusd` 同时管理 platform profile / EPP。
- 启用 NVIDIA 稳定驱动及开源内核模块，驱动包从 `config.boot.kernelPackages.nvidiaPackages.stable` 选取，与 Linux 7.3 内核匹配。
- 只在 ROG 版启用 NVIDIA。通用版维持原有 NixOS 默认内核和显卡配置。
- 为避免 OpenZFS 内核模块尚未支持 Linux 7.3 时导致 ISO 求值失败，ROG Live 镜像不包含 ZFS 内核模块；保留 ext2/3/4、Btrfs、CIFS、F2FS、NTFS、VFAT 和 XFS。
- ROG Control Center 保留通知总开关，但默认关闭 dGPU 模式变化与 dGPU 状态变化两类通知（`receive_notify_gfx` / `receive_notify_gfx_status`）；其他通知类别及托盘仍可使用。首次创建的用户配置位于 `~/.config/rog/rog-control-center.cfg`，可以继续手动调整。

## NVIDIA / PRIME 注意事项

此配置会安装并启用 NVIDIA 驱动，但不会猜测 RTX 4060 Laptop 的 PCI Bus ID，也不会擅自启用 PRIME Offload / Sync、独显直连或 BIOS MUX 模式。具体 Zephyrus 子型号、BIOS 和 PCI 拓扑可能不同。

在目标机器启动后先检查：

```bash
uname -r
lspci -nn | grep -E 'VGA|3D|Display'
nvidia-smi
lsmod | grep -E 'nvidia|asus_armoury'
```

如需 PRIME，再依据本机 `lspci -nn` 的真实 PCI Bus ID 单独配置 `hardware.nvidia.prime`。不要照抄其他型号的 Bus ID。

## ASUS 控制功能

```bash
asusctl --version
asusctl profile list
systemctl status asusd
modinfo asus-armoury
```

`asus-armoury` 是内核驱动，不是 `asusctl` 用户态包的一部分。Linux 7.3 内核包含该主线驱动；如果 `modinfo` 找不到模块，应先确认启动的确实是本镜像的 7.3 内核。

不要同时再启用 power-profiles-daemon 或 tuned 来管理同一套平台电源策略。键盘背光、风扇和电池充电阈值应按具体机型逐项测试，不要假定每个接口都存在。
