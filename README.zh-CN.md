# SM-T735（Samsung Galaxy Tab S7 FE LTE）Ubuntu Tablet Skill

> **⚠️ 型号限定：仅适用于 Samsung Galaxy Tab S7 FE LTE（SM-T735 / gts7xllite / Snapdragon 750G / aarch64）。**
> 不适用于其他三星型号、其他平板或手机；脚本会拒绝非 aarch64/无法识别的设备，除非显式覆盖。应用驱动或调优前请先核对硬件型号，**型号不符请勿刷写或套用**。

面向 **Samsung Galaxy Tab S7 FE LTE（SM-T735 / gts7xllite，aarch64）** 的 Ubuntu-on-microSD 配置、主题与 AI Agent 技能包。仓库根目录的 [`SKILL.md`](SKILL.md) 遵循 Agent Skills 的 `SKILL.md` + `scripts/references/assets` 组织方式；克隆到 Agent 的技能目录后，AI 可直接读取说明并调用幂等脚本，不需要人工逐项复制配置。

> **桌面状态更新（2026-12-25）：参考平板现在默认使用 X11 上的 XFCE 4.20。** GNOME Shell 对 3.3 GiB RAM + microSD + zram 太重。`scripts/tablet/switch-to-xfce.sh` 安装精简 XFCE、强制 GDM 使用 Xorg 会话、把 `Session=xfce`/`XSession=xfce` 写入 AccountsService 的 `[User]` 段，并禁用 XFCE 用户会话里无关的 GNOME Evolution/localsearch/Software 自动启动，同时保留 IBus 与 keyring。GNOME 软件包仍保留以便回退。下方截图是切换前的 GNOME 50 验证基线；`apply-performance.sh` 中旧的 GNOME 外观/Dock 部分属于历史配置，XFCE 不需要它们。

> 这是一个已能启动的 T735 Ubuntu 系统的**安装后配置、修复与主题技能**，不是三星官方固件，也不包含 Android 分区备份或可直接刷入的签名镜像。刷机/恢复属于高风险硬件操作，本技能不会自动执行。

## SM-T735 实机截图

以下图片全部来自真实 **SM-T735** 平板，是切换到 XFCE 之前拍摄的 Ubuntu 26.04.1 / GNOME Shell 50.1 / Wayland 验证基线，分辨率 2560×1600。发布前已做隐私筛查：不包含序列号、Wi‑Fi SSID、账号或浏览器资料。完整应用网格截图含非默认的已安装应用，因此这里只保留其底部 Dock 局部。

### 当前桌面

![SM-T735 当前紫红色吉祥物壁纸桌面](docs/images/current-desktop.png)

*真实平板当前桌面截图（2560×1600）：干净的 GNOME 50 Wayland 桌面，仅保留默认的 `Home` 与 `Trash` 桌面图标；没有打开的窗口、通知、账号、Wi‑Fi 名称或第三方应用图标。*

### 外观设置界面

![SM-T735 上的 GNOME 50 设置外观页](docs/images/desktop-appearance-ubuntu2604.png)

*GNOME 50 桌面 — 设置 → 外观：暗色风格、强调色与壁纸选项，实机截图。*

| Ubuntu 26.04.1 — 关于 | System Details |
|:---:|:---:|
| ![Ubuntu 26.04.1 LTS 关于页面](docs/images/ubuntu-2604-about.png) | ![硬件与软件详情](docs/images/system-details.png) |
| Ubuntu 26.04.1 LTS、Cortex‑A77 ×2 + Kryo‑4XX‑Silver ×6、3.3 GiB RAM、63.5 GB 磁盘容量 | GNOME Shell 50、Wayland、内核 `7.2.0-samsung-gts7xllite-gbc46d64b5198-dirty` |

<p align="center"><img src="docs/images/ubuntu-dock-bottom.png" width="470" alt="从实机 portal 截图裁剪的底部 Ubuntu Dock 默认图标"></p>

*验证配置下的底部 Ubuntu Dock — 仅裁出默认应用图标，不公开个人已安装应用清单。*

## 能直接做什么

```bash
# 只读体检：OS/架构/服务/zram/压力/失败单元/主题/触控与Dock
bash scripts/tablet/health-check.sh

# 需要 root：持久化低 I/O、zram、防 oomd 误杀、关闭后台扫描、GNOME 外观与 Dock
sudo bash scripts/tablet/apply-performance.sh

# 需要 root：全部主题/图标到 /usr/share，生成有效图标缓存
sudo bash scripts/tablet/install-themes.sh
```

- 全部脚本可重复运行，配置来源与实机验证见 [`references/architecture.md`](references/architecture.zh-CN.md) 和 [`references/verification-log.zh-CN.md`](references/verification-log.zh-CN.md)。
- AI 操作步骤与故障分流见 [`references/operations.md`](references/operations.zh-CN.md)。
- 将仓库克隆到 `~/.agents/skills/sm-t735-ubuntu-tablet` 等技能搜索目录，Agent 会在需要时自动读取 `SKILL.md`。

