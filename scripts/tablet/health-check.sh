#!/usr/bin/env bash
# Read-only health sample for an SM-T735 running Ubuntu on microSD.
set -u
export LC_ALL=C

line() { printf '\n== %s ==\n' "$1"; }

line "host"
date -u
uname -srm
if [ -r /etc/os-release ]; then . /etc/os-release; echo "${PRETTY_NAME:-unknown}"; fi
uptime -p 2>/dev/null || true
arch=$(uname -m)
[ "$arch" = aarch64 ] || echo "WARN: expected aarch64, found $arch"

line "boot and GDM"
systemctl is-system-running 2>&1 || true
for s in gdm3 s7fe-zram.service s7fe-disk-tuning.service tmp.mount systemd-journald.service systemd-oomd.service systemd-oomd.socket; do
    printf '%-36s active=%-10s enabled=%s\n' "$s" "$(systemctl is-active "$s" 2>/dev/null || true)" "$(systemctl is-enabled "$s" 2>/dev/null || true)"
done
pgrep -a gnome-shell | head -3 || true

line "failed units"
systemctl --failed --no-legend 2>/dev/null | head -12 || true
if id ubuntu >/dev/null 2>&1 && [ -S /run/user/$(id -u ubuntu)/bus ]; then
    uid=$(id -u ubuntu)
    runuser -u ubuntu -- env XDG_RUNTIME_DIR="/run/user/$uid" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" \
        systemctl --user --failed --no-legend 2>/dev/null | head -12 || true
fi

line "memory / zram"
free -h
swapon --show --bytes 2>/dev/null || cat /proc/swaps
zramctl 2>/dev/null || true
printf 'swappiness=%s page-cluster=%s\n' "$(cat /proc/sys/vm/swappiness)" "$(cat /proc/sys/vm/page-cluster)"

line "pressure (some/full in percent microseconds)"
for p in cpu memory io; do echo "-- $p"; cat "/proc/pressure/$p" 2>/dev/null || true; done

line "mounts"
mount | grep -E ' on / | on /tmp | on /mnt/sd ' | cut -c1-180 || true
df -h / /tmp 2>/dev/null | tail -3

line "top CPU processes"
ps -eo pid,user,stat,pcpu,pmem,rss,etime,comm --sort=-pcpu | head -13

line "top RSS processes"
ps -eo pid,user,stat,pcpu,pmem,rss,comm --sort=-rss | head -13

line "browser and background services"
ps -eo pid,ppid,user,stat,pcpu,pmem,rss,etime,comm | grep -E 'firefox-esr|WebExtensions|Web Content|Socket Process|RDD Process|gnome-software|packagekitd|localsearch|systemd-oomd' | grep -v grep | head -18 || true
echo "(empty browser list means Firefox is not running)"

line "journald"
if [ -f /etc/systemd/journald.conf.d/80-s7fe-lowio.conf ]; then
    grep -E '^(Storage|ReadKMsg|RuntimeMaxUse|RuntimeKeepFree)=' /etc/systemd/journald.conf.d/80-s7fe-lowio.conf || true
fi
journalctl --disk-usage 2>/dev/null | head -2 || true
echo "persistent journal files: $(find /var/log/journal -type f 2>/dev/null | wc -l)"
echo "recent oomd kills: $(journalctl -b _COMM=systemd-oomd --no-pager 2>/dev/null | grep -c 'Killed /' || true)"

line "GNOME appearance / touch / dock (if user ubuntu is logged in)"
uid=$(id -u ubuntu 2>/dev/null || echo 1000)
if [ -S "/run/user/$uid/bus" ]; then
    gs() {
        runuser -u ubuntu -- env XDG_RUNTIME_DIR="/run/user/$uid" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" gsettings "$@" 2>/dev/null || true
    }
    echo "gtk-theme=$(gs get org.gnome.desktop.interface gtk-theme)"
    echo "icon-theme=$(gs get org.gnome.desktop.interface icon-theme)"
    echo "animations=$(gs get org.gnome.desktop.interface enable-animations)"
    echo "hot-corners=$(gs get org.gnome.desktop.interface enable-hot-corners)"
    echo "natural-scroll=$(gs get org.gnome.desktop.peripherals.touchpad natural-scroll)"
    echo "tap-to-click=$(gs get org.gnome.desktop.peripherals.touchpad tap-to-click)"
    for k in dock-position dock-fixed autohide intellihide intellihide-mode; do
        echo "$k=$(gs get org.gnome.shell.extensions.dash-to-dock "$k")"
    done
    if command -v gdctl >/dev/null 2>&1; then
        echo "-- display"
        runuser -u ubuntu -- env XDG_RUNTIME_DIR="/run/user/$uid" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" gdctl show 2>/dev/null | grep -E 'Scale:|1600x2560|Transform:|Primary:' | head -6 || true
    fi
fi

line "theme inventory (system-wide)"
if [ -d /usr/share/themes ]; then echo "themes: $(find /usr/share/themes -mindepth 1 -maxdepth 1 -type d | wc -l) dirs, $(find /usr/share/themes -type f | wc -l) files"; fi
if [ -d /usr/share/icons ]; then echo "icons:  $(find /usr/share/icons -mindepth 1 -maxdepth 1 -type d | wc -l) dirs, $(find /usr/share/icons -type f | wc -l) files"; fi
echo "private ~/.themes present: $([ -e /home/ubuntu/.themes ] && echo yes || echo no)"
echo "private ~/.icons present:  $([ -e /home/ubuntu/.icons ] && echo yes || echo no)"

echo
echo "Health sample complete. No device identifiers, Wi-Fi names, credentials or browser data were collected."
