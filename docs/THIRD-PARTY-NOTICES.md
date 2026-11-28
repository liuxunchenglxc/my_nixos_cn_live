# 第三方内容与授权声明

## Rime 萌娘百科词库（rime-moegirl）

本 Live ISO 包含 Nixpkgs 包 `rime-moegirl`。Nixpkgs 当前包定义可在以下位置核对：

- Nixpkgs package definition: <https://github.com/NixOS/nixpkgs/blob/nixos-unstable/pkgs/by-name/ri/rime-moegirl/package.nix>
- Upstream release/source: <https://github.com/outloudvi/mw2fcitx/releases>
- Data source: <https://zh.moegirl.org.cn/>

Nixpkgs 包元数据声明两项授权：

- MIT：用于词库打包/转换工具；
- **Creative Commons Attribution-NonCommercial-ShareAlike 3.0（CC BY-NC-SA 3.0）**：适用于萌娘百科词条数据。

萌娘百科词条数据因此受以下条件约束：

1. **署名（BY）**：再分发时保留适当署名、许可链接及变更说明（如有）；
2. **非商业（NC）**：不得将该词条数据用于主要目的为商业优势或金钱报酬的使用；
3. **相同方式共享（SA）**：分享基于该材料制作的改编材料时，须按原许可或兼容许可发布。

本仓库通过 NixOS 的 `nixpkgs.config.allowUnfreePredicate` 只允许 `rime-moegirl` 这一指定包参与构建；没有全局开启 `allowUnfree`，也没有因此放行其他受限软件包。

项目作者接受上述非商业与相同方式共享限制。你可以在符合 CC BY-NC-SA 3.0 的前提下使用或分享包含该词库的 Live ISO；**不得将包含该词库的镜像用于商业发行或其他不符合 NC 条件的用途**。如需商业使用，请从构建配置中移除 `rime-moegirl`，或先从权利人处取得单独授权。

本说明用于识别第三方内容与上游许可，不构成法律意见。若上游许可或 Nixpkgs 包元数据发生变化，应以实际随包发布的许可文本及上游声明为准。


## Niri Display Settings

Live 镜像额外打包了 [Niri Display Settings](https://github.com/SHORiN-KiWATA/niri-display-settings)，用于通过 Niri IPC 调整显示器并安全修改 Niri KDL 配置。其上游仓库采用 MIT License；Flake 构建时从上游仓库获取源代码，并将上游 `LICENSE` 文件保留在安装包中。
