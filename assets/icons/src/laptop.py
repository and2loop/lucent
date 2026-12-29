# SPDX-License-Identifier: GPL-3.0-or-later
"""Laptop: brushed aluminium, clean keyboard and a lit sky blue screen."""
import math
import studio as e
import parts as ob

OPAQUE = True
FILL = .89
W, D, HT = 2.04, 1.40, 1.74


def build(root):
    root.rotation_euler.z = math.radians(-36)
    alu = e.aluminium('base', tones=('#A8B4C0', '#E4EBF1'), rug=.25)
    b = e.group(root, (0, -D * .62, 0), (-90, 0, 0))
    e.sweep('base', W, D, .15, e.plate_profile(.11, .04), b, alu)
    y = -.055
    # Keyboard: a dark well and keys of almost the same tone, a clean stripe when small
    e.silhouette('well', [e.box(-.93, .54, .93, 1.28, .06)], .014, .004, b, e.solid('well', '#14202B', rug=.4, varnish=.3)).location.y = y
    keys, n = [], 9
    for f in range(4):
        for c in range(n):
            x, z = -.90 + (c + .5) * 1.80 / n, .565 + f * .175
            if f == 0 and 2 < c < 7:
                continue
            keys.append(e.box(x - .086, z, x + .086, z + .148, .025, 3))
    keys.append(e.box(-.90 + 3 * .2 + .014, .565, -.90 + 7 * .2 - .014, .713, .025, 3))
    e.silhouette('keys', keys, .03, .008, b, e.solid('keycap', '#33444F', rug=.35, varnish=.4)).location.y = y - .012
    e.silhouette('touchpad', [e.box(-.34, .08, .34, .44, .05)], .010, .003, b, e.solid('touchpad', '#C8D3DD', rug=.22, metal=.7)).location.y = y
    t = e.group(root, (0, D * .38 - .04, .06), (-10, 0, 0))
    e.sweep('cap', W, HT, .15, e.plate_profile(.08, .03), t, alu)
    frame = e.sweep('frame', W - .07, HT - .07, .12, e.plate_profile(.02, .008), t, e.solid('frame', '#0B1722', rug=.12, varnish=1), z0=.035)
    frame.location.y = -.042
    s, fr = ob.screen(t, W - .23, HT - .25, .13, -.052)
    e.rest_on(root)
    return dict(s=s, front=[frame] + fr)


def finish(p):
    ob.screen_shine(p['s'], p['front'], W - .23, HT - .25, .13, 6)
