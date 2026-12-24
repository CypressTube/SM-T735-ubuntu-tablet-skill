#!/bin/busybox sh
# SM-T735 (gts7xllite) Ubuntu bring-up initramfs.
# Android stays in BOOT/SUPER. Linux rootfs is an ext4 image stored on the
# tablet's removable microSD card, mounted through a read-write loop device.
export PATH=/bin:/sbin:/usr/bin:/usr/sbin
umask 022

mkdir -p /dev /proc /sys /run /mnt/sd /mnt/root
mount -t devtmpfs devtmpfs /dev
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t tmpfs -o mode=0755,size=64m tmpfs /run
mkdir -p /run/s7fe

log() {
    printf '<6>s7fe-ubuntu-init: %s\n' "$*" > /dev/kmsg 2>/dev/null || true
    printf '%s\n' "$*" >> /run/s7fe/boot.log
}

rescue() {
    log "RESCUE: $*"
    # If unattended bring-up gets stuck in the rescue path, power down rather
    # than leaving a lit, inaccessible tablet indefinitely.
    (sleep 300; poweroff -f) >/dev/null 2>&1 &
    sync
    while :; do
        sleep 3600
    done
}

start_local_shell() {
    # The physical port is the only console. getty -n with /bin/sh gives a
    # passwordless bring-up shell on this directly attached USB serial line.
    if [ -c /dev/ttyGS0 ]; then
        /bin/busybox getty -L -n -l /bin/sh 115200 /dev/ttyGS0 vt100 >/dev/null 2>&1 &
    fi
}

log "entered initramfs; kernel=$(uname -r)"

# Clear the recovery boot command before doing anything that could fail.
# Even if the saved Linux boot cannot come up, a normal restart then returns
# to the untouched Android boot image instead of looping in recovery.
for uevent in /sys/class/block/sd*/uevent; do
    [ -f "$uevent" ] || continue
    if grep -qx 'PARTNAME=misc' "$uevent"; then
        node=/dev/$(basename "${uevent%/uevent}")
        if [ -b "$node" ]; then
            dd if=/dev/zero of="$node" bs=32 count=1 conv=notrunc 2>/dev/null && log "Android BCB cleared early via $node"
        fi
        break
    fi
done

mkdir -p /sys/kernel/config
mount -t configfs configfs /sys/kernel/config 2>/dev/null || log "configfs mount skipped"

# A local USB ACM console is valuable while bringing up a tablet with no
# serial header. It never starts sshd or accepts network logins by itself.
# On this kernel libcomposite and the ACM function are modules, so load their
# chain here (they are bundled in the initramfs) before touching configfs.
for module in libcomposite u_serial usb_f_acm; do
    [ -f "/lib/modules/$module.ko" ] || continue
    insmod "/lib/modules/$module.ko" || rescue "cannot load $module for USB rescue console"
done
log "USB gadget modules loaded"

gadget=/sys/kernel/config/usb_gadget/s7fe_ubuntu
if mkdir -p "$gadget" 2>/dev/null; then
    printf '0x1d6b' > "$gadget/idVendor"
    printf '0x0104' > "$gadget/idProduct"
    printf '0x0200' > "$gadget/bcdUSB"
    mkdir -p "$gadget/strings/0x409" "$gadget/configs/c.1/strings/0x409"
    printf 'S7FE-T735-UBUNTU' > "$gadget/strings/0x409/serialnumber"
    printf 'Samsung' > "$gadget/strings/0x409/manufacturer"
    printf 'T735 Ubuntu local serial rescue' > "$gadget/strings/0x409/product"
    printf 'ACM' > "$gadget/configs/c.1/strings/0x409/configuration"
    mkdir -p "$gadget/functions/acm.usb0"
    ln -s "$gadget/functions/acm.usb0" "$gadget/configs/c.1/acm.usb0" 2>/dev/null || true
    for udc_path in /sys/class/udc/*; do
        [ -e "$udc_path" ] || continue
        udc=${udc_path##*/}
        case "$udc" in *dummy*) continue ;; esac
        mode_node=$(readlink -f "$udc_path/device/../mode" 2>/dev/null)
        [ -n "$mode_node" ] && [ -w "$mode_node" ] && printf peripheral > "$mode_node" 2>/dev/null || true
        if printf '%s' "$udc" > "$gadget/UDC" 2>/dev/null; then
            log "USB ACM bound to $udc"
            break
        fi
    done
