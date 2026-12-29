# SPDX-License-Identifier: GPL-3.0-or-later
"""Natural Earth 110m coastlines (public domain) → equirectangular mask for network.py."""
import json
import sys
from PIL import Image, ImageDraw, ImageFilter
W, H = 4096, 2048
im = Image.new('L', (W, H), 0)
d = ImageDraw.Draw(im)
for f in json.load(open(sys.argv[1]))['features']:
    g = f['geometry']
    for pol in ([g['coordinates']] if g['type'] == 'Polygon' else g['coordinates']):
        for k, an in enumerate(pol):
            d.polygon([((x + 180) / 360 * W, (90 - y) / 180 * H) for x, y in an], fill=0 if k else 255)
# Smoothed coastlines: fjords are wasted at icon size
im = im.filter(ImageFilter.GaussianBlur(11)).point(lambda v: max(0, min(255, (v - 104) * 6)))
im.filter(ImageFilter.GaussianBlur(3)).resize((2048, 1024), Image.LANCZOS).save(sys.argv[2])
