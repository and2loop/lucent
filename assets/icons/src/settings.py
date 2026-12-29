# SPDX-License-Identifier: GPL-3.0-or-later
"""Settings: two meshed gears of turned steel, each with an aquamarine glass ring."""
import math
import studio as e

OPAQUE = True
FILL = .91                # the diagonal silhouette weighs less: compensate
M = .178                       # module: same tooth on both
N1, N2 = 10, 7
R1, R2 = N1 * M / 2, N2 * M / 2
ANG = 43                       # direction of the small one seen from the large one


def toothed(R, n, phase):
    """Toothed outline: wide at the root with a blunt tip."""
    step, p, rad = 2 * math.pi / n, [], []
    root_, tip = R - .135, R + .125
    for i in range(n):
        a = phase + i * step
        for r, d, q in ((root_, -.315, .04), (tip, -.155, .035), (tip, .155, .035), (root_, .315, .04)):
            p.append((r * math.cos(a + d * step), r * math.sin(a + d * step)))
            rad.append(q)
    return e.round_corners(p, rad, 5)


def wheel(root, R, n, phase, g, ring, hub, tone):
    """Toothed crown, lit glass ring, hub and screw. Origin on the axis."""
    steel = e.chrome('steel', tone, rug=.16, aniso=.80)
    polished = e.aluminium('polished', '#EEF3F7', rug=.07, brushed=False)
    dark = e.aluminium('dark', '#5F6E7C', rug=.22, brushed=False)
    f = -g / 2
    pieces = [e.silhouette('crown', [toothed(R, n, phase), e.disc(0, 0, ring, 96)], g, .042, root, steel)]
    # Polished bead between the crown and the glass
    c = e.hoop('bead', ring + .035, 0, .036, .034, root, polished)
    c.rotation_euler.x, c.location.y = math.pi / 2, f
    # Emerald background and a domed glass ring on top
    frost = e.solid('emerald', None, rug=.3, varnish=.5, emission='#0FB8A8', strength=.34,
                   grad=[(0, '#3CF5DC'), (.35, '#14CCC0'), (.75, '#078C8A'), (1, '#045E64')])
    e.silhouette('back', [e.disc(0, 0, ring + .03, 96)], .06, .01, root, frost).location.y = f + .15
    vid = e.glass('glass', color=[(0, '#D0FFF6'), (1, '#7CEBDD')], rug=.02, body=.06, tint='#14C8B4',
                   light=[(0, .60), (.22, .24), (.50, 0)], light_color='#5CFFE4', shadow='#B8FFF0', varnish=1)
    med, amp = (ring + hub) / 2, (ring - hub) / 2
    v = e.hoop('glass', med, 0, amp, amp * .80, root, vid)
    v.rotation_euler.x, v.location.y = math.pi / 2, f + .07
    # Turned hub and hex screw
    b = e.silhouette('hub', [e.disc(0, 0, hub, 96)], .26, .045, root, steel)
    b.location.y = f + .08
    h = hub * .56
    hx = e.round_corners([(h * math.cos(math.radians(60 * i + 15)), h * math.sin(math.radians(60 * i + 15)))
                      for i in range(6)], [h * .16] * 6, 5)
    t = e.silhouette('screw', [hx], .12, .035, root, polished)
    t.location.y = f - .09
    a = e.hoop('washer', h * 1.22, 0, .022, .020, root, dark)
    a.rotation_euler.x, a.location.y = math.pi / 2, f - .05
    return pieces[0]


def build(root):
    foot = e.group(root, (0, 0, 1), (-6, 0, 0))
    a = math.radians(ANG)
    g1 = e.group(foot, (0, 0, 0))
    c1 = wheel(g1, R1, N1, a, .34, .56, .27, '#A3B0BC')
    dist = R1 + R2 + .012
    # The small one, one notch behind, shows a gap where the large one shows a tooth
    g2 = e.group(foot, (dist * math.cos(a), .05, dist * math.sin(a)))
    c2 = wheel(g2, R2, N2, a + math.pi + math.pi / N2, .34, .33, .175, '#8593A2')
    e.rest_on(root)
    return dict(c1=c1, c2=c2)


def finish(p):
    # Two crossed studio windows: the metal alternates light and dark
    def b(u, v):
        t = .8 * v + .5 * (1 - u)
        return max(math.exp(-((t - .98) / .16) ** 2), .55 * math.exp(-((t - .38) / .08) ** 2))
    for o, r in ((p['c1'], 1.02), (p['c2'], .76)):
        e.reflection(o, [(-r, -r), (r, -r), (r, r), (-r, r)], -.17, 2.6, b, color='#FFFFFF', dist=2.4)
