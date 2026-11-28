# NixOS CN Live

**中文优先的 NixOS Live ISO：Niri + Noctalia + Fcitx5/Rime + PipeWire + NetworkManager。**

这个仓库的目标通过 GitHub Actions 在云端把系统、桌面、中文输入法、常用工具和运行时依赖构建进一个可启动 ISO。下载 ISO 后，Live 桌面中的主要软件不需要在启动时从 GitHub 下载。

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
