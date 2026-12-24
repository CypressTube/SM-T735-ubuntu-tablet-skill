# SM-T735 Ubuntu 移植：交付与验证记录

## 结论

**Ubuntu 24.04.5 LTS 已实际启动到 `s7fe-ubuntu login:` 并登录成功；但显示仍花屏、未安装桌面、网络/触摸未完成验收，Ubuntu→Android 的一键重启也不可靠。因此这是一次有真实进展的移植试验，不是可日常使用的完整交付。**

## 实际设备

- 型号 `SM-T735`，代号 `gts7xllite`，SoC `SM7225`（Snapdragon 750G），Android 14 固件 `T735XXS9DYF1`。
- **不是**项目 qaz6750 / karantonisa 所支持的 Wi-Fi 版 SM-T733（SM7325），也不是 5G 版 SM-T736B。
- 测试前已解锁并有 Magisk root；本次没有再次擦除数据或改引导链。

## 已实现并验证

1. 以开源 T735 移植 [omarchy-tab-s7fe](https://github.com/VickytheWicked/omarchy-tab-s7fe) 的固定提交 `bc46d64…`、配置和 12 个补丁，用 Clang/LLD 编译了 Linux `7.2.0-samsung-gts7xllite-gbc46d64b5198-dirty` 内核、模块和设备树。
2. 构建了 Ubuntu 24.04.5 arm64 根文件系统（终端/最小系统），放入 12 GiB ext4 镜像；该镜像作为普通文件 `rootfs.img` 放在外置 microSD 的 `s7fe-ubuntu/` 目录，通过 exFAT→loop→ext4 挂载。
3. 修复并实测了 initramfs：加载 exfat、识别实际 SD 分区 `/dev/mmcblk0p4`，挂载 `/dev/loop0` 并 `switch_root` 到 Ubuntu。
4. 通过 Linux USB ACM 串口实际登录 Ubuntu，得到：
   - `PRETTY_NAME="Ubuntu 24.04.5 LTS"`，内核 `7.2.0-samsung-gts7xllite-gbc46d64b5198-dirty aarch64`。
   - `systemctl is-system-running` = `running`，`systemctl --failed` = 0 loaded units。
   - `/dev/loop0`（12G ext4，已用约747 MiB）挂载在 `/`，读写可用；`/dev/mmcblk0p4` 挂载在 `/mnt/sd`。
   - `focaltech_ft8203`、`sm5714_fuelgauge`、`exfat` 模块已加载；RAM 约 3.3 GiB。
   - 已在 Ubuntu 内持久化启用 DSI 时钟变通服务 `/etc/systemd/system/s7fe-dsi-clock.service`。
5. 在用 D 盘 WSL2 Ubuntu 中完成编译；另有 Windows 端 `S7FE-DualBoot.apk` 已构建、安装并核对界面，但未完成按钮的端到端切换验收，最终已从平板卸载，避免在恢复原厂 recovery 后误导使用。

## 尚未完成 / 未验收

- **显示（已定位为面板硬件变体不匹配）**：屏幕在 Linux 下持续呈灰白彩色条纹/花屏。将 `/sys/module/msm/parameters/xfer_skip_clk_rate` 设为 `Y` 并清 tty0 后用户仍报告花屏；dmesg 有 `focaltech-ft8203 spi0.0: controller did not enter rom boot` 以及面板 prepared 失败的调用栈。进一步只读核对 Android 的 `/proc/cmdline` 和 dmesg：`msm_drm.dsi_display0=ss_dsi_panel_HX83121_PPC357DB11_WQXGA`、`lcd_id=0x87F230`，触摸日志为 `himax_tp spi1.0`。因此本机是 **CSOT/Himax HX83121A PPC357DB11** 面板，而 Omarchy 的 gts7xllite 内核只驱动 FocalTech FT8203；其 README 也明确说明 Himax 变体不支持。花屏不是简单参数，而是面板驱动不匹配。
- **桌面**：只安装了最小终端系统，没有 GNOME/桌面环境或屏幕键盘；当前可用管理入口是 COM7 的 USB 串口。
- **网络、触摸、电量计、充电、WiFi/蓝牙、音频、摄像头、S3/休眠** 等未完成功能验收。不要在未验证充电的情况下长时间独立运行 Ubuntu。
- **Ubuntu→Android 切换**：`boot-android` 调用 `sync; systemctl reboot` 后 Linux USB 消失，但 Android USB 没有恢复，用户看到另一种花屏；重新插线也没恢复，只能再次经 Download 模式写回原厂 recovery。未找到可靠的软件切换方式。
- **Android→Ubuntu**：写入 v6 到 recovery 后 `adb shell su -c reboot recovery` 确实能启动 Ubuntu 串口；但没有可靠的返回路径，因此不作为“一键切换”交付。

## 最终设备状态（本次结束时）

已通过 VCOM 写回备份的原厂 recovery，用户确认 Android 正常，电脑重新识别，ADB 核对：

- `sys.boot_completed=1`，型号 `SM-T735`，构建 `UP1A.231005.007.T735XXS9DYF1`，电量 100%。
- recovery SHA-256 `f1f473c29ae7dbd2ae6e3edec1927f73e0ef8bf10dcd14eb8e1ea1137b8961d3`（原厂备份）。
- boot SHA-256 `64b145a19735258e5a376fd79fdc0c1491e2910897b5027d21853a96e767a6e6`。
- vbmeta SHA-256 `2064afeca3121272900375208f4a662469c0406e65e4c629788367a717771736`。
- Android data 没有擦除；microSD 原文件未格式化，只新增了 `s7fe-ubuntu/rootfs.img`（约占用 12 GiB；SD 尚余约 35 GiB）。
- 平板临时目录的诊断镜像已清理；`org.s7fe.switchhub` 已卸载。

关键分区原始备份在 `backups/<redacted-device-serial>/raw/`（boot、recovery、vbmeta、vbmeta_system、dtbo、persist、efs、sec_efs、modemst1/2、fsg、apnhlos、modem、misc、param），并带 SHA256SUMS。它们是恢复保障，**不要随意写 efs/persist/modem 等分区**。

## 本地产物

- `out/t735-ubuntu-boot.img`：v6，96 MiB 分区大小，SHA-256 `173bf23c65304ff0666b94731c00152c0623c0f0da14be8fd2115bfc14ca1b67`。这是已实际启动到 Ubuntu 登录的版本。
- `out/rootfs.img.gz`：12 GiB ext4 的 gzip 归档，解压后 SHA-256 `abc5aaa08631786959331d3f64afd25cec364fdc5023221360ec2bf3b0541a2f`。板上已解压的副本读取校验相同。
- `out/S7FE-DualBoot.apk`：已编译签名的实验性切换界面（仅作开发材料；当前设备未安装，恢复原厂 recovery 后点 Ubuntu 不会进入 Ubuntu）。
- `build/t735-initramfs/init`、`research/register_binfmt.py` 等构建/诊断材料。
- WSL2 `Ubuntu-Build` 位于 `D:\WSL\Ubuntu-24.04\ext4.vhdx`；WSL 内编译树在 `/opt/s7fe`，已安装交叉编译/打包工具。
- `research/` 是上游资料、固件、源码克隆与诊断文件；`tools/` 为本次恢复使用的工具；`scripts/` 中脚本是开发辅助，**不代表当前原厂 recovery 状态下可直接一键切换**。

## 建议的后续顺序

1. 先为本机的 CSOT/Himax HX83121A PPC357DB11 面板适配显示与触摸驱动。上游主线已有 `panel-himax-hx83121a.c`（当前 T735 编译树的配置为 `# CONFIG_DRM_PANEL_HIMAX_HX83121A is not set`；该版本只列出 BOE/CSOT PPC357DB1-4 的数据，注释提到 Samsung 的 CSOT PPC357DB1-1 但尚无对应 desc/compatible）。可研究 matalama80td3l/matebook-e-go-boot-works 仓库的 `hx83121_ppc357db11_wqxga` 驱动及上游后续补丁，加入 Samsung Panel ID/初始化序列后再编译验证；Himax TDDI 触摸也需单独支持。在显示验收前不要安装大型桌面或把它当日常系统。
2. 通过串口确认 Wi-Fi/电量计/充电后再设计安全关机与切回 Android；排查为何重启仍落到 recovery，必要时研究三星 bootloader 的 BCB/reboot reason 处理。
3. 双系统真正稳定后用 QEMU 文件系统编辑或重新生成镜像安装轻量桌面和屏幕键盘，再验收触摸/网络/休眠。 

## Himax 面板驱动首次实机试验（后续轮次）

- 已从 `matalama80td3l/matebook-e-go-boot-works` 取得 Samsung/Himax `panel-hx83121-ppc357db11-wqxga.c`，适配内核 7.2 的 `devm_drm_panel_alloc` 与 multi-DSI 写命令宏后编入内核，设备树面板 compatible 改为 `mdss,hx83121-ppc357db11-wqxga` 对应新驱动。
- 产物 `out/t735-ubuntu-himax.img`（SHA-256 `3b106090fa1138b48ae6ed52e84eb7fe990cc029d32a0472578957eba56279ca`）仅为**失败实验版**，不要部署。
- 实机现象：开机引导阶段画面正常、不花屏，引导结束后黑屏无背光，运行约 2 分钟仍无 USB 串口/ADB，说明新面板驱动的初始化或供电/时序不稳定，尚未进入 initramfs。
- 已通过 Download 模式写回原厂 recovery，等待 Android 重新启动。旧 FT8203 版 `out/t735-ubuntu-boot.img` 仍是此前唯一实际启动到 Ubuntu 登录的版本，但屏幕因面板不匹配花屏。下一步需抓 earlycon/pstore、核对参考驱动供电/复位与厂商初始化序列，不能直接当可用驱动发布。
- **v8 追加验证**：将 Himax 新内核对应的 exfat/libcomposite/u_serial/usb_f_acm 重新编译并替换 initramfs 内旧模块后，`out/t735-ubuntu-himax2.img`（SHA-256 `73ab183309979e00e9f121084447746bce978bdbef84ba160b02390f63784b1d`）已枚举 COM7，串口日志显示已挂载 SD/根目录并切换到 Ubuntu；此前 v7 无 USB 是模块版本不匹配。故 Himax 内核能进入用户空间，但显示仍黑屏，故障集中在新面板驱动初始化、复位/供电与命令序列。v8 也是诊断版，不能当可用显示系统；测试后已写回原厂 recovery。
- **v9/v10 追加验证（显示尚未验收）**：给参考 Himax 驱动补齐 `vddi/avdd/avee` 三路稳压器的 `regulator_bulk_get_const/enable/disable` 和 10 ms 上电等待后，增量编译成功。v9 用户先反馈看到正常文字/画面，但随后查看 v10 时明确是启动项文字、看不到 Ubuntu；因此不能把 v9 的观察当作 Linux 图形输出已修复的证据。v10（`out/t735-ubuntu-himax4.img`，SHA-256 `34ad47f342dabdbf38910d960998697e250dc309e1af677193c344553db77d56`）启动后 70 秒仍无 Linux/Samsung USB，屏幕只见引导项文字，未进入可验证的 Ubuntu。v9/v10 同为诊断失败版，不应部署。测试后再次写回原厂 recovery 并重启。
- **v11 独立验证（用户睡觉期间）**：将 EXFAT、USB_CONFIGFS、libcomposite、ACM 串口等关键驱动直接编入内核（=y），initramfs 不再依赖外部模块，并加入 rescue 300 秒自动关机。`out/t735-ubuntu-v11-himax.img` 启动约 24 秒即重新枚举 COM7；串口确认加载内置驱动、识别 mmcblk0p4、挂载根镜像并切根，最终实际登录 `s7fe-ubuntu login:` 成功。`systemctl` 为 `starting/degraded`（旧 rootfs 模块与新版内核不匹配尚待同步）；DRM `card1-DSI-1` 状态为 `connected`、`enabled`，内核日志无 `Failed to initialize panel`，但有早期 DSI 时钟栈回溯；`/sys/class/backlight` 为空。由于移植时删掉了参考驱动的背光设备注册，判断初始化实际成功但没有背光输出。系统可用 USB 串口管理，显示仍未由用户确认。
- **v12 已离线构建，等待下一轮实机**：恢复参考驱动的 `ctx->panel.backlight = create_backlight(dsi)` 注册（保留 v9 加入的三路稳压器管理与 10ms 上电延时），编译成功并打包 `out/t735-ubuntu-v12-himax.img`（SHA-256 `25d262610413d77cce1a2dc05c5fd9b9d787959987cbeaf2bef09cd6785c4074`）。驱动/设备树补丁保存 `out/himax-t735-v12.patch`，完整配置 `out/kernel-v12.config`（WSL `/opt/s7fe/src/linux/.config`）。**尚未刷入实机，不能声称显示已修复。** 用户睡觉后尝试从 Ubuntu `sync; reboot -f` 自助返回 Android，但 60 秒内电脑未再枚举 Android 或 Linux USB，且无人可按键进入 Download；v12 需要下轮用户协助进入 Download 或重新插拔/唤醒 Android 后刷入验证。当前设备可能停在 Android（USB 未枚举）或需实体重启，boot/super/userdata 未再改写；最后写入 recovery 的是 v11 诊断镜像，原厂 recovery 备份仍完整。
- **v11 显示已获实拍确认、v12 实机验证成功（12月24日早晨）**：用户照片清楚显示 `Ubuntu 24.04.5 LTS s7fe-ubuntu tty1 login:`，说明 v11 内置 Himax 面板驱动已让屏幕正常输出。此前误把正常文字判断为引导器文字，现已纠正。v12 经 samloader 写入 recovery、自动重启 Android、再由 ADB 重启到 Ubuntu：约24秒 COM7 枚举，root 登录成功；`/sys/class/backlight/ae94000.dsi.0` 已注册、亮度425，`/sys/class/drm/card1-DSI-1/status=connected`，用户再次确认屏幕是 tty1。**显示与背光驱动已取得实机成功。**
- 尚存：Himax 触摸不可用；rootfs 的旧外部模块导致 systemd degraded（关键启动驱动已内建，不影响串口/显示）；仅最小终端，无桌面、WiFi等未验收；Ubuntu→Android 软件重启仍不可靠，需物理进入 Download 恢复原厂 recovery。故完整日常 Linux/一键切换目标未完成。
- **v12 运行态整理（12月24日）**：通过 COM7 root 串口清理过时配置：移除 `/etc/modules-load.d/s7fe-display.conf`（旧 FocalTech 模块不再强制加载），mask 掉无用的 `systemd-binfmt.service` / binfmt automount 并 `reset-failed`；随后 `systemctl is-system-running=running`、`getty@tty1.service=active`。配置了 tty1 自动登录 root（`/etc/systemd/system/getty@tty1.service.d/autologin.conf`，仅临时调试，保留了预置的临时弱口令（发布仓库不包含任何设备口令）），用户确认屏幕已经进入 root shell。`/sys/class/backlight/ae94000.dsi.0/brightness=425`。这些修改位于设备 microSD 的 ext4 根镜像内，重启保留；WSL 中静态构建目录的副本尚未同步。
- `/proc/bus/input/devices` 仅见电源/音量按键，没有触摸 input 设备；内核主线 `himax_hx83112b.c` 只匹配 83112a/b，尚无 83121/Himax TDDI 支持。下一阶段需移植 Samsung himax_tp SPI 触摸驱动到 Linux，而不是继续调显示。启动日志可在下版 cmdline 去掉 `ignore_loglevel` 并设 `quiet loglevel=3`，减少 tty1 干扰。
- **触摸后续线索**：公开的 `pgs666/EGoTouchRev-Linux` 是面向华为 MateBook E Go 的 HX83121A TDDI 实验驱动（SPI/AHB、固件 reload、raw event stack、40×60 矩阵坐标算法；README 自述只支持该机并仍实验性）。同代 IC 可参考，但 Samsung T735 的 SPI 总线/引脚、触摸固件与校准矩阵不同，不能直接当通用模块加载；需要提取本机 Samsung himax_tp 协议/固件并在设备树添加实际 SPI 节点，再做实机校准。
- **触摸驱动模块已编译成功（后续轮次）**：克隆 `pgs666/EGoTouchRev-Linux`，将其 DKMS 源码无修改以 T735 v12 内核树 `ARCH=arm64 LLVM=1 M=... modules` 编译，零错误得到 `himax-spi.ko`（约1.7MB，vermagic `7.2.0-samsung-gts7xllite-gbc46d64b5198-dirty SMP preempt mod_unload aarch64`），另存 `out/himax-spi-t735.ko`。驱动 match `himax,hx83121a(-ts)`，SPI mode3，devm reset gpio，注册 DRM panel follower。**尚未加载实机**：T735 当前设备树只有 FocalTech 用的 SPI6/触摸节点，还缺 Samsung himax_tp 的 SPI 控制器/CS/IRQ/reset GPIO、上电时序和本机校准参数；直接用华为算法不能假定可用。后续先从 vendor dtbo 解出 himax_tp 节点或从 Samsung GPL 内核读取接线，再添加 DT overlay 节点、加载模块并只读验证 input 设备创建，之后才可做触摸标定。

## v13 触摸设备树与模块（离线就绪，尚未实机验证）
- 从 dtbo 反编译找到 `himax_ts@0`（compatible himax,hxcommon）：SPI 7 MHz，IRQ gpio22，reset gpio18，CS gpio16，数据/时钟 gpio13/14/15 功能 qup10，对应现有 spi6@980000；固件名 `tsp_himax/hx83121a_gts7xllite.bin`。
- v13 设备树设 `num-cs=<1>`、`cs-gpios=<&tlmm 16 GPIO_ACTIVE_LOW>`，触摸 compatible 改 `himax,hx83121a-ts`；initramfs 内含编译好的 EGoTouchRev `himax-spi.ko`，加载失败不阻断显示，cmdline 设 loglevel=3 quiet。
- 镜像 `out/t735-ubuntu-v13-himax-touch.img` SHA-256 `1bb44aec31e5252b6f008ce7b177e03f7b6fdc1ab4f806f77b352ec681418a07`；补丁 `out/himax-t735-v13.patch`；模块 `out/himax-spi-t735.ko`。尚未刷入；仍需匹配 Samsung 固件/CS时序/算法校准。当前平板仍运行 v12。

## v13–v15 Himax 触摸实机结果（后续轮次）
- v13（SHA256 1bb44aec…）加载 himax-spi.ko 成功但 /sys/bus/spi/devices 为空；定位为 gpio16 同时被 qup10 与 cs-gpios 占用。
- v14 修正 pinctrl 只用 gpio13–15 qup10（SHA256 013713a6c6d78a491c0553ed93919995b499c2d7961e2c3eb95fea4c98987400），实机 spi0.0 成功绑定 himax-spi，Himax Capacitive TouchScreen input 设备出现（ABS/MT/key 能力），但旧 evdev.ko BTF 不匹配没有 Handlers。
- v15 把 INPUT_EVDEV=y 内置（SHA256 21c173126c5d90193a0f3ec9dc670ac45bd945aa8bb3751e197b4c9503e679e0）。实机 /dev/input/event3 与 by-path platform-980000.spi-cs-0-event 出现，/proc/bus/input/devices Handlers=event3。dmesg：himax-spi spi0.0 经 panel-full 尝试、进入 Safe mode、`Detected IC HX83121A`、`FW reload done`、120 Hz scan-rate transport completed；随后 `raw event producer did not pass wake quality after resume`、`panel-full reinit failed after 3 attempts`。用户按要求单指长滑、双点、双指触摸，屏幕无变化；监听 event3 28 秒未收到任何事件。故驱动能识别 IC/加载固件并注册输入设备，但坐标/触摸事件尚未产出，仍需匹配 Samsung HX83121A 固件、raw matrix 参数/算法质量和时序校准。设备保留 v15 Ubuntu 可见终端与 COM7，Android 数据、原厂 recovery 备份完整；完整触摸+一键切换未完成。

## v16 Himax 诊断模块（离线准备）
- 用 `HIMAX_DIAGNOSTICS=1` 重新编译 EGoTouchRev 模块，产物 `out/himax-spi-t735-diag.ko`，SHA-256 `414f376306d4a1e7e9514f1bfe6fdd93e67d5fac4e5986748b4f5a70384a33b7`，含 event_trace、wake/reject counters、raw event stack sysfs。
- 已打包 `out/t735-ubuntu-v16-touch-diag.img` SHA-256 `07ee8c37e3342193ebd681fbb719719ee20d0844420df06ca554e00925f2123f`，尚未刷入；平板仍运行 v15。下一步有实体协助时刷 v16，读取 `/sys/bus/spi/devices/spi0.0` 的诊断/event stack，确定 Samsung raw 数据被哪一步拒绝。
- GNOME 无 Snap 的离线安装尚未完成：WSL 离线 rootfs apt update 因 DNS 临时失败，旧软件索引可用（gnome-core 1:44+1build1），需修复 chroot DNS/network 后安装；必须 `--no-install-recommends --no-install-suggests` 并确认 snapd 未安装。不要将未构建完成的 GNOME 镜像用于设备。

## Himax 固件来源核对（重要）
- qaz6750 仓库 `tsp_himax/hx83121a_gts7xllite.bin`：261120 字节，SHA-256 `9cf6d26449423749243896c2998ad4235b4d03ac4f5c4dcab1d00090c7ad3a36`，内含 HX83121-A；已存 `out/hx83121a_gts7xllite.bin`。
- 本机 T735 Samsung GPL 内核仓库 `daviddean-x/android_kernel-gts7xllite`（master a6d30c5…）的 `firmware/tsp_himax/hx83121a_gts7xllite.bin` 同名同大小但 SHA-256 `7989815a52aa927db7a1e048208d0c6bbd99facee7b24f7890e72789b366a64c`，与 qaz 版本首差偏移960、共76275字节不同。已存 `out/hx83121a_gts7xllite-vendor-gpl.bin`；后续优先验证与本机 T735 vendor 树配套的版本，不可混用。
- GPL 树包含 Samsung himax_tp 源文件：drivers/input/touchscreen/himax/hx831xx/{himax_common.c≈3063行, himax_platform_SPI.c≈1080行, himax_ic_HX83121.c≈419行, himax_ic_incell_core.c≈3317行,...} 和实际固件，可作完整驱动移植依据。EGoTouchRev 模块无 request_firmware，放固件不会自动使用。
- v16 诊断镜像已改用 vendor-GPL 固件入库，更新 SHA-256 `4b87c2169a61194ad6dc1164ccfdb6606feee7ce773aae89621826b888b59807`，含 HIMAX_DIAGNOSTICS 模块，仍待实机；当前平板运行 v15。

## v16 诊断版实机结果
- v16 已实机启动并加载诊断模块，/sys/bus/spi/devices/spi0.0/{event_stack,event_trace,statistics,algo} 可用。
- SPI 统计：746 messages/transfers, 464852 bytes tx, 462854 bytes rx, errors=0, timedout=0；说明 SPI 通信本身成功，未再是引脚/CS/时钟问题。
- algo/diagnostics：wake_qualifications=0, wake_candidate_rejects=0, resume_stability_failures=3；故拒绝发生在调用 hx_algo_qualify_wake_frame 之前（帧解析/重试/哈希或 buffer 数据），不是单纯算法门限。event_stack wc 5132 bytes，但读取开头及4096附近均为全零；驱动仍称 Detected IC HX83121A、FW reload done、120Hz command completed，然后三次 wake quality 拒绝。
- 结论：SPI 及硬件识别可靠，但当前华为向驱动的固件/原始事件工具链未产生可用帧；下一步需移植 Samsung himax_tp 的固件上传和原始事件读取，不能继续仅调 EGoTouchRev 阈值。平板现运行 v16 诊断 Ubuntu，显示/串口仍正常；Android 数据/备份未动。

## 最终状态更新（v16 诊断后）
- 已通过 samloader VCOM 写回原厂 recovery 并重启。用户重新插线后 ADB 验证 sys.boot_completed=1、型号 SM-T735、电量100。
- recovery SHA-256 f1f473c29ae7dbd2ae6e3edec1927f73e0ef8bf10dcd14eb8e1ea1137b8961d3，boot 64b145a19735258e5a376fd79fdc0c1491e2910897b5027d21853a96e767a6e6 均与备份一致。
- microSD 的 s7fe-ubuntu/rootfs.img 12G 仍在；Android 数据未擦除；切换 APK 未安装。设备当前默认正常 Android。v15/v16 与驱动/固件材料用于后续专项触摸移植。


## Samsung himax_tp 主线 API 移植里程碑（离线，未实机）
- 从 Alpha2 抽出的 `himax_common.c`、`himax_platform_SPI.c`、`himax_ic_HX83121.c`、`himax_ic_incell_core.c` 等以 T735 Linux7.2 树试编译，完成第一轮 API 适配并成功链接 `out/himax_ts_hx831xx-mainline-api.ko`（1.5MiB，SHA-256 `7b077a99050fc4eeb2620429e61561fe1e539673a8000bb0e04260dac3ee1b87`，vermagic 与 v15/v16 内核匹配）。源代码副本在 `build/samsung-himax-mainline/`，构建日志 `out/himax-samsung-mainline-api-build.log`。
- 已做适配：移除 linux/of_gpio 旧头、关闭可选 SEC_FACTORY_MODE、提供空 sec_cmd 兼容头、用 strscpy 替代 strlcpy、引入 linux/version.h 与 pinctrl/consumer.h、兼容 input_info/err 宏与 Samsung 专用键码别名、hrtimer_setup 替代 hrtimer_init+function、SPI controller 新字段/标志、删除 spi->chip_select 旧赋值、remove 回调改 void、移除 input_log_fix 调用；可选工厂检测函数用 himax_compat_stubs.c 最小桩。警告18条，无编译/modpost错误。
- **只是编译通过，不可当驱动可用。** 运行时仍需：DTS compatible 改成 `himax,hxcommon` 或改驱动匹配；把 himax,irq-gpio/himax,rst-gpio 私有属性解析替换成主线 `interrupts-extended`/`reset-gpios`；of_get_named_gpio 目前是返回 -ENOENT 的占位实现；去掉 Samsung sec_input/MUIC/TEH 等通知依赖；确认 firmware-name 加载路径与 `hx83121a_gts7xllite.bin` 上传协议、面板跟随/供电和输入事件输出。明天实机前应先静态审计 probe 失败路径，再打包 v17，失败仍需显示/串口可退出。当前平板仍正常 Android/原厂 recovery，未加载该模块。

## v17 Samsung himax_tp API 移植版实机
- 镜像 out/t735-ubuntu-v17-samsung-himax.img SHA256 7e2bf50f4c15bd2117f59e8e94117534692b92a7b0001e9de89f8963f55bf606；initramfs 用 himax_ts_hx831xx.ko 替换 ego 驱动，DTS compatible himax,hxcommon，显示/串口正常。
- dmesg: himax_ts_hx831xx加载成功、modprobe进 himax_chip_common_probe:Enter；但 /sys/bus/spi/devices/spi0.0 无 driver 绑定，无 input 设备，无 [HXTP] 后续日志。判定himax_parse_dt或早期初始化失败；of_get_named_gpio占位返回-ENOENT是首要原因。
- 未崩溃，测试后已写回原厂recovery并重启Android。下一版需改GPIO/DT runtime。

## v20：Samsung Himax 触摸驱动端到端实机成功（关键里程碑）
- 修复主线 gpiolib 动态编号：GPIO_DYNAMIC_BASE=512，前三个 PMIC gpiochip 占 512..536，TLMM 基址537，故 TLMM18 复位=555、TLMM22 中断=559。向旧 Samsung 驱动兼容函数返回这两个实际全局号。
- v20 镜像 `out/t735-ubuntu-v20-himax-gpio.img` SHA-256 `d6300c6d625665ff7cf45ba667c3974e12d3a3cb4ecd8cee23376c697645fdb8`。实机驱动绑定 spi0.0 -> himax_tp。
- 日志：识别 HX83121A，PANEL_VER=1 FW_VER=8203 TOUCH_VER=D CID_VER=10D，Project ID="S7+ Lite"，RX60×TX40，MAX_PT=10，X=1600,Y=2560，报告类型 Protocol B，注册 input "sec_touchscreen"，handlers event3。
- 请求固件 `tsp_himax/hx83121a_gts7xllite.bin` 成功：bin版本01010C，IC01010D，驱动判定 No need to update（固件文件已正确读取，当前IC已带更新minor）。
- 用户实际单指滑动/点按后，监听 event3 收到真实 EV_ABS 多点触控事件：ABS_MT_TRACKING_ID(0x39)、ABS_MT_POSITION_X(0x30)、ABS_MT_POSITION_Y(0x35)、ABS_MT_PRESSURE(0x3a)、ABS_MT_TOUCH_MAJOR(0x31/0x32) 等持续变化，证据 out/v20-touch-events-evidence.txt。
- 工作模块 out/himax_ts_hx83131xx-v20-working.ko（实际路径 himax_ts_hx831xx-v20-working.ko），SHA256 cd83c62c627ccb54a032546816988bc060c5aafc152719d094b729033185624d；源码 build/samsung-himax-mainline-v20。旧驱动仍用 legacy GPIO编号兼容层，需后续整理为descriptor API，但触摸输入已真实工作。
- 当前平板运行 v20 Ubuntu 文本终端(tty1 root自动登录)，显示/背光/触摸/串口均工作。GNOME尚未安装；Ubuntu→Android软件一键返回仍不可靠，原厂recovery备份/Android数据完整。下一步：构建/安装无Snap GNOME、桌面触摸验证、充电/网络、切换。

## v21：无 Snap GNOME Wayland 实机成功（2026-12-24）
- 在离线 arm64 Ubuntu 24.04 rootfs 通过 QEMU 安装 gnome-core 1:44+1build1、gnome-shell 46.0、gnome-session46.0、gdm3 46.2、gnome-control-center46.7、nautilus46.4、ubuntu-session、PipeWire1.0.5 等680包，apt退出0。
- Snap验收：dpkg snapd 未安装、snap/snap-confine 命令不存在、无 /snap、/var/lib/snapd，systemd snap unit数0；gnome-software-plugin-snap未安装。gnome-software硬依赖libsnapd-glib客户端库，但无snapd/无Snap应用。
- 配置 GDM WaylandEnable=true、AutomaticLoginEnable=true、AutomaticLogin=ubuntu；系统dconf默认启用屏幕键盘、24h时钟、禁闲置休眠；移除旧focaltech_ft8203 autoload。
- 新rootfs ext4镜像16GiB `out/rootfs-gnome-v21.img.gz`（1,187,513,003 bytes，SHA256 bbe0651c8d65a3bfa17d5d3ff136d261dadb3b34be184f87efba402d5ba09e4b）；原始镜像SHA256 ef53908b787c71413fcd542bcbd28398bdf3b6a35f980ae790a78a4804aba904，e2fsck clean。通过Android root写到microSD `/s7fe-ubuntu/rootfs.img`，设备端整镜像SHA一致。旧rootfs保留为 `rootfs-v20-touch-working.img`。
- v20内核/initramfs启动新rootfs：systemd graphical.target，gdm3 active，自动登录ubuntu，gnome-shell/Wayland正常运行。内核加载a630_sqe.fw、a619_gmu.bin，Himax显示背光与sec_touchscreen正常。
- **用户实机确认：GNOME桌面清晰可见，触摸能操作界面。** 至此显示/背光/真实多点触控/Himax固件读取/无Snap GNOME Wayland桌面均由实机验证。
- 当前平板运行v21 GNOME（recovery分区为v20引导镜像）。运行期无snap命令、无/snap、snapd未安装；已mask binfmt旧服务并更新motd。仍需解决Ubuntu→Android可靠一键返回；当前需Download模式写回原厂recovery。原厂recovery备份/Android数据保持完整。

## 2026-12-24 上午：WiFi(WCN3990)与扩展子系统调查进展
- v20/v21 的 GNOME、触摸继续可用。v24 rootfs（out/rootfs-gnome-wifi-v24.img.gz SHA256 23d9be7c7d5f9df8c04b62985d7e5b5c0a07f1850916ed546e865077d87828ac）部署设备端raw hash 38a8c94e977f040b37b64ce07ef495776ea46dd6319206fcbb9899f17fdf832f一致。SD保留 rootfs-gnome-v21-working.img 可回退。
- 所有内核 modules 已用当前源码/配置重新编译安装，rfkill/ath10k/mac80211/cfg80211/QRTR均成功加载；18800000.wifi 绑定ath10k_snoc，QMI调试确认snoc probe、MSA 0x8b500000。
- 实际控制器qcom,wcn3990-wifi，非T733的WCN6750。原厂Android firmware_mnt+extra已完整拉取到 out/t735-stock-firmware (454文件约68.5MB)；含stock wlanmdsp.mbn版本WLAN.HL.3.3.1-01566，SHA256 91522862bf2773481e3b02705a2640800418df071b97c34556941007fa656b3b；Ubuntu通用HL.2.0不匹配，不得混用。
- 原厂modem.img备份是含 modem.mdt+bXX 的FAT固件；已复制到rootfs lib/firmware/qcom/sm7225/Samsung/gts7xllite/modem.mbn(实为mdt ELF)+segments。手动或s7fe-modem.service启动remoteproc1成功 running，但约60秒会DOG初始化停滞并自动恢复，未完整稳定初始化。adsp/cdsp/ipa仍缺对应固件，仅modem已staged。
- v24安装Ubuntu arm64保护域/tqftp包 protection-domain-mapper 1.0-4ubuntu4、tqftpserv 1.0-5、qrtr-tools 1.0-2ubuntu3；stock jsn(modemr/adspr/adsps/adspua/cdspr/modemuw)与HL3.3.1 wlanmdsp已staged。
- 关键：内核 CONFIG_QCOM_PD_MAPPER=m 对三星SM7225无硬编码域支持；用户态 /usr/bin/pd-mapper 可注册 service64，tqftpserv注册service4096，但QRTR lookup始终没有ath10k急需的service69 WLFW。tqftpserv -d unbuffered观测 modem 启动/重启后未发任何固件文件请求，ath10k也无固件加载日志、无wlan0/phy。结论：WiFi尚未打通，剩余在modem/WCN3990固件初始化握手，不是GPIO/驱动缺失。不要将当前v24宣称为WiFi可用。
- 当前系统实测已工作：GNOME Wayland自动登录运行；Himax显示背光、触摸；microSD /dev/mmcblk0p4 exfat rw挂载/mnt/sd并承载/dev/loop0 ext4根；SM5714 fuelgauge /sys/class/power_supply/sm5714-fuelgauge capacity100 status Full基本遥测；GPU内核加载a630_sqe.fw+a619_gmu.bin且桌面渲染正常，但是否使用硬件渲染器/性能未测；QCA Bluetooth hci0探测到ProductID0x0a SOC0x40014320 ROM0x00000302 Patch0x00000de9，但缺qca/crbtfw32.tlv等固件，Bluetooth尚不可用（stock qca文件已拉取到out）。
- 未完成待做：WiFi WLFW/modrm初始化；Bluetooth固件与配对；ADSP/CDSP/IPA及音频扬声器/麦克风；S Pen W9021；Keyboard cover；USB-C DP；NPU；可靠Ubuntu→Android一键返回与快捷开关；Ubuntu26.04升级（仍在24.04）。不要声称这些已完成。

## v25：WCN3990 WiFi 真正可用（实机扫描成功）
- 关键根因由主线 T735 参考(sm6350-mainline PR#10, T735 DTS)与实测定位：除pd-mapper/tqftpserv外，Modem DSP需要用户态 rmtfs 提供 qcom_rmtfs_mem 与EFS只读存储，并需 diag-router响应QRTR服务4097。缺rmtfs时Modem反复watchdog并只短暂出wlan0；加入 rmts+diag后稳定。
- rmtfs手动命令 `/usr/bin/rmtfs -r -P -v`读只读；diag-router由linux-msm/diag commit23c12c…交叉编译得到 out/diag-router-t735-aarch64 SHA256 d2378ce009c121ea0170692dcd792e70681fe879a2799b76d4ae33d483d95ff6。rmtfs包1.0-3。注意内核自带CONFIG_QCOM_PD_MAPPER不支持SM7225，不能加载qcom_pd_mapper内核模块；使用用户态pd-mapper+tqftpserv，qrtr-ns内核ns已运行userspace dormant无妨。
- v25 rootfs已安装 wpasupplicant/i lib/wpa/rfkill/iw/rmtfs/diag-router，systemd自动启动 s7fe-modem、rmtfs、diag-router、pd-mapper、tqftpserv、qrtr-ns、wpa_supplicant。s7fe-modem After这些helper。还补齐stock qca crbtfw32.tlv/crnv32u等及stock ADSP/CDSP/IPA固件。
- v25 out/rootfs-gnome-wifi-v25.img.gz SHA256 80e1038406668a5c19efc7d6c5377994442ee32c9998bb56b5368c13e8ada5cc；raw ext4 SHA256 932c9fa01404e897144c286f84091282ed902414ec404967126d6b540f00aa18；Android端整镜像hash与raw一致。SD仍保留v21可回退。
- v25实机systemd running，s7fe-modem/rmtfs/diag-router/pd-mapper/tqftpserv/qrtr-ns/wpa_supplicant全active，adsp=running modem=running cdsp=running。wlan0存在，rfkill phy0 WLAN软硬均未阻止；NetworkManager device wlan0:wifi:disconnected，p2p-dev-wlan0存在，wpa_supplicant进程存在。nmcli device wifi list --rescan yes ifname wlan0成功列出真实附近AP（SSID/BSSID/信道/速率/信号/WPA2等，（周边接入点名称、BSSID 等均已脱敏））。等待超过watchdog窗口后仍可持续扫描，journal无新的DOG检测/Modem crash/WiFi hardware restart。未输入任何WiFi密码/未验证实际联网获取IP。
- ADSP/CDSP/Modem均成功加载stock分段固件并运行；ADSP产生APR/GPR服务。但 audio q6asm-dai 报 No dais found in DT，/proc/asound/cards无 cards，Sound仅有timer；扬声器/麦克风仍需DTS/声卡驱动适配。
- Bluetooth固件这次成功加载：hci0 QCA crbtfw32.tlv→crnv32u.bin，FW build BTFM.CHE.3.2.0.c1-00057-QCACHROMZ-2，QCA setup on UART completed；bluetooth.service active。但 bluetoothctl list/show 报 No default controller available，/sys/class/bluetooth等需继续排查，未验证配对/音频。
- 其余仍是待办：S Pen W9021、键盘盖、USB-C DP、NPU、Ubuntu→Android可靠一键返回/Quick Settings、升级Ubuntu26.04。GPU已加载固件但硬件渲染器/性能未测。不要宣称未测项目完成。

## v25 现场修复：自动息屏黑屏
- 用户反馈息屏后黑屏。实机确认 GNOME 仅禁了休眠，org.gnome.desktop.session idle-delay 仍为300秒，power-button-action=suspend，lock-enabled=true；息屏后 bl_power=4、DPMS=Off、LockedHint=yes。
- 已在当前ubuntu会话gsettings设 idle-delay uint32 0、lock-enabled false、idle-activation-enabled false、power-button-action nothing、idle-dim false、sleep-inactive-ac/battery nothing；并写入 /etc/dconf/db/local.d/00-s7fe-tablet 后 dconf update，离线rootfs /opt/s7fe/rootfs同步编译。
- 使用 loginctl unlock-sessions + ScreenSaver.SetActive(false) 成功恢复现场：LockedHint=no、brightness425、bl_power0、DPMS On。当前v25应不再自动熄屏/锁屏，设置持久化于运行中的ext4及离线树。若未来重打包旧v25.gz应注意该.gz生成于此次修复前，需重新生成或用v25+设置补丁。
- Bluetooth v25: 内核加载两段原厂固件并报QCA setup completed，但BlueZ无默认控制器；/sys/class/bluetooth/hci0仅有power/reset/rfkill且无address/flags，重启bluez无效，仍未可用。ADSP running但q6asm-dai No dais found in DT，无ALSA声卡。


## 音频驱动进展（未完成）
- 原厂DTBO确认两颗Cirrus CS35L45扬声器放大器挂在i2c-gpio（GPIO101/102，interrupt54，reset55，dummy always-on供电），原厂声卡路由DMIC0-5及AMP0/AMP1 SPK，无WCD/WSA aux codec；同代号T736主线PR明确扬声器仅一颗部分工作、麦克风未实现，无成品可抄。
- v25实机ADSP running并创建APR音频服务，但q6asm-dai报No dais found in DT、/proc/asound/cards无声卡、只有timer。
- 已启用CONFIG_SND_SOC_CS35L45=m WM_ADSP=m I2C=m，重新编译成功MODULES_RC0并modules_install到离线rootfs；产物out/snd-soc-cs35l45.ko等。原厂cs35l45-dsp1-spk-prot.wmfw/.bin/calib.bin已staged到离线树/lib/firmware/cirrus。
- 尚未添加CS35 I2C DTS节点、LPASS TDM/Q6AFE DAI、ASoC声卡与DMIC/扬声器路由，未reboot/实机播放录音；不能称音频已完成。内核.config已改需后续内核构建配套。

## 持久化低 I/O 优化（实机生效，systemd 单元均 enabled）
- journald drop-in `/etc/systemd/journald.conf.d/80-s7fe-lowio.conf`: Storage=volatile, ReadKMsg=no, RuntimeMaxUse=64M, RuntimeKeepFree=32M, Compress=yes。重启journald并清理旧日志，/var/log/journal 文件数0，仅/run/log/journal 1个约8MiB内存日志；新journal内核行1条，不再持久化Himax逐帧printk。dmesg内存环仍可用于现场诊断。
- tracker用户单元 mask到/dev/null并--now：tracker-miner-fs-3.service、tracker-writeback-3.service、tracker-miner-fs-control-3.service；pgrep tracker无进程；删除~/.cache/tracker3 (11MiB)。索引重启不会自动重建。
- 内核CONFIG_ZRAM=y内建，/dev/zram0存在。 `/usr/local/sbin/s7fe-zram-start` 加载lz4、设置comp_algorithm=lz4、disksize 1610612736(1536MiB)、mkswap、swapon -p100；systemd `s7fe-zram.service` enabled+active。zramctl显示/dev/zram0 lz4 disksize1.5G [SWAP]，/proc/swaps priority100，free显示Swap1.5GiB。`/etc/sysctl.d/80-s7fe-zram.conf`: vm.swappiness=100, vm.page-cluster=0。
- `/etc/systemd/system/tmp.mount`: tmpfs /tmp mode1777,nosuid,nodev,size256MiB,nr_inodes65536；enabled active，mount确认 /tmp tmpfs size262144k。
- `/etc/systemd/system/s7fe-disk-tuning.service`: 开机启动后 `mount -o remount,noatime,nodiratime,commit=60 /`；enabled active，mount确认/dev/loop0 on / ext4 (rw,noatime,nodiratime,commit=60)。底层exfat原本rw,noatime未改；未使用barrier=0/data=writeback等不安全选项。
- systemd-analyze verify 三个单元无警告；权限unit644、脚本755 root:root。已将全部配置及enabled/mask symlink同步到离线/opt/s7fe/rootfs。现场PSI I/O avg10从约15%降至约4%（含配置期间写入的衰减，仅趋势非基准）；这些服务设置enabled但未额外重启整机验证，live active均已验证。

