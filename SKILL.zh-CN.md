---
name: sm-t735-ubuntu-tablet
description: "SM-T735 ONLY — Samsung Galaxy Tab S7 FE LTE (SM-T735 / gts7xllite / Snapdragon 750G / aarch64) running Ubuntu 26.04 LTS on microSD. Default desktop is now lightweight XFCE 4.20 on X11 after GNOME lag; includes health checks, low-I/O/zram tuning, GNOME-to-XFCE migration, legacy GNOME/Yaru/Dock profile, system-wide theme install, and Firefox/systemd-oomd recovery. Do not apply to other tablet models."
---

# SM-T735 ONLY — Samsung Galaxy Tab S7 FE LTE Ubuntu Tablet Skill

> **型号是最重要的适用范围：仅 Samsung Galaxy Tab S7 FE LTE（SM-T735 / gts7xllite / SM7225 Snapdragon 750G / aarch64）。** 不要用于其他 SM-T73x/SM-T87x、5G/Wi‑Fi 衍生版或别的设备。写入内核模块、initramfs 或 systemd 调优前先核实硬件型号。

这是一个面向 **Samsung Galaxy Tab S7 FE LTE / SM-T735（gts7xllite，aarch64）** 的运维技能包。目标系统是已能启动的 Ubuntu 26.04 LTS（microSD ext4-loop 根文件系统）。**参考平板自 2026-12-25 起默认使用 XFCE 4.20 / X11；旧的 GNOME 50 配置对硬件太重，仅保留用于回退或历史主题调优。**它只包含通用配置、驱动源码和主题资产，不含任何真实设备的口令、Wi-Fi 配置、浏览器资料、账号或应用二进制。

## 当前桌面：XFCE4（本机推荐）

在现有 Ubuntu root 上运行 `sudo bash scripts/tablet/switch-to-xfce.sh`。脚本用 `--no-install-recommends` 安装 `xfce4`、`xfce4-terminal`、Whisker 菜单、notifyd、`xserver-xorg` 和 `xinit`；设置 GDM `WaylandEnable=false`、`DefaultSession=xfce` 与自动登录；将 `Session=xfce`、`XSession=xfce` 写入 AccountsService 的 `[User]` 段；并只在用户 `~/.config/autostart` 中隐藏 GNOME Evolution/localsearch/Software 自动启动项，保留 IBus 与 keyring。参考平板实测进入 `DESKTOP_SESSION=xfce`、`XDG_SESSION_TYPE=x11`，运行 `Xorg`、`xfce4-session`、`xfwm4`、`xfce4-panel`、`xfdesktop`，空闲时可用内存约1.9GiB、Swap几乎为零。脚本会重启 GDM，关闭当前图形会话。

## 何时使用

- 检查平板 Ubuntu 的健康状态、I/O 压力、zram、失败服务或桌面卡顿。
- 在新刷好的 T735 Ubuntu 根文件系统上应用持久化性能、触控和 Dock 配置。
- 安装仓库 `themes/` 中的 GTK、GNOME Shell、图标与 Plank 主题到系统目录。
- 排查 Firefox 启动极慢、zombie、GDM 退回登录界面或会话被 `systemd-oomd` 杀掉。
- 为双系统启动或恢复流程编写/调整主机侧 ADB 脚本。

## 安全边界

1. 先运行只读诊断 `sudo bash scripts/tablet/health-check.sh`，确认目标确实是 SM-T735 的 Ubuntu，而不是 Android、Windows 主机或其他设备。
2. `apply-performance.sh` 会写入 `/etc`、启用 systemd 单元、屏蔽 oomd/GNOME Software/PackageKit/LocalSearch 自动后台，并把当前 `ubuntu` 会话设为稳定的 Yaru-dark/Yaru + 底部智能 Dock。只应在明确授权的目标平板上运行。
3. `install-themes.sh` 只写 `/usr/share/themes`、`/usr/share/icons`、`/usr/share/plank/themes`，不应用个人 Wallpaper、浏览器主题或 KDE Latte 布局。
4. 不要上传或提交：真实口令、`gho_`/`ghp_`/GitHub token、Wi-Fi 配置文件或 SSID、浏览器 profile/minidumps、Android 设备序列号、厂商 `persist/efs/modemst*` 备份、已安装应用清单/安装包。
5. 本技能不代替备份。恢复脚本是主机侧工具，需要显式传入设备序列号和自己的原厂备份路径；仓库不附带真实分区备份镜像，也不提供可直接刷入的三星签名包。
6. `drivers/prebuilt/`、`firmware/` 含真实可用的版本锁定驱动与固件资产，但 `health-check.sh` / `apply-performance.sh` **不会自动加载模块或刷写启动镜像**。使用前必须读 `drivers/README.md`：内核 vermagic 必须匹配且设备必须是 SM-T735。v20 boot 镜像只可恢复到已备份的 T735 `recovery`；不要覆盖 Android `boot`、用户数据或其他型号。

## 直接调用

对运行中的目标平板（本地 shell 或通过受控 SSH）：

```bash
# 1. 只读体检
bash scripts/tablet/health-check.sh

# 2. 持久化低 RAM/低 I/O、触控、Dock、防 oomd 误杀（需 root）
sudo bash scripts/tablet/apply-performance.sh

# 3. 将全部主题/图标安装到系统目录并生成有效图标缓存（需 root）
sudo bash scripts/tablet/install-themes.sh
```

通过串口/SSH 的 AI Agent 应先读 `references/operations.md`，根据健康检查输出选择动作。需要理解硬件为什么需要这些配置时读 `references/architecture.md`；完整历史验证记录在 `references/verification-log.zh-CN.md`。

## 环境变量

- `S7FE_SKIP_THEME_PROFILE=1`：`apply-performance.sh` 只应用性能/服务修复，不重置 GNOME 外观与 Dock。
- `S7FE_NO_RESTART=1`：不尝试 `systemctl restart gdm3`；适合无法短暂中断图形会话时。之后的显示/会话改动在重新登录或重启后生效。
- `S7FE_ALLOW_UNSUPPORTED=1`：允许脚本在非 aarch64/非 SM-T735 环境演练；默认拒绝不匹配的硬件。

## 安装为 Agent Skill

将仓库克隆到一个 Agent 可读取的技能目录即可，例如：

```bash
git clone https://github.com/CypressTube/SM-T735-ubuntu-tablet-skill.git ~/.agents/skills/sm-t735-ubuntu-tablet
```

Agent 读取根目录 `SKILL.md` 后，按上文三个入口调用脚本即可；不需要人工复制散落的配置文件。
