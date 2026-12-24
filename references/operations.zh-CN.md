# Agent 操作手册

## 识别目标

目标为 Ubuntu 26.04.x、`aarch64`、GNOME 50、SM-T735（gts7xllite）且根文件系统是 microSD 上 ext4 镜像的 loop 设备。先只读体检：

```bash
bash scripts/tablet/health-check.sh
```

不要通过扫描局域网后猜测设备身份；使用用户提供的当前串口/SSH 会话。串口登录提示可能属于平板 USB ACM getty，但不要把口令写入日志。

## 分流表

| 症状 | 证据 | 动作 |
|---|---|---|
| Firefox/整个桌面突然卡住后退回 GDM 登录 | `journalctl -b _COMM=systemd-oomd` 出现 `Killed /...org.gnome.Shell`；Firefox 进程 `<defunct>`；memory PSI full 高 | 运行 `apply-performance.sh`：mask oomd、swappiness=60、屏蔽后台扫描、重启 GDM 清 zombie |
| Firefox 首次打开很慢但没崩 | I/O PSI full 高；Firefox 主进程+RSS 增长；没有 new oomd kill | 等首次 profile/字体缓存完成后测热启动；不要同时跑大型 apt/dpkg |
| Firefox GTK 警告 `Theme directory ... has no size field` | 活动图标为 `Uos-fulldistro-icons-Dark` | 切回 `Yaru` 或改用已通过缓存验证的 `Papirus-Dark`；不要为 UOS/SoftNumix 强行生成无效缓存 |
| GNOME 设置里看不到新主题 | 文件仍在 `/home/ubuntu/.themes` 或未完成缓存 | `install-themes.sh`，然后重新打开 Tweaks/Extensions |
| Dock 不在底部/总是隐藏 | 查 dash-to-dock 的 dock-position/autohide/intellihide/mode | `apply-performance.sh` 或按 `architecture.md` 的六个 gsettings 键 |
| 屏幕缩放不是200% | `gdctl show` 与 `~/.config/monitors.xml` | 写入 `<scale>2.0</scale>`、属主 ubuntu、`chmod600`、重启 GDM；不要只做临时 gdctl set |
| GDM 后有僵尸或旧主题仍生效 | 用户会话由旧进程持有/升级后未重启 | 确保 oomd masked 后 `systemctl restart gdm3`，再确认 gnome-shell 属于 ubuntu |

## 推荐完整安装顺序

1. 备份个人资料；确认已有可启动的 Ubuntu 根文件系统且磁盘有至少数 GB 空余（Papirus/图标与主题约数百 MB）。
2. 只读体检并留档。
3. `sudo bash scripts/tablet/apply-performance.sh`。脚本默认会重启 GDM；先保存工作。若不能中断，设置 `S7FE_NO_RESTART=1`，之后手动重新登录/重启。
4. `sudo bash scripts/tablet/install-themes.sh`，重新打开 Tweaks，选择系统级主题/图标。不建议在低内存设备启用旧 U8 Shell 主题。
5. 等桌面首次图标/字体缓存安静后，再打开 Firefox。首次可等待缓存生成；后续热启动应明显更快。

## 禁止动作

- 不运行 `restore-stock-recovery.ps1` 去测试恢复；它会写真实 recovery 分区。只有用户明确要求恢复 Android 且提供了自己的备份与序列号时才能调用。
- 不默认启用 `s7fe-modem.service` 等高风险外设链；`apply-performance.sh` 只安装其单元，未自动启用。
- 不把 `journalctl`、Firefox profile、NetworkManager 配置整份贴到 issue 或提交；诊断只贴聚合指标并先脱敏。
- 不安装 Snap、不把 Debian 的 Firefox ESR 带库说明写成 Ubuntu 原生官方包；应用安装不属于本技能范围。
