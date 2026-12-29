# SPDX-License-Identifier: GPL-3.0-or-later
"""The user's places: each one is a free-standing object, with no folder behind."""
import math
import studio as e
import parts as ob


def home(root):
    """Cottage: pearl walls, terracotta glass roof tiles and sky blue windows."""
    g = e.group(root, (0, 0, 0), (0, 0, -15))
    R = e.round_corners
    A, Z1, ZC, F = .70, .82, 1.50, .52          # half width, eaves, ridge, half depth
    wall = e.solid('wall', None, rug=.38, varnish=.5, grad=[(0, '#DCE8F0'), (.5, '#FFFFFF')], emission='#FFFFFF', strength=.09)
    e.silhouette('walls', [R([(-A, .06), (A, .06), (A, Z1), (0, ZC), (-A, Z1)], [.03] * 5, 4)], 2 * F, .025, g, wall)
    e.silhouette('plinth', [e.box(-A - .07, 0, A + .07, .10, .03)], 2 * F + .14, .025, g,
              e.solid('plinth', '#A9BCCB', rug=.4, varnish=.4))
    # Roof: opaque board and four overlapping rows of glass tiles
    tab = e.solid('board', '#E05A1C', rug=.4, emission='#FF6A1E', strength=.12)
    vid = ob.colored_glass('tile', '#FFC070', '#F4702A', '#CC3E10', body=.55, light=.22, rim='#8A2400', shadow='#D8B8A4')
    al, cu = (1.00, .60), (0, 1.62)
    L = math.hypot(al[0] - cu[0], al[1] - cu[1])
    for s in (-1, 1):
        dx, dz = (cu[0] - al[0]) / L, (cu[1] - al[1]) / L
        nx, nz = -dz * -1, -dx
        at_ = lambda t, h: (s * (al[0] + dx * t + nx * h), al[1] + dz * t + nz * h)
        q = [at_(.02, -.055), at_(L + .02, -.055), at_(L + .02, .0), at_(.02, .0)]
        e.silhouette('board', [q if s > 0 else q[::-1]], 2 * F + .24, .012, g, tab)
        n = 4
        for i in range(n):
            t0, t1 = i * L / n, (i + 1) * L / n + .05
            q = [at_(t0, 0), at_(t1, 0), at_(t1, .055), at_(t0, .125)]
            e.silhouette('tile', [R(q if s > 0 else q[::-1], [.02, .01, .02, .045] if s > 0 else [.045, .02, .01, .02], 5)], 2 * F + .32, .022, g, vid)
    ob.sculpture('ridge', [([(0, -F - .15, cu[1] + .06), (0, F + .15, cu[1] + .06)], (.085, .085))], g, vid, voxel=.016)
    # Chimney
    e.silhouette('chimney', [e.box(.44, .95, .68, 1.80, .02, 3)], .24, .02, g, wall).location.y = -.12
    e.silhouette('chimney_cap', [e.box(.40, 1.77, .72, 1.86, .025, 3)], .32, .02, g, e.solid('chimney_cap', '#8FA5B6', rug=.3, varnish=.8)).location.y = -.12
    f = -F
    frame = e.solid('frame', '#FFFFFF', rug=.3, varnish=.6, emission='#FFFFFF', strength=.12)
    light = ob.lit('window', [(0, '#C8F8FF'), (1, '#2CB4FF')], .70)

    def window(p, x, z, w, h, y):
        e.silhouette('glass', [e.box(x - w / 2, z, x + w / 2, z + h, .02, 3)], .03, .006, p, light).location.y = y
        e.silhouette('frame', [e.box(x - w / 2 - .035, z - .035, x + w / 2 + .035, z + h + .035, .03, 3),
                            e.box(x - w / 2 + .008, z + .008, x - .014, z + h - .008, .008, 2),
                            e.box(x + .014, z + .008, x + w / 2 - .008, z + h - .008, .008, 2)], .07, .014, p, frame).location.y = y - .01
        e.silhouette('sill', [e.box(x - w / 2 - .07, z - .075, x + w / 2 + .07, z - .025, .018, 3)], .13, .014, p, frame).location.y = y - .03
    window(g, .40, .40, .25, .28, f)
    side = e.group(g, (A, 0, 0), (0, 0, 90))
    window(side, -.18, .32, .30, .25, 0)
    # Door
    px = -.20
    e.silhouette('jamb', [R([(px - .215, .09), (px + .215, .09), (px + .215, .74), (px - .215, .74)], [.01, .01, .17, .17], 8)], .08, .016, g, frame).location.y = f
    e.silhouette('door', [R([(px - .165, .10), (px + .165, .10), (px + .165, .69), (px - .165, .69)], [.01, .01, .14, .14], 8)], .09, .018, g,
              e.solid('door', None, rug=.16, varnish=1, grad=[(0, '#0A62C8'), (1, '#28A8F8')])).location.y = f - .02
    e.ball('knob', .032, g, e.aluminium('knob', '#FFE0A0', rug=.1, brushed=False), (px + .10, f - .09, .36))
    e.silhouette('step', [e.box(px - .28, 0, px + .28, .085, .02, 3)], .22, .02, g, e.solid('step', '#C4D2DD', rug=.4)).location.y = f - .14
    # Round window under the ridge
    e.silhouette('eye', [e.disc(0, 1.04, .115)], .03, .006, g, light).location.y = f
    e.silhouette('eye_hoop', [e.disc(0, 1.04, .150), e.disc(0, 1.04, .100)], .07, .016, g, frame).location.y = f - .01
    return {}


