# ASUS ROG / Zephyrus 硬件说明

ROG 变体在通用 Live 镜像基础上启用 ASUS 控制服务、主线 Armoury 内核驱动和 NVIDIA 专有驱动。实际功能取决于具体机型、BIOS/EC 固件和显示连接拓扑。

## 两个变体共用的内核基线

- modules/core/base.nix 当前统一设置 boot.kernelPackages = pkgs.linuxPackages_latest；Generic 和 ROG 并没有分别固定 LTS / Linux 7.3。
- flake.lock 固定当前 Nixpkgs 修订，因此某次构建的内核可复现；主动更新 Flake lock 后，linuxPackages_latest 可能切换到新的内核系列。
- boot.supportedFilesystems.zfs = lib.mkForce false 位于共用基础模块，因此两个变体都禁用 ZFS。这不是 ROG 独有设置。

## ROG 变体额外启用的内容

- services.asusd.enable = true 和 programs.rog-control-center.enable = true 提供 asusd / asusctl 与 ROG Control Center；控制中心不自动启动。
- asusctl battery limit 80 在 asusd 启动后设定 80% 充电上限。
- 显式加载内核自带的 asus-armoury 模块，不依赖第三方 DKMS 模块。
- 强制关闭 services.power-profiles-daemon，避免其与 asusd 同时管理 platform profile / EPP。
- NVIDIA 稳定驱动从 config.boot.kernelPackages.nvidiaPackages.stable 选择，以匹配当前内核包集；启用 NVIDIA 开源内核模块。
- 不自动配置 PRIME Offload / Sync，也不猜测显卡 PCI Bus ID。

## NVIDIA / PRIME 注意事项

此配置安装 NVIDIA 驱动，但安装驱动不代表已经完成独显直连、MUX 切换或 PRIME 路由。实际设备启动后先检查：

- uname -r
- lspci -nn | grep -E 'VGA|3D|Display'
- nvidia-smi
- lsmod | grep -E 'nvidia|asus_armoury'

需要 PRIME 时，再依据本机 lspci -nn 的实际 PCI Bus ID 和显示拓扑单独设置 hardware.nvidia.prime。不要照抄其他机型的 Bus ID。

## ASUS 控制功能

- asusctl --version
- asusctl battery info
- asusctl profile list
- systemctl status asusd
- modinfo asus-armoury

asus-armoury 是内核驱动，不是 asusctl 用户态包的一部分。若 modinfo 找不到模块，先核对实际启动的内核及其模块闭包。

不要同时启用 power-profiles-daemon 或 tuned 来管理同一套平台电源策略。键盘背光、风扇和电池阈值应按具体机型逐项验证，不要假定每个接口都存在。
