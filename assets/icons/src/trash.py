# SPDX-License-Identifier: GPL-3.0-or-later
"""Trash: conical bin of fluted glass, thick mouth and base, polished hoops."""
import math
import studio as e
from mathutils import Vector, noise
import bmesh

HEIGHT, R0, R1 = 2.10, .60, .86
WALL = .05
FLUTES = 18


def radius_(z):
    return R0 + (R1 - R0) * (z / HEIGHT) ** .92


def ball(name, pos, r, seed, root, mat):
    """Crumpled sheet: cell-shaped creases and flat faces."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=4, radius=1)
    for v in bm.verts:
        p = v.co.normalized()
        d = noise.voronoi(p * 1.3 + Vector((seed * 7.1, seed * 3.3, 0)))[0]
        t = noise.noise(p * 3.2 + Vector((0, seed * 2.7, 0)))
        v.co = p * r * (.82 + .40 * (d[1] - d[0]) + .06 * t)
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(20), verts=bm.verts, edges=bm.edges)
    o = e._mesh(name, bm, root, mat, smooth=False, weigh=False)
    o.location = pos
    return o


def build(root, fills=True):
    polished = e.aluminium('steel', rug=.17, grain=(.4, .4, 70), tones=('#76828E', '#B4C0CB'))
    v = e.glass('bin', '#F6FCFF', rug=.03, tint='#86BFE4', varnish=1, shadow='#F2FAFF',
                 body=lambda nt: e.flutes(nt, FLUTES, .36, HEIGHT - .30, .04, .30),
                 light=[(0, .22), (.10, .08), (.2, 0)], light_color='#9FE6FF', rim=('#1F6299', .95))
    thick = e.glass('thick', '#E2F5FF', rug=.03, body=.07, tint='#8CCBEE', varnish=1, rim=('#256A9E', .80))
    # Bin: outer wall upwards, lip, inner wall and solid bottom
    zs = [.05 + (HEIGHT - .10) * i / 40 for i in range(41)]
    ext = [(radius_(z), z) for z in zs]
    inter = [(radius_(z) - WALL, z) for z in reversed(zs) if z > .26]
    back = [(R0 * .55, .22), (.02, .21)]
    per = [(.02, .03), (R0 - .08, .03)] + e.arc(R0 - .05, .08, .05, -80, -5, 6) + ext[1:] + inter + back
    e.lathe('bin', per, root, v, closed=False)
    # Mouth: thick glass roll
    e.hoop('mouth', R1 - .012, HEIGHT - .01, .062, .062, root, thick)
    e.hoop('top_hoop', radius_(HEIGHT - .17) + .012, HEIGHT - .17, .034, .080, root, polished)
    e.hoop('bottom_hoop', radius_(.25) + .012, .25, .030, .055, root, polished)
    e.hoop('base', R0 - .005, .075, .060, .075, root, polished)
    if fills:
        pa = e.crumpled_paper('paper', deep='#8199AE')
        for i, (x, y, z, r, s) in enumerate([(-.20, -.10, .66, .42, 1), (.26, .02, .92, .42, 2),
                                             (-.14, .06, 1.30, .43, 5)]):
            ball(f'bola{i}', (x, y, z), r, s, root, pa)
    return {}


def finish(p):
    e.strip(-72, .85, 7, 1.5, 9)
    e.strip(-104, .30, 7, 1.5, 5)
    e.strip(98, .55, 7, 1.5, 6, color='#CFEFFF')
