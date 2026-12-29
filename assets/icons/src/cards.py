# SPDX-License-Identifier: GPL-3.0-or-later
"""File types that are an object of their own: CD with a quaver, film, ruby book and tablet."""
import math
import subprocess
import studio as e
import parts as ob


def _font(weight):
    return subprocess.run(['fc-match', '-f', '%{file}', f'Source Sans 3:{weight}'], capture_output=True, text=True).stdout


def audio(root):
    g = e.group(root, (.10, .10, 1.02), (-10, 0, -8))
    ob.cd(g, 1.02)
    m = ob.colored_glass('amber', '#FFD25C', '#FF8A14', '#E85200', body=.62, light=.34, rim='#8C3000', shadow='#D8C0A8')
    n = e.group(root, (-.44, -.62, .28), (0, 4, 0))
    ob.quaver(n, 1.48, m)
    return {}


def video(root):
    """Standing S-shaped strip with four lit frames and the Play in front."""
    g = e.group(root, (0, 0, 0), (0, 0, 8))
    cam = []
    for i in range(13):
        t = i / 12
        cam.append((-1.34 + 2.68 * t, .34 * math.sin(2 * math.pi * t), 1.02 + .27 * math.sin(2 * math.pi * t + .25)))
    ob.filmstrip(g, cam, 1.30, (0, 0, 1), [('#0A84E8', '#8CF0FF'), ('#FF6A3C', '#FFD86C'), ('#12B89C', '#B4FCDC'), ('#E8489C', '#FFB48C')], step=.185)
    m = ob.colored_glass('zafiro', '#C8B4FF', '#7448FF', '#3C1CD0', body=.66, light=.45, rim='#1E0C78', shadow='#B4ACD8')
    return dict(play=(ob.play(e.group(root, (.0, -.66, .98)), 1.16, m), 1.16))


def pdf(root):
    """Book bound in ruby glass, with the sheets showing on the right edge."""
    g = e.group(root, (0, 0, 0), (0, 0, -14))
    W, H, D, T = 1.56, 2.04, .27, .10
    ruby = e.glass('ruby', color='#E8303C', rug=.03, body=.62, tint='#C4101E',
                    shadow='#E8C0BC', varnish=1, rim=('#6C0010', .75))
    # C-shaped cover seen from above: front, round spine and back in one piece
    x0, x1 = -W / 2, W / 2
    outside = [(x1, -D)] + [(x0 + .10 - (.16) * math.sin(a), -D * math.cos(a)) for a in [math.pi * i / 24 for i in range(25)]] + [(x1, D)]
    d = D - T
    inside = [(x1, d)] + [(x0 + .10 - .07 * math.sin(a), d * math.cos(a)) for a in [math.pi * i / 24 for i in range(25)]] + [(x1, -d)]
    c = e.silhouette('cover', [[(x, -y) for x, y in outside + inside]], H, .040, g, ruby)
    c.rotation_euler.x, c.location.z = -math.pi / 2, H / 2
    # Sheets: alternating slabs so the edge reads as paper
    n = 9
    for i in range(n):
        y = -d + .012 + (i + .5) * (2 * d - .024) / n
        o = e.extrude('sheets', e.box(x0 + .12, .055, x1 + .035 + (.012 if i % 2 else 0), H - .055, .02, 3), (2 * d - .024) / n - .002, .006, g,
                      e.solid('sheets', '#FFFFFF' if i % 2 else '#D4E0EA', rug=.8, emission='#FFFFFF', strength=.06))
        o.location.y = y
    # Hinge groove, as on a hardback
    e.silhouette('hinge', [e.box(x0 + .20, .05, x0 + .235, H - .05, .015, 3)], .012, .004, g, e.solid('hinge', '#7C0814', rug=.3, varnish=.8)).location.y = -D - .002
    f = -D
    op = e.opal('opal', edge='#D02838', light=.45)
    r = e.label('label', 'PDF', .86, .11, .026, g, op, _font('black'))
    r.location = (.13, f - .045, 1.18)
    for z, w in ((.62, 1.02), (.47, .66)):
        e.silhouette('fillet', [e.box(-.38, z, -.38 + w, z + .065, .031)], .03, .010, g, op).location.y = f - .010
    # Bookmark ribbon
    e.silhouette('bookmark', [[(.40, -.0), (.53, .0), (.53, .10), (.40, .10)]], .02, .004, g, e.solid('bookmark', '#FFC83C', rug=.3, varnish=.8)).location.y = 0
    return dict(cap=(g, x0 + .14, x1 - .05, H, f))


def text(root):
    """Pearl glass tablet with a sky blue 'Aa' and a pencil."""
    g = e.group(root, (0, 0, 0), (-9, 0, 0))
    W, H = 2.00, 1.82
    rim = e.glass('rim', color='#B8F0FF', rug=.03, body=.40, tint=[(0, '#62E4FF'), (.5, '#38B8F4'), (1, '#6CCCF8')], light=[(0, .5), (.2, .16), (1, .08)],
                     light_color='#62E4FF', shadow='#C8E8F6', varnish=1)
    e.sweep('rim', W, H, .34, e.plate_profile(.24, .10), g, rim)
    pearl = e.solid('pearl', None, rug=.14, varnish=1, grad=[(0, '#D4ECF8'), (.5, '#F8FCFE'), (1, '#FFFFFF')], emission='#FFFFFF', strength=.10)
    b = e.sweep('pearl', W - .16, H - .16, .27, e.plate_profile(.10, .045), g, pearl, z0=.08)
    b.location.y = -.095
    f = -.145
    blue = e.glass('blue', color=[(0, '#A8F0FF'), (1, '#58C0FA')], rug=.03, body=.72, tint=[(0, '#1CB0FA'), (.5, '#0084E4'), (1, '#0058BC')],
                    light=[(0, .35), (.4, .08), (1, 0)], light_color='#62E4FF', shadow='#A8C8DC', varnish=1, rim=('#004C9C', .75))
    t = e.label('label', 'Aa', 1.24, .17, .045, g, blue, _font('black'))
    t.location = (-.29, f - .070, 1.12)
    line = e.solid('line', '#8CC4E4', rug=.4, varnish=.6)
    for z, w in ((.45, 1.10), (.27, .74)):
        e.silhouette('line', [e.box(-.72, z, -.72 + w, z + .075, .036)], .03, .010, g, line).location.y = f - .008
    h = ob.axis(g, (.26, -.40, .20), (1.20, -.42, 1.94))
    ob.pencil(h, 2.10, .130)
    return dict(table=(b, W / 2 - .12, .12, H - .12))


def build(root, which):
    p = globals()[which](root)
    e.rest_on(root)
    return p


def finish(p):
    if 'play' in p:
        ob.play_shine(*p['play'])
    if 'cap' in p:
        g, x0, x1, H, f = p['cap']
        e.reflection(g, [(x0, .08), (x1, .08), (x1, H - .06), (x0, H - .06)], f, 6, e.curved_shine(.42, .34, 1.6, .25), color='#FFE8E4')
