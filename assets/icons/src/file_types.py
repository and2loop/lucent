# SPDX-License-Identifier: GPL-3.0-or-later
"""File types: each one is its own object, not a sheet with a sticker."""
import math
import studio as e
import parts as ob

OPAQUE = False
W, H, FOLD = 1.62, 2.06, .42



def image(foot):
    a = e.group(foot, (.10, .13, .05), (0, 8, 0))
    ob.photo(a, 1.74, 1.96, 'dusk', foot=.36, m=.12, g=.07)
    b = e.group(foot, (0, 0, 0), (0, -5, 0))
    f = ob.photo(b, 1.80, 2.02, 'day', foot=.36, m=.12, g=.10)
    return dict(photos=[f])


def code(foot):
    d = FOLD
    outline = lambda k: e.round_corners([(-W / 2 - k, -k), (W / 2 + k, -k), (W / 2 + k, H - d + k / 2), (W / 2 - d + k / 2, H + k), (-W / 2 - k, H + k)],
                                 [.10, .10, .03, .03, .10])
    smoked = e.solid('smoked', None, rug=.10, varnish=1, grad=[(0, '#0E4468'), (.35, '#0A2A46'), (1, '#071626')], emission='#0A4C80', strength=.10)
    rim = e.glass('rim', color='#A8ECFF', rug=.04, body=.45, tint=[(0, '#4CDCFF'), (.5, '#1C8CD0'), (1, '#4CB4E8')],
                     light=[(0, .5), (.25, .15), (1, .10)], light_color='#42E0FF', shadow='#A8DCF4', varnish=1)
    e.extrude('rim', outline(.045), .12, .045, foot, rim).location.y = .03
    o = e.extrude('plate', outline(-.02), .09, .022, foot, smoked)
    o.location.y = -.02
    f = -.068
    # Technical drawing grid
    tr = e.solid('grid', '#14567C', rug=.5, emission='#1C7CB0', strength=.10)
    for i in range(1, 8):
        z = i * .25
        e.extrude(f'th{i}', [(-W / 2 + .04, z), (W / 2 - .04, z), (W / 2 - .04, z + .006), (-W / 2 + .04, z + .006)], .004, .0005, foot, tr).location.y = f
    for i in range(1, 7):
        x = -W / 2 + i * W / 7
        zt = H - .04 if x < W / 2 - d else H - d - .06
        e.extrude(f'tv{i}', [(x, .04), (x + .006, .04), (x + .006, zt), (x, zt)], .004, .0005, foot, tr).location.y = f
    # Coloured lines of code
    C = {'c': '#42F0FF', 'v': '#6CFFA0', 'a': '#FFC84C', 'r': '#FF7CB4', 'b': '#CFEFFF'}
    for z, x, segs in ((1.80, -.64, (('r', .26), ('b', .34))), (1.63, -.50, (('c', .40), ('a', .24))),
                       (1.46, -.50, (('v', .30), ('b', .44), ('a', .20))), (1.29, -.36, (('c', .24), ('r', .40))), (.20, -.64, (('v', .34), ('b', .30)))):
        for k, a in segs:
            m = e.solid('light_' + k, C[k], rug=.3, emission=C[k], strength=.85)
            e.silhouette('code', [e.box(x, z, x + a, z + .075, .036)], .03, .012, foot, m).location.y = f - .008
            x += a + .07
    # Glass fold
    k = d / math.sqrt(2)
    g = e.group(foot, (W / 2 - d / 2, f - .012, H - d / 2), (0, 45, 0))
    t = e.extrude('fold', e.round_corners([(-k, 0), (k, 0), (0, -k)], [.012, .012, .07]), .03, .01, g,
                  e.solid('underside', None, rug=.12, varnish=1, grad=[(0, '#7CE4FF'), (1, '#1C78B0')], emission='#2C9CD8', strength=.15))
    t.rotation_euler.x = math.radians(-13)
    light = e.glowing('glyph', '#D0FDFF', '#42F0FF', '#0AA6D6', seen=1.0, cast=16)
    y, c = f - .12, .76
    for s in (-1, 1):
        e.capsule('angle_', [(s * .31, y, c + .27), (s * .60, y, c), (s * .31, y, c - .27)], .072, foot, light)
    e.capsule('bar', [(-.13, y, c - .36), (.13, y, c + .36)], .072, foot, light)
    return dict(plate=o)


