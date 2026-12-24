# Third-party assets and licensing

- Original `SKILL.md`, `scripts/`, documentation and `tests/` are MIT licensed (root `LICENSE`).
- `drivers/himax-v20/` headers declare `SPDX-License-Identifier: GPL-2.0`, copyright Himax Corporation and original authors; distribution/modification follows GPL-2.0. `drivers/prebuilt/touch/` contains a binary built for this port; other prebuilt modules come from the matching custom kernel build.
- `firmware/` and `drivers/prebuilt/` stock firmware/binaries remain copyright their owners (Samsung, Qualcomm, Cirrus and others). No extra license is granted; they are a maintenance/research record for the owner's SM-T735 only and must not be used as generic binaries on another model.
- `themes/` contains user-supplied upstream themes/icons as configuration assets. See each archive's `COPYING`, `LICENSE`, `AUTHORS`, `README`. Keep those notices intact.
  - GTK/GNOME Shell themes: BlueSky-Dark, GNOME Professional, Numix, TST Semi-Transparent, Colloid, Orchis, Orchis-Purple, Flat-Remix, Layan, Mojave.
  - Icon themes: four Numix Pack icon themes, Deepin-Plus-Dark, Papirus variants, UOS.
  - `Teleport-theme-Mint` is a Plank theme (MIT in its header); `Moe.layout.latte` is KDE Latte layout data, not a GNOME theme, and is not installed.
- `android/` is a minimal original dual-boot target switcher; no signing keystore or prebuilt APK.
- This repository does not include Linux distribution images, real device partition backups, app packages or third-party research clones. It includes only selected sanitized T735 stock vendor firmware, validated custom driver binaries and the port's custom boot image.

[简体中文](third-party.zh-CN.md)
