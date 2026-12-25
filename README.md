# SM-T735 (Samsung Galaxy Tab S7 FE LTE) Ubuntu Tablet Skill

> **WARNING — MODEL RESTRICTION: intended ONLY for the Samsung Galaxy Tab S7 FE LTE (SM-T735 / gts7xllite / Snapdragon 750G / aarch64).** Do not use these binaries or instructions with other Samsung models, other tablets, or phones. The scripts refuse unrecognized/non-aarch64 targets unless explicitly overridden. **Do not flash or apply them to a different model.**

[简体中文](README.zh-CN.md) · **English**

An Ubuntu-on-microSD configuration, hardware-asset, theme, and AI Agent Skill package for **Samsung Galaxy Tab S7 FE LTE (SM-T735)**. The root [`SKILL.md`](SKILL.md) follows the Agent Skills `SKILL.md` + `scripts/references/assets` layout. Clone the repository into an Agent's skills directory, and the AI can read the instructions and call idempotent scripts directly.

> **Desktop status update (2026-12-25): the reference tablet now defaults to XFCE 4.20 on X11.** GNOME Shell was too heavy for 3.3 GiB RAM + microSD + zram. `scripts/tablet/switch-to-xfce.sh` installs the lean XFCE stack, forces GDM's Xorg session, writes `Session=xfce`/`XSession=xfce` in the `[User]` section of AccountsService, and disables GNOME Evolution/localsearch/Software autostarts while keeping IBus and keyring. GNOME packages remain installed for rollback. Screenshots below are the earlier GNOME 50 validation baseline; the old GNOME appearance/Dock sections of `apply-performance.sh` are legacy-profile options, not required for XFCE.

> This is a **post-install tuning, repair, theming, and hardware-reference skill** for an already bootable SM-T735 Ubuntu system. It is not Samsung firmware. Automatic partition flashing/restoration is intentionally not performed.

## Screenshots from the real SM-T735

All images below were captured from the physical **SM-T735** running Ubuntu 26.04.1 / GNOME Shell 50.1 / Wayland at 2560×1600, before the XFCE migration. They were privacy-screened before publication: no serial number, Wi‑Fi SSID, account or browser data is shown. The full app-grid capture contained non-default installed apps, so only its bottom Dock strip is included.

### Current desktop

![Current SM-T735 desktop with purple mascot wallpaper](docs/images/current-desktop.png)

*Current desktop capture from the real tablet (2560×1600): clean GNOME 50 Wayland desktop with only the default `Home` and `Trash` desktop icons. No windows, notifications, accounts, Wi‑Fi names or third-party app launchers are visible.*

### Appearance settings view

![GNOME 50 Settings Appearance page on the SM-T735](docs/images/desktop-appearance-ubuntu2604.png)

*GNOME 50 desktop — Settings → Appearance, dark style, accent colors and wallpaper choices. Real tablet screenshot.*

| Ubuntu 26.04.1 — About | System Details |
|:---:|:---:|
| ![Ubuntu 26.04.1 LTS About page](docs/images/ubuntu-2604-about.png) | ![Hardware and software details](docs/images/system-details.png) |
| Ubuntu 26.04.1 LTS, Cortex‑A77 ×2 + Kryo‑4XX‑Silver ×6, 3.3 GiB RAM, 63.5 GB disk capacity | gnome-shell 50, Wayland, kernel `7.2.0-samsung-gts7xllite-gbc46d64b5198-dirty` |

<p align="center"><img src="docs/images/ubuntu-dock-bottom.png" width="470" alt="Bottom Ubuntu Dock with default icons, cropped from the real portal screenshot"></p>

*Bottom Ubuntu Dock under the verified profile — cropped to default app icons only; the app inventory is not published.*

## Direct usage

```bash
# Read-only inspection: OS/arch/services/zram/pressure/failed units/themes/touch/Dock
bash scripts/tablet/health-check.sh

# Root required: persistent low-I/O and zram tuning, oomd safeguard, disable background scans, GNOME touch/Dock
sudo bash scripts/tablet/apply-performance.sh

# Root required: install bundled themes/icons system-wide and build valid icon caches
sudo bash scripts/tablet/install-themes.sh
```

- Config sources and real-device validation: [`references/architecture.md`](references/architecture.md) and the archived [`references/verification-log.zh-CN.md`](references/verification-log.zh-CN.md) (Chinese historical log).
- AI procedures and troubleshooting table: [`references/operations.md`](references/operations.md).
- Hardware implementation status and binary safety: [`drivers/README.md`](drivers/README.md).
- Chinese documentation: [`README.zh-CN.md`](README.zh-CN.md), [`SKILL.zh-CN.md`](SKILL.zh-CN.md).

## Repository contents

