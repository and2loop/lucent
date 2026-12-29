# SPDX-License-Identifier: GPL-3.0-or-later
"""Write the four shipped sizes of every icon from the 512 px masters.

python3 assemble.py [BUILD_DIR]  (needs Pillow and NumPy)
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from render import ICONS

SRC = Path(__file__).resolve().parent
BUILD = Path(sys.argv[1]) if len(sys.argv) > 1 else SRC / 'build'
OUT = SRC.parent.parent.parent / 'icons' / 'png'


def _soft(x):
    p, k = np.pad(x, 1, 'edge'), (.25, .5, .25)
    h = sum(w * p[:, i:p.shape[1] - 2 + i] for i, w in enumerate(k))
    return sum(w * h[i:h.shape[0] - 2 + i] for i, w in enumerate(k))


def reduce(im, n):
    """Lanczos on premultiplied alpha, with a touch of sharpening at small sizes."""
    a = np.asarray(im.convert('RGBA')).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:]
    c = [np.asarray(Image.fromarray(a[..., k]).resize((n, n), Image.LANCZOS)) for k in range(4)]
    if n <= 64:
        c = [x + .35 * (x - _soft(x)) for x in c]
    alpha = np.clip(c[3], 0, 1)
    rgb = [np.clip(np.clip(x, 0, alpha) / np.maximum(alpha, 1e-4), 0, 1) for x in c[:3]]
    return Image.fromarray((np.dstack(rgb + [alpha]) * 255 + .5).astype(np.uint8), 'RGBA')


missing = []
for name in ICONS:
    master = BUILD / f'{name}-512.png'
    if not master.exists():
        missing.append(name)
        continue
    (OUT / f'{name}-512.png').write_bytes(master.read_bytes())
    im = Image.open(master)
    for n in (256, 48, 32):
        reduce(im, n).save(OUT / f'{name}-{n}.png')
if missing:
    print('missing:', *missing)
