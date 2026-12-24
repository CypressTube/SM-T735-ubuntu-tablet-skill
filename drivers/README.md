# SM-T735 ONLY: Drivers, Firmware and Implemented Features

> **MODEL RESTRICTION: Samsung Galaxy Tab S7 FE LTE only (SM-T735 / gts7xllite / SM7225 Snapdragon 750G / aarch64).** These binaries carry a custom kernel vermagic. They are not generic Ubuntu driver packages and must not be loaded on other kernels or models. The status below reflects validation on the reference device and kernel in this repository, not every ROM or kernel version.

![SM-T735 System Details captured on the real tablet](../docs/images/system-details.png)

*Real SM-T735 capture during reference validation: Ubuntu 26.04.1, GNOME Shell 50, Wayland and the custom kernel. This is the platform to which the version-locked modules belong.*

[简体中文](README.zh-CN.md) · **English**

## 1. Implemented-feature matrix

| Feature | Status | Where implemented in this repository | Validation and limits |
|---|---|---|---|
| DSI display | ✅ Working on hardware | `firmware/boot/t735-ubuntu-v20-himax-gpio.img.gz` contains the custom kernel/DTB/built-in panel and backlight support; `system/initramfs-init.sh` documents boot/module handling | 1600×2560@60 portrait output and adjustable backlight verified. Panel support is built into this custom kernel; its standalone source is not included in this repository. |
| Himax HX83121A touch | ✅ Working on hardware | GPL source `drivers/himax-v20/`; prebuilt `drivers/prebuilt/touch/himax_ts_hx831xx-v20-working.ko` | Touch operation in GNOME confirmed. Module SHA-256 starts `cd83c62c`; must match kernel vermagic. Older v15/v16 diagnostic modules are not published. |
| WCN3990 Wi-Fi | ✅ Working on hardware (scan, association and Internet connectivity verified) | Modules `drivers/prebuilt/wcn3990/*.ko.zst`; stock firmware `firmware/t735-stock-firmware.tar.gz`; userspace `drivers/prebuilt/userspace/diag-router-t735-aarch64`, `rmtfs-t735-aarch64`; units `system/s7fe-modem.service`, `s7fe-modem-start`, `diag-router.service` | `wlan0` appears and NetworkManager can connect. Firmware must also be staged under `/lib/firmware/qcom/sm7225/Samsung/gts7xllite` and `/lib/firmware/qca` as documented. Copying `.ko` files alone does not provide working Wi-Fi. |
| QRTR / remoteproc peripherals | ✅ Supporting Wi-Fi | `qcom_q6v5*.ko.zst`, `qcom_common`, `qcom_pil_info`, `pwrseq-core`, `rfkill`, `libarc4`, `mac80211`, `cfg80211`, `ath*`; userspace `diag-router` and `rmtfs` | adsp/modem/cdsp running and wlan0 scan/connect verified. **Do not load `qcom_pd_mapper.ko`:** SM7225 uses the userspace pd-mapper/tqftpserv design. |
| microSD exFAT + USB ACM rescue | ✅ Used by boot chain | `system/initramfs-init.sh`, `system/fstab`, `system/boot-android`, `firmware/boot/*.img.gz` | Root is an ext4 loop image on microSD; USB serial works. This is not a standalone userspace exFAT tool source release. |
| SM5714 fuel gauge | ✅ Telemetry works | `drivers/prebuilt/power/sm5714_fuelgauge.ko.zst` | Capacity/full telemetry readable on hardware; complete charging-path validation is separate. |
| lz4 for zram | ✅ Working | `drivers/prebuilt/storage/lz4.ko.zst`, `system/usr/local/sbin/s7fe-zram-start` | `/dev/zram0` lz4 swap enabled and verified. |
| Adreno GPU firmware | ✅ Firmware loads / DRM works | Stock archive contains a630/a615 and related GPU firmware; runtime logs show MSM DRM and GPU firmware loaded | No GPU benchmark. Desktop performance remains primarily I/O/memory constrained. |
| CS35L45 ×2 + DMIC audio | ⚠️ Incomplete; not shipped as usable driver | Experimentally built modules are not in `prebuilt/`; historical log records research only | **No reliable playback/capture implemented.** Do not treat experimental modules as finished. |
| Bluetooth | ⚠️ Partial firmware/probe | Stock archive includes QCA BT assets; history records firmware loaded and hci0 present | BlueZ reports no default controller available; not listed as implemented. |
| Cellular calls/data | ❌ Not validated | Modem DSP can start; no verified voice/SMS/data path | Wi-Fi success must not be interpreted as working LTE telephony. |
| S Pen, keyboard cover, USB-C DP, NPU | ❌ Not implemented/validated | No finished driver artifacts | Outside implemented scope. |