def downloads(root):
    """Emerald glass arrow dropping into a tray with waves of light."""
    alu = e.chrome('tray', '#C4CFD9', rug=.20, aniso=.7, axis='Z')
    e.lathe('tray', [(.02, 0), (.66, 0), (.74, .03), (1.05, .26), (1.09, .31), (1.07, .345), (1.02, .33), (.68, .12), (.02, .10)], root, alu, closed=False)
    water = ob.colored_glass('water', '#7CFFE8', '#1CD0C8', '#0A8CA0', body=.35, light=.5, rim='#04606C')
    e.hoop('edge', 1.045, .35, .055, .045, root, water)
    back = e.solid('back', '#0A5C74', rug=.15, varnish=1, emission='#0C9CB0', strength=.35)
    e.lathe('back', [(.02, .104), (.67, .124), (.95, .285), (.94, .30), (.66, .135), (.02, .115)], root, back, closed=False)
    wave = e.glowing('wave', '#F0FFFC', '#7CFFE4', '#1CD8C0', seen=1.0, cast=8)
    for r, z, g in ((.82, .222, .022), (.58, .128, .024), (.33, .120, .024)):
        e.hoop('wave', r, z, g, g * .8, root, wave)
    m = ob.colored_glass('emerald', '#8CFFB8', '#18D47C', '#049454', body=.42, light=.36, rim='#045C38', shadow='#A4DCC0')
    g = e.group(root, (0, 0, .30), (-4, 0, 4))
    c = [(0, 0), (.86, .84), (.37, .84), (.37, 1.80), (-.37, 1.80), (-.37, .84), (-.86, .84)]
    f = e.silhouette('arrow', [e.round_corners(c, [.09, .11, .07, .12, .12, .07, .11], 10)], .50, .15, g, m)
    ob.spot(root, (0, -.35, .35), '#4CFFE0', 7, .25)
    return dict(arrow=f)


