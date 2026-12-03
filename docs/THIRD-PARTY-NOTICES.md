# 第三方内容与授权说明

本文只记录当前 Flake / NixOS 配置中可以从仓库和锁定输入核对的来源。第三方软件、数据和字体继续受各自上游许可证及软件许可约束；被打包进 ISO 不会改变其许可证。

## 中文输入法与语料

- **Oh My Rime / 薄荷输入法**：由 Flake input oh-my-rime 固定到 flake.lock 中的提交；该提交包含 GNU GPL version 3 LICENSE。项目方案目录和词库可能整合其他上游内容，使用及再分发时还应遵守对应文件/数据的上游声明。项目主页：https://github.com/Mintimate/oh-my-rime
- **Wanxiang 语法模型**：系统构建从本人 my_nixos_bins_version 的 WanXiangLTS_20261118 release 获取 wanxiang-lts-zh-hans.gram。该 release 说明其文件固定自 amzxyz/rime-wanxiang-data 2026-11-18 的 LTS 文件；上游数据仓库根目录声明 CC BY 4.0，并明确第三方代码/数据可能有独立许可证。再分发该模型时应保留归属、许可及相关 NOTICE。来源：https://github.com/amzxyz/rime-wanxiang-data
- **Fcitx5 Mint Theme**：通过 Flake input fcitx5-theme-mint 引用 witt-bit/fcitx5-theme-mint，锁定版本声明 Apache-2.0；安装包同时保留上游 LICENSE 文件。
- **Fcitx5 / librime**：由锁定的 Nixpkgs 提供；各组件及 addons 以 Nixpkgs 对应 package metadata 和上游许可证为准。

本配置没有安装 rime-moegirl 或 rime-zhwiki，因此旧版本文档中关于萌娘百科 CC BY-NC-SA 或中文维基词条 FDL/CC-BY-SA 的描述不适用于当前镜像。

## 桌面与系统组件

- **Niri Display Settings**：源代码通过 Flake input niri-display-settings 固定，upstream repository 随附 MIT LICENSE：https://github.com/SHORiN-KiWATA/niri-display-settings
- **Noctalia**：通过 Flake input 固定至上游 Cachix 分支快照；MIT LICENSE 随 Live 镜像安装到 `/etc/nixos-cn-third-party-licenses/noctalia/LICENSE`。依赖见 https://github.com/noctalia-dev/noctalia
- **Clash Mi**：系统使用固定版本的官方 AppImage 并由 Nix 包装；应用源代码及许可证见 https://github.com/KaringX/clashmi
- **qBittorrent Jackett 搜索插件**：从锁定的 qbittorrent/search-plugins 输入复制 `nova3/engines/jackett.py`；上游仓库采用 GNU GPL version 2，bootstrap 会将上游 LICENSE 与插件一同安装到用户的搜索引擎目录。
- **Waterfox、WPS、微信、腾讯会议、FDM、Steam、NVIDIA**：根据软件源与 Nixpkgs package metadata 采用各自许可证、专有软件许可或再分发条款。不能把它们统称为本仓库原创软件，也不能把本仓库的 AGPL-3.0 LICENSE 理解为替这些软件重新授权。
- **字体**：Nixpkgs 提供的每个字体包保留其上游许可证；阿里巴巴普惠体还会把上游字体仓库提供的许可证文件复制到输出目录。

## Nixpkgs 非自由软件策略

当前 modules/core/base.nix 设置：

    nixpkgs.config.allowUnfree = true;

这会全局允许 Nixpkgs 中标记为非自由的软件包，而不是仅放行某几个包。此设置是为了容纳当前预装应用的策略选择，但它也意味着 Nixpkgs 不会通过 allowUnfree 帮助过滤所有非自由软件。构建产物中每个第三方应用仍须遵守各自的许可及再分发条件。

如需确认某个具体包的许可，应以当前 flake.lock 对应 Nixpkgs 修订中的包定义、上游发行包内随附许可文件和软件供应方条款为准。本文不构成法律意见。
