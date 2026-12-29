# SPDX-License-Identifier: GPL-3.0-or-later
"""Solid objects living in folders and files: photos, discs, filmstrip, notes, pencils,
cottage, monitor. All face -Y and hang from whatever parent is given."""
import math
import bmesh
import bpy
import numpy as np
from mathutils import Vector
import studio as e


# ------------------------------------------------------------ tools

def sculpture(name, strokes, parent, mat, voxel=.014, flatten=1.0):
    """Merge strokes [(points, radii)] into a single glass body, with no seams inside."""
    # One template sphere repeated along each stroke
    t = bmesh.new()
    bmesh.ops.create_uvsphere(t, u_segments=20, v_segments=12, radius=1)
    t.verts.ensure_lookup_table()
    base = np.array([v.co for v in t.verts])
    faces = [[v.index for v in f.verts] for f in t.faces]
    t.free()
    V, F = [], []
    for pts, rad in strokes:
        P = np.array(pts, float)
        L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
        n = max(2, int(L[-1] / (min(rad) * .22)))
        for s in np.linspace(0, L[-1], n + 1):
            c = np.array([np.interp(s, L, P[:, k]) for k in range(3)])
            r = np.interp(s, np.linspace(0, L[-1], len(rad)), rad)
            k0 = len(V) * len(base)
            V.append(base * r * (1, flatten, 1) + c)
            F += [[k0 + i for i in f] for f in faces]
    me = bpy.data.meshes.new('tmp')
    me.from_pydata(np.concatenate(V).tolist(), [], F)
    bm = bmesh.new()
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)
    return _remesh(name, bm, parent, mat, voxel)


def _remesh(name, bm, parent, mat, voxel):
    o = e._mesh(name, bm, parent, mat, weigh=False)
    k = o.modifiers.new('merge', 'REMESH')
    k.mode, k.voxel_size, k.use_smooth_shade = 'VOXEL', voxel, True
    q = o.modifiers.new('smooth_mod', 'SMOOTH')
    q.factor, q.iterations = .5, 14
    return o


def curve(pts, n=60):
    """Catmull-Rom through the given points."""
    P = np.array([pts[0]] + list(pts) + [pts[-1]], float)
    out = []
    m = len(P) - 3
    for i in range(m):
        a, b, c, d = P[i:i + 4]
        for t in np.linspace(0, 1, n // m + 1)[(0 if i == 0 else 1):]:
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out)


def axis(parent, start, toward):
    """Group whose +Z goes from one point to another: to rest pencils and pens."""
    g = e.group(parent, start)
    g.rotation_euler = (Vector(toward) - Vector(start)).to_track_quat('Z', 'Y').to_euler()
    return g


def colored_glass(name, pale, half, deep, body=.45, light=.35, rim=None, shadow='#C4C8CE'):
    """Solid coloured glass for sculptural pieces; casts a tinted shadow."""
    return e.glass(name, color=[(0, pale), (.5, half), (1, pale)], rug=.03, body=body,
                    tint=[(0, pale), (.45, half), (1, deep)], light=[(0, light), (.4, light * .35), (1, light * .12)],
                    light_color=pale, shadow=shadow, varnish=1, rim=(rim or deep, .75))


# ------------------------------------------------------------ photographs

LANDSCAPES = {
    'day': dict(sky=['#D8FAFF', '#5CD0FF', '#0A84E8'], sun='#FFE45C', mountain='#2C78C4', mountain2='#F4FCFF',
                water=['#12B8D8', '#7CF4F0'], hill=['#1E9E4C', '#8CE65C']),
    'dusk': dict(sky=['#FFE9A0', '#FF9E5C', '#C24E9A'], sun='#FFF6B0', mountain='#7A3488', mountain2='#FFC0A8',
                  water=['#E8705C', '#FFD98C'], hill=['#4A2A6C', '#8C4A8C'])}