def documents(root):
    """Leather binder with spine, coloured dividers and fountain pen."""
    g = e.group(root, (0, 0, 0), (0, 0, -23))
    C, H, P = 1.46, 1.96, .54
    leather = lambda n: e.solid(n, None, rug=.36, varnish=.45, grad=[(0, '#8A3E14'), (.6, '#C06A2C'), (1, '#D8843C')])
    for y in (-P / 2, P / 2):
        t = e.silhouette('cap', [e.round_corners([(-C / 2, 0), (C / 2, 0), (C / 2, H), (-C / 2, H)], [.10, .03, .03, .10], 8)], .10, .035, g, leather('cap'))
        t.location.y = y
    side = e.group(g, (C / 2, 0, 0), (0, 0, 90))
    e.silhouette('spine', [e.box(-P / 2 - .05, 0, P / 2 + .05, H, .05)], .11, .04, side, leather('spine'))
    # Stack of sheets and dividers peeking out of the top
    for i in range(7):
        y = -.17 + i * .056
        o = e.extrude('pad', e.box(-C / 2 + .05, .06, C / 2 - .07, H - .09 + (.02 if i % 2 else 0), .02, 3), .044, .008, g, e.paper('pad', '#FFFBEF' if i % 2 else '#E4DCC8'))
        o.location.y = y
    for i, col in enumerate(('#FF5C4C', '#FFC02C', '#3CCB6C', '#2CA4F4')):
        x = -C / 2 + .16 + i * .29
        m = e.solid('divider', col, rug=.25, varnish=1, emission=col, strength=.12)
        e.silhouette('divider', [e.round_corners([(x, H - .30), (x + .25, H - .30), (x + .25, H + .15), (x, H + .15)], [.01, .01, .06, .06], 5)],
                  .035, .010, g, m).location.y = -.15 + i * .085
    f = -P / 2 - .05
    # Plaque with chrome frame and corner pieces
    chrome = e.aluminium('chrome', '#EEF3F7', rug=.08, brushed=False)
    e.silhouette('frame', [e.box(-.50, 1.18, .42, 1.68, .05), e.box(-.455, 1.225, .375, 1.635, .03)], .05, .016, g, chrome).location.y = f - .01
    e.silhouette('plaque', [e.box(-.47, 1.21, .39, 1.65, .02)], .012, .002, g, e.paper('plaque', '#FFFDF6')).location.y = f - .004
    ink = e.solid('ink', '#3C6C94', rug=.7)
    for z, w in ((1.50, .60), (1.385, .60), (1.27, .36)):
        e.silhouette('ruled_line', [e.box(-.38, z, -.38 + w, z + .045, .02, 3)], .008, .001, g, ink).location.y = f - .012
    for z, s in ((0, 1), (H, -1)):
        q = [(-C / 2 - .012, z - s * .012), (-C / 2 + .30, z - s * .012), (-C / 2 - .012, z + s * .30)]
        e.silhouette('corner_piece', [e.round_corners(q if s > 0 else q[::-1], [.09, .02, .02] if s > 0 else [.02, .02, .09], 6)], .13, .03, g, chrome).location.y = -P / 2
    # Stitching
    thread = e.solid('thread', '#FFD9A0', rug=.7)
    for i in range(16):
        z = .12 + i * .112
        e.capsule('stitch', [(C / 2 - .10, f, z), (C / 2 - .10, f, z + .055)], .011, g, thread)
    # Spine: label and finger ring
    e.silhouette('spine_label', [e.box(-.17, 1.05, .17, 1.68, .04)], .02, .006, side, e.paper('spine_label', '#FFFDF6')).location.y = -.058
    for z in (1.54, 1.43, 1.32):
        e.silhouette('ruled_line', [e.box(-.10, z, .10, z + .04, .018, 3)], .008, .001, side, ink).location.y = -.07
    a = e.hoop('binder_ring', .125, 0, .030, .028, side, chrome)
    a.rotation_euler.x, a.location = math.pi / 2, (0, -.06, .48)
    e.silhouette('eyelet', [e.disc(0, .48, .115)], .012, .002, side, e.solid('eyelet', '#2A1206', rug=.8)).location.y = -.058
    h = ob.axis(root, (-.86, -.98, .06), (.62, -.62, 1.36))
    ob.pen(h, 2.10, .140)
    return {}


