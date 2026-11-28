# ASUS ROG / Zephyrus 硬件说明

ROG 变体在通用 Live 系统的基础上启用 ASUS 用户态控制、主线 Armoury 内核驱动和 NVIDIA 驱动。配置面向带 Intel 核显与 RTX 40 系列独显的 ROG 笔记本；不会猜测 PCI Bus ID、显示路由或 BIOS MUX 状态。

## 内核与 ZFS

- 通用版和 ROG 版统一使用 `pkgs.linuxPackages_7_3`，锁定 Linux 7.3.y 系列，而不是让 `linuxPackages_latest` 在未来自动跳到 7.4。
- ROG 变体对内核配置显式设置 `ASUS_WMI = module` 与 `ASUS_ARMOURY = module`，并在启动时加载 `asus-armoury`。该驱动是 Linux 主线内核的一部分，不是 DKMS 或单独的用户态安装包。
- `ASUS_ARMOURY` 依赖 `ASUS_WMI`；相关 Kconfig 选项会由内核配置依赖关系处理。可用 `modinfo asus-armoury` 与 `lsmod` 检查最终镜像是否包含并加载模块。
- 当前 OpenZFS 2.4.4 的内核支持范围未覆盖 Linux 7.3，因此只禁用 `boot.supportedFilesystems.zfs`。ext4、Btrfs、NTFS、exFAT、FAT、XFS 等其他文件系统支持仍保留。此 ISO 不适合作为 ZFS 安装/救援介质。
- Linux 7.3 是固定的主线稳定系列而非 LTS。系列维护结束后，Nixpkgs 可能移除对应 package set；更新仓库时应迁移到届时仍受维护的内核系列。精确点版本由 Flake 锁定的 Nixpkgs revision 决定。

## 已启用功能

- `services.asusd.enable = true`：启动 ASUS 用户态控制服务。
- `programs.rog-control-center.enable = true`：将 ROG Control Center 放入系统；`autoStart = false`，不会在登录时额外自动打开窗口。
- `services.power-profiles-daemon` 被强制关闭，避免与 asusd 同时写入 `platform_profile` 和 CPU EPP。
- `asus-armoury` 主线内核模块；它暴露的具体属性仍取决于笔记本型号、BIOS/EC 固件和硬件能力。
- NVIDIA 驱动使用当前 `boot.kernelPackages.nvidiaPackages.stable`，并启用 Ada 世代显卡可用的开源内核模块与 DRM modesetting。
- ROG Control Center 的 `~/.config/rog/rog-control-center.cfg` 将 `notifications.enabled` 设为 `false`。该字段对应应用设置界面里的 dGPU 状态通知开关；ROG Control Center 本身仍可手动启动，Noctalia 的桌面通知不受影响。Home Manager 只在首次创建时写入默认配置，后续保留用户修改。

## NVIDIA 驱动与 PRIME 的边界

驱动包已进入 ROG 系统，且 NVIDIA 内核模块来自与运行内核相同的 `boot.kernelPackages`。这不等于 PRIME 或独显直连已完成配置：

- 不自动填写 `hardware.nvidia.prime` 的 Bus ID。
- 不切换 BIOS MUX / 独显直连模式。
- 不擅自设置 PRIME Offload 或 Sync。

在目标笔记本上先运行：

```bash
lspci -nn | grep -E 'VGA|3D|Display'
lsmod | grep -E 'nvidia|asus_armoury|asus_wmi'
nvidia-smi
```

`nvidia-smi` 只有在驱动模块成功加载并与设备匹配后才能工作。若需要 PRIME Offload/Sync，应以 `lspci -nn` 的实际 PCI 地址为依据，再补充相应配置。Niri 与 NVIDIA 的组合还应在实机上测试 modesetting、渲染和休眠/唤醒，不要把驱动进入系统闭包视为图形链路已完全验收。

## 推荐验收

```bash
uname -r
asusctl --version
asusctl profile list
systemctl status asusd
modinfo asus-armoury
lsmod | grep -E 'asus_armoury|asus_wmi'
nvidia-smi
```

不要同时启用 power-profiles-daemon 或 tuned 来管理同一套平台电源策略。风扇曲线、键盘背光、充电阈值和 TDP 应按具体机型逐项测试；驱动已安装不代表所有 ASUS WMI 接口都受该型号支持。