def photo(parent, w, h, landscape='day', foot=.24, m=.09, g=.07, lift=0):
    """Developed print: thick white frame and layered landscape under varnish. Origin bottom centre."""
    p = LANDSCAPES[landscape]
    x0, x1, z0, z1 = -w / 2 + m, w / 2 - m, foot, h - m
    frame = e.silhouette('photo', [e.box(-w / 2, 0, w / 2, h, .045), e.box(x0, z0, x1, z1, .012, 3)], g, .016, parent,
                      e.solid('frame', None, rug=.35, varnish=.5, emission='#FFFFFF', strength=.07,
                               grad=[(0, '#E8EEF3'), (1, '#FFFFFF')]))
    e.silhouette('photo_back', [e.box(-w / 2 + .02, .02, w / 2 - .02, h - .02, .03)], .012, .003, parent,
              e.solid('photo_back', '#C4D2DD', rug=.7)).location.y = g / 2 + .004
    f = .004
    W, H = x1 - x0, z1 - z0

    def layer(n, pts, y, grad, fz=.45):
        # lift: raises the horizon when the foot of the photo is covered
        pts = [(u, v if v in (0, 1) else lift + v * (1 - lift)) for u, v in pts]
        c = [(min(x1, max(x0, x0 + u * W)), min(z1, max(z0, z0 + v * H))) for u, v in pts]
        m_ = e.solid(n, None, rug=.12, varnish=1, grad=grad)
        nt = m_.node_tree
        b = nt.nodes['Principled BSDF']
        nt.links.new(b.inputs['Base Color'].links[0].from_socket, b.inputs['Emission Color'])
        b.inputs['Emission Strength'].default_value = fz
        e.silhouette(n, [c], .008, .001, parent, m_).location.y = y
    c = p['sky']
    layer('sky', [(0, 0), (1, 0), (1, 1), (0, 1)], f, [(.25, c[0]), (.55, c[1]), (1, c[2])])
    sx, sz, sr = x0 + W * .74, z0 + H * .76, W * .105
    s = e.silhouette('sun', [e.disc(sx, sz, sr)], .010, .002, parent, e.solid('sun', p['sun'], emission=p['sun'], strength=.9))
    s.location.y = f - .006
    swell = lambda a, b0, k, ph: [(i / 24, b0 + a * math.sin(i / 24 * k + ph)) for i in range(25)]
    layer('mountain2', [(0, .2), (1, .2), (1, .46), (.84, .60), (.66, .42), (0, .44)], f - .010, [(.30, p['mountain']), (.60, p['mountain']), (.85, p['mountain2'])])
    layer('mountain', [(0, .2), (.72, .2), (.72, .36), (.36, .70), (.20, .54), (0, .66)], f - .016,
         [(.30, p['mountain']), (.62, p['mountain']), (.80, p['mountain2'])])
    layer('water', [(0, 0), (1, 0), (1, .37), (0, .37)], f - .022, [(0, p['water'][0]), (1, p['water'][1])])
    layer('hill', [(0, 0), (1, 0)] + [(u, max(.02, v)) for u, v in swell(.15, .17, 3.3, 1.35)][::-1], f - .028,
         [(0, p['hill'][0]), (1, p['hill'][1])])
    frame['window'] = (x0, z0, x1, z1)
    return frame


def photo_shine(frame, strength=5):
    """Glass: diagonal specular sweep over the photo window."""
    x0, z0, x1, z1 = frame['window']
    w = x1 - x0

    def b(u, v):
        t = u - .55 * v
        return .9 * min(1, max(0, (.26 - t) / .02)) * (.25 + .75 * v) if t > -.02 or v > .3 else .25 * v
    e.reflection(frame, [(x0, z0), (x1, z0), (x1, z1), (x0, z1)], -.02, strength, b, color='#F2FBFF')


# ------------------------------------------------------------ compact disc

