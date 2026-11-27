# ASUS ROG / Zephyrus 硬件说明

`iso-rog` 只是通用 Live 镜像 + ASUS `asusd` 控制模块，不代表为某一台 ROG 自动配置好了全部 GPU 功能。

## 已启用内容

- `services.asusd.enable = true`。
- `pkgs.asusctl` 工具。
- `boot.kernelPackages = pkgs.linuxPackages_latest`（仅在 ROG 选项启用时作为默认值）。
- 强制关闭 `services.power-profiles-daemon`，避免 asusd 与另一个 daemon 同时写 platform profile / EPP。

这个处理参考 asusctl 上游 NixOS 指南。指南目前建议 Linux 6.19 或更高版本，但是否适合特定笔记本仍取决于固件、ACPI 和内核支持。跟踪 unstable/latest 也意味着每次锁文件更新都可能带来行为变化。

## 未自动启用内容

- NVIDIA 专有驱动。
- PRIME Offload / Sync。
- `hardware.nvidia.prime` Bus ID。
- 独显直连模式或 BIOS 图形模式切换。
- 风扇曲线和键盘背光策略。

原因是 RTX 4060 Laptop 的 PCI Bus ID、固件能力和显示连接拓扑因具体 Zephyrus 型号而异。配置前请在目标设备运行：

```bash
lspci -nn | grep -E 'VGA|3D|Display'
nvidia-smi
```

如果 NVIDIA 驱动未加载，`nvidia-smi` 可能不可用；`lspci -nn` 仍可确认 PCI 设备。再依据 NixOS 官方 NVIDIA 文档确认驱动版本、open kernel module 选择、PRIME bus IDs 和 modesetting 选项。

## 使用注意

ROG 版 Live 镜像在目标机器启动后，先检查：

```bash
asusctl --version
asusctl profile list
systemctl status asusd
```

不要同时再启用 power-profiles-daemon 或 tuned 来管理同一套平台电源策略。键盘背光、风扇和电池充电阈值应按具体机型逐项测试，不要在通用 ISO 中假定每个接口都存在。
