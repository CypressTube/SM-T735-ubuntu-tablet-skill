# Architecture and Configuration

> **SM-T735 / Samsung Galaxy Tab S7 FE LTE only.** See [`../drivers/README.md`](../drivers/README.md) for binary/hardware implementation status.

## Boot chain and storage

The stock Android system remains in internal storage. The Ubuntu kernel/initramfs boot from the `recovery` partition. The root filesystem is `s7fe-ubuntu/rootfs.img` on the microSD exFAT partition, mounted as ext4 through a loop device by the custom initramfs. Early in boot Android's BCB is cleared so a failed Linux boot can normally return to Android, while a USB ACM rescue getty is kept. **Flashing, partition backup and stock restore are not automated by this skill.**

## Persistent low-I/O configuration

- `system/etc/systemd/journald.conf.d/80-s7fe-lowio.conf`: `Storage=volatile`, `ReadKMsg=no`, 64 MiB runtime cap. Avoids continuous microSD writes from Himax touch debug printk and desktop logs; use `dmesg` in RAM for kernel debugging.
- `system/usr/local/sbin/s7fe-zram-start` + `s7fe-zram.service`: built-in zram, prefers lz4, 1536 MiB virtual swap at priority 100. RAM is consumed only for stored compressed pages.
- `system/etc/systemd/system/tmp.mount`: 256 MiB tmpfs on `/tmp`; temporary data is not persisted.
- `system/etc/systemd/system/s7fe-disk-tuning.service`: remounts loop ext4 at boot with `noatime,nodiratime,commit=60`, reducing metadata/journal commits; barriers remain enabled.
- `system/etc/sysctl.d/80-s7fe-zram.conf`: final `vm.swappiness=60`, `vm.page-cluster=0`. The earlier value 100 caused more reclaim pressure on GNOME 50 + 3.3 GB.

## OOM and session stability

On this device `systemd-oomd` killed the whole `org.gnome.Shell@ubuntu.service` under global memory pressure. That directly caused the Firefox startup freeze/crash. Its policy is too aggressive for a low-RAM zram tablet, so `systemd-oomd.service/socket` are stopped and masked; the kernel OOM killer remains. Do not combine the old swappiness=100 with oomd.

Nonessential automatic background services are also masked:

- user: `gnome-software.service`, `localsearch-3.service`
- system: `packagekit.service`, `packagekit-offline-update.service`

CLI `apt` and GNOME Tweaks are unaffected. GNOME Software's automatic background launch is disabled.

## GNOME 50 touch/appearance profile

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

The Dock is Ubuntu's built-in `ubuntu-dock@ubuntu.com` (dash-to-dock schema): always visible at the bottom, hiding only for fullscreen focus:

```text
dock-position='BOTTOM'
dock-fixed=false
autohide=false
intellihide=true
intellihide-mode='ALWAYS_ON_TOP'
autohide-in-fullscreen=false
```

Display is native 1600×2560@60, rotated right portrait, primary, logical scale 2.0. Persist `<scale>2.0</scale>` in `~/.config/monitors.xml`; a transient `gdctl set` without persistence reverted to about 1.7486 on this system.

Do not activate the old U8.DARK Shell theme on GNOME 46/50; incompatibility caused many CSS/JS errors and slowed the compositor. Install UI themes/icons system-wide under `/usr/share`, not in a private home directory. See `../drivers/README.md` for what hardware support is actually implemented.

[简体中文](architecture.zh-CN.md)