def cd(parent, R):
    """Iridescent disc: opposite colour fans on turned metal. Centre at the origin."""
    m = e.chrome('cd', '#E4EAF0', rug=.18, aniso=.8)
    nt = m.node_tree
    p = nt.nodes['Principled BSDF']
    tc = nt.nodes.new('ShaderNodeTexCoord')
    s = nt.nodes.new('ShaderNodeSeparateXYZ')
    nt.links.new(tc.outputs['Object'], s.inputs[0])
    M = lambda op, a, b=0: e._mattes(nt, op, a, b)
    ang = M('ARCTAN2', s.outputs['Z'], s.outputs['X'])
    rad = M('SQRT', M('ADD', M('MULTIPLY', s.outputs['X'], s.outputs['X']), M('MULTIPLY', s.outputs['Z'], s.outputs['Z'])))
    # Two fans per turn; the radius shifts the colour a little, like real diffraction
    t = M('FRACT', M('ADD', M('DIVIDE', ang, math.pi), M('ADD', 1.06, M('MULTIPLY', rad, .10 / R))))
    r = e._ramp(nt, [(0, '#DCE4EC'), (.10, '#F4F8FB'), (.20, '#FF7CA8'), (.29, '#FFC25C'), (.38, '#D8F26A'),
                      (.47, '#5CEBB0'), (.56, '#4CC4FF'), (.66, '#8C7CFF'), (.76, '#E8C4F4'), (.86, '#E4EAF0'), (1, '#DCE4EC')])
    nt.links.new(t, r.inputs[0])
    nt.links.new(r.outputs[0], p.inputs['Base Color'])
    nt.links.new(r.outputs[0], p.inputs['Emission Color'])
    p.inputs['Emission Strength'].default_value = .22
    p.inputs['Metallic'].default_value = .85
    p.inputs['Coat Weight'].default_value = 1
    d = e.silhouette('cd', [e.disc(0, 0, R, 160), e.disc(0, 0, R * .34, 96)], .035, .012, parent, m)
    hoop = e.solid('disc_hoop', '#EAF2F8', rug=.12, varnish=1, emission='#DCEEFA', strength=.12)
    e.silhouette('center', [e.disc(0, 0, R * .345, 96), e.disc(0, 0, R * .13, 64)], .026, .008, parent, hoop)
    a = e.hoop('bead', R * .34, 0, .012, .012, parent, e.aluminium('bead', '#B4C2CE', rug=.12, brushed=False))
    a.rotation_euler.x, a.location.y = math.pi / 2, -.016
    return d


# ------------------------------------------------------------ notes

def quaver(parent, k, mat):
    """Single note with a flag, ~1.25·k tall. Origin at the centre of the head."""
    head = [((-.085 * k, 0, -.035 * k), (.085 * k, 0, .035 * k)), (.180 * k, .180 * k)]
    x = .235 * k
    stick = [((x, 0, .05 * k), (x, 0, 1.06 * k)), (.058 * k, .058 * k)]
    fl = [tuple(q) for q in curve([(x, 0, 1.06 * k), (x + .09 * k, 0, .80 * k), (x + .38 * k, 0, .60 * k), (x + .34 * k, 0, .26 * k)], 24)]
    flag = [fl, (.060 * k, .095 * k, .075 * k, .030 * k)]
    return sculpture('quaver', [head, stick, flag], parent, mat, voxel=.015 * k, flatten=.95)


def pair(parent, k, mat):
    """Two quavers joined by a beam."""
    t = []
    for cx, cz in ((-.42, 0), (.30, .12)):
        t.append([((cx - .10) * k, 0, (cz - .035) * k), ((cx + .10) * k, 0, (cz + .035) * k)])
        t.append([((cx + .19) * k, 0, (cz + .04) * k), ((cx + .19) * k, 0, (cz + .86) * k)])
    r = [(.145 * k,) * 2, (.052 * k,) * 2] * 2
    tr = list(zip(t, r))
    for dz in (0, -.028, -.056, -.084, -.112, -.14):
        tr.append(([(-.23 * k, 0, (.88 + dz) * k), (.49 * k, 0, (1.0 + dz) * k)], (.064 * k,) * 2))
    return sculpture('pair', tr, parent, mat, voxel=.014 * k, flatten=.95)


# ------------------------------------------------------------ filmstrip

