# SPDX-License-Identifier: GPL-3.0-or-later
"""Notepad: a pad of paper with an amber glass cover and pocket and polished rings."""
import math
import studio as e

W, H = 1.78, 2.08


def build(root):
    foot = e.group(root, (0, 0, 0), (-9, 0, 0))
    amber = dict(rug=.05, varnish=1, shadow='#FFE6B0', light_color='#FFD860')
    cap = e.glass('cap', color='#FFDC80', body=.62, tint=[(0, '#FFCB3C'), (.6, '#F7A90E'), (1, '#EE9A00')],
                    light=[(0, .3), (.2, 0)], rim=('#9A5A00', .65), **amber)
    t = e.sweep('cap', W, H, .15, e.plate_profile(.12, .05), foot, cap)
    t.location.y = .11
    # Pad: several slightly uneven sheets, the first one ruled
    for i, (dx, g, col) in enumerate(((.020, .05, '#E9DFC8'), (-.012, .05, '#FFF6E0'), (.010, .04, '#EFE6D2'), (0, .03, '#FFFEFA'))):
        o = e.sweep(f'taco{i}', W - .24, H - .22, .05, e.plate_profile(g - .008, .010), foot, e.paper(f'p{i}', col))
        o.location = (dx, .025 - i * .042, .11 - .006 * i)
    y = o.location.y - .015
    thin = e.solid('ruled_line', '#7FB2D6', rug=.8)
    for i in range(8):
        z = 1.60 - i * .17
        r = e.extrude(f'renglon{i}', e.box(-.70, z, .70, z + .022, .010, 3), .006, .001, foot, thin)
        r.location.y = y - .002
    r = e.extrude('margin', e.box(-.52, .14, -.497, 1.80, .010, 3), .006, .001, foot, e.solid('margin', '#F0705C', rug=.8))
    r.location.y = y - .003
    # Amber glass pocket: the family flap, in a warm tone
    gel = e.glass('pocket', color=[(0, '#FFF2B8'), (1, '#FFDC78')], body=[(0, .18), (.5, .24), (1, .20)],
                   tint=[(0, '#FFDC50'), (.5, '#FFB91E'), (1, '#F5A400')],
                   light=[(0, .55), (.15, .30), (.5, 0)], **amber)
    b = e.sweep('pocket', W + .06, .74, .15, e.plate_profile(.10, .045), foot, gel)
    b.location = (0, y - .085, -.01)
    b.rotation_euler.x = math.radians(3)
    # Rings and their holes
    steel = e.aluminium('binder_ring', '#E4EAF0', rug=.10, brushed=False)
    gap = e.solid('gap', '#5A4630', rug=.9)
    n = 6
    for i in range(n):
        x = (i - (n - 1) / 2) * .255
        e.silhouette(f'agujero{i}', [e.disc(x, H - .27, .048, 24)], .010, .002, foot, gap).location.y = y - .002
        a = e.hoop(f'anilla{i}', .175, 0, .034, .034, foot, steel)
        a.rotation_euler = (0, math.pi / 2, 0)
        a.scale = (1.15, 1.0, 1)
        a.location = (x, .035, H - .10)
    e.rest_on(root)
    return dict(b=b)


def finish(p):
    x = W / 2 - .02
    e.reflection(p['b'], [(-x, .10), (x, .10), (x, .69), (-x, .69)], -.05, 5, e.curved_shine(.30, .45), color='#FFF6DC')
