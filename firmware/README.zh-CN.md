# Firmware assets — SM-T735 ONLY

本目录是 **Samsung Galaxy Tab S7 FE LTE（SM-T735）** 的实机验证二进制资产，不适用于其他型号。

- `t735-stock-firmware.tar.gz`：从用户自有设备提取的 Stock vendor 固件树（454 files，解压约68.5MiB）。专有/版权归原厂，仅用于自有设备维修研究；不要再分发为通用固件。
- `boot/t735-ubuntu-v20-himax-gpio.img.gz`：经验证可从 SM-T735 `recovery` 启动到本 Ubuntu rootfs 的 v20 内核/initramfs 镜像。gzip 压缩前96MiB，现约15MiB。不是三星官方固件；**仅适用于已备份恢复分区的 SM-T735，勿刷其他型号或其他分区**。

完整状态、依赖、SHA-256 与风险说明见 [`../drivers/README.md`](../drivers/README.zh-CN.md) 和 [`../drivers/SHA256SUMS`](../drivers/SHA256SUMS)。