def filmstrip(parent, path, width, width_axis, colors, step=.17):
    """Strip with real perforations following a 3D path (points on the plane ⟂ to width_axis)."""
    P = curve(path, 160)
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    at_ = lambda s: np.array([np.interp(s, d, P[:, k]) for k in range(3)])
    A = np.array(width_axis, float)
    n = int(d[-1] / step)
    vs = [-width / 2, -width / 2 + .045, -width / 2 + .125, -width / 2 + .165]
    vs += [-v for v in reversed(vs)]
    ss = sorted({round((i + f) * step, 5) for i in range(n) for f in (0, .28, .5, .72)} | {round(n * step, 5)})
    bm = bmesh.new()
    col = bm.loops.layers.float_color.new('photo')
    g = [[bm.verts.new(at_(s) + A * v) for v in vs] for s in ss]
    for i in range(len(ss) - 1):
        m = (ss[i] + ss[i + 1]) / 2
        k, fr = int(m / step), (m / step) % 1
        for j in range(7):
            if j in (1, 5) and .28 < fr < .72:
                continue
            f = bm.faces.new((g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j]))
            q = k % 4
            if j == 3 and not (q == 0 and fr < .28) and not (q == 3 and fr > .72):
                f.material_index = 1
                a, b = (np.array(e.lin(c)) for c in colors[(k // 4) % len(colors)])
                for l in f.loops:
                    s = ss[i] if l.vert in g[i] else ss[i + 1]
                    t = min(1, max(0, ((s / step) % 4 if s < ss[-1] or 1 else 4) / 4))
                    if l.vert in g[i + 1] and (s / step) % 4 < 1e-3:
                        t = 1
                    l[col] = tuple(a * (1 - t) + b * t)
    film = e.solid('filmstrip', '#101722', rug=.16, varnish=1)
    o = e._mesh('filmstrip', bm, parent, film, weigh=False)
    im, nt, p = e.new('film_frame')
    at = nt.nodes.new('ShaderNodeAttribute')
    at.attribute_name = 'photo'
    for env in ('Base Color', 'Emission Color'):
        nt.links.new(at.outputs['Color'], p.inputs[env])
    p.inputs['Emission Strength'].default_value = .55
    p.inputs['Roughness'].default_value = .12
    p.inputs['Coat Weight'].default_value = 1
    o.data.materials.append(im)
    s = o.modifiers.new('thick', 'SOLIDIFY')
    s.thickness, s.offset = .022, 0
    return o


def play(parent, k, mat):
    """Thick glass triangle with a wide bevel and polished face."""
    c = e.round_corners([(-.42 * k, -.54 * k), (.58 * k, 0), (-.42 * k, .54 * k)], [.13 * k] * 3, 12)
    return e.silhouette('play', [c], .30 * k, .095 * k, parent, mat)


def play_shine(o, k, strength=7):
    e.reflection(o, [(-.36 * k, -.42 * k), (.44 * k, -.42 * k), (.44 * k, .42 * k), (-.36 * k, .42 * k)], -.15 * k, strength,
              lambda u, v: min(1, max(0, (v - .42 - .16 * u) / .03)) * (.25 + .75 * v), color='#EEF0FF')


# ------------------------------------------------------------ writing

def pencil(parent, L=2.1, r=.095, color=('#FFD84C', '#FFB01E')):
    """Lacquered pencil: lead at the origin, eraser at +Z."""
    lacquer = e.solid('lacquer', None, rug=.2, varnish=1, grad=[(0, color[1]), (1, color[0])], )
    c = .34
    e.lathe('lead', [(.004, 0), (.024, .075)], parent, e.solid('lead', '#26323E', rug=.3), n=32, closed=False)
    e.lathe('wood', [(.024, .074), (r * .98, c)], parent, e.solid('wood', '#F2D2A0', rug=.6), n=48, closed=False)
    e.lathe('body', [(r * .97, c - .012), (r, c + .02), (r, L - .30)], parent, lacquer, n=48, closed=False)
    met = e.aluminium('ferrule', '#DCE4EB', rug=.12, brushed=False)
    e.lathe('ferrule', [(r * 1.03, L - .31), (r * 1.08, L - .29), (r * 1.08, L - .25), (r * 1.0, L - .235), (r * 1.08, L - .22),
                       (r * 1.08, L - .15), (r * 1.02, L - .13)], parent, met, n=48, closed=False)
    e.lathe('eraser', [(r * .98, L - .14), (r * .98, L - .05), (r * .85, L - .01), (r * .5, L)], parent,
            e.solid('eraser', '#FF8A8C', rug=.5), n=48, closed=False)


def pen(parent, L=2.0, r=.10):
    """Fountain pen in blue lacquer and metal: nib at the origin, cap at +Z."""
    lacquer = e.solid('lacquer', None, rug=.12, varnish=1, metal=.35, grad=[(0, '#0A3C9C'), (.5, '#1464D8'), (1, '#0A3C9C')])
    met = e.aluminium('metal', '#EEF3F7', rug=.08, brushed=False)
    gold = e.aluminium('gold', '#FFD27A', rug=.12, brushed=False)
    e.lathe('nib', [(.006, 0), (.030, .10), (.062, .25), (.058, .30)], parent, gold, n=40, closed=False)
    e.lathe('grip', [(.066, .28), (.080, .33), (.088, .52)], parent, e.solid('grip', '#0E1A2A', rug=.2, varnish=1), n=48, closed=False)
    e.lathe('ring1', [(.090, .51), (.104, .52), (.104, .57), (.092, .58)], parent, met, n=48, closed=False)
    e.lathe('body', [(.094, .575), (r, .70), (r * 1.02, 1.15)], parent, lacquer, n=48, closed=False)
    e.lathe('ring2', [(r * 1.0, 1.14), (r * 1.18, 1.15), (r * 1.18, 1.25), (r * 1.08, 1.26)], parent, met, n=48, closed=False)
    e.lathe('pen_cap', [(r * 1.10, 1.255), (r * 1.10, L - .25), (r * .95, L - .06), (r * .60, L)], parent, lacquer, n=48, closed=False)
    e.lathe('finial', [(r * .62, L - .01), (r * .62, L + .03), (r * .4, L + .05)], parent, met, n=40, closed=False)
    e.capsule('clip_piece', [(0, -r * 1.42, 1.34), (0, -r * 1.42, L - .16), (0, -r * .9, L - .07)], .022, parent, met)


# ------------------------------------------------------------ cottage and monitor

def cottage(parent, k=1.0):
    """House with volume: light walls, amber glass roof, lit window. Origin on the floor."""
    wall = e.solid('wall', None, rug=.45, varnish=.3, grad=[(0, '#E4ECF2'), (1, '#FFFFFF')], emission='#FFFFFF', strength=.06)
    R = e.round_corners
    c = lambda pts: [(x * k, z * k) for x, z in pts]
    e.silhouette('walls', [R(c([(-.42, 0), (.42, 0), (.42, .52), (0, .92), (-.42, .52)]), [.02 * k] * 5, 4)], .62 * k, .02 * k, parent, wall)
    roof = colored_glass('roofing', '#FFC45C', '#FF8A24', '#E0480C', body=.62, light=.30, rim='#A83000')
    e.silhouette('roofing', [R(c([(-.64, .40), (0, 1.03), (.64, .40), (.56, .31), (0, .85), (-.56, .31)]),
                           [.03 * k, .05 * k, .03 * k, .03 * k, .02 * k, .03 * k], 6)], .82 * k, .035 * k, parent, roof)
    e.silhouette('chimney', [e.box(.22 * k, .62 * k, .37 * k, 1.05 * k, .015 * k, 3)], .15 * k, .015 * k, parent, wall).location.y = .10 * k
    f = -.31 * k
    e.silhouette('door', [R(c([(-.13, 0), (.13, 0), (.13, .40), (-.13, .40)]), [.01 * k, .01 * k, .10 * k, .10 * k], 6)], .05 * k, .012 * k, parent,
              e.solid('door', None, rug=.2, varnish=1, grad=[(0, '#0A5CC0'), (1, '#1C9CF4')])).location.y = f
    e.capsule('knob', [(.07 * k, f - .04 * k, .19 * k), (.071 * k, f - .04 * k, .19 * k)], .022 * k, parent, e.aluminium('knob', '#FFE0A0', rug=.1, brushed=False))
    light = e.solid('light', '#FFE08A', rug=.2, varnish=1, emission='#FFD466', strength=.9)
    e.silhouette('eye', [e.disc(0, .60 * k, .085 * k, 40)], .03 * k, .008 * k, parent, light).location.y = f
    # Window on the visible side
    g = e.group(parent, (.42 * k, 0, 0), (0, 0, 90))
    e.silhouette('window', [e.box(-.13 * k, .16 * k, .13 * k, .40 * k, .015 * k, 3)], .03 * k, .006 * k, g, light)


def screen(parent, w, h, z0, y, swells=True):
    """Lit sky blue scene with two swells of light."""
    sky = e.solid('sky', '#14A4F2', rug=.15, varnish=1)
    nt = sky.node_tree
    p = nt.nodes['Principled BSDF']
    g = e.gradient(nt, [(0, '#C4F6FF'), (.28, '#62E4FF'), (.62, '#14A4F2'), (1, '#0064C8')])
    nt.links.new(g, p.inputs['Base Color'])
    nt.links.new(g, p.inputs['Emission Color'])
    p.inputs['Emission Strength'].default_value = .80
    s = e.sweep('screen', w, h, .03, [(0, 0), (0, -.004), (.004, -.006)], parent, sky, z0=z0)
    s.location.y = y
    front = [s]
    for i, (amp, base, col, fz) in enumerate(((.12, .40, '#8CF0FF', .40), (.09, .24, '#E6FDFF', .50))):
        arr = [(-w / 2 + .015 + (w - .03) * k / 40, z0 + h * (base + amp * math.sin(k / 40 * 4.4 + i * 1.9))) for k in range(41)]
        o = e.silhouette(f'ola{i}', [[(-w / 2 + .015, z0 + .015), (w / 2 - .015, z0 + .015)] + arr[::-1]], .003, .0005, parent,
                      e.solid(f'ola{i}', col, rug=.15, varnish=1, emission=col, strength=fz))
        o.location.y = y - .009 - i * .004
        front.append(o)
    return s, front


def monitor(parent, w=1.55, h=.98):
    """Widescreen monitor on a metal stand. Origin on the floor."""
    alu = e.aluminium('monitor', tones=('#B4C0CB', '#EEF3F7'), rug=.22)
    pol = e.aluminium('stand', '#E8EEF3', rug=.10, brushed=False)
    z = .30
    e.lathe('stand', [(.02, 0), (.36, 0), (.385, .02), (.36, .045), (.02, .06)], parent, pol, n=96, closed=False).scale.y = .62
    e.silhouette('neck', [e.round_corners([(-.10, .03), (.10, .03), (.075, z + .12), (-.075, z + .12)], [.01] * 4, 3)], .07, .02, parent, alu).location.y = .05
    g = e.group(parent, (0, 0, z), (-5, 0, 0))
    e.sweep('box', w, h, .09, e.plate_profile(.10, .035), g, alu)
    frame = e.sweep('frame', w - .06, h - .06, .065, e.plate_profile(.02, .008), g, e.solid('frame', '#0B1722', rug=.12, varnish=1), z0=.03)
    frame.location.y = -.052
    s, fr = screen(g, w - .18, h - .18, .09, -.062)
    e.silhouette('dock', [e.box(-.32, .14, .32, .235, .046)], .012, .004, g, e.opal('dock', edge='#8CD8FF', light=.55)).location.y = -.082
    return s, [frame] + fr, (w - .18, h - .18, .09)


def screen_shine(s, front, w, h, z0, strength=4):
    for o in front:
        for l in ('key_light', 'fill_depth', 'outline'):
            e.unlit(l, o)
    x = w / 2 - .02
    e.reflection(s, [(-x, z0 + .02), (x, z0 + .02), (x, z0 + h - .02), (-x, z0 + h - .02)], -.02, strength,
              lambda u, v: min(1, max(0, (v - .15 - .85 * u) / .025)) * (.15 + .85 * v ** 2), color='#BDEBFF')


# ------------------------------------------------------------ pieces of the free-standing objects

def spot(parent, pos, color, watts, r=.12):
    """Small coloured light: the glow an object leaves on its neighbours."""
    l = bpy.data.lights.new('spot', 'POINT')
    l.energy, l.color, l.shadow_soft_size = watts, e.lin(color)[:3], r
    o = bpy.data.objects.new('spot', l)
    o.parent, o.location = parent, pos
    o.visible_camera = o.visible_glossy = o.visible_transmission = False
    bpy.context.collection.objects.link(o)


def toward_front(parent, pos):
    """Group whose +Z faces the camera: to turn lenses and buttons."""
    return e.group(parent, pos, (90, 0, 0))


def band(name, pts, widths, thick, parent, mat, n=28):
    """Thick ribbon with an oval section following a curve on the XZ plane; width runs along Y."""
    P = np.array(pts, float)
    T = np.gradient(P, axis=0)
    T /= np.linalg.norm(T, axis=1)[:, None]
    N = np.stack([-T[:, 1], T[:, 0]], 1)
    b = np.interp(np.linspace(0, 1, len(P)), np.linspace(0, 1, len(widths)), widths)
    bm = bmesh.new()
    g = []
    for p, m, w in zip(P, N, b):
        row = []
        for i in range(n):
            t = 2 * math.pi * i / n
            c, s = math.cos(t), math.sin(t)
            r = thick * math.copysign(abs(c) ** .6, c)
            row.append(bm.verts.new((p[0] + m[0] * r, w * math.copysign(abs(s) ** .6, s), p[1] + m[1] * r)))
        g.append(row)
    for a, c in zip(g, g[1:]):
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], c[(i + 1) % n], c[i]))
    bm.faces.new(g[0])
    bm.faces.new(g[-1][::-1])
    return e._mesh(name, bm, parent, mat)