## 2. Prebuilt driver payloads

These binaries were used on the reference SM-T735 and are retained for reproducibility/audit. They are **not** portable across arbitrary Ubuntu kernels:

- `drivers/prebuilt/touch/himax_ts_hx831xx-v20-working.ko`: v20 Samsung GPL `himax_tp` port for kernel `7.2.0-samsung-gts7xllite-gbc46d64b5198-dirty`.
- `drivers/prebuilt/wcn3990/`: 12 compressed modules installed into the reference rootfs from the same kernel build. Dependencies were checked against `modules.dep`: `ath10k_snoc/core`, `ath`, `mac80211`, `cfg80211`, `rfkill`, `libarc4`, `qcom_q6v5(_pas)`, `qcom_common`, `qcom_pil_info`, `pwrseq-core`.
- `drivers/prebuilt/power/sm5714_fuelgauge.ko.zst` and `storage/lz4.ko.zst`: power telemetry and zram compression support.
- `drivers/prebuilt/userspace/diag-router-t735-aarch64`: linux-msm/diag userspace DIAG router; `rmtfs-t735-aarch64`: read-only RMTFS service. These are aarch64 userspace ELF executables, not kernel modules.

`drivers/SHA256SUMS` contains digests for all published binary/firmware assets. Never copy the custom `ath10k_snoc` or other modules into a generic Ubuntu module tree; only a matching `uname -r`/vermagic kernel can load them.

## 3. Firmware archives

### `firmware/t735-stock-firmware.tar.gz`

- Source: stock vendor firmware tree extracted from the owner's SM-T735. Normalized archive: 454 files, about 68.5 MiB raw / 33 MiB compressed.
- Contains `image/`, `firmware/` and related Qualcomm/WCN3990/Adreno/audio pieces used with this port. These are not generic Linux firmware.
- Extract to a private staging directory and deploy only required subsystem files. The WCN3990 flow organizes `.mdt`/`.bXX` segments and stock `.jsn` metadata under the rootfs firmware search paths. **Never overwrite stock Android partitions.**

### `firmware/boot/t735-ubuntu-v20-himax-gpio.img.gz`

- Recovery-partition boot image used by the v25/v26 rootfs on the reference T735: 96 MiB uncompressed / about 15 MiB gzip. Includes custom kernel Image, DTB, initramfs, display/touch/core drivers.
- gzip SHA-256 starts `b2ccab97`; uncompressed SHA-256 starts `d6300c6d`. Check `drivers/SHA256SUMS`.
- **High risk:** only for the SM-T735 `recovery` partition after a backup. This repository contains no automatic flashing script. Never overwrite Android `boot` or user data. Publication of a built image is not a full rebuildable kernel source release.

## 4. Not yet automated

The root `apply-performance.sh` and `install-themes.sh` do not deploy drivers or flash boot images. Driver reproduction currently requires a matching rootfs/kernel environment, firmware staging and boot-chain handling. Validated binary modules, GPL touch source, stock firmware and configuration units are published here for further automation. No additional license is granted for proprietary firmware/driver binaries; copyrights remain with Samsung/Qualcomm/Cirrus and upstream owners. They are provided only as a maintenance/research record for the owner's device.
