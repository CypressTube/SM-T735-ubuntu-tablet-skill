# 系统架构与配置说明

## 启动链与存储

Android 原厂系统留在内部存储；Ubuntu 内核/initramfs 从 `recovery` 分区启动。根文件系统是 microSD exFAT 分区上的 `s7fe-ubuntu/rootfs.img`，initramfs 以 loop 挂载为 ext4 根。初始化早期清除 Android BCB，失败时正常重启回 Android，并保留 USB ACM rescue getty。**刷写、分区备份与原厂恢复不在技能自动动作中。**

## 持久化低 I/O 配置

- `system/etc/systemd/journald.conf.d/80-s7fe-lowio.conf`：`Storage=volatile`、`ReadKMsg=no`、Runtime 上限64MiB。避免 Himax 触摸调试 printk 与桌面日志持续写入 microSD；需要内核排错时用内存中的 `dmesg`。
- `system/usr/local/sbin/s7fe-zram-start` + `s7fe-zram.service`：内建 zram，优先 lz4，1536MiB 虚拟交换，优先级100。RAM 仅在真实换出页时按压缩数据占用。
- `system/etc/systemd/system/tmp.mount`：256MiB tmpfs `/tmp`，不持久保存临时文件。
- `system/etc/systemd/system/s7fe-disk-tuning.service`：启动后把 loop0 ext4 remount 为 `noatime,nodiratime,commit=60`，减少元数据/日志提交；未禁用 barrier。
- `system/etc/sysctl.d/80-s7fe-zram.conf`：最终 `vm.swappiness=60`、`vm.page-cluster=0`。早先100在 GNOME50+3.3GB 上导致更高回收压力，故修正。

## OOM 与会话稳定性

`systemd-oomd` 在实机因全局 memory PSI 杀死整个 `org.gnome.Shell@ubuntu.service`，这是 Firefox“启动卡顿”的直接原因。低内存 zram 机器上策略过于激进，因此停止并 mask `systemd-oomd.service/socket`；内核 OOM killer 仍保留。不要同时启用旧 swappiness=100 和 oomd。

同时 mask 非必要的自动后台：

- 用户：`gnome-software.service`、`localsearch-3.service`
- 系统：`packagekit.service`、`packagekit-offline-update.service`

`apt` 命令行不受影响，Tweaks 不受影响；GNOME Software 图形商店的后台自动启动被禁用。

## GNOME 50 触控/外观

```text
gtk-theme=Yaru-dark
icon-theme=Yaru
color-scheme=prefer-dark
enable-animations=true
enable-hot-corners=false
touchpad natural-scroll=true
touchpad tap-to-click=true
enabled-extensions=['ubuntu-dock@ubuntu.com']
```

Dock 是 Ubuntu 自带 `ubuntu-dock@ubuntu.com`（dash-to-dock schema），底部常驻仅全屏避让：

```text
dock-position='BOTTOM'
dock-fixed=false
autohide=false
intellihide=true
intellihide-mode='ALWAYS_ON_TOP'
autohide-in-fullscreen=false
```

显示为原生1600×2560@60、右旋纵向、主屏、逻辑比例2.0。需要 `~/.config/monitors.xml` 的 `<scale>2.0</scale>` 持久化；只 `gdctl set` 而不落盘会回退到约1.7486。

低 RAM 设备不要使用旧 U8.DARK Shell 主题；与 GNOME46/50 不兼容时会产生大量 CSS/JS 错误并拖慢合成器。UI 主题与图标安装到 `/usr/share`，不放家目录。

## 驱动源码

`drivers/himax-v20/` 是验证过触控的 Himax HX83121A/PPC357DB11 触摸移植源码，带 GPL-2.0 SPDX 头。它需要匹配其 API 的自定义内核树与固件才能编译，不是可单独加载的二进制。固件、内核 Image/DTB/内核模块属于设备专用二进制，未发布在此。