## 包含的内容

| 路径 | 内容 |
|---|---|
| `SKILL.md` | Agent 可发现的技能元数据、入口、安全边界和环境变量 |
| `scripts/tablet/` | 健康检查、持久化优化、系统级主题安装 |
| `scripts/host/` | 主机侧 Android ADB 重启/恢复 PowerShell 脚本；设备序列号必须由调用者传入 |
| `system/` | journald 内存日志、zram、tmpfs `/tmp`、ext4 挂载调优、modem/DIAG 单元、initramfs 与 boot 辅助脚本 |
| `drivers/README.md` | **已实现功能矩阵**：Wi‑Fi、触控、显示、存储、电量计、GPU 与未完成项 |
| `drivers/himax-v20/` | GPL-2.0 Himax 触摸驱动移植源码 |
| `drivers/prebuilt/` | 实机验证的 Himax v20 触摸模块、WCN3990 Wi‑Fi 模块依赖集、电量计/lz4 模块与 diag-router/rmtfs 用户态程序，版本与内核锁定 |
| `firmware/` | Stock T735 vendor 固件压缩归档，以及 v20 可启动内核/initramfs 镜像（仅 SM-T735，高风险资产） |
| `android/` | 双系统启动切换器的最小 Android Java 源码与 Manifest |
| `themes/` | 原始主题/图标归档以及旧 7z/zip 的可移植 tar.xz 转换；Numix Pack 只选择性安装主题和图标 |
| `references/` | 架构说明、Agent 操作手册、脱敏交付记录、第三方许可提示 |
| `tests/validate-repo.sh` | 文本泄漏模式、脚本语法、归档路径安全检查 |

## 关键修复与优化（已在同型号实机验证）

- **Firefox 启动卡死根因**：3.3GB RAM + microSD 上，`systemd-oomd` 因内存压力杀掉整个 `org.gnome.Shell@ubuntu.service`，Firefox 随后崩溃留下 zombie。技能停止并 mask oomd（内核 OOM 兜底保留），把 `vm.swappiness` 从过激的100降为60，并禁用 GNOME Software/PackageKit/LocalSearch 自动后台。预热后 Firefox 约8秒出现完整进程树；稳定后主进程瞬时 CPU≈2.5%。
- **主题**：当前 `themes/` 归档可还原 BlueSky-Dark、Numix/Numix-Dark、GNOME Professional、TST Semi-Transparent 与 Colloid、Orchis、Orchis-Purple、Flat-Remix、Layan、Mojave，共 **47 套**自定义主题目录；图标9套，含 Papirus 三变体、Deepin-Plus-Dark、UOS、旧 Numix 图标。全部系统级 `/usr/share`，不在个人 home。早期版本曾安装 U8.DARK/U8SUB，但该归档不在当前资产集中，本仓库不重新分发；实机也不再启用它们。
- **触控/桌面**：稳定 Yaru-dark/Yaru，保留动画，关闭误触热角，自然滚动/轻触，Dock 底部且仅全屏隐藏；旧的 U8/Dark 主题不兼容问题不明目启用。修复后需要时重启 GDM 清掉崩溃会话。
- **低写**：journald 仅内存且 `ReadKMsg=no`；`/tmp` 256MiB tmpfs；ext4 `noatime,nodiratime,commit=60`；zram lz4 1.5GiB。

## 明确不包含（隐私与体积）

以下内容只在原开发工作区，不在本仓库，也不会被脚本提交：

- 工作区 `out/` 的全部历史 rootfs/内核镜像、编译产物、安装包、应用二进制。它们约 8GB+，且 rootfs 含机器配置与个人应用数据。
- `backups/` 的真实设备分区转储（含 `efs/persist/modemst*` 等敏感基带数据）、`tools/` 的第三方 Windows 刷机程序、`research/` 的第三方源码克隆。
- **已安装的 Firefox/ChatGPT/Clash Verge/DeepSeek Harness 等个人应用、应用清单、订阅、API key、登录态、浏览器 profile、minidump、下载的 `.deb`。**本技能只发布 T735 的系统配置、已验证的硬件驱动/固件资产与主题，不捆绑个人应用。
- 真实设备序列号、Wi-Fi SSID/密码、NetworkManager/dconf 私人配置、主机用户名与 GitHub token。

历史记录中的少数设备/环境标识已替换为占位符；默认弱口令说明也已脱敏。原工作区文件保持不动。

> 驱动/固件只针对同型号的自有设备维修研究，受原厂版权约束；预编译 `.ko` 只能加载到匹配的自定义内核。详细实现状态、哪些功能已验证/未完成、加载限制与校验见 [`drivers/README.md`](drivers/README.zh-CN.md)。

## 许可证

原创脚本与文档为 MIT。主题/图标和 Himax 驱动源码保留各自归档/文件头中的上游许可证；详见 [`references/third-party.md`](references/third-party.md)。
