# NixOS CN Live

**中文优先、面向个人日常使用的 NixOS 桌面环境**

本项目通过 GitHub Actions 构建可启动的 NixOS Live ISO，并以 SSD 上的 ISO 启动、独立持久化 HOME 与 SHARED 分区的方式作为个人主力桌面环境。它不再只是临时救援或备份系统：桌面应用、中文输入、开发工具、硬件支持和用户配置都按长期日常使用的要求维护。

系统根文件系统仍来自 ISO；用户数据和可写应用配置保存在独立的持久化 HOME 分区。更换 ISO 时，持久化 HOME 中的用户文件和应用配置继续保留。相关挂载和启动顺序见 `modules/core/persistent-storage.nix`。

## 系统完整性审查

当前主力桌面完整性审查及待决功能见 [PRIMARY-DESKTOP-AUDIT.md](docs/PRIMARY-DESKTOP-AUDIT.md)。其中区分了已经配置的基础设施、确认缺失的桌面功能，以及需要根据实际使用决定是否加入的可选组件。

## 已知问题

### 待处理

（暂无）

### 已处理，待验证

* 腾讯会议笔记本摄像头与屏幕共享：保留 Nixpkgs WeMeet 自带的摄像头兼容库和 Wayland 屏幕共享 Hook；启动器改用 XWayland/XCB，EGL 厂商交由 GLVND 自动选择；新增 guvcview，可先独立检查 UVC/V4L2 摄像头采集链路，再分别验证 WeMeet 的摄像头与共享。
* Stellarium DE440：改为在每次启动 Stellarium 前写入可写的用户配置，显式启用 DE440 并设置星历文件绝对路径，保留其他用户配置；仍需确认应用实际加载 DE440。
* qBittorrent 搜索插件：启动初始化任务将 Jackett Nova3 插件、API 配置和搜索开关写入当前用户目录；FlareSolverr 配置失败不再阻止插件安装，仍需在 qBittorrent 中验证搜索。
* Jackett：公共索引器配置任务改为独立等待 Jackett 并以服务账户运行，不再依赖 qBittorrent 初始化；定时器会重试未配置索引器，仍需检查实际启用结果。
* Shift + Super + D 显示器设置：恢复此前使用的 `wdisplays`，移除导致问题的 Niri Display Settings 自定义包与快捷键入口；显示器调整仍需在实机验证。
* VSCode无法正常加载Markdown样式表（似乎是Markdown样式表有问题，Windows下也无法加载）：通过将路径改为CDN下载，Windows验证通过。

