# 第三方内容与授权声明

## Rime 萌娘百科词库（rime-moegirl）

本 Live ISO 包含 Nixpkgs 包 `rime-moegirl`。在本项目当前锁定的 Nixpkgs 修订中，其包定义位于：

- Nixpkgs package definition: <https://github.com/NixOS/nixpkgs/blob/2786a2a72088ecf32aea5b3ec52099e6a7cff78f/pkgs/by-name/ri/rime-moegirl/package.nix>
- Upstream release/source: <https://github.com/outloudvi/mw2fcitx/releases>
- Data source: <https://zh.moegirl.org.cn/>

Nixpkgs 包元数据声明两项授权：

- MIT：用于词库打包/转换工具；
- **Creative Commons Attribution-NonCommercial-ShareAlike 3.0（CC BY-NC-SA 3.0）**：适用于萌娘百科词条数据。

萌娘百科词条数据因此受以下条件约束：

1. **署名（BY）**：再分发时保留适当署名、许可链接及变更说明（如有）；
2. **非商业（NC）**：不得将该词条数据用于主要目的为商业优势或金钱报酬的使用；
3. **相同方式共享（SA）**：分享基于该材料制作的改编材料时，须按原许可或兼容许可发布。

本仓库通过 NixOS 的 `nixpkgs.config.allowUnfreePredicate` 精确放行 `rime-moegirl` 与 ROG 版所需的 `nvidia-x11` 包；没有全局开启 `allowUnfree`。`nvidia-x11` 是 NVIDIA 专有驱动，按其随包许可条款使用；该驱动与萌娘百科词条数据的 CC BY-NC-SA 条款相互独立。

项目作者接受上述非商业与相同方式共享限制。你可以在符合 CC BY-NC-SA 3.0 的前提下使用或分享包含该词库的 Live ISO；**不得将包含该词库的镜像用于商业发行或其他不符合 NC 条件的用途**。如需商业使用，请从构建配置中移除 `rime-moegirl`，或先从权利人处取得单独授权。

本说明用于识别第三方内容与上游许可，不构成法律意见。若上游许可或 Nixpkgs 包元数据发生变化，应以实际随包发布的许可文本及上游声明为准。

## NVIDIA 驱动（仅 ROG 变体）

ROG Live 镜像启用 Nixpkgs 的 `nvidia-x11` 稳定驱动包。该包属于 NVIDIA 专有软件，使用与再分发应遵守随包提供的 NVIDIA 软件许可及适用的再分发条件。项目只在 `allowUnfreePredicate` 中单独放行 `nvidia-x11`，不全局放开 Nixpkgs 的非自由软件检查。
