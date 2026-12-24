# SM-T735 Delivery and Validation Summary (English)

> **Samsung Galaxy Tab S7 FE LTE / SM-T735 only.** This is an English executive summary. The unabridged, chronological engineering record is archived in Chinese as [`verification-log.zh-CN.md`](verification-log.zh-CN.md).

## Platform and boot bring-up

- Android stock remained in internal storage; a custom mainline-derived kernel/initramfs boots Ubuntu from a microSD exFAT-hosted ext4 image through the SM-T735 `recovery` partition.
- Custom panel/backlight bring-up progressed through diagnostic builds. v11/v12 produced visible console output; later v20/v25 built on this display baseline. The validated v20 boot image is published as `firmware/boot/t735-ubuntu-v20-himax-gpio.img.gz`.
- exFAT root, loop mount, USB ACM serial rescue, battery telemetry and Adreno/GPU firmware were validated. The final v25/v26 system is a GNOME Wayland desktop, no Snap.

## Touch

- Early mainline Himax SPI experiments produced diagnostics but no touch events.
- Samsung GPL `himax_tp` was ported against the custom kernel API. The v20 module identified HX83121A, completed firmware download, registered input events and produced real multi-touch; touch was confirmed working in GNOME.
- Published source: `drivers/himax-v20/`; validated binary: `drivers/prebuilt/touch/himax_ts_hx831xx-v20-working.ko`. Version-locked to the reference custom kernel.

## Wi-Fi and remote processors

- Stock WLAN firmware was needed: generic Ubuntu WLAN firmware mismatched WCN3990. The owner's stock firmware tree is archived under `firmware/`.
- Kernel drivers were rebuilt for WCN3990 `ath10k_snoc`; QRTR, `rmtfs`, `pd-mapper`, `tqftpserv`, DIAG routing and modem firmware startup were integrated.
- Results: adsp/modem/cdsp reached running state; `wlan0` and NetworkManager appeared; rfkill unblocked; real scan returned SSIDs and later the owner connected to Wi-Fi and used the Internet. No Wi-Fi names or credentials are published.
- Published binaries/modules are listed with hashes in `drivers/SHA256SUMS`.

## Incomplete hardware

- Bluetooth: QCA firmware loading was observed and `hci0` appeared, but BlueZ did not obtain a usable default controller.
- Audio: CS35L45 amplifier modules were built but no complete ASoC card/LPASS routing was integrated; reliable playback/capture was not achieved.
- Cellular voice/data, S Pen, keyboard cover, USB-C DisplayPort and NPU were not validated/completed.

## Ubuntu 26.04 upgrade and performance/repair profile

- The official signed release upgrader was verified and upgraded the tablet to Ubuntu 26.04.1 LTS / GNOME Shell 50.1. Apt points at the Aliyun mirror ports; screen scale2.0, bottom Ubuntu Dock (always visible except fullscreen), themes and tools were verified after reboot.
- Persistent low-write profile: volatile journald with `ReadKMsg=no`, 256MiB tmpfs `/tmp`, ext4 `noatime,nodiratime,commit=60`, zram lz4 1.5GiB, final swappiness60.
- Themes were moved system-wide to `/usr/share/themes` and `/usr/share/icons`. The current archive set reproduces47 GTK/Shell theme dirs,9 icon themes and one Plank theme. Invalid UOS icon cache is intentionally not generated.
- Firefox freeze investigation found `systemd-oomd` killing the entire GNOME shell user unit under memory/IO pressure; Firefox then crashed with zombies and GDM fallback. oomd was masked, GNOME Software/PackageKit/LocalSearch background disabled. After warm-up, a Firefox cold test remained alive and settled near2.5% main-process instantaneous CPU; a warm launch produced its full process tree within roughly8 seconds on the reference device.

Details, commands and environment-variable safety switches are in `operations.md` and `architecture.md`. Personal identifiers, application data and credentials are excluded from this summary and from the repository.