def images(root):
    """Aluminium compact camera in front of a fan of photos."""
    W, H, G = 2.10, 1.18, .46
    photos = []
    for x, y, z, spin, kind in ((.50, .46, .72, 17, 'dusk'), (-.42, .38, .74, -11, 'day')):
        p = e.group(root, (x, y, z), (-3, spin, 0))
        photos.append(ob.photo(p, 1.12, 1.26, kind, foot=.12, m=.085, g=.06, lift=.22))
    g = e.group(root, (0, -.10, 0))
    f = -G / 2
    alu = e.aluminium('body', tones=('#B8C3CD', '#F0F4F8'), rug=.22)
    pol = e.aluminium('polished', '#EEF3F7', rug=.08, brushed=False)
    e.sweep('body', W, H, .22, e.plate_profile(G, .10), g, alu)
    e.silhouette('highlight', [e.round_corners([(-.46, H - .04), (.52, H - .04), (.42, H + .16), (-.36, H + .16)], [.02, .02, .07, .07], 6)], .32, .04, g, alu)
    skin = e.solid('skin', None, rug=.42, varnish=.35, grad=[(0, '#0E1C2A'), (1, '#24384A')])
    e.silhouette('skin', [e.box(-W / 2 + .05, .20, W / 2 - .05, .80, .05)], .03, .010, g, skin).location.y = f - .004
    # Lens
    o = ob.toward_front(g, (.06, f, .54))
    black = e.solid('black', '#0C1620', rug=.25, varnish=.8)
    e.lathe('hoop1', [(.02, 0), (.60, 0), (.60, .05), (.575, .08), (.02, .08)], o, pol, closed=False)
    e.lathe('tube', [(.52, .07), (.53, .09), (.53, .24), (.505, .27), (.43, .27), (.40, .20), (.40, .07)], o, e.chrome('tube', '#C4CFD9', rug=.18, aniso=.7, axis='Z'))
    for k in range(3):
        e.hoop('flute', .532, .12 + k * .045, .010, .010, o, black)
    e.lathe('cone', [(.425, .262), (.33, .16), (.33, .10), (.42, .10)], o, black)
    e.hoop('light_ring', .415, .262, .014, .012, o, e.glowing('ring', '#D8FFFF', '#42F0FF', '#0AA6D6', seen=1.0, cast=4))
    lens, nt, p = e.new('lens')
    tc = nt.nodes.new('ShaderNodeTexCoord')
    s = nt.nodes.new('ShaderNodeSeparateXYZ')
    nt.links.new(tc.outputs['Object'], s.inputs[0])
    M = lambda op, a, b=0: e._mattes(nt, op, a, b)
    r = M('DIVIDE', M('SQRT', M('ADD', M('MULTIPLY', s.outputs['X'], s.outputs['X']), M('MULTIPLY', s.outputs['Y'], s.outputs['Y']))), .33)
    ra = e._ramp(nt, [(0, '#020812'), (.30, '#04142C'), (.52, '#0A3C98'), (.72, '#5C30C0'), (.88, '#1CA8E0'), (1, '#0A2440')])
    nt.links.new(r, ra.inputs[0])
    nt.links.new(ra.outputs[0], p.inputs['Base Color'])
    nt.links.new(ra.outputs[0], p.inputs['Emission Color'])
    p.inputs['Emission Strength'].default_value = .35
    p.inputs['Roughness'].default_value = .02
    p.inputs['Coat Weight'].default_value = 1
    p.inputs['Coat Roughness'].default_value = .01
    e.lathe('lens', [(.33, .15)] + [(.33 * math.cos(a), .15 + .11 * math.sin(a)) for a in [math.pi / 2 * i / 14 for i in range(1, 14)]] + [(.004, .26)],
            o, lens, closed=False)
    # Flash, viewfinder, pilot and shutter button
    e.silhouette('flash_frame', [e.box(-.86, .87, -.40, 1.07, .05)], .04, .012, g, pol).location.y = f - .008
    e.silhouette('flash', [e.box(-.825, .90, -.435, 1.04, .03)], .03, .008, g, ob.lit('flash', [(0, '#FFFFFF'), (1, '#C8F0FF')], .55)).location.y = f - .024
    v = ob.toward_front(g, (.76, f, .97))
    e.lathe('viewfinder', [(.02, 0), (.085, 0), (.085, .03), (.06, .04), (.02, .035)], v, pol, n=64, closed=False)
    e.lathe('viewfinder2', [(.004, .034), (.055, .034), (.05, .045), (.004, .05)], v, black, n=48, closed=False)
    e.ball('pilot', .035, g, e.glowing('pilot', '#FFE0D0', '#FF6A3C', '#D02810', seen=1.0, cast=3), (.76, f - .01, .68))
    e.lathe('shutter', [(.02, H - .02), (.15, H - .02), (.15, H + .05), (.13, H + .07), (.02, H + .07)], e.group(g, (-.70, 0, 0)), pol, n=64, closed=False)
    e.lathe('wheel', [(.02, H - .02), (.17, H - .02), (.17, H + .07), (.155, H + .085), (.02, H + .085)], e.group(g, (.76, 0, 0)),
            e.solid('wheel', '#1C2C3A', rug=.3, varnish=.6), n=64, closed=False)
    return dict(photos=photos)


