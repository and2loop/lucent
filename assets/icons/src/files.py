# SPDX-License-Identifier: GPL-3.0-or-later
"""Files: a half-open folder, three sheets and a sky blue gel flap."""
import math
import studio as e

OPENING = 15   # flap forwards
BACKING = -7   # back cover backwards


FLAP = (2.42, 1.28)


def build(root, ruled_lines=((1.42, 1.05), (1.335, 1.45), (.98, 1.60), (.78, 1.60), (.58, 1.25)), sheets=None, blue=None):
    blue = blue or e.solid('cap', None, rug=.28, varnish=1,
                    grad=[(0, '#0072CC'), (.55, '#0094EA'), (1, '#3CBBFA')])
    # Back cover with a tab on the left
    c = e.round_corners([(-1.18, 0), (1.18, 0), (1.18, 1.66), (-.18, 1.66), (-.36, 1.87), (-1.18, 1.87)],
                    [.12, .12, .13, .10, .12, .13])
    t = e.extrude('cap', c, .085, .03, root, blue)
    t.location = (0, .13, .03)
    t.rotation_euler.x = math.radians(BACKING)
    # Spine joining the two covers
    spine = e.sweep('spine', 2.30, .34, .10, e.plate_profile(.10, .045), root, blue)
    spine.rotation_euler.x = math.radians(90)
    spine.location = (0, .17, .055)
    # Sheets: height, tilt, in-plane turn, x offset
    sheets = sheets if sheets is not None else [(1.70, -4.5, -1.6, .06, .085, '#FFF0CC'), (1.62, .5, 1.5, -.05, .02, '#E9F1F7'),
             (1.51, 6.0, -.5, .04, -.05, '#FFFFFF')]
    for i, (h, inc, spin, x, y, col) in enumerate(sheets):
        o = e.sweep(f'hoja{i}', 2.02, h, .05, e.plate_profile(.022, .009), root, e.paper(f'papel{i}', col))
        o.rotation_euler = (math.radians(inc), math.radians(spin), 0)
        o.location = (x, y, .08)
    # Ruled lines of the first sheet: two show and the rest is guessed through the gel
    ink = e.solid('ink', '#9CC3DF', rug=.8)
    for k, (z, w) in enumerate(ruled_lines if sheets else ()):
        height = .034 if z > 1.2 else .075
        r = e.extrude(f'renglon{k}', e.round_corners([(-w / 2, 0), (w / 2, 0), (w / 2, height), (-w / 2, height)], [.016] * 4, 5),
                      .006, .001, root, ink)
        r.parent = o
        r.location = (-.86 + w / 2, -.013, z - .015)
    gel = e.glass('gel', color=[(0, '#A8F0FF'), (.35, '#74D4FF'), (1, '#58BEFA')], rug=.05,
                   body=[(0, .12), (.4, .19), (.75, .15), (1, .13)],
                   tint=[(0, '#4CDCFF'), (.3, '#0FA4F2'), (.75, '#0082DC'), (1, '#0094EA')],
                   light=[(0, .62), (.09, .46), (.26, .12), (.48, 0)], light_color='#62E4FF',
                   shadow='#D5F1FF', varnish=1)
    s = e.sweep('flap', *FLAP, .15, e.plate_profile(.12, .05), root, gel)
    s.location = (0, -.13, .02)
    s.rotation_euler.x = math.radians(OPENING)
    return dict(flap=s)


def finish(p):
    # Shine falling from the top edge and cut on a clean curve
    def b(u, v):
        cut = .30 + .50 * u ** 1.8
        return min(1, max(0, (v - cut) / .03)) * (.20 + .80 * v ** 2)
    x, z0, z1 = 1.15, .30, 1.22
    e.reflection(p['flap'], [(-x, z0), (x, z0), (x, z1), (-x, z1)], -.06, 5.0, b, color='#A6EAFF')
