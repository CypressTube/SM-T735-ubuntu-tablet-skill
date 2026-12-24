# Firmware assets — SM-T735 ONLY

These are real-hardware assets validated for the **Samsung Galaxy Tab S7 FE LTE (SM-T735)** only. Do not use them with other models.

- `t735-stock-firmware.tar.gz`: stock vendor firmware tree extracted from the owner's device (454 files, about 68.5 MiB uncompressed). Proprietary copyrights remain with their owners; included only for maintenance/research on the owner's device. Do not redistribute as generic firmware.
- `boot/t735-ubuntu-v20-himax-gpio.img.gz`: validated v20 kernel/initramfs boot image for booting this Ubuntu rootfs from SM-T735 `recovery`. 96 MiB uncompressed, about 15 MiB compressed. It is not official Samsung firmware. **For SM-T735 with a backed-up recovery partition only; never flash it to another model or another partition.**

For full status, dependencies, SHA-256 values and risk notes see [`../drivers/README.md`](../drivers/README.md) and [`../drivers/SHA256SUMS`](../drivers/SHA256SUMS). Chinese version: [`README.zh-CN.md`](README.zh-CN.md).
