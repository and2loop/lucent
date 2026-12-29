<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# kvantum

AB glass theme for Dolphin in Niri: translucent toolbar, Places and menus, opaque
file area. Other applications and other desktops keep their own style.

Needs Python 3, Dolphin, Kvantum (Qt 6 style plugin) and qt6ct. `palette/` must
sit next to this directory.

Lucent installs all of this: `./install.sh --dolphin-glass`, or
`services.lucent.dolphinGlass.enable = true;` on NixOS. The rest of this file is
for using the theme on its own.

## Install by hand

```sh
python3 generate_kvantum.py ~/.local/share/lucent/kvantum
install -Dm755 lucent-dolphin ~/.local/bin/lucent-dolphin
```

Start Dolphin with `lucent-dolphin` (or install the script as `dolphin` earlier in
`PATH`; it skips itself when looking for the real one). Add to `config.kdl`:

```kdl
include "/path/to/niri-dolphin.kdl"
```

"Show in folder" starts Dolphin through D-Bus or systemd. To theme those windows
too, override `org.kde.dolphin.FileManager1.service` and
`plasma-dolphin.service` so that they run the wrapper.

## Generator

```sh
python3 generate_kvantum.py <out> [--palette NAME]... [--palette-json FILE]... [--dynamic-only]
```

Writes `LucentAB-<palette>-<day|night>[-opaque]/` and, per glass theme,
`<name>.colors`. Curated palettes: `clear-sky`, `lagoon`, `meadow`, `aurora`,
`nebula`. Each `--palette-json` (from `palette/extract_palette.py`) produces the
`wallpaper` palette for the mode stored in the file:

```sh
python3 ../palette/extract_palette.py picture.jpg night --json > night.json
python3 generate_kvantum.py ~/.local/share/lucent/kvantum --dynamic-only --palette-json night.json
```

Then write `wallpaper` to the palette state file.

## Wrapper

Inside Niri it reads `mode`, `palette` and `reduce-transparency` from
`$LUCENT_DIR` (default `~/.config/lucent`), copies the matching theme to
`~/.config/Kvantum`, selects it, sets the KDE colour scheme and the Lucent3D icons
in `dolphinrc` (another icon theme chosen there is kept) and runs Dolphin with `-platformtheme qt6ct -style kvantum`. No environment variable
is exported. An open window keeps the theme it started with.

Themes are searched in `$LUCENT_KVANTUM_THEMES`, `~/.local/share/lucent/kvantum`,
`themes/` next to the script and `$LUCENT_SHARE_DIR/kvantum/themes`.
`LUCENT_DOLPHIN` overrides the executable. In other desktops it runs plain
Dolphin and restores the previous Kvantum theme and colour scheme.

## Known limit

Kvantum draws the menu arrow only on split tool buttons and on delayed-popup
buttons: a button that opens its menu on a plain click (`InstantPopup`) has no
arrow.

```sh
python3 test_kvantum.py
```