fi
# Keep a bring-up console available both in the rescue path and after a
# successful switch_root. Its static BusyBox shell survives switch_root.
count=0
while [ ! -c /dev/ttyGS0 ] && [ "$count" -lt 40 ]; do count=$((count + 1)); sleep 1; done
log "ACM console ready=$([ -c /dev/ttyGS0 ] && echo yes || echo no)"
start_local_shell

# exFAT is a loadable driver on this kernel; the outer SD filesystem holds the
# ext4 rootfs image as an ordinary file. No microSD repartitioning is needed.
mod=/lib/modules/exfat.ko
if [ -f "$mod" ]; then
    insmod "$mod" || rescue "insmod exfat failed"
fi
grep -qw exfat /proc/filesystems || rescue "exFAT filesystem driver not registered"
log "exfat filesystem ready"

# Optional experimental Samsung Himax touch module. Failure must not break
# display, storage, or serial rescue; the display driver already owns panel.
if [ -f /lib/modules/himax_ts_hx831xx.ko ]; then
    if insmod /lib/modules/himax_ts_hx831xx.ko; then
        log "Samsung Himax touch module loaded"
    else
        log "Samsung Himax touch module load failed (display continues)"
    fi
fi

block=
attempt=0
while [ "$attempt" -lt 45 ]; do
    # On this T735 the removable microSD is mmcblk0p4 (a single exFAT
    # partition). The sdb/sdc/sdd... siblings above are internal UFS LUNs, not
    # removable storage; reading one of those as exFAT fails boot-sector checks.
    for candidate in /dev/mmcblk0p4 /dev/mmcblk1p1 /dev/mmcblk0p1; do
        if [ -b "$candidate" ]; then block=$candidate; break; fi
    done
    [ -n "$block" ] && break
    attempt=$((attempt + 1)); sleep 1
done
[ -n "$block" ] || rescue "removable exFAT partition not found"
log "SD partition: $block"

for attempt in 1 2 3 4 5; do
    mount -t exfat -o rw,noatime "$block" /mnt/sd && break
    sleep 2
done
# BusyBox here does not ship the optional mountpoint applet; inspect the
# kernel's authoritative mount table instead of relying on it.
grep -q ' /mnt/sd exfat ' /proc/mounts || rescue "exFAT SD mount failed"
image=/mnt/sd/s7fe-ubuntu/rootfs.img
[ -f "$image" ] && [ ! -L "$image" ] || rescue "rootfs image missing: $image"
log "rootfs image $image; mounting read-write loop"
losetup /dev/loop0 "$image" || rescue "losetup failed"
mount -t ext4 -o rw,relatime /dev/loop0 /mnt/root || rescue "ext4 root mount failed"
[ -x /mnt/root/usr/lib/systemd/systemd ] || rescue "Ubuntu systemd not found in image"
[ -x /mnt/root/usr/bin/apt-get ] || rescue "Ubuntu userspace not found in image"
log "Ubuntu root mounted; kernel modules below /usr/lib/modules"

mkdir -p /mnt/root/proc /mnt/root/sys /mnt/root/dev /mnt/root/run /mnt/root/mnt/sd
mount --move /proc /mnt/root/proc || rescue "move proc failed"
mount --move /sys /mnt/root/sys || rescue "move sys failed"
mount --move /dev /mnt/root/dev || rescue "move dev failed"
mount --move /mnt/sd /mnt/root/mnt/sd || rescue "move SD failed"
mount --move /run /mnt/root/run || rescue "move run failed"
sync
log "switching root to Ubuntu"
exec switch_root /mnt/root /usr/lib/systemd/systemd
