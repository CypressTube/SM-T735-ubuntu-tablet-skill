#!/usr/bin/env bash
# Install bundled themes/icons system-wide on Ubuntu GNOME (SM-T735 reference).
# Only standard tar/xz/gzip tools are required; original .7z/.zip/latte files
# stay in the repo as provenance, while portable .tar.xz conversions are used.
set -euo pipefail

[ "$(id -u)" = 0 ] || { echo "Run as root: sudo bash $0" >&2; exit 1; }
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$HERE/../.." && pwd)
T="$ROOT/themes"
PREFIX=${S7FE_DESTDIR:-}
THEMES="$PREFIX/usr/share/themes"
ICONS="$PREFIX/usr/share/icons"
PLANK="$PREFIX/usr/share/plank/themes"
mkdir -p "$THEMES" "$ICONS" "$PLANK"

check_tar() {
    local f=$1
    if tar -tf "$f" | grep -Eq '(^/|(^|/)\.\.(/|$))'; then
        echo "Refusing unsafe archive paths: $f" >&2; exit 1
    fi
}

extract_to() {
    # $1 archive basename, $2 destination directory
    local name=$1 dest=$2 file="$T/$1" top
    [ -f "$file" ] || { echo "Missing bundled asset: $file" >&2; exit 1; }
    check_tar "$file"
    echo "  $name -> ${dest#${PREFIX}}"
    tar --no-overwrite-dir --warning=no-timestamp -xf "$file" -C "$dest" 2>/dev/null
    while IFS= read -r top; do
        [ -n "$top" ] && [ -d "$dest/$top" ] || continue
        chown -R "${S7FE_OWNER:-root:root}" "$dest/$top"
        chmod -R u+rwX,go+rX,go-w "$dest/$top"
    done < <(tar -tf "$file" | sed 's#^\./##; s#/.*##' | sort -u)
}

echo "[1/4] GTK / GNOME Shell themes -> $THEMES"
for a in \
    02-Flat-Remix-GTK-Green-Solid_20201129.tar.xz \
    Colloid.tar.xz \
    Layan-Dark-Solid.tar.xz \
    Mojave-Dark.tar.xz \
    Orchis.tar.xz \
    Orchis-Purple.tar.xz \
    gnome-professional-solid-40.1-dark.tar.xz \
    BlueSky-Dark.tar.xz \
    TST-Semi-Transparent.tar.xz; do
    extract_to "$a" "$THEMES"
done

echo "[2/4] Icon themes -> $ICONS"
for a in Deepin-Plus-Dark-icon-Theme.tar.xz papirus-icon-theme-20250501.tar.gz Uos-fulldistro-icons-Dark.tar.xz; do
    extract_to "$a" "$ICONS"
done

echo "[3/4] Numix Pack (only its two GTK themes and four icon themes; no browser/Blender/Telegram config)"
tmp=$(mktemp -d /var/tmp/s7fe-numix.XXXXXX)
trap 'rm -rf "$tmp"' EXIT
check_tar "$T/Numix-Pack_0.4.6.1.tar"
tar --warning=no-timestamp -xf "$T/Numix-Pack_0.4.6.1.tar" -C "$tmp" 2>/dev/null
N="$tmp/Numix-Pack_0.4.6.1"
for n in Numix Numix-Dark; do
    rm -rf "${THEMES:?}/$n"; cp -a "$N/.themes/$n" "$THEMES/$n"
    chown -R "${S7FE_OWNER:-root:root}" "$THEMES/$n"; chmod -R u+rwX,go+rX,go-w "$THEMES/$n"
done
for n in PlataroNumix SoftNumix SoftNumixDark SoftNumixLight; do
    rm -rf "${ICONS:?}/$n"; cp -a "$N/.icons/$n" "$ICONS/$n"
    chown -R "${S7FE_OWNER:-root:root}" "$ICONS/$n"; chmod -R u+rwX,go+rX,go-w "$ICONS/$n"
done
rm -rf "$tmp"; trap - EXIT

echo "[4/4] Plank dock theme + icon caches"
extract_to Teleport-theme-Mint.tar.gz "$PLANK"
if [ -z "$PREFIX" ] && command -v gtk-update-icon-cache >/dev/null 2>&1; then
    # These four passed gtk-update-icon-cache validation on the reference device.
    # Do not cache Uos-fulldistro-icons-Dark or SoftNumix*: their upstream index
    # metadata fails cache validation; GTK can still read them without a cache.
    for n in Deepin-Plus-Dark-icon-Theme Papirus Papirus-Dark Papirus-Light; do
        gtk-update-icon-cache -f -t "$ICONS/$n" >/dev/null
    done
fi

echo
echo "Installed/updated (system-wide):"
echo "  themes: $(find "$THEMES" -mindepth 1 -maxdepth 1 -type d | wc -l) directories"
echo "  icons:  $(find "$ICONS" -mindepth 1 -maxdepth 1 -type d | wc -l) directories"
echo "  Plank:  $(find "$PLANK" -mindepth 1 -maxdepth 1 -type d -printf '%f ' 2>/dev/null || true)"
echo "No private ~/.themes or ~/.icons are created. Moe.layout.latte is KDE Latte data and is intentionally not installed."
