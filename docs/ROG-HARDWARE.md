# ASUS ROG / Zephyrus 硬件说明

ROG 版只是通用 Live 镜像 + ASUS `asusd` 控制模块，不代表为某一台 ROG 自动配置好了全部 GPU 功能。

## 已启用内容

- `services.asusd.enable = true`。
- `pkgs.asusctl` 工具。
- 不覆盖 `boot.kernelPackages`：沿用 NixOS/Nixpkgs 默认内核。对本项目当前锁定的 Nixpkgs 修订，`pkgs.linuxPackages` / `linux_default` 指向 Linux 6.18 LTS；`linuxPackages_latest` 则指向 7.3.x。
- 强制关闭 `services.power-profiles-daemon`，避免 asusd 与另一个 daemon 同时写 platform profile / EPP。
- 沿用官方 `installation-cd-minimal.nix` 的文件系统支持配置，不再为规避非 LTS 内核的 ZFS 不兼容而手工排除 ZFS。当前锁定 Nixpkgs 的 OpenZFS 2.4.4 包元数据声明的内核支持范围为 4.18 至 7.2，因此 Linux 6.18 落在其范围内。

## 为什么选择 LTS，而不是 linuxPackages_latest

本项目面向 2023 年前后的 Intel Zephyrus。没有证据表明这台机器仅因为是 ROG 就必须使用 7.3.x。采用 NixOS 默认的最新 LTS，能避免不必要地引入快速变化的内核 ABI 和与外置内核模块的兼容问题，也避免把 ZFS 推到 OpenZFS 暂不支持的内核版本。

需要区分 ASUS 上游当前 `asusctl` 文档的要求：其当前指南把 Linux 6.19+ 作为完整支持基线，特别是 `asus-armoury` 驱动及相关 TDP/新式 Armoury 功能从 6.19 开始进入主线。因此本项目的 6.18 LTS 配置不承诺这些新功能。它仍包含 `asusd`/`asusctl`，用于探测和尝试设备已有的 ASUS WMI 功能；实际可用性取决于型号、BIOS/EC 固件和驱动接口。

对本机较实际的预期：

- 键盘背光、充电阈值、平台电源模式等传统接口，应按实际 sysfs/WMI 支持逐项测试。
- ASUS Linux FAQ 指出，独立自定义风扇曲线目前只支持 Ryzen ROG 笔记本；你的 i9 Intel 机型不应预期通过 `asusctl` 得到这项功能。
- 若后续确实需要 `asus-armoury` 的 TDP/新式 Armoury 功能，再单独建立非 LTS 测试变体，并同时验证 ZFS、NVIDIA 和所有内核模块；不要把 `linuxPackages_latest` 无条件设成默认值。

## 未自动启用内容

- NVIDIA 专有驱动。
- PRIME Offload / Sync。
- `hardware.nvidia.prime` Bus ID。
- 独显直连模式或 BIOS 图形模式切换。
- 自定义风扇曲线和键盘背光策略。

原因是 RTX 4060 Laptop 的 PCI Bus ID、固件能力和显示连接拓扑因具体 Zephyrus 型号而异。配置前请在目标设备运行：

```bash
lspci -nn | grep -E 'VGA|3D|Display'
nvidia-smi
```

如果 NVIDIA 驱动未加载，`nvidia-smi` 可能不可用；`lspci -nn` 仍可确认 PCI 设备。再依据 NixOS 官方 NVIDIA 文档确认驱动版本、open kernel module 选择、PRIME bus IDs 和 modesetting 选项。

## 使用注意

ROG 版 Live 镜像在目标机器启动后，先检查：

```bash
uname -r
asusctl --version
asusctl profile list
systemctl status asusd
```

不要同时再启用 power-profiles-daemon 或 tuned 来管理同一套平台电源策略。键盘背光和电池充电阈值应按具体机型逐项测试，不要在通用 ISO 中假定每个接口都存在。
