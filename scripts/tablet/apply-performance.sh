#!/usr/bin/env bash
# Idempotent, opinionated post-install profile for SM-T735 Ubuntu 26.04 arm64.
set -euo pipefail

[ "$(id -u)" = 0 ] || { echo "Run as root: sudo bash $0" >&2; exit 1; }
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$HERE/../.." && pwd)

if [ "${S7FE_ALLOW_UNSUPPORTED:-0}" != 1 ]; then
    [ "$(uname -m)" = aarch64 ] || { echo "Refusing non-aarch64 host; set S7FE_ALLOW_UNSUPPORTED=1 to override." >&2; exit 1; }
    [ -d /sys/class/kgsl/kgsl-3d0 ] || [ -r /proc/device-tree/model ] || { echo "Cannot identify supported tablet; set S7FE_ALLOW_UNSUPPORTED=1 to override." >&2; exit 1; }
fi

echo "[1/6] Install persistent low-I/O and zram configuration"
install -d -m 0755 /etc/systemd/journald.conf.d /etc/systemd/system /etc/sysctl.d /usr/local/sbin
install -m 0644 "$ROOT/system/etc/systemd/journald.conf.d/80-s7fe-lowio.conf" /etc/systemd/journald.conf.d/
install -m 0644 "$ROOT/system/etc/systemd/system/s7fe-zram.service" /etc/systemd/system/
install -m 0644 "$ROOT/system/etc/systemd/system/s7fe-disk-tuning.service" /etc/systemd/system/
install -m 0644 "$ROOT/system/etc/systemd/system/tmp.mount" /etc/systemd/system/tmp.mount
install -m 0644 "$ROOT/system/etc/sysctl.d/80-s7fe-zram.conf" /etc/sysctl.d/
install -m 0755 "$ROOT/system/usr/local/sbin/s7fe-zram-start" /usr/local/sbin/
# Optional Qualcomm modem/QRTR user-space units used by this port.
if [ -f "$ROOT/system/s7fe-modem.service" ]; then
    install -m 0755 "$ROOT/system/s7fe-modem-start" /usr/local/sbin/s7fe-modem-start
    for u in s7fe-modem.service diag-router.service; do
        install -m 0644 "$ROOT/system/$u" "/etc/systemd/system/$u"
    done
fi
systemctl daemon-reload
systemctl enable s7fe-zram.service s7fe-disk-tuning.service tmp.mount
systemctl restart systemd-journald
systemctl restart s7fe-disk-tuning.service || true
# tmp.mount may already cover /tmp; start only if it is not active.
systemctl is-active --quiet tmp.mount || systemctl start tmp.mount
systemctl is-active --quiet s7fe-zram.service || systemctl start s7fe-zram.service || true
sysctl -q -p /etc/sysctl.d/80-s7fe-zram.conf

echo "[2/6] Avoid systemd-oomd killing whole desktop sessions on low-RAM zram"
systemctl mask --now systemd-oomd.service systemd-oomd.socket >/dev/null 2>&1 || true

echo "[3/6] Disable nonessential boot-time package/search indexing background"
systemctl mask --now packagekit.service packagekit-offline-update.service >/dev/null 2>&1 || true
if id ubuntu >/dev/null 2>&1; then
    UID_U=$(id -u ubuntu)
    if [ -S "/run/user/$UID_U/bus" ] && command -v runuser >/dev/null 2>&1; then
        us() { runuser -u ubuntu -- env XDG_RUNTIME_DIR="/run/user/$UID_U" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$UID_U/bus" "$@"; }
        us systemctl --user mask --now gnome-software.service localsearch-3.service >/dev/null 2>&1 || true
        us systemctl --user reset-failed >/dev/null 2>&1 || true
        pkill -TERM -u ubuntu -x gnome-software 2>/dev/null || true
        pkill -TERM -u ubuntu -x localsearch-3 2>/dev/null || true
    fi
fi

echo "[4/6] Apply stable GNOME appearance, touch and bottom-dock defaults"
if [ "${S7FE_SKIP_THEME_PROFILE:-0}" != 1 ] && id ubuntu >/dev/null 2>&1; then
    UID_U=$(id -u ubuntu)
    if [ -S "/run/user/$UID_U/bus" ] && command -v runuser >/dev/null 2>&1; then
        gs() { runuser -u ubuntu -- env XDG_RUNTIME_DIR="/run/user/$UID_U" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$UID_U/bus" gsettings "$@"; }
        gs set org.gnome.desktop.interface gtk-theme 'Yaru-dark'
        gs set org.gnome.desktop.interface icon-theme 'Yaru'
        gs set org.gnome.desktop.interface color-scheme 'prefer-dark'
        gs set org.gnome.desktop.interface enable-hot-corners false
        gs set org.gnome.desktop.interface enable-animations true
        gs set org.gnome.desktop.peripherals.touchpad natural-scroll true
        gs set org.gnome.desktop.peripherals.touchpad tap-to-click true
        # Remove stale User Themes override (for example an old U8 shell theme)
        # and keep only the Ubuntu Dock user extension enabled.
        runuser -u ubuntu -- env XDG_RUNTIME_DIR="/run/user/$UID_U" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$UID_U/bus" dconf reset -f /org/gnome/shell/extensions/user-theme/ 2>/dev/null || true
        gs set org.gnome.shell enabled-extensions "['ubuntu-dock@ubuntu.com']"
        if gs list-keys org.gnome.shell.extensions.dash-to-dock >/dev/null 2>&1; then
            gs set org.gnome.shell.extensions.dash-to-dock dock-position 'BOTTOM'
            gs set org.gnome.shell.extensions.dash-to-dock dock-fixed false
            gs set org.gnome.shell.extensions.dash-to-dock autohide false
            gs set org.gnome.shell.extensions.dash-to-dock intellihide true
            gs set org.gnome.shell.extensions.dash-to-dock intellihide-mode 'ALWAYS_ON_TOP'
            gs set org.gnome.shell.extensions.dash-to-dock autohide-in-fullscreen false
        fi
        # Keep the screen awake for this tablet profile.
        gs set org.gnome.desktop.session idle-delay uint32 0
        gs set org.gnome.desktop.screensaver lock-enabled false
        gs set org.gnome.desktop.screensaver idle-activation-enabled false
        gs set org.gnome.settings-daemon.plugins.power sleep-inactive-ac-type 'nothing'
        gs set org.gnome.settings-daemon.plugins.power sleep-inactive-battery-type 'nothing'
    fi
fi

echo "[5/6] Validate"
systemctl --failed --no-legend 2>/dev/null | head -8 || true
free -h | head -3
zramctl 2>/dev/null | head -3 || true
mount | grep -E ' on / | on /tmp ' | cut -c1-150 || true
sysctl vm.swappiness vm.page-cluster 2>/dev/null | head -3

echo "[6/6] Optional GDM refresh to clear a dead Firefox/oomd session"
if [ "${S7FE_NO_RESTART:-0}" != 1 ] && [ "${S7FE_SKIP_THEME_PROFILE:-0}" != 1 ] && systemctl is-active --quiet gdm3; then
    echo "Restarting GDM in 3 seconds; save unsaved work first (set S7FE_NO_RESTART=1 to skip)."
    sleep 3
    systemctl restart gdm3 || true
fi
echo "Done. Re-open GNOME as user ubuntu; Firefox cold caches may take one run to settle."