def music(root):
    """Aluminium headphones with cyan glass cups and amber gel cushions."""
    g = e.group(root, (0, 0, 0), (0, 0, -20))
    R, ZC, ZA = 1.0, .60, .98
    arc = [(R * math.cos(t), ZA + 1.06 * math.sin(t)) for t in [math.pi * (-.06 + 1.12 * i / 80) for i in range(81)]]
    alu = e.aluminium('arc', '#D8E0E8', rug=.13, brushed=False)
    pol = e.aluminium('polished', '#EEF3F7', rug=.07, brushed=False)
    ob.band('arc', arc, (.075, .10, .17, .20, .17, .10, .075), .042, g, alu)
    inside = [(x * .915, ZA + (z - ZA) * .915) for x, z in arc[18:63]]
    ob.band('padding', inside, (.05, .15, .175, .15, .05), .060, g, e.solid('padding', None, rug=.4, varnish=.4, grad=[(0, '#101E2C'), (1, '#2C4458')]))
    amber = ob.colored_glass('gel', '#FFC85C', '#FF8E14', '#E05C00', body=.62, light=.30, rim='#A04C00', shadow='#E0C8A8')
    cyan = e.glass('cup', color=[(0, '#A8F4FF'), (1, '#48C8F8')], rug=.02, body=.42, tint=[(0, '#4CE4FF'), (.5, '#0CA0E8'), (1, '#0070D0')],
                    light=[(0, .45), (.4, .10), (1, .04)], light_color='#62E4FF', shadow='#B0D8EC', varnish=1, rim=('#004C98', .8))
    black = e.solid('black', '#14222E', rug=.4, varnish=.4)
    for s in (-1, 1):
        # Tilted cup: a bit more closed at the bottom, as worn on a head
        c = e.group(g, (s * (R + .02), 0, ZC), (0, s * 90 - s * 7, 0))
        e.lathe('shell', [(.02, -.04), (.50, -.04), (.545, .0), (.555, .06), (.52, .14), (.44, .17), (.02, .17)], c, alu, closed=False)
        e.hoop('surround', .435, .165, .030, .030, c, pol)
        e.lathe('cupola', [(.415, .15)] + [(.415 * math.cos(a), .15 + .13 * math.sin(a)) for a in [math.pi / 2 * i / 16 for i in range(1, 16)]] + [(.004, .28)],
                c, cyan, closed=False)
        e.hoop('light', .20, .272, .014, .010, c, e.glowing('light', '#FFFFFF', '#C8FBFF', '#42F0FF', seen=1.0, cast=3))
        e.lathe('cushion', [(.405 + .125 * math.copysign(abs(math.cos(t)) ** .75, math.cos(t)), -.14 + .125 * math.copysign(abs(math.sin(t)) ** .75, math.sin(t)))
                                for t in [2 * math.pi * i / 30 for i in range(30)]], c, amber)
        e.lathe('mesh_piece', [(.02, -.175), (.29, -.165), (.33, -.13), (.33, -.04), (.02, -.04)], c, black, closed=False)
        # Fork
        for y in (-1, 1):
            e.capsule('fork', [(s * R, y * .05, 1.02), (s * (R + .11), y * .30, .98), (s * (R + .10), y * .52, .74), (s * (R + .07), y * .565, .60)], .036, g, pol)
    return {}