def archive(foot):
    """The warm envelope with the zip half open and the sheets peeking out."""
    c = e.round_corners([(-W / 2, 0), (W / 2, 0), (W / 2, H), (-W / 2, H)], [.13] * 4)
    skin = e.solid('envelope', None, rug=.30, varnish=.7, grad=[(0, '#FFE49C'), (.45, '#FFD06A'), (1, '#F8BC48')])
    s = e.sweep('envelope', W, H, .15, e.plate_profile(.20, .09), foot, skin)
    y0 = -.10
    # Stitching
    thread = e.solid('thread', '#D8871C', rug=.7)
    for sx in (-1, 1):
        for i in range(15):
            z = .14 + i * .128
            e.capsule('stitch', [(sx * (W / 2 - .13), y0 - .001, z), (sx * (W / 2 - .13), y0 - .001, z + .062)], .012, foot, thread)
    zc, top, width = .98, H - .05, .25
    opens = lambda z: max(0, z - zc) * .27
    inside = e.solid('inside', '#6A3804', rug=.8)
    e.silhouette('gap', [[(-.012, zc), (.012, zc), (opens(top) + .02, top), (-opens(top) - .02, top)]], .010, .002, foot, inside).location.y = y0 - .002
    # Blue and white sheets visible through the opening
    for x0, x1, zt, col, dy in ((-.20, .10, top - .10, '#FFFFFF', .008), (-.02, .22, top - .22, '#4CC0F8', .012)):
        ab = lambda z: opens(z) - .02
        zi = zc + .24
        q = [(max(x0, -ab(zi)), zi), (min(x1, ab(zi)), zi), (min(x1, ab(zt)), zt), (max(x0, -ab(zt)), zt)]
        e.silhouette('sheet_inside', [q], .010, .002, foot, e.paper('sheet_inside', col)).location.y = y0 - dy
    ribbon = e.solid('ribbon', None, rug=.35, varnish=.8, grad=[(0, '#F08C14'), (1, '#C85E04')])
    for sx in (1, -1):
        q = [(sx * x, z) for x, z in ((width, .03), (0, .03), (0, zc), (opens(top), top), (width + opens(top) * .9, top), (width, zc))]
        e.silhouette('ribbon', [e.round_corners(q, [.02, .004, .02, .02, .05, .05])], .05, .014, foot, ribbon).location.y = y0 - .018
    steel = e.aluminium('teeth', '#D4DDE5', rug=.14, brushed=False)
    step, z, i = .098, .10, 0
    while z < top - .05:
        sx = 1 if i % 2 else -1
        dx = opens(z)
        x0, x1 = sorted((sx * (dx - .06), sx * (dx + .15)))
        e.silhouette('tooth', [e.box(x0, z - .038, x1, z + .038, .028, 4)], .12, .028, foot, steel).location.y = y0 - .075
        z, i = z + step, i + 1
    polished = e.aluminium('slider', '#EEF3F7', rug=.10, brushed=False)
    e.silhouette('slider', [e.round_corners([(-.16, zc - .22), (.16, zc - .22), (.28, zc + .22), (-.28, zc + .22)], [.07, .07, .09, .09])],
              .18, .055, foot, polished).location.y = y0 - .14
    t = e.silhouette('pull', [e.round_corners([(-.12, 0), (.12, 0), (.18, -.64), (-.18, -.64)], [.08, .08, .10, .10]),
                              e.box(-.08, -.54, .08, -.34, .06)], .08, .03, foot, polished)
    t.location = (0, y0 - .26, zc + .05)
    t.rotation_euler = (math.radians(4), math.radians(-10), 0)
    return dict(envelope=s, opaque=True)


def build(root, kind):
    foot = e.group(root, (0, 0, 0), (-7, 0, 0))
    p = globals()[kind](foot)
    e.rest_on(root)
    return p


def finish(p):
    for f in p.get('photos', []):
        ob.photo_shine(f, 5)
    if 'play' in p:
        ob.play_shine(*p['play'])
    if 'plate' in p:
        x = W / 2 - .05
        e.reflection(p['plate'], [(-x, .06), (x, .06), (x, H - .06), (-x, H - .06)], -.045, 4,
                  lambda u, v: min(1, max(0, (v - .35 - .62 * u) / .02)) * (.12 + .88 * v ** 2), color='#C9F0FF')
