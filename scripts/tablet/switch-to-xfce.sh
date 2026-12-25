#!/usr/bin/env bash
# SM-T735 ONLY: install lean XFCE 4.20 on X11 and make it the GDM autologin session.
set -euo pipefail

if [[ "$(id -u)" -ne 0 ]]; then
    echo "Run as root on the SM-T735." >&2
    exit 1
fi
if [[ "$(uname -m)" != "aarch64" && "${S7FE_ALLOW_UNSUPPORTED:-0}" != "1" ]]; then
    echo "Expected aarch64 SM-T735 Ubuntu; refusing $(uname -m)." >&2
    exit 1
fi
if [[ ! -r /etc/os-release ]] || ! grep -q '^ID=ubuntu' /etc/os-release; then
    echo "This migration expects the existing Ubuntu rootfs." >&2
    exit 1
fi

ACCOUNT="${SUDO_USER:-ubuntu}"
if ! getent passwd "$ACCOUNT" >/dev/null || [[ "$ACCOUNT" == "root" ]]; then
    echo "Target desktop user '$ACCOUNT' does not exist; pass S7FE_TARGET_USER." >&2
    exit 1
fi
if [[ -n "${S7FE_TARGET_USER:-}" ]]; then
    ACCOUNT="$S7FE_TARGET_USER"
    getent passwd "$ACCOUNT" >/dev/null
fi
HOME_DIR="$(getent passwd "$ACCOUNT" | cut -d: -f6)"
ACCOUNT_FILE="/var/lib/AccountsService/users/$ACCOUNT"
GDM_CONF="/etc/gdm3/custom.conf"
BACKUP_DIR="/root/s7fe-xfce-backup-$(date +%Y%m%d-%H%M%S)"

echo "[1/5] Installing XFCE core, Xfce terminal/Whisker/notify and Xorg (no recommends)..."
export DEBIAN_FRONTEND=noninteractive
apt-get install -y --no-install-recommends \
    xfce4 xfce4-terminal xfce4-whiskermenu-plugin xfce4-notifyd xserver-xorg xinit

mkdir -p "$BACKUP_DIR"
[[ -f "$ACCOUNT_FILE" ]] && cp -a "$ACCOUNT_FILE" "$BACKUP_DIR/"
[[ -f "$GDM_CONF" ]] && cp -a "$GDM_CONF" "$BACKUP_DIR/"

echo "[2/5] Setting GDM autologin and DefaultSession=xfce with Xorg..."
[[ -f "$GDM_CONF" ]] || { echo "Missing $GDM_CONF" >&2; exit 1; }
grep -q '^\[daemon\]' "$GDM_CONF" || { echo "Missing [daemon] in $GDM_CONF" >&2; exit 1; }
if grep -q '^WaylandEnable=' "$GDM_CONF"; then
    sed -i 's/^WaylandEnable=.*/WaylandEnable=false/' "$GDM_CONF"
else
    sed -i '/^\[daemon\]/a WaylandEnable=false' "$GDM_CONF"
fi
if grep -q '^DefaultSession=' "$GDM_CONF"; then
    sed -i 's/^DefaultSession=.*/DefaultSession=xfce/' "$GDM_CONF"
else
    sed -i '/^\[daemon\]/a DefaultSession=xfce' "$GDM_CONF"
fi
if grep -q '^AutomaticLoginEnable' "$GDM_CONF"; then
    sed -i 's/^AutomaticLoginEnable.*/AutomaticLoginEnable=true/' "$GDM_CONF"
else
    sed -i '/^\[daemon\]/a AutomaticLoginEnable=true' "$GDM_CONF"
fi
if grep -q '^AutomaticLogin=' "$GDM_CONF"; then
    sed -i "s/^AutomaticLogin=.*/AutomaticLogin=$ACCOUNT/" "$GDM_CONF"
else
    sed -i "/^\[daemon\]/a AutomaticLogin=$ACCOUNT" "$GDM_CONF"
fi

echo "[3/5] Updating AccountsService [User] Session/XSession (not another INI section)..."
if [[ ! -f "$ACCOUNT_FILE" ]]; then
    printf '[User]\nSystemAccount=false\n' > "$ACCOUNT_FILE"
fi
python3 - "$ACCOUNT_FILE" <<'PY'
import os, sys, tempfile
path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    lines = f.read().splitlines()
out, in_user, inserted = [], False, False
for line in lines:
    if line.lstrip().startswith("["):
        if in_user and not inserted:
            out += ["Session=xfce", "XSession=xfce"]
            inserted = True
        in_user = line.strip() == "[User]"
    if in_user and line.startswith(("Session=", "XSession=")):
        continue
    out.append(line)
if in_user and not inserted:
    out += ["Session=xfce", "XSession=xfce"]
fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path))
try:
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        f.write("\n".join(out) + "\n")
    os.chmod(tmp, 0o600)
    os.replace(tmp, path)
finally:
    if os.path.exists(tmp):
        os.unlink(tmp)
PY
chown root:root "$ACCOUNT_FILE"
chmod 600 "$ACCOUNT_FILE"

echo "[4/5] Disabling GNOME-only autostart in the XFCE user session (keeps IBus/keyring)..."
install -d -o "$ACCOUNT" -g "$ACCOUNT" -m 755 "$HOME_DIR/.config/autostart"
for name in localsearch-3.desktop org.gnome.Evolution-alarm-notify.desktop org.gnome.Software.desktop; do
    printf '[Desktop Entry]\nType=Application\nName=Disabled for XFCE performance\nHidden=true\n' \
        > "$HOME_DIR/.config/autostart/$name"
    chown "$ACCOUNT:$ACCOUNT" "$HOME_DIR/.config/autostart/$name"
    chmod 644 "$HOME_DIR/.config/autostart/$name"
done

echo "[5/5] Restarting AccountsService and GDM (the current graphical session will end)..."
systemctl restart accounts-daemon
sleep 2
# Verify the runtime values; xfce must be visible before restarting the greeter.
busctl get-property org.freedesktop.Accounts "/org/freedesktop/Accounts/User$(id -u "$ACCOUNT")" \
    org.freedesktop.Accounts.User Session | grep -q '"xfce"'
busctl get-property org.freedesktop.Accounts "/org/freedesktop/Accounts/User$(id -u "$ACCOUNT")" \
    org.freedesktop.Accounts.User XSession | grep -q '"xfce"'
systemctl restart gdm3
echo "XFCE4 installed and selected. Backups: $BACKUP_DIR"
echo "After autologin, verify: pgrep -a 'xfce4-session|xfwm4|xfdesktop|Xorg|gnome-shell'"
