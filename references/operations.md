# Agent Operations Runbook

> **Applies only to SM-T735 (Samsung Galaxy Tab S7 FE LTE).** Confirm the model before any write operation.

## Identify target

Target is Ubuntu 26.04.x, `aarch64`, GNOME 50, SM-T735 (gts7xllite), root on a microSD ext4 loop device. Start read-only:

```bash
bash scripts/tablet/health-check.sh
```

Do not scan arbitrary LAN hosts and guess identity. Use the serial/SSH session supplied by the user. Never write passwords or tokens into logs or issues.

## Triage table

| Symptom | Evidence | Action |
|---|---|---|
| Firefox/desktop freezes then falls back to GDM | `journalctl -b _COMM=systemd-oomd` shows `Killed /...org.gnome.Shell`; Firefox processes `<defunct>`; memory PSI full high | Run `apply-performance.sh`: mask oomd, swappiness=60, disable background scanners, restart GDM to clear zombies |
| First Firefox launch slow but alive | I/O PSI full high; Firefox main RSS grows; no new oomd kill | Allow first-run profile/font cache to finish, then test warm start; avoid large apt/dpkg work concurrently |
| GTK warning `Theme directory ... has no size field` | Active icon theme is `Uos-fulldistro-icons-Dark` | Switch back to Yaru or validated Papirus-Dark; do not force caches for UOS/SoftNumix |
| New themes missing in GNOME settings | Files still under `/home/ubuntu/.themes` or incomplete cache | Run `install-themes.sh`, reopen Tweaks/Extensions |
| Dock not bottom or hides too often | Inspect dash-to-dock position/autohide/intellihide/mode | Apply the six gsettings values in `architecture.md` |
| Scaling not 200% | `gdctl show` and `~/.config/monitors.xml` | Persist `<scale>2.0</scale>`, owned by ubuntu mode 600, restart GDM; not only transient `gdctl set` |
| Zombies or old theme after GDM | Old user session processes remain | With oomd masked run `systemctl restart gdm3`, verify gnome-shell belongs to ubuntu |

## Recommended full sequence

1. Back up personal data; ensure an already bootable Ubuntu root and several GB free.
2. Run read-only health check and save output.
3. `sudo bash scripts/tablet/apply-performance.sh`. It restarts GDM by default; save work. For unattended constraint set `S7FE_NO_RESTART=1` and relogin/reboot later.
4. `sudo bash scripts/tablet/install-themes.sh`; reopen Tweaks and choose system themes/icons. Avoid old U8 Shell theme on this low-RAM machine.
5. Let first-run desktop/font caches settle, then start Firefox. Warm starts should be much faster.

## Prohibited/default-off actions

- Do not test `restore-stock-recovery.ps1`; it writes real recovery. Only call on explicit user request with their own backup and serial.
- Do not enable `s7fe-modem.service` or other risky peripheral chains by default; performance script installs units only.
- Do not paste full journal, Firefox profile or NetworkManager configuration into issues/commits. Publish aggregate diagnostics only after redaction.
- Do not install Snap or describe the Debian Mozilla ESR packages as Ubuntu official packages; personal app installation is outside this skill.
- Never load version-locked modules or flash the v20 image on non-SM-T735 hardware. Driver/firmware deployment is not automatic in the current scripts.

[简体中文](operations.zh-CN.md)