| Path | Purpose |
|---|---|
| `SKILL.md` | Agent-discoverable metadata, entry points, safety boundaries, environment variables |
| `scripts/tablet/` | Health check, persistent performance/oomd repair, system-wide theme installer |
| `scripts/host/` | Host-side Android ADB reboot/recovery PowerShell helpers; device serial and backup path must be supplied by caller |
| `system/` | journald volatile logging, zram, tmpfs `/tmp`, ext4 mount tuning, modem/DIAG units, initramfs and boot helpers |
| `drivers/README.md` | **Implemented-feature matrix**: Wi-Fi, touch, display, storage, fuel gauge, GPU and incomplete items |
| `drivers/himax-v20/` | GPL-2.0 Himax touch-driver port source |
| `drivers/prebuilt/` | Validated Himax v20 touch module, WCN3990 Wi-Fi module dependency set, power/lz4 modules, diag-router/rmtfs userspace binaries; kernel-version locked |
| `drivers/SHA256SUMS` | SHA-256 manifest for published binaries and firmware |
| `firmware/` | Stock T735 vendor firmware archive and the v20 bootable kernel/initramfs image (SM-T735 only; high-risk asset) |
| `themes/` | Original theme/icon archives plus portable tar.xz conversions of legacy 7z/zip; Numix Pack is installed selectively |
| `android/` | Minimal Android Java source and manifest for the dual-boot target switcher |
| `references/` | Architecture, Agent runbook, licenses and sanitized delivery log |
| `tests/validate-repo.sh` | Static secret pattern, script syntax and archive traversal checks |

## Key fixes and tuning verified on SM-T735

- **Firefox startup freeze root cause:** with 3.3 GiB RAM and microSD storage, `systemd-oomd` killed the entire `org.gnome.Shell@ubuntu.service` under memory pressure; Firefox then crashed and left zombies. The skill masks oomd (kernel OOM fallback remains), lowers `vm.swappiness` from an aggressive 100 to 60, and disables automatic GNOME Software/PackageKit/LocalSearch background work. After warm-up Firefox reached a complete process tree in about 8 seconds and settled around 2.5% instantaneous main-process CPU.
- **Themes:** the current `themes/` archive set installs **47 custom theme directories** — BlueSky-Dark, Numix/Numix-Dark, GNOME Professional, TST Semi-Transparent, Colloid variants, Orchis/Orchis-Purple variants, Flat-Remix, Layan and Mojave — and **9 icon themes** (Papirus, Papirus-Dark, Papirus-Light, Deepin-Plus-Dark, Uos-fulldistro-icons-Dark, PlataroNumix, SoftNumix, SoftNumixDark, SoftNumixLight), plus one Plank theme. Everything is installed under system-wide `/usr/share`, not a private home directory. U8.DARK/U8SUB were present in an earlier device state but are not in this repository's current archive set and are not redistributed or recommended.
- **Touch/desktop:** stable Yaru-dark/Yaru, animations enabled, accidental hot corner disabled, natural scroll/tap-to-click enabled, Ubuntu Dock at bottom and hiding only in fullscreen. The old incompatible U8 shell theme is not activated. Restart GDM when needed to clear a crashed session.
- **Low write amplification:** journald is volatile and `ReadKMsg=no`; `/tmp` is a 256 MiB tmpfs; ext4 uses `noatime,nodiratime,commit=60`; zram uses lz4 with 1.5 GiB virtual swap.

## Deliberately excluded (privacy and size)

The following remain only in the private development workspace and are never committed:

- The original workspace `out/` historical rootfs/kernel images, build output, app packages and third-party research clones. They are roughly 8 GB+ and the rootfs contains machine configuration and personal application data.
- Real device partition dumps (`backups/`, including `efs`, `persist`, `modemst*`), Windows flashing tools (`tools/`) and `research/` clones. Only the sanitized, selected T735 firmware archive, validated custom driver binaries and boot image are published under `firmware/` and `drivers/prebuilt/`.
- **Personal installed applications such as Firefox, ChatGPT, Clash Verge Rev and DeepSeek Harness, installed-app inventory, subscriptions, API keys, login state, browser profiles, minidumps and downloaded `.deb` files.** This skill covers reproducible system configuration and validated hardware assets only.
- Real device serial numbers, Wi-Fi SSIDs/passwords, NetworkManager/dconf private configuration, Windows username and GitHub tokens.

A few device/environment identifiers in the historical log were replaced with placeholders; default weak-password text was also sanitized. Original workspace files were left untouched.

## Drivers, firmware and licensing

Prebuilt `.ko` modules are version-locked to the custom kernel `7.2.0-samsung-gts7xllite-gbc46d64b5198-dirty` and must not be loaded into a generic Ubuntu kernel or another model. The v20 boot image may only be restored to a backed-up `recovery` partition on an SM-T735. Stock firmware and vendor binaries remain under their owners' copyrights and are included only as a maintenance/research record for the owner's device. Original scripts/docs are MIT licensed. See [`LICENSE`](LICENSE), [`drivers/README.md`](drivers/README.md) and [`references/third-party.md`](references/third-party.md).