def videos(root):
    """Smoked glass clapperboard with the arm open and pearl stripes."""
    g = e.group(root, (0, 0, 0), (-9, 0, 0))
    W, H, A = 2.30, 1.36, .30
    vid = e.solid('slate', None, rug=.08, varnish=1, grad=[(0, '#123A5C'), (.4, '#0C2238'), (1, '#081626')], emission='#0A4C80', strength=.08)
    rim = e.glass('rim', color='#9CD8FF', rug=.04, body=.50, tint=[(0, '#3CA0F0'), (1, '#1C5CC8')], light=[(0, .45), (.3, .12), (1, .08)],
                     light_color='#4CB8FF', shadow='#A8C8E4', varnish=1)
    e.extrude('rim', e.round_corners([(-W / 2, 0), (W / 2, 0), (W / 2, H), (-W / 2, H)], [.12, .12, .04, .04]), .16, .05, g, rim).location.y = .03
    pz = e.extrude('slate', e.round_corners([(-W / 2 + .06, .06), (W / 2 - .06, .06), (W / 2 - .06, H), (-W / 2 + .06, H)], [.08, .08, .02, .02]), .13, .025, g, vid)
    pearl = e.solid('pearl', '#FFFFFF', rug=.18, varnish=1, emission='#F0FAFF', strength=.22)
    dark = e.solid('dark', None, rug=.12, varnish=1, grad=[(0, '#0A1A2C'), (1, '#1C3854')])

    def arm(p, z0, direction):
        e.extrude('arm', e.box(-W / 2, z0, W / 2, z0 + A, .05), .20, .035, p, dark)
        step, an, inc = .46, .23, .20 * direction
        x = -W / 2 - .30
        while x < W / 2 + .3:
            q = [(x, z0 + .012), (x + an, z0 + .012), (x + an + inc, z0 + A - .012), (x + inc, z0 + A - .012)]
            lim = W / 2 - .02
            if q[0][0] < lim and q[1][0] > -lim:
                # Trim the ends keeping the diagonal
                pts = []
                for i in range(4):
                    a, b = q[i], q[(i + 1) % 4]
                    for k in range(12):
                        t = k / 12
                        pts.append((min(lim, max(-lim, a[0] + (b[0] - a[0]) * t)), a[1] + (b[1] - a[1]) * t))
                lim2 = []
                for pt in pts:
                    if not lim2 or math.dist(pt, lim2[-1]) > 1e-4:
                        lim2.append(pt)
                if max(p_[0] for p_ in lim2) - min(p_[0] for p_ in lim2) > .05:
                    e.silhouette('stripe', [lim2], .215, .008, p, pearl)
            x += step
    arm(g, H - .02, 1)
    b = e.group(g, (-W / 2 + .10, 0, H + A + .0), (0, -17, 0))
    b2 = e.group(b, (W / 2 - .10, 0, 0))
    arm(b2, .0, -1)
    pol = e.aluminium('polished', '#EEF3F7', rug=.08, brushed=False)
    e.silhouette('hinge', [e.round_corners([(-W / 2 - .03, H - .02), (-W / 2 + .30, H - .02), (-W / 2 + .22, H + A + .16), (-W / 2 + .02, H + A + .16)], [.04, .06, .08, .08])],
              .26, .025, g, pol)
    for z in (H + .10, H + A + .02):
        t = ob.toward_front(g, (-W / 2 + .12, -.13, z))
        e.lathe('screw', [(.004, 0), (.055, 0), (.055, .02), (.035, .04), (.004, .042)], t, e.aluminium('screw', '#8796A4', rug=.15, brushed=False), n=40, closed=False)
    # Chalk boxes and labels
    f = -.07
    chalk = e.solid('chalk', '#DCEBF6', rug=.5, emission='#DCEBF6', strength=.45)
    for q in ((-1.0, .86, 1.0, .872), (-1.0, .42, 1.0, .432), (-.30, .42, -.288, .86), (.36, .42, .372, .86)):
        e.extrude('stripe_mark', [(q[0], q[1]), (q[2], q[1]), (q[2], q[3] + .008), (q[0], q[3] + .008)], .008, .001, g, chalk).location.y = f
    import subprocess
    font = subprocess.run(['fc-match', '-f', '%{file}', 'Source Sans 3:bold'], capture_output=True, text=True).stdout
    for t, x, z, a in (('24', -.65, .64, .44), ('7', .035, .64, .44), ('3', .69, .64, .44)):
        e.label('digit', t, a, .014, .002, g, chalk, font).location = (x, f, z)
    for z, w, col in ((1.06, 1.30, '#42F0FF'), (.21, .90, '#FFC84C')):
        e.silhouette('chalk', [e.box(-1.0, z, -1.0 + w, z + .085, .04)], .016, .004, g, e.solid('chalk2', col, rug=.4, emission=col, strength=.6)).location.y = f
    return dict(slate=pz, sizes=(W / 2 - .08, .08, H - .03))


