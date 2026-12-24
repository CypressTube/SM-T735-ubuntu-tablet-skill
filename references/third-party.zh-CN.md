# 第三方资产与许可提示

- 本仓库原创的 `SKILL.md`、`scripts/`、说明文档与 `tests/` 采用根目录 MIT 许可证。
- `drivers/himax-v20/` 文件头为 `SPDX-License-Identifier: GPL-2.0`，版权归 Himax Corporation 等原作者；分发/修改须遵守 GPL-2.0。`drivers/prebuilt/touch/` 是为同一移植构建的二进制；重建请使用对应内核树与源码。其他预编译模块来自对应自定义内核构建。
- `firmware/`、`drivers/prebuilt/` 的 Stock 固件/二进制归三星、高通、Cirrus 等原厂权利人所有，本仓库不授予其额外许可，仅作为用户自有 SM-T735 设备的维修/研究留档。它们不是通用二进制，不可用于其他型号。
- `themes/` 是用户提供的上游主题与图标归档，仅作为配置资产原样收录；其版权/许可见各归档内的 `COPYING`、`LICENSE`、`AUTHORS`、`README`。不要移除归档内许可文件。
  - 包含 GNOME Shell/GTK 主题：BlueSky-Dark、GNOME Professional、Numix、TST Semi-Transparent、Colloid、Orchis、Orchis-Purple、Flat-Remix、Layan、Mojave。
  - 包含图标：Numix Pack 的四个图标主题、Deepin-Plus-Dark、Papirus 三变体、UOS。
  - `Teleport-theme-Mint` 是 Plank 主题（文件头注明 MIT）；`Moe.layout.latte` 是 KDE Latte 布局数据，非 GNOME 主题，不参与安装。
- `android/` 是本地原创的双系统切换器最小示例；不包含签名 keystore、预编译 APK。
- 本仓库不收录第三方 GNU/Linux 发行镜像、真实设备分区备份、应用安装包或第三方研究源码克隆；只收录经筛选的 T735 Stock vendor 固件压缩归档及本移植的自定义启动镜像。
