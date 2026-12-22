# 主力桌面系统完整性审查

## 审查目标与边界

本仓库当前以 SSD 启动的 NixOS Live 系统作为个人主力桌面环境：系统根文件系统来自 ISO，`/home` 与 `/shared` 是独立的可选持久化分区。审查标准因此从“能启动、能救援”提升为“日常桌面功能完整、应用集成一致、重启和更换 ISO 后用户数据仍可持续使用”。

本次审查以当前 `main` 的 NixOS 模块、Home Manager 配置、Niri 键位和 README 软件清单为依据。它是静态配置审查；没有在目标笔记本上验证外设，也没有声称所有应用已经完成运行时测试。

## 已经具备的基础设施

以下内容已经明确配置，不应因为应用界面简陋就重复安装同类组件：

- **图形会话**：Niri、Noctalia、greetd/tuigreet、XWayland（xwayland-satellite）。
- **桌面集成**：XDG Desktop Portal、GTK 与 GNOME Portal 后端、Polkit Agent、GNOME Keyring、dconf。
- **文件与可移动存储**：Thunar、Thunar Volume Manager、Thunar Archive Plugin、Tumbler、File Roller、UDisks2、GVfs。
- **音频与蓝牙**：PipeWire、WirePlumber、PulseAudio 兼容层、ALSA、RTKit、BlueZ、Blueman、Pavucontrol。
- **中文输入与字体**：Fcitx5、GTK 输入法插件、Rime、薄荷方案、万象语法模型、CJK 字体及 Emoji。
- **媒体和创作**：MPV、imv、GIMP、Inkscape、Krita、darktable、digiKam、Fooyin、Picard、Audacity、Rosegarden、Stellarium。
- **办公和开发**：WPS、WeChat、WeMeet、Okular、PDF Arranger、PDF4QT、VS Code、Git、Python、TeX Live Full、TeXstudio。
- **下载与网络**：Firefox、Waterfox、FDM、qBittorrent、Jackett、FlareSolverr、Clash Mi、KDE Connect。
- **存储与诊断**：GParted、GNOME Disks、常见文件系统工具、cryptsetup、LVM、mdadm、SMART/NVMe 工具、PCI/USB/传感器诊断工具。
- **ROG 变体**：asusd、ROG Control Center、asus-armoury、NVIDIA 驱动和电池充电上限服务。

### Qt 集成核查

当前 `modules/desktop/niri.nix` 已启用 `qt.enable`，设置 `qt.platformTheme = "qt5ct"` 与 `qt.style = "adwaita-dark"`。NixOS 的 Qt 模块会自动安装 Qt 5 的 qt5ct、Qt 6 的 qt6ct，以及 Adwaita Qt 5/6 样式包，并设置 Qt 5/6 插件搜索路径。因此，**Qt 配置工具和样式插件本身并不是缺失项**。

真正缺少的是 Qtct 的标准对话框默认设置。Qt 应用可以使用自己的 QFileDialog，而 Niri 已经配置的 GTK FileChooser Portal 不会自动接管所有 Qt 原生对话框。本次在系统级 `/etc/xdg/qt5ct/qt5ct.conf` 与 `/etc/xdg/qt6ct/qt6ct.conf` 中设置 `standard_dialogs=xdgdesktopportal`，让支持该机制的 Qt 5/6 应用将标准文件对话框交给 XDG Desktop Portal，再由 Niri 配置的 GTK 后端显示。用户目录中的 qt5ct/qt6ct 配置仍可覆盖系统默认值。

Fooyin 的最终表现仍需在新 ISO 的真实桌面会话中验证；如果它绕过 Qt 标准对话框机制或使用自绘文件浏览器，此设置不会改变其界面。

## 已确认的功能缺口

### 1. 打印

当前配置没有启用 CUPS 打印服务，也没有配置打印机发现与管理界面。连接 USB 或网络打印机时，系统不具备完整的即插即用打印工作流。

可选补齐项：CUPS、Avahi（网络打印机发现，按网络环境决定）、system-config-printer。是否默认启用取决于是否需要日常打印；不应仅为了“软件看起来齐全”而启动常驻服务。

### 2. 扫描仪

当前没有启用 SANE，也没有扫描仪前端。若需要平板扫描仪或多功能一体机扫描，应补齐 SANE 后端与 Simple Scan（或同类前端）。

### 3. 截图工作流

系统安装了 `grim`、`slurp` 和 `wl-clipboard`，但 `home/niri/config.kdl` 没有 Print Screen 键位，也没有声明截图保存目录、命名规则或截图后编辑流程。因此底层命令存在，用户可直接使用的截图工作流尚未配置。

### 4. 桌面监控与进程管理

目前有 btop 终端监控工具，但没有图形化系统监视器。对 Niri 桌面而言这不是启动或运行的必要依赖；如果日常需要通过窗口查看 CPU、内存、磁盘和进程，可考虑单独增加 GUI 工具。

## 可选项：不应未经确认就全部加入

以下属于使用场景选择，不等同于基础系统缺陷：

| 功能 | 当前情况 | 可选补充 |
|---|---|---|
| 打印 | 未配置 | CUPS、打印机管理器、网络发现 |
| 扫描 | 未配置 | SANE、Simple Scan |
| 音频路由图 | 有 Pavucontrol，缺少 PipeWire 图形路由编辑器 | qpwgraph 或 Helvum |
| 截图标注 | 有 grim/slurp 命令，无完整快捷键工作流 | satty 或 swappy，配合 Niri 键位 |
| 磁盘空间可视化 | 有 GParted、GNOME Disks，无目录占用分析器 | Filelight 或 Baobab |
| Android MTP | 已启用 GVfs，但尚未验证实际设备发现与挂载 | 按需核验 GVfs MTP 后端及设备规则 |
| 游戏控制器 | Steam 已启用，未单独审查蓝牙/USB 手柄映射 | 按实际手柄验证 SDL/Steam Input |

不建议仅为补齐软件清单而安装完整 KDE/GNOME 桌面、第二套通知服务、第二套面板或重复的文件管理器。

## 后续运行时验证清单

静态声明只能证明配置写入仓库，不能证明应用实际使用它。下一次 ISO 实机验证至少应覆盖：

- [ ] Fooyin：Qt 文件选择器是否调用 GTK Portal；文件选择、目录选择和保存对话框分别检查。
- [ ] GTK 应用：文件选择器、文件拖放、默认应用打开。
- [ ] Thunar：USB 存储自动挂载、弹出、回收站、压缩与解压、图片/PDF/视频缩略图。
- [ ] Qt 5 与 Qt 6：暗色样式、字体、图标、Fcitx5 输入、Portal 对话框。
- [ ] 音频：蓝牙耳机、麦克风、应用音量、媒体键。
- [ ] 显示：屏幕缩放、亮度、截图、外接显示器。
- [ ] 持久化：更换 ISO 后，HOME 中的应用设置、浏览器数据、下载任务与桌面配置继续可用。
- [ ] ROG：电池阈值、平台性能模式、NVIDIA 图形会话与休眠恢复。

## 审查结论

仓库并不是“缺少大量基础桌面依赖”的状态：图形会话、文件管理、存储、音频、蓝牙、中文输入、媒体、办公和开发环境已经覆盖得相当广。当前更明显的问题是**少数完整桌面工作流没有接起来**，例如 Qt 标准文件对话框、截图快捷键、打印和扫描。

本次只直接修复可由现有配置明确支持的 Qt Portal 默认设置；打印、扫描等硬件与服务型功能列为待决项，避免在没有实际需求时增加常驻服务和 ISO 体积。
