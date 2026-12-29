# SPDX-License-Identifier: GPL-3.0-or-later
"""Network: blue glass globe with raised emerald continents and lit nodes."""
import math
import os
import bmesh
import bpy
import numpy as np
import studio as e

R, R0 = 1.0, .90
LON, LAT = 5, 22            # centre of the view: Europe, Africa and the Atlantic
MAP = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'data', 'earth.png')


def globe(root):
    im = bpy.data.images.load(MAP)
    im.colorspace_settings.name = 'Non-Color'
    w, h = im.size
    px = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(px)
    t = px.reshape(h, w, 4)[..., 0]
    nu, nv = 512, 256
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new('uv')
    g = []
    for j in range(nv + 1):
        fi = math.pi * (j / nv - .5)
        row = []
        for i in range(nu + 1):
            la = 2 * math.pi * (i / nu - .5)
            height = float(t[min(h - 1, int(j / nv * h)), min(w - 1, int(i / nu * w))])
            r = R0 + .030 * height
            row.append(bm.verts.new((r * math.cos(fi) * math.sin(la), -r * math.cos(fi) * math.cos(la), r * math.sin(fi))))
        g.append(row)
    for j in range(nv):
        for i in range(nu):
            f = bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
            for l, (a, b) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))):
                l[uv].uv = (a / nu, b / nv)
    # Sea and land: one material, two glasses
    m, nt, p = e.new('globe')
    L = nt.links
    tx = nt.nodes.new('ShaderNodeTexImage')
    tx.image = im
    geo = nt.nodes.new('ShaderNodeNewGeometry')
    s = nt.nodes.new('ShaderNodeSeparateXYZ')
    L.new(geo.outputs['Position'], s.inputs[0])
    alt = e._mattes(nt, 'DIVIDE', s.outputs['Z'], 2 * R)
    sea = e._ramp(nt, [(.05, '#3CE0F4'), (.30, '#12A0EA'), (.62, '#0068CC'), (.95, '#0050B0')])
    tie = e._ramp(nt, [(.05, '#C8FFD8'), (.35, '#4CF0B0'), (.65, '#18C890'), (.95, '#0EA482')])
    for x in (sea, tie):
        L.new(alt, x.inputs[0])
    mx = nt.nodes.new('ShaderNodeMix')
    mx.data_type = 'RGBA'
    c = e._ramp(nt, [(.35, 0.0), (.65, 1.0)])
    L.new(tx.outputs['Color'], c.inputs[0])
    L.new(c.outputs[0], mx.inputs[0])
    L.new(sea.outputs[0], mx.inputs[6])
    L.new(tie.outputs[0], mx.inputs[7])
    L.new(mx.outputs[2], p.inputs['Base Color'])
    L.new(mx.outputs[2], p.inputs['Emission Color'])
    p.inputs['Emission Strength'].default_value = .16
    p.inputs['Roughness'].default_value = .28
    p.inputs['Coat Weight'].default_value = .8
    p.inputs['Coat Roughness'].default_value = .05
    return e._mesh('globe', bm, root, m, weigh=False)


def build(root):
    root.rotation_euler.z = 0
    g = e.group(root, (0, 0, R), (LAT - e.TILT, -14, 0))
    q = e.group(g, (0, 0, 0), (0, 0, -LON))
    globe(q)
    light = e.glowing('line', '#F0FFFF', '#A8F6FF', '#30C4F0', seen=.85, cast=1.5)
    r, f = .925, .0095
    for lat in (-30, 0, 30, 60):
        a = math.radians(lat)
        e.hoop('parallel', r * math.cos(a), r * math.sin(a), f, f, q, light)
    for lon in range(0, 180, 30):
        m = e.hoop('meridian', r, 0, f, f, q, light)
        m.rotation_euler = (math.pi / 2, 0, math.radians(lon))
    node = e.glowing('node', '#FFFFFF', '#E8FFFC', '#5CF0FF', seen=1.0, cast=8)
    for lat, lon in ((30, 0), (0, 30), (0, -30), (60, 30), (30, -60), (-30, 0), (30, 60)):
        a, b = math.radians(lat), math.radians(lon)
        e.ball('node', .050, q, node, (r * math.cos(a) * math.sin(b), -r * math.cos(a) * math.cos(b), r * math.sin(a)))
    vid = e.glass('atmosphere', color='#F0FBFF', rug=.01, ior=1.18, body=0, light=[(0, .26), (.16, .10), (.35, 0)],
                   light_color='#7CF0FF', shadow='#E8F8FF', varnish=0, rim=('#0A62B8', 1))
    v = e.ball('atmosphere', R, root, vid, (0, 0, R))
    e.rest_on(root)
    return dict(v=v)


def finish(p):
    for l in ('key_light', 'fill_depth', 'outline'):
        e.unlit(l, p['v'])

    def b(u, v):
        x, z = 2 * u - 1, 2 * v - 1
        d = math.hypot(x / .86, (z - .42) / .46)
        shore = min(1, max(0, (.91 - math.hypot(x, z)) / .05))
        return shore * min(1, max(0, (1 - d) / .06)) * (.06 + .94 * max(0, (z + .04) / .94) ** 1.6)
    e.sphere_reflection(p['v'], 16, b, color='#D0F4FF')
