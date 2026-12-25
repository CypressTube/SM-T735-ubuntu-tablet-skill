---
name: sm-t735-ubuntu-tablet
description: "SM-T735 ONLY — Samsung Galaxy Tab S7 FE LTE (SM-T735 / gts7xllite / Snapdragon 750G / aarch64) running Ubuntu 26.04 LTS on microSD. Default desktop is now lightweight XFCE 4.20 on X11 after GNOME lag; includes health checks, low-I/O/zram tuning, GNOME-to-XFCE migration, legacy GNOME/Yaru/Dock profile, system-wide theme install, and Firefox/systemd-oomd recovery. Do not apply to other tablet models."
---

# SM-T735 ONLY — Samsung Galaxy Tab S7 FE LTE Ubuntu Tablet Skill

> **The model is the most important restriction: Samsung Galaxy Tab S7 FE LTE only (SM-T735 / gts7xllite / SM7225 Snapdragon 750G / aarch64).** Do not apply to other SM-T73x/SM-T87x variants, 5G/Wi-Fi derivatives, or any other device. Verify hardware identity before writing kernel modules, initramfs, or systemd tuning.

[简体中文说明](SKILL.zh-CN.md)

Operational skill package for **Samsung Galaxy Tab S7 FE LTE / SM-T735 (gts7xllite, aarch64)** running Ubuntu 26.04 LTS on a microSD ext4-loop root. **The reference device defaults to XFCE 4.20 / X11 since 2026-12-25; the earlier GNOME 50 profile was too heavy for this hardware and remains installed only for rollback/legacy tuning.** It includes generic configuration, GPL driver source, validated version-locked binary modules, stock firmware assets, and themes. It contains no real device passwords, Wi-Fi configuration, browser data, accounts, or personal application inventory/binaries.

## Current desktop: XFCE4 (recommended on this hardware)

Run `sudo bash scripts/tablet/switch-to-xfce.sh` on the existing Ubuntu root. It installs `xfce4`, `xfce4-terminal`, Whisker menu, notifyd, `xserver-xorg`, and `xinit` with `--no-install-recommends`; sets GDM `WaylandEnable=false`, `DefaultSession=xfce`, and autologin; writes `Session=xfce` and `XSession=xfce` inside AccountsService `[User]`; and hides only GNOME Evolution/localsearch/Software autostart entries under the user's `~/.config/autostart`. IBus and keyring stay enabled. On the reference device this produced `DESKTOP_SESSION=xfce`, `XDG_SESSION_TYPE=x11`, running `Xorg`, `xfce4-session`, `xfwm4`, `xfce4-panel`, `xfdesktop`, with about 1.9 GiB available RAM and swap near zero at idle. Script restarts GDM and closes the current graphical session.

## When to use

- Inspect tablet Ubuntu health, I/O pressure, zram, failed units, or desktop stutter.
- Apply persistent performance, touch, and Dock configuration to a newly flashed T735 Ubuntu root.
- Install bundled GTK/GNOME Shell/icon/Plank themes under system directories.
- Diagnose extremely slow Firefox startup, zombies, GDM fallback, or `systemd-oomd` killing the desktop session.
- Adjust host-side ADB scripts for dual-boot or recovery.

## Safety boundaries

1. Run the read-only `sudo bash scripts/tablet/health-check.sh` first. Confirm the target is SM-T735 Ubuntu, not Android, Windows, or another device.
2. `apply-performance.sh` writes `/etc`, enables units, masks oomd/GNOME Software/PackageKit/LocalSearch background services, and sets the `ubuntu` session to stable Yaru-dark/Yaru with a bottom smart Dock. Run only on an authorized target tablet.
3. `install-themes.sh` writes only `/usr/share/themes`, `/usr/share/icons`, and `/usr/share/plank/themes`; it does not apply personal wallpapers, browser themes, or KDE Latte layouts.
4. Never upload or commit real passwords, `gho_`/`ghp_`/GitHub tokens, Wi-Fi profiles or SSIDs, browser profiles/minidumps, Android serial numbers, vendor `persist`/`efs`/`modemst*` backups, or personal installed-app lists/packages.
5. This skill does not replace backups. Host restore helpers require explicit serial and private stock-backup path; the repository does not include personal partition dumps or signed Samsung flashing packages.
6. `drivers/prebuilt/` and `firmware/` are real, version-locked hardware assets. The health check, performance script, and theme installer **do not automatically load modules or flash a boot image**. Read `drivers/README.md` first; vermagic must match and the device must be SM-T735. The v20 boot image may only be restored to the backed-up SM-T735 `recovery`; never overwrite Android `boot`, user data, or another model.

## Direct invocation

```bash
# 0. Current lightweight desktop (root; restarts GDM)
sudo bash scripts/tablet/switch-to-xfce.sh

# 1. Read-only health check
bash scripts/tablet/health-check.sh

# 2. Persistent low-RAM/low-I/O, touch, Dock, and oomd safeguard (root)
sudo bash scripts/tablet/apply-performance.sh

# 3. Install all themes/icons under system directories with valid caches (root)
sudo bash scripts/tablet/install-themes.sh
```

Read `references/operations.md` for Agent procedures and troubleshooting. Read `references/architecture.md` for hardware/config rationale and `drivers/README.md` for the implemented-feature matrix. The full delivery history is archived as Chinese in `references/verification-log.zh-CN.md`.

## Environment variables

- `S7FE_SKIP_THEME_PROFILE=1`: apply performance/service fixes only; do not reset GNOME appearance or Dock.
- `S7FE_NO_RESTART=1`: skip `systemctl restart gdm3` when interrupting the graphical session is not acceptable; changes take effect after next login/reboot.
- `S7FE_ALLOW_UNSUPPORTED=1`: allow a non-aarch64/unrecognized target for dry staging; mismatched hardware is refused by default.

## Install as an Agent Skill

```bash
git clone https://github.com/CypressTube/SM-T735-ubuntu-tablet-skill.git ~/.agents/skills/sm-t735-ubuntu-tablet
```

The Agent reads the root `SKILL.md` and invokes the three scripts above; no manual copying of scattered configuration is required. English is the default documentation language; Chinese versions use `*.zh-CN.md`.
