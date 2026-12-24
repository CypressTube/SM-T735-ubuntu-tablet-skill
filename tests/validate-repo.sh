#!/usr/bin/env bash
# Static publication guard, safe to run on the host or CI.
set -euo pipefail
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"
fail=0
echo "[1] shell syntax"
for s in scripts/tablet/*.sh tests/*.sh; do bash -n "$s" && echo "  OK $s" || fail=1; done
echo "[2] forbidden personal/secret patterns in text"
# This validator is excluded from its own scan because it contains the rule.
pat='R52R50EQ1DR|fatslim|CU_J2x3|192\.168\.[0-9]+\.[0-9]+|mrbai|gho_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]+|-----BEGIN [A-Z ]*PRIVATE KEY-----'
if grep -rnEI "$pat" --exclude-dir=tests --include='*.md' --include='*.sh' --include='*.ps1' --include='*.service' --include='*.conf' --include='*.xml' --include='*.java' --include='*.yml' .; then
    echo "  FAIL sensitive pattern found"; fail=1
else echo "  OK no matched personal identifiers/tokens"; fi
echo "[3] archive path safety"
for f in themes/*.tar themes/*.tar.xz themes/*.tar.gz; do
    if tar -tf "$f" | grep -Eq '(^/|(^|/)\.\.(/|$))'; then echo "  FAIL unsafe path in $f"; fail=1; fi
    echo "  OK $f"
done
echo "[4] required assets"
for f in SKILL.md LICENSE themes/BlueSky-Dark.tar.xz themes/TST-Semi-Transparent.tar.xz themes/papirus-icon-theme-20250501.tar.gz system/etc/sysctl.d/80-s7fe-zram.conf scripts/tablet/apply-performance.sh scripts/tablet/install-themes.sh scripts/tablet/health-check.sh docs/images/current-desktop.png docs/images/desktop-appearance-ubuntu2604.png docs/images/ubuntu-2604-about.png docs/images/system-details.png docs/images/ubuntu-dock-bottom.png; do
    [ -s "$f" ] && echo "  OK $f" || { echo "  MISSING $f"; fail=1; }
done
[ "$fail" = 0 ] || exit 1
echo "All static checks passed."
