# SPDX-License-Identifier: GPL-3.0-or-later
"""Hard drive: aluminium casing with a glass window over the platter and a lit pilot."""
import math
import studio as e

OPAQUE = True
W, H, G = 1.62, 2.06, .40
CX, CZ, RV = 0, 1.20, .62


def build(root):
    foot = e.group(root, (0, 0, 0), (-8, 0, 0))
    f = -G / 2
    e.sweep('body', W, H, .17, e.plate_profile(G - .15, .05), foot, e.aluminium('body', tones=('#6F7C89', '#9AA7B3'), rug=.28)).location.y = f + .15 + (G - .15) / 2
    e.silhouette('cap', [e.box(-W / 2, 0, W / 2, H, .17, 12), e.disc(CX, CZ, RV, 128)], .12, .035, foot,
              e.aluminium('cap', rug=.26, tones=('#A4B0BC', '#DCE4EB'))).location.y = f + .06
    polished = e.aluminium('polished', '#EEF3F7', rug=.08, brushed=False)
    a = e.hoop('bevel', RV + .025, 0, .045, .04, foot, polished)
    a.rotation_euler.x, a.location = math.pi / 2, (CX, f, CZ)
    # Dark recess, turned platter and arm
    e.silhouette('gap', [e.disc(CX, CZ, RV + .02, 96)], .02, .004, foot, e.solid('gap', '#0A1826', rug=.4)).location.y = f + .135
    g = e.group(foot, (CX, f + .095, CZ))
    pl = e.silhouette('platter', [e.disc(0, 0, .555, 128)], .03, .008, g, e.chrome('platter', '#DCE6EE', rug=.17, aniso=.9))
    e.silhouette('axis', [e.disc(0, 0, .17, 64)], .07, .02, g, polished).location.y = -.02
    e.silhouette('nut', [e.disc(0, 0, .065, 32)], .05, .015, g, e.aluminium('nut', '#5F6E7C', rug=.2, brushed=False)).location.y = -.05
    br = e.silhouette('arm', [e.round_corners([(-.07, 0), (.07, 0), (.028, .60), (-.028, .60)], [.05, .05, .02, .02])], .035, .012, foot,
                   e.aluminium('arm', '#8796A4', rug=.2, brushed=False))
    br.location, br.rotation_euler.y = (.46, f + .035, .80), math.radians(-42)
    # Lower glass stripe with the pilot inside
    fr = e.sweep('stripe', 1.22, .26, .125, e.plate_profile(.07, .03), foot, e.gel('gel', '#3F6C8C', '#173A56', '#0A2238', body=.85, light=.2))
    fr.location = (0, f - .01, .17)
    led = e.glowing('led', '#E0FFF4', '#4CFFC0', '#10B87C', seen=1.0, cast=8)
    e.capsule('led', [(.26, -.045, .13), (.44, -.045, .13)], .042, fr, led)
    for x in (-1, 1):
        for z in (.12, H - .12):
            t = e.silhouette('screw', [e.disc(x * (W / 2 - .12), z, .048, 32)], .03, .012, foot, polished)
            t.location.y = f - .01
    e.rest_on(root)
    return dict(platter=pl, cap=fr)


def finish(p):
    # Diagonal shine of the window glass, solved on the platter itself
    e.reflection(p['platter'], [(-.55, -.55), (.55, -.55), (.55, .55), (-.55, .55)], -.015, 1.1,
              lambda u, v: math.exp(-((.8 * v + .5 * (1 - u) - .95) / .15) ** 2), color='#EAF7FF', dist=2.4)