def desktop(root):
    """Widescreen monitor with our desktop: bar, sunny horizon and dock."""
    W, H, Z = 2.36, 1.48, .42
    alu = e.aluminium('monitor', tones=('#B4C0CB', '#EEF3F7'), rug=.22)
    pol = e.chrome('stand', '#D4DEE6', rug=.16, aniso=.6, axis='Z')
    p = e.lathe('stand', [(.02, 0), (.60, 0), (.64, .02), (.61, .05), (.02, .075)], root, pol, closed=False)
    p.scale.y = .66
    e.silhouette('neck', [e.round_corners([(-.19, .04), (.19, .04), (.13, Z + .20), (-.13, Z + .20)], [.02] * 4, 3)], .10, .035, root, alu).location.y = .10
    g = e.group(root, (0, 0, Z), (-5, 0, 0))
    e.sweep('box', W, H, .13, e.plate_profile(.14, .05), g, alu)
    frame = e.sweep('frame', W - .08, H - .08, .095, e.plate_profile(.02, .008), g, e.solid('frame', '#0B1722', rug=.10, varnish=1), z0=.04)
    frame.location.y = -.072
    x, z0, z1 = W / 2 - .12, .12, H - .12
    fr = [frame] + ob.horizon(g, -x, z0, x, z1, -.086)
    y = -.114
    bar = e.solid('bar', '#F0FAFF', rug=.2, varnish=1, emission='#E4F6FF', strength=.65)
    b = e.silhouette('bar', [e.box(-x + .03, z1 - .115, x - .03, z1 - .03, .040)], .008, .002, g, bar)
    b.location.y = y
    d = e.silhouette('dock', [e.box(-.50, z0 + .05, .50, z0 + .25, .098)], .010, .003, g, bar)
    d.location.y = y
    fr += [b, d]
    for i, col in enumerate(('#0A84F0', '#12263A', '#FFB01E', '#18C89C', '#F04C3C')):
        cx = -.36 + i * .18
        o = e.silhouette('icon', [e.box(cx - .062, z0 + .088, cx + .062, z0 + .212, .032)], .012, .004, g, e.solid('icon', col, rug=.2, varnish=1, emission=col, strength=.45))
        o.location.y = y - .010
        fr.append(o)
    b = e.silhouette('button', [e.disc(-x + .10, z1 - .072, .026, 24)], .008, .002, g, e.solid('button', '#0A84F0', emission='#0A84F0', strength=.6))
    b.location.y = y - .008
    fr.append(b)
    glass = e.group(g)
    return dict(monitor=(glass, fr, x, z0, z1), opaque=True)


def build(root, which):
    p = globals()[which](root)
    e.rest_on(root)
    return p


def finish(p):
    for f in p.get('photos', []):
        ob.photo_shine(f, 4)
    if 'arrow' in p:
        e.reflection(p['arrow'], [(-.24, .30), (.24, .30), (.24, 1.70), (-.24, 1.70)], -.25, 6,
                  lambda u, v: min(1, max(0, (.42 - u) / .05)) * (.35 + .65 * v), color='#E8FFF4')
    if 'slate' in p:
        x, z0, z1 = p['sizes']
        e.reflection(p['slate'], [(-x, z0), (x, z0), (x, z1), (-x, z1)], -.065, 4.5,
                  lambda u, v: min(1, max(0, (v - .12 - .95 * u) / .02)) * (.20 + .80 * v ** 2), color='#C9F0FF')
    if 'monitor' in p:
        g, fr, x, z0, z1 = p['monitor']
        for o in fr:
            for l in ('key_light', 'fill_depth', 'outline'):
                e.unlit(l, o)
        e.reflection(g, [(-x, z0), (x, z0), (x, z1), (-x, z1)], -.11, 5,
                  lambda u, v: min(1, max(0, (v - .10 - 1.05 * u) / .02)) * (.15 + .85 * v ** 2), color='#D4F2FF')
