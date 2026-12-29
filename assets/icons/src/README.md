# Icon sources

The 24 icons in `icons/png` are modelled procedurally and rendered with Blender
(Cycles). These scripts are their source; file names follow the object
each one builds.

## Regenerate

Needs Blender, Python 3 with Pillow and NumPy, fontconfig and Source Sans 3:

```sh
nix shell nixpkgs#blender nixpkgs#fontconfig 'nixpkgs#python3.withPackages (p: [ p.pillow p.numpy ])'
./final.sh                  # all 24
./final.sh settings usb     # only some
```

The 512 px masters go to `build/` (ignored by Git) and every size is written to
`icons/png`. `BLENDER`, `BUILD` and `SAMPLES` override the defaults. Rendered
pixels can differ slightly between Blender versions.

## Files

| File | Content |
|---|---|
| `studio.py` | Shared studio: camera, lights, materials, rendering |
| `parts.py` | Library of parts |
| `render.py` | One icon; maps each shipped name to its builder |
| `assemble.py` | 256, 48 and 32 px reductions |
| `earth.py` | Builds `data/earth.png` from a Natural Earth GeoJSON |
| `places.py`, `cards.py`, `file_types.py` | Folders and file types |
| Other `.py` | One object each |

`data/earth.png` is a coastline mask made from Natural Earth 110m land polygons
(public domain).

## Licence

Copyright (C) 2026 and2loop. GPL-3.0-or-later, like the rest of Lucent.
