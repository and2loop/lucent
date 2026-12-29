<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# palette

Derives the Lucent colour roles from any wallpaper.

```sh
python3 extract_palette.py <image> <day|night> [--json]
```

Python 3 only. Pillow is used when installed (any format it reads); without it,
PNG (not interlaced) and JPEG (baseline or progressive) are decoded with the
standard library. Exit status is 1 with a one-line message when the picture
cannot be read. Without `--json` the roles are printed as `name value` lines.

## JSON contract (`schema` 1)

| Key | Value |
| --- | --- |
| `schema`, `mode` | `1`, `"day"` or `"night"` |
| `source` | `{dominant, accents[0..3], monochrome, backend}` |
| `primary`, `onPrimary` | accent, and the ink written on it |
| `toggleOn`, `knobBorder` | switch track when on, and the rim of its knob |
| `secondaryGel`, `selection`, `onSelection` | gel colour, selection and its ink |
| `focusRing`, `border`, `niriBorder` | rings and borders |
| `text`, `textMuted` | main and secondary text |
| `surface`, `glassTint` | panel background and glass tint |
| `orbStops` | `[body, highlight]`; `body` is the flat orb colour |
| `gtkAccent`, `onGtkAccent` | accent that carries white text, and that white |
| `kvantum` | `{up, middle, down, accent, ink}`: input of `kvantum/` and `wlogout/` |

Colours are `#RRGGBB`. A grey or monochrome picture sets `monochrome` and takes
the azure of the `clear-sky` palette.

## Window border and GTK accents

```sh
python3 desktop_accents.py <out>                      # the curated palettes
python3 desktop_accents.py <out> --palette-json FILE  # the wallpaper palette
```

Writes `<palette>-<mode>.kdl`, `.gtk3.css` and `.gtk4.css`. `lucent-mode` puts them
in place, and gives the shell the JSON as `~/.config/lucent/dynamic-palette.json`.

## Guaranteed contrast

`text` 7:1 and `textMuted` 4.5:1 on `surface` and the three water colours;
accents, borders and rings 3:1; white on `gtkAccent`, and `onPrimary` and
`onSelection` on their colour, 4.5:1; `knobBorder` against `toggleOn` 4:1 at
night. Black lettering on `primary`, which the shell uses, also has 4.5:1.
`checks/theme-colours.py` measures the same on the shell's own `Theme.qml`.

## Files

`lucent_color.py` holds the colour maths and the five curated palettes, which must
equal those in `shell/Theme.qml` (the test compares them); the
other modules import it, so install `palette/`, `kvantum/` and `wlogout/` side by
side.

```sh
python3 test_extract_palette.py [--wallpapers DIR]
```
