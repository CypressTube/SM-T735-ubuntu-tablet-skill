# SM-T735 ONLY：驱动、固件与已实现功能

> **型号限定：仅 Samsung Galaxy Tab S7 FE LTE（SM-T735 / gts7xllite / SM7225 Snapdragon 750G / aarch64）。** 这些二进制带自定义内核 vermagic，不是通用 Ubuntu 驱动包，不可加载到其他内核或其他型号。以下状态来自本仓库对应的实机验证记录，不代表其他 ROM/内核版本。

![真实 SM-T735 的系统详情截图](../docs/images/system-details.png)

*参考验证期间真实 SM-T735 实拍：Ubuntu 26.04.1、GNOME Shell 50、Wayland 与自定义内核。版本锁定的模块只属于这一平台。*

## 一、实现状态总览

| 功能 | 状态 | 实现位于仓库的什么位置 | 验证与限制 |
|---|---|---|---|
| DSI 显示 | ✅ 实机工作 | `firmware/boot/t735-ubuntu-v20-himax-gpio.img.gz` 内含自定义内核/DTB/内置面板与背光驱动；`system/initramfs-init.sh` 展示启动和显示相关模块加载 | 1600×2560@60 纵向正常输出，背光可调；面板驱动为该移植的内核内置驱动，仓库不包含其独立源码 |
| Himax HX83121A 触控 | ✅ 实机工作 | GPL 源码 `drivers/himax-v20/`；预编译模块 `drivers/prebuilt/touch/himax_ts_hx831xx-v20-working.ko` | GNOME 触摸操作确认可用；模块 SHA-256 `cd83c62c…185624d`，必须搭配匹配 vermagic 的内核。旧 v15/v16 诊断模块未发布 |
| WCN3990 Wi‑Fi | ✅ 实机工作（扫描并连接普通 Wi‑Fi 后联网） | 模块 `drivers/prebuilt/wcn3990/*.ko.zst`；Stock 固件 `firmware/t735-stock-firmware.tar.gz`；用户态 `drivers/prebuilt/userspace/diag-router-t735-aarch64`、`rmtfs-t735-aarch64`；服务 `system/s7fe-modem.service`、`s7fe-modem-start`、`diag-router.service` | `wlan0` 出现、NetworkManager 可连接；需同步把固件按文档暂存到 `/lib/firmware/qcom/sm7225/Samsung/gts7xllite` 及 `/lib/firmware/qca`。不能只复制 `.ko` 就完成联网 |
| QRTR / remoteproc 外围 | ✅ 支撑 Wi‑Fi 工作 | `qcom_q6v5*.ko.zst`、`qcom_common`、`qcom_pil_info`、`pwrseq-core`、`rfkill`、`libarc4`、`mac80211`、`cfg80211`、`ath*`；用户态 `diag-router/rmtfs` | 实机 adsp/modem/cdsp 处于 running，wlan0 扫描/联网可用。**不要加载 `qcom_pd_mapper.ko`**：SM7225 需用户态 pd-mapper/tqftpserv 方案 |
| microSD exFAT + USB ACM rescue | ✅ 启动链实际使用 | `system/initramfs-init.sh`、`system/fstab`、`system/boot-android`、`firmware/boot/…img.gz` | 根文件系统为 SD 上 ext4 loop 镜像，USB 串口可用；不是可独立发布的 exFAT 用户态工具源码 |
| SM5714 电量计 | ✅ 遥测工作 | `drivers/prebuilt/power/sm5714_fuelgauge.ko.zst` | 实机可读容量/充满遥测；不代替完整充电流程验证 |
| zram 压缩所需 lz4 | ✅ 工作 | `drivers/prebuilt/storage/lz4.ko.zst`、`system/usr/local/sbin/s7fe-zram-start` | 实机 `/dev/zram0` lz4 swap 已启用并验证 |
| Adreno GPU 固件 | ✅ 固件加载/DRM 设备工作 | Stock 固件归档包含 a630/a615 等 GPU 固件；运行日志显示 MSM DRM、GPU 固件加载 | 未做 GPU 基准测试；当前桌面仍主要受 I/O/内存压力影响 |
| 音频 CS35L45 ×2 + DMIC | ⚠️ 未完成，不发布为可用驱动 | 构建过但未接入 ASoC 卡/DTS/LPASS 路由的模块不在 `prebuilt/`；只在历史记录说明研究进展 | **未实现可靠发声/录音**，不要将实验性模块当成品安装 |
| 蓝牙 | ⚠️ 部分固件/驱动 | Stock 固件含 QCA BT，历史日志显示固件可加载、hci0 存在 | BlueZ “No default controller available”，未形成可用蓝牙控制器；不列入已实现功能 |
| 蜂窝通话/移动数据 | ❌ 未验收 | modem DSP 可启动，但无已验证的电话/短信/数据链路 | 不要把 Wi‑Fi 成功延伸解释成 LTE 通话可用 |
| S Pen、键盘盖、USB‑C DP、NPU | ❌ 未实现/未验收 | 无成品驱动归档 | 不在本技能已实现范围 |