def lit(name, grad, strength=.45, varnish=1):
    """Self-lit colour following a vertical gradient."""
    m = e.solid(name, None, rug=.12, varnish=varnish, grad=grad)
    nt = m.node_tree
    p = nt.nodes['Principled BSDF']
    nt.links.new(p.inputs['Base Color'].links[0].from_socket, p.inputs['Emission Color'])
    p.inputs['Emission Strength'].default_value = strength
    return m


def horizon(parent, x0, z0, x1, z1, y):
    """Sunny desktop wallpaper: sky, sun, clouds, lake and hill."""
    W, H = x1 - x0, z1 - z0
    pieces = []

    def layer(n, pts, dy, mat):
        o = e.silhouette(n, [[(x0 + u * W, z0 + v * H) for u, v in pts]], .004, .0006, parent, mat)
        o.location.y = y - dy
        pieces.append(o)
    wave = lambda a, b, k, f: [(1 - i / 40, b + a * math.sin((1 - i / 40) * k + f)) for i in range(41)]
    layer('sky', [(0, 0), (1, 0), (1, 1), (0, 1)], 0, lit('sky', [(.30, '#D6F8FF'), (.55, '#5CC8FF'), (1, '#0A78E0')], .75))
    sx, sz = x0 + W * .74, z0 + H * .60
    for r, col, f, dy in ((.17, '#BDF0FF', .75, .004), (.105, '#FFF0A0', 1.0, .007)):
        o = e.silhouette('sun', [e.disc(sx, sz, r * H * 1.05)], .003, .0005, parent, e.solid('sun', col, emission=col, strength=f))
        o.location.y = y - dy
        pieces.append(o)
    layer('far', [(0, 0), (1, 0)] + wave(.045, .40, 7.0, .6), .011, lit('far', [(0, '#6CC4E8'), (1, '#8CDCF4')], .6))
    layer('lago', [(0, 0), (1, 0), (1, .33), (0, .33)], .015, lit('lago', [(0, '#0FB0DC'), (1, '#9CF6FF')], .7))
    layer('hill2', [(0, 0), (1, 0)] + wave(.13, .22, 3.6, 3.6), .019, lit('hill2', [(0, '#1C9C50'), (1, '#6CD86C')], .55))
    layer('hill', [(0, 0), (1, 0)] + wave(.15, .19, 3.2, .9), .023, lit('hill', [(0, '#2CAC48'), (1, '#B4F06C')], .6))
    return pieces
