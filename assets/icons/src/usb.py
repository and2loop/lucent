# SPDX-License-Identifier: GPL-3.0-or-later
"""USB stick: blue glass body with the circuit inside, metal collar and connector."""
import studio as e


def build(root):
    p = e.group(root, (0, 0, 0), (-8, 33, 0))
    gel = e.glass('body', color=[(0, '#A8F0FF'), (1, '#5CC4FA')], rug=.03,
                   body=[(0, .16), (.5, .26), (1, .20)], tint=[(0, '#4CDCFF'), (.5, '#0094EA'), (1, '#0078D8')],
                   light=[(0, .60), (.14, .35), (.45, 0)], light_color='#62E4FF', shadow='#D5F1FF', varnish=1,
                   rim=('#0058B0', .7))
    c = e.sweep('body', .92, 1.52, .24, e.plate_profile(.38, .12), p, gel)
    # Inside: board and chip visible through the glass
    e.silhouette('plate', [e.box(-.29, .22, .29, 1.42, .05)], .04, .01, p, e.solid('plate', '#0B7A5C', rug=.4, varnish=.6))
    e.silhouette('chip', [e.box(-.20, .72, .20, 1.16, .03)], .08, .015, p, e.solid('chip', '#14222E', rug=.35, varnish=.6)).location.y = -.05
    e.capsule('led', [(-.08, -.06, .42), (.08, -.06, .42)], .055, p,
              e.glowing('led', '#E8FFFA', '#5CFFE0', '#10B8A0', seen=1.0, cast=10))
    polished = e.aluminium('collar', '#E3EAF0', rug=.10, brushed=False)
    e.sweep('collar', .80, .16, .07, e.plate_profile(.34, .05), p, polished, z0=1.48)
    steel = e.aluminium('connector', rug=.20, grain=(60, 60, .55), tones=('#A9B5C0', '#E0E7ED'))
    e.silhouette('metal_plate', [e.box(-.31, 1.60, .31, 2.22, .03),
                        e.box(-.19, 1.86, -.05, 2.02, .015), e.box(.05, 1.86, .19, 2.02, .015)], .03, .010, p, steel).location.y = -.115
    e.silhouette('core', [e.box(-.31, 1.60, .31, 2.22, .03)], .20, .015, p, steel).location.y = .015
    gap = e.solid('gap', '#0E1A26', rug=.6)
    for x in (-.12, .12):
        e.silhouette('gap', [e.box(x - .07, 1.86, x + .07, 2.02, .01)], .02, .003, p, gap).location.y = -.093
    e.rest_on(root)
    return dict(c=c)


def finish(p):
    e.reflection(p['c'], [(-.33, .14), (.33, .14), (.33, 1.38), (-.33, 1.38)], -.19, 5, e.curved_shine(.30, .35), color='#C8F2FF')
