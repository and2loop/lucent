# SPDX-License-Identifier: GPL-3.0-or-later
"""Terminal: brushed aluminium, glass bezel, deep screen and a glowing >_."""
import math
import studio as e

W, H, R = 2.30, 1.86, .34
FRAME = .135      # visible width of the aluminium
BEVEL_W = .115      # width of the glass hoop
DOME = .045       # curve of the front glass
BACKGROUND = .10       # depth of the screen


def build(root):
    alu = e.aluminium('aluminium')
    g, b = .36, .06
    f = -g / 2
    profile = ([(b + .02, g / 2)] + e.arc(b, g / 2 - b, b, 90, 180) + e.arc(b, f + b, b, 180, 270)
              + [(FRAME - .02, f)] + e.arc(FRAME - .02, f + .02, .02, 270, 360, 4)
              + [(FRAME, f + BACKGROUND + .06), (FRAME + .06, f + BACKGROUND + .06)])
    c = e.sweep('casing', W, H, R, profile, root, alu)
    d = FRAME + .004
    # Bezel: half round of solid glass catching the light of the screen
    cane = [(d, f + .075)] + e.arc(d + BEVEL_W / 2, f + .012, BEVEL_W / 2, 180, 360, 14) + [(d + BEVEL_W, f + .075)]
    vb = e.glass('bevel', '#D9F3FF', rug=.04, body=.16, tint='#8FB9D2', varnish=1)
    bis = e.sweep('bevel', W, H, R, cane, root, vb, closed=True)
    screen = e.solid('screen', None, rug=.42, grad=[(0, '#0B3550'), (.45, '#061B2E'), (1, '#030C18')])
    m2 = FRAME + .05
    p = e.sweep('screen', W - 2 * m2, H - 2 * m2, R - m2, [(0, f + BACKGROUND + .05), (0, f + BACKGROUND), (.02, f + BACKGROUND)],
                  root, screen, z0=m2)
    light = e.glowing('glyph', '#C4FCFF', '#42F0FF', '#0AA6D6', seen=1.0, cast=22)
    y, cz = f + BACKGROUND - .085, H / 2
    e.capsule('chevron', [(-.56, y, cz + .36), (-.16, y, cz + .02), (-.56, y, cz - .32)], .088, root, light)
    e.capsule('cursor', [(.10, y, cz - .32), (.56, y, cz - .32)], .088, root, light)
    # Curved front glass
    d2 = FRAME + BEVEL_W * .86
    front = e.glass('front', '#FFFFFF', rug=.0, ior=1.45, varnish=0)
    w2, h2 = W - 2 * d2, H - 2 * d2
    fr = e.sweep('front', w2, h2, R - d2, e.plate_profile(.03, .012, h2 * .49), root, front, z0=d2, dome=DOME)
    fr.location.y = f - .004
    for o in (c, bis, p, fr, *[k for k in root.children if k.name in ('chevron', 'cursor')]):
        o.rotation_euler.x = math.radians(-7)
        o.location.z = .02
    return dict(front=fr, dome=(DOME, w2, h2, d2), box=(w2 / 2 - .03, d2 + .03, d2 + h2 - .03))


def finish(p):
    x, z0, z1 = p['box']

    # Diagonal window reflection: top left triangle with a crisp cut
    def b(u, v):
        cut = .22 + .80 * u
        return min(1, max(0, (v - cut) / .03)) * (.12 + .88 * v ** 2.2)
    e.reflection(p['front'], [(-x, z0), (x, z0), (x, z1), (-x, z1)], -.015, 4.0, b, dome=p['dome'], color='#C9F0FF')