## 二、预编译驱动包

这些是实机使用过的二进制，保留用于复现与审计，不表示可在任意 Ubuntu 内核加载：

- `drivers/prebuilt/touch/himax_ts_hx831xx-v20-working.ko`：v20 Samsung GPL `himax_tp` 移植，对应内核 `7.2.0-samsung-gts7xllite-gbc46d64b5198-dirty`。
- `drivers/prebuilt/wcn3990/`：从同一内核构建树安装到 rootfs 的压缩模块集合（12 个）；模块依赖已按 `modules.dep` 核对，包含 `ath10k_snoc/core`、`ath`、`mac80211`、`cfg80211`、`rfkill`、`libarc4`、`qcom_q6v5(_pas)`、`qcom_common`、`qcom_pil_info`、`pwrseq-core`。
- `drivers/prebuilt/power/sm5714_fuelgauge.ko.zst`、`storage/lz4.ko.zst`：配套硬件遥测与 zram。
- `drivers/prebuilt/userspace/diag-router-t735-aarch64`：linux-msm/diag 用户态 DIAG 路由，`rmtfs-t735-aarch64`：只读 RMTFS 服务。二者是 aarch64 用户态 ELF，不是内核模块。

`drivers/SHA256SUMS` 给出全部发布二进制与固件的摘要。不要把自定义 `ath10k_snoc` 等复制到 Ubuntu 通用内核模块目录；只有匹配 `uname -r` 和 vermagic 的内核才能加载。

## 三、固件归档

### `firmware/t735-stock-firmware.tar.gz`

- 来源：用户自有 SM-T735 的 Android vendor 固件树，规范化归档约 68.5MiB 原始文件 / 压缩后约33MiB。
- 包含 `image/` 与 `firmware/` 等 Qualcomm/WCN3990/Adreno/音频等 Stock 固件片段。它们用于配合本移植驱动，不是通用 Linux 固件。
- 使用前解包到独立目录，并按所需子系统仅部署对应文件；WCN3990 方案会把 `.mdt` 配套的 `.bXX` 以及 stock `.jsn` 元数据组织到 rootfs 的固件搜索路径。**不要覆盖原厂 Android 分区**。

### `firmware/boot/t735-ubuntu-v20-himax-gpio.img.gz`

- 这是 v25/v26 rootfs 实际使用的 recovery 分区启动镜像（压缩前96MiB、gzip约15MiB），包含自定义内核 Image、DTB、initramfs 与显示/触控/基础驱动。
- gzip SHA-256 `b2ccab97…f5e3905`；解压后 SHA-256 `d6300c6d…69645fdb8`，应与 `drivers/SHA256SUMS` 对照。
- **高风险：**它只用于 SM-T735 的已备份 recovery 分区。本仓库没有自动刷写脚本，刷错分区可能无法启动；Android 的 `boot`/super 数据不应被它覆盖。仅发布构建产物并不等于提供完整可再编译内核源码。

## 四、尚未包含的安装自动化

当前根目录 `apply-performance.sh` / `install-themes.sh` 不会自动部署驱动或刷写 boot 镜像。驱动复现目前需要匹配的 rootfs 环境、固件暂存规则与启动链；预编译包、GPL 触摸源码、Stock 固件与已验证的配置服务均已公开在此供进一步脚本化。对固件/驱动二进制不提供任何额外许可；版权归各原厂/上游权利人，仅用于用户自有设备的维修与研究。
