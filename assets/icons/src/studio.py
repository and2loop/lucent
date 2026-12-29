# SPDX-License-Identifier: GPL-3.0-or-later
"""Shared studio for the 3D icons: camera, lights, environment, materials and geometry.

Convention: X to the right, Z up, the front faces -Y. Each icon hangs from a root that
is turned for the 3/4 view. Everything that affects the consistency of the set lives here.
"""
import math
import os
import bpy
import bmesh
import numpy as np
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Matrix, Vector

FOCAL = 90
TILT = 13        # degrees downwards
FILL = 0.87   # share of the canvas filled by the longest side
BASE = 0.075       # bottom margin: every icon rests on the same line
SHADOW_REACH, SHADOW_STRENGTH = .34, .85
TURN = -22         # 3/4 view: the right side shows

SKY_DEEP, SKY, SKY_LIGHT = '#0060C8', '#0094EA', '#62E4FF'


def lin(h, a=1.0):
    h = h.lstrip('#')
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c) + (a,)


# ---------------------------------------------------------------- scene

def prepare(size_=512, samples=96):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    c = s.cycles
    c.device, c.samples = 'CPU', samples
    c.use_adaptive_sampling, c.adaptive_threshold = True, .04
    c.use_denoising, c.denoiser = True, 'OPENIMAGEDENOISE'
    c.denoising_input_passes = 'RGB_ALBEDO_NORMAL'
    c.max_bounces, c.transmission_bounces, c.glossy_bounces = 16, 14, 8
    c.transparent_max_bounces = 24
    c.sample_clamp_indirect = 5
    s.render.resolution_x = s.render.resolution_y = size_
    s.render.image_settings.file_format = 'PNG'
    s.render.image_settings.color_mode = 'RGBA'
    s.render.image_settings.color_depth = '16'
    s.view_settings.view_transform = 'Khronos PBR Neutral'
    _environment(s)
    _lights()
    cam = bpy.data.objects.new('camera', bpy.data.cameras.new('camera'))
    cam.data.lens = FOCAL
    cam.rotation_euler = (math.radians(90 - TILT), 0, 0)
    bpy.context.collection.objects.link(cam)
    s.camera = cam
    _floor()
    root = bpy.data.objects.new('root', None)
    root.rotation_euler.z = math.radians(TURN)
    bpy.context.collection.objects.link(root)
    return root


def _environment(s):
    """Clean sky with a dark band at the horizon: gives polished metal its contrast."""
    w = s.world = bpy.data.worlds.new('studio')
    w.use_nodes = True
    nt = w.node_tree
    tc = nt.nodes.new('ShaderNodeTexCoord')
    xyz = nt.nodes.new('ShaderNodeSeparateXYZ')
    mr = nt.nodes.new('ShaderNodeMapRange')
    mr.inputs['From Min'].default_value = -1
    nt.links.new(tc.outputs['Generated'], xyz.inputs[0])
    nt.links.new(xyz.outputs['Z'], mr.inputs['Value'])
    r = _ramp(nt, [(0, (.62, .72, .82, 1)), (.40, (.80, .88, .95, 1)), (.475, (.10, .17, .27, 1)),
                    (.52, (.16, .27, .42, 1)), (.58, (.62, .80, .96, 1)), (.78, (.92, .97, 1, 1)),
                    (1, (.42, .70, 1, 1))])
    nt.links.new(mr.outputs[0], r.inputs[0])
    bg = nt.nodes['Background']
    nt.links.new(r.outputs[0], bg.inputs[0])
    bg.inputs[1].default_value = .75
    # Plain backdrop (black/white) seen only by the camera and by glass facing it almost head on:
    # the alpha comes from the difference. Rims, which refract a lot, still see the studio.
    a = math.radians(TILT)
    dot = nt.nodes.new('ShaderNodeVectorMath')
    dot.operation = 'DOT_PRODUCT'
    dot.inputs[1].default_value = (0, math.cos(a), -math.sin(a))
    nt.links.new(tc.outputs['Generated'], dot.inputs[0])
    f = nt.nodes.new('ShaderNodeMapRange')
    f.inputs['From Min'].default_value, f.inputs['From Max'].default_value = .86, .95
    nt.links.new(dot.outputs['Value'], f.inputs['Value'])
    lp = nt.nodes.new('ShaderNodeLightPath')
    vid = _mattes(nt, 'MULTIPLY', lp.outputs['Is Transmission Ray'], f.outputs[0])
    flat = nt.nodes.new('ShaderNodeBackground')
    flat.name = 'back'
    flat.inputs[0].default_value = (1, 1, 1, 1)
    mx = nt.nodes.new('ShaderNodeMixShader')
    nt.links.new(_mattes(nt, 'MAXIMUM', lp.outputs['Is Camera Ray'], vid), mx.inputs[0])
    nt.links.new(bg.outputs[0], mx.inputs[1])
    nt.links.new(flat.outputs[0], mx.inputs[2])
    nt.links.new(mx.outputs[0], nt.nodes['World Output'].inputs[0])


def _area_light(name, pos, aim, size_, watts, color):
    l = bpy.data.lights.new(name, 'AREA')
    l.shape, l.size, l.size_y = 'RECTANGLE', size_[0], size_[1]
    l.energy, l.color = watts, color
    o = bpy.data.objects.new(name, l)
    o.location = pos
    o.rotation_euler = (Vector(aim) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
    o.visible_camera = False
    bpy.context.collection.objects.link(o)
    return o


def _lights():
    _area_light('key_light', (-4.2, -4.2, 5.4), (0, 0, .8), (2.4, 3.4), 400, (1, .965, .91))
    _area_light('fill_depth', (5.2, -2.6, 2.4), (0, 0, .8), (1.1, 4.2), 130, (.70, .88, 1))
    _area_light('outline', (1.2, 4.6, 4.6), (0, 0, 1.0), (4.6, .9), 330, (.93, .98, 1))


def unlit(light, obj):
    """The light stops affecting that object (light linking in exclude mode)."""
    link = bpy.data.objects[light].light_linking
    c = link.receiver_collection
    if c is None:
        c = link.receiver_collection = bpy.data.collections.new(f'sin_{light}')
    c.objects.link(obj)
    for k in c.collection_objects:
        k.light_linking.link_state = 'EXCLUDE'


def _floor():
    bpy.ops.mesh.primitive_plane_add(size=30)
    o = bpy.context.object
    o.name = 'floor'
    o.is_shadow_catcher = True
    o.visible_glossy = o.visible_transmission = o.visible_diffuse = False
    m = bpy.data.materials.new('floor')
    m.use_nodes = True
    m.node_tree.nodes['Principled BSDF'].inputs['Specular IOR Level'].default_value = 0
    o.data.materials.append(m)


def frame_view(root, fill=FILL):
    """Move the camera so every silhouette fills the same and rests alike."""
    s, cam = bpy.context.scene, bpy.context.scene.camera
    dist = 7.0
    dg = bpy.context.evaluated_depsgraph_get()
    for _ in range(6):
        cam.location = Vector((0, 0, .9)) - cam.rotation_euler.to_matrix() @ Vector((0, 0, -1)) * dist
        bpy.context.view_layer.update()
        pts = []
        for o in root.children_recursive:
            if o.type == 'MESH':
                ev = o.evaluated_get(dg)
                pts += [world_to_camera_view(s, cam, ev.matrix_world @ v.co) for v in ev.data.vertices]
        x0, x1 = min(p.x for p in pts), max(p.x for p in pts)
        y0, y1 = min(p.y for p in pts), max(p.y for p in pts)
        dist *= max(x1 - x0, y1 - y0) / fill
    width, height = x1 - x0, y1 - y0
    cam.data.shift_x += (x0 + x1) / 2 - .5
    # Wide ones are centred a bit above the base margin so they do not sink
    foot = min(BASE, (1 - height) / 2) + max(0, (1 - 2 * BASE - height)) * .42
    cam.data.shift_y += y0 - foot
    bpy.context.view_layer.update()
    print(f'framing: dist={dist:.2f} width={width:.2f} height={height:.2f}')


def _pass(route):
    s = bpy.context.scene
    s.render.filepath = route
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(route)
    im.colorspace_settings.name = 'Non-Color'
    n = s.render.resolution_x
    px = np.empty(n * n * 4, np.float32)
    im.pixels.foreach_get(px)
    bpy.data.images.remove(im)
    os.remove(route)
    return px.reshape(n, n, 4)


def _blur(a, sigma):
    k = np.exp(-.5 * (np.arange(-int(3 * sigma) - 1, int(3 * sigma) + 2) / sigma) ** 2)
    k /= k.sum()
    for axis in (0, 1):
        a = np.apply_along_axis(lambda f: np.convolve(f, k, 'same'), axis, a)
    return a


def _proximity(root, n):
    """1 under the object and 0 far away: trims the ambient shadow so that it stays short."""
    s, cam = bpy.context.scene, bpy.context.scene.camera
    corner = [cam.matrix_world @ v for v in cam.data.view_frame(scene=s)]   # sd, id, ii, si
    eye = np.array(cam.matrix_world.translation)
    u, v = np.meshgrid((np.arange(n) + .5) / n, (np.arange(n) + .5) / n)
    sd, id_, ii, si = [np.array(e) for e in corner]
    P = ii + (id_ - ii) * u[..., None] + (si - ii) * v[..., None]
    d = P - eye
    t = np.where(d[..., 2] < -1e-4, -eye[2] / np.minimum(d[..., 2], -1e-4), 1e3)
    S = eye + d * t[..., None]
    inv = np.array(root.matrix_world.inverted())
    L = S @ inv[:3, :3].T + inv[:3, 3]
    dg = bpy.context.evaluated_depsgraph_get()
    # Contact points: edges near the floor, sampled. Each object casts its own shadow
    foot = []
    inv_r = root.matrix_world.inverted()
    for o in root.children_recursive:
        if o.type == 'MESH':
            me = o.evaluated_get(dg).data
            m = np.array(inv_r @ o.matrix_world)
            co = np.empty(len(me.vertices) * 3, np.float32)
            me.vertices.foreach_get('co', co)
            co = co.reshape(-1, 3) @ m[:3, :3].T + m[:3, 3]
            ar = np.empty(len(me.edges) * 2, np.int32)
            me.edges.foreach_get('vertices', ar)
            a, b = co[ar[::2]], co[ar[1::2]]
            for t in np.linspace(0, 1, 24):
                q = a * (1 - t) + b * t
                foot.append(q[q[:, 2] + root.location.z < .15][:, :2])
    foot = np.unique(np.round(np.concatenate(foot) / .04).astype(int), axis=0) * .04
    P2 = L[..., :2].reshape(-1, 2)
    dist = np.full(len(P2), 9.0)
    for k in range(0, len(foot), 200):
        dd = P2[:, None, :] - foot[None, k:k + 200, :]
        dist = np.minimum(dist, np.sqrt((dd ** 2).sum(-1)).min(1))
    return np.exp(-(dist.reshape(n, n) / SHADOW_REACH) ** 2)


def render_icon(route, root, opaque=False):
    """Colour + clean alpha and a short shadow underneath.

    With glass that shows the backdrop, alpha comes from the difference between a black
    and a white backdrop. If everything has something opaque behind (opaque=True) one
    pass is enough.
    """
    s = bpy.context.scene
    n = s.render.resolution_x
    floor, back = bpy.data.objects['floor'], s.world.node_tree.nodes['back'].inputs[1]
    floor.hide_render = True
    if opaque:
        s.render.film_transparent = True
        back.default_value = .7
        N = _pass(route + '.n.png')
        a = N[..., 3]
        N = N[..., :3] * a[..., None]
    else:
        back.default_value = 0
        N = _pass(route + '.n.png')[..., :3]
        back.default_value = .7
        B = _pass(route + '.b.png')[..., :3]
        a = 1 - np.clip((B - N) / B[-1, 0], 0, 1).mean(-1)
        a = np.clip((a - .012) / .97, 0, 1)
    # Shadow: the object is hidden but still casts. At half resolution, as it gets blurred
    floor.hide_render = False
    for o in bpy.data.objects:
        if o.type == 'MESH' and o is not floor:
            o.visible_camera = False
    s.render.film_transparent = True
    s.render.resolution_x = s.render.resolution_y = n // 2
    s.cycles.samples = min(48, s.cycles.samples)
    som = _pass(route + '.s.png')[..., 3] * _proximity(root, n // 2)
    som = _blur(som.repeat(2, 0).repeat(2, 1), n / 200)
    som = np.clip(som * SHADOW_STRENGTH, 0, .72)
    # Let it die before the canvas edge
    q = np.clip(np.minimum(np.arange(n), np.arange(n)[::-1]) / (.06 * n), 0, 1)
    q = q * q * (3 - 2 * q)
    som = som * q[None, :] * q[:, None]
    A = a + som * (1 - a)
    pre = np.minimum(N, a[..., None]) + np.array([.03, .09, .16]) * (som * (1 - a))[..., None]
    out = np.dstack([np.clip(pre / np.maximum(A, 1e-4)[..., None], 0, 1), A]).astype(np.float32)
    im = bpy.data.images.new('final', n, n, alpha=True, float_buffer=False)
    im.colorspace_settings.name = 'Non-Color'
    im.alpha_mode = 'STRAIGHT'
    im.pixels.foreach_set(out.ravel())
    im.filepath_raw, im.file_format = route, 'PNG'
    im.save()


# ---------------------------------------------------------------- geometry

def _mesh(name, bm, root, mat, smooth=True, weigh=True):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = smooth
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.parent = root
    if mat:
        me.materials.append(mat)
    if weigh:
        w = o.modifiers.new('normals', 'WEIGHTED_NORMAL')
        w.keep_sharp = True
    return o


def arc(cx, cy, r, a0, a1, n=8):
    """Points (inset, y) of an arc in degrees, to round profiles."""
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
             cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def _round_rect(w, h, r, n=14):
    pts = []
    for cx, cz, a in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for i in range(n + 1):
            t = math.radians(a + 90 * i / n)
            pts.append((cx * (w / 2 - r) + r * math.cos(t), cz * (h / 2 - r) + r * math.sin(t)))
    return pts


def sweep(name, w, h, r, profile, root, mat, caps=(True, True), closed=False, z0=0, dome=0):
    """Sweep a rounded rectangle with a profile [(inwards, depth y)]."""
    bm = bmesh.new()
    rings = []
    for d, y in profile:
        ww, hh = w - 2 * d, h - 2 * d
        rr = max(r - d, min(r, .16 * min(ww, hh)), .001)
        rr = min(rr, ww / 2 - 1e-4, hh / 2 - 1e-4)
        rings.append([bm.verts.new((x, y, z + z0 + h / 2)) for x, z in _round_rect(ww, hh, rr)])
    if dome:
        lim = min(y for _, y in profile)
        for an in rings:
            for v in an:
                if v.co.y <= lim + 1e-5:
                    X, Z = (2 * v.co.x / w) ** 2, (2 * (v.co.z - z0 - h / 2) / h) ** 2
                    v.co.y -= dome * (1 - X - Z if r > .49 * w else (1 - X) * (1 - Z))
    pares = list(zip(rings, rings[1:])) + ([(rings[-1], rings[0])] if closed else [])
    for a, b in pares:
        n = len(a)
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    if not closed:
        if caps[0]:
            bm.faces.new(rings[0])
        if caps[1]:
            bm.faces.new(rings[-1][::-1])
    return _mesh(name, bm, root, mat)


def plate_profile(g, b, fill_depth=0):
    """Plate of thickness g and rounded edges b. fill_depth: how far the front rings reach,
    needed when the plate has a dome."""
    p = [(b + .02, g / 2)] + arc(b, g / 2 - b, b, 90, 180) + arc(b, -g / 2 + b, b, 180, 270)
    n = 26 if fill_depth else 1
    return p + [(b + .02 + (fill_depth - b - .02) * i / n if fill_depth else b + .02, -g / 2)
                for i in range(1, n + 1)]


def round_corners(polygon, radii, n=10):
    """Round the corners of an (x, z) polygon with one radius per vertex."""
    out, k = [], len(polygon)
    for i, p in enumerate(polygon):
        p, a, b, r = Vector(p), Vector(polygon[i - 1]), Vector(polygon[(i + 1) % k]), radii[i]
        u, v = (a - p).normalized(), (b - p).normalized()
        ang = u.angle(v)
        t = r / math.tan(ang / 2)
        c = p + (u + v).normalized() * (r / math.sin(ang / 2))
        ini, end = p + u * t - c, p + v * t - c
        spin = ini.angle_signed(end)
        for j in range(n + 1):
            q = ini.copy()
            q.rotate(Matrix.Rotation(-spin * j / n, 2))
            out.append(tuple(c + q))
    return out


def extrude(name, outline, g, bevel, root, mat):
    bm = bmesh.new()
    f = bm.faces.new([bm.verts.new((x, g / 2, z)) for x, z in outline])
    e = bmesh.ops.extrude_face_region(bm, geom=[f])
    bmesh.ops.translate(bm, vec=(0, -g, 0), verts=[v for v in e['geom'] if isinstance(v, bmesh.types.BMVert)])
    o = _mesh(name, bm, root, mat, weigh=False)
    b = o.modifiers.new('bevel', 'BEVEL')
    b.width, b.segments, b.limit_method, b.angle_limit = bevel, 5, 'ANGLE', math.radians(50)
    b.harden_normals = True
    return o


def lathe(name, profile, root, mat, n=160, closed=True, wave=None):
    """Revolve a profile [(radius, z)] around Z. wave(ang, i) adds radius."""
    bm = bmesh.new()
    an = []
    for i, (r, z) in enumerate(profile):
        row = []
        for k in range(n):
            a = 2 * math.pi * k / n
            rr = r + (wave(a, i) if wave else 0)
            row.append(bm.verts.new((rr * math.cos(a), rr * math.sin(a), z)))
        an.append(row)
    for a, b in list(zip(an, an[1:])) + ([(an[-1], an[0])] if closed else []):
        for k in range(n):
            bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    if not closed:
        bm.faces.new(an[0])
        bm.faces.new(an[-1][::-1])
    return _mesh(name, bm, root, mat)


def hoop(name, r, z, thick, height, root, mat):
    """Metal hoop with a rounded section."""
    p = [(r + thick * math.copysign(abs(math.cos(t)) ** .7, math.cos(t)),
          z + height * math.copysign(abs(math.sin(t)) ** .7, math.sin(t)))
         for t in (2 * math.pi * i / 28 for i in range(28))]
    return lathe(name, p, root, mat)


def capsule(name, points, r, root, mat):
    """Round stroke through the (x, y, z) points: the joint is merged by remeshing."""
    bm = bmesh.new()
    for a, b in zip(points, points[1:]):
        a, b = Vector(a), Vector(b)
        m = Matrix.Translation((a + b) / 2) @ (b - a).to_track_quat('Z', 'Y').to_matrix().to_4x4()
        bmesh.ops.create_cone(bm, segments=48, radius1=r, radius2=r, depth=(b - a).length,
                              matrix=m, cap_ends=True)
    for p in points:
        bmesh.ops.create_uvsphere(bm, u_segments=48, v_segments=24, radius=r, matrix=Matrix.Translation(p))
    o = _mesh(name, bm, root, mat, weigh=False)
    k = o.modifiers.new('merge', 'REMESH')
    k.mode, k.voxel_size, k.use_smooth_shade = 'VOXEL', r / 9, True
    q = o.modifiers.new('smooth_mod', 'SMOOTH')
    q.factor, q.iterations = .5, 12
    return o


def group(parent, pos=(0, 0, 0), rot=(0, 0, 0)):
    """Empty to move pieces together; rot in degrees."""
    o = bpy.data.objects.new('group', None)
    bpy.context.collection.objects.link(o)
    o.parent, o.location = parent, pos
    o.rotation_euler = [math.radians(a) for a in rot]
    return o


def rest_on(root):
    """Raise or lower the group until its lowest point touches the floor."""
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    z = min((o.matrix_world @ v.co).z for o in root.children_recursive if o.type == 'MESH'
            for v in o.evaluated_get(dg).data.vertices)
    root.location.z -= z
    bpy.context.view_layer.update()


def _from_curve(name, cu, g, bevel, root, mat):
    cu.fill_mode, cu.extrude, cu.bevel_depth = 'BOTH', g / 2 - bevel, bevel
    cu.offset, cu.bevel_resolution = -bevel, 3
    t = bpy.data.objects.new('tmp', cu)
    bpy.context.collection.objects.link(t)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(t.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(t)
    me.transform(Matrix.Rotation(math.radians(90), 4, 'X'))
    me.materials.clear()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=2e-4)
    o = _mesh(name, bm, root, mat)
    o.data.set_sharp_from_angle(angle=math.radians(38))
    return o


def silhouette(name, outlines, g, bevel, root, mat):
    """Piece of thickness g with bevelled edges from (x, z) outlines; inner ones are holes."""
    cu = bpy.data.curves.new(name, 'CURVE')
    cu.dimensions = '2D'
    for c in outlines:
        sp = cu.splines.new('POLY')
        sp.points.add(len(c) - 1)
        for p, (x, z) in zip(sp.points, c):
            p.co = (x, z, 0, 1)
        sp.use_cyclic_u = True
    return _from_curve(name, cu, g, bevel, root, mat)


def label(name, text, height, g, bevel, root, mat, source):
    cu = bpy.data.curves.new(name, 'FONT')
    cu.body, cu.size, cu.align_x, cu.align_y = text, height, 'CENTER', 'CENTER'
    cu.font = bpy.data.fonts.load(source)
    return _from_curve(name, cu, g, bevel, root, mat)


def box(x0, z0, x1, z1, r=.03, n=6):
    return round_corners([(x0, z0), (x1, z0), (x1, z1), (x0, z1)], [r] * 4, n)


def disc(cx, cz, r, n=48, rz=None):
    return [(cx + r * math.cos(2 * math.pi * i / n), cz + (rz or r) * math.sin(2 * math.pi * i / n)) for i in range(n)]


def ball(name, r, root, mat, pos=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=96, v_segments=48, radius=r)
    o = _mesh(name, bm, root, mat, weigh=False)
    o.location = pos
    return o


def curved_shine(cut0=.30, falloff=.50, exp=1.8, floor=.20):
    """Typical intensity of the set: falls from the top and is cut on a curve."""
    return lambda u, v: min(1, max(0, (v - cut0 - falloff * u ** exp) / .03)) * (floor + (1 - floor) * v ** 2)


def sphere_reflection(obj, strength, shine, dist=3.0, n=48, color='#F4FCFF'):
    """Like reflection(), but on a sphere: u, v span the disc seen by the camera."""
    bpy.context.view_layer.update()
    eye, c = bpy.context.scene.camera.matrix_world.translation, obj.matrix_world.translation
    r = obj.dimensions.x / 2
    axis = (eye - c).normalized()
    der = Vector((1, 0, 0))
    arr = axis.cross(der)
    bm = bmesh.new()
    layer = bm.verts.layers.float_color.new('shine')
    g = {}
    for j in range(n + 1):
        for i in range(n + 1):
            x, z = 2 * i / n - 1, 2 * j / n - 1
            if math.hypot(x, z) > .97:
                continue
            N = der * x + arr * z + axis * math.sqrt(1 - x * x - z * z)
            P = c + N * r
            V = (P - eye).normalized()
            g[i, j] = vt = bm.verts.new(P + (V - 2 * V.dot(N) * N) * dist)
            q = shine(i / n, j / n)
            vt[layer] = (q, q, q, 1)
    for i, j in list(g):
        e4 = [g.get(t) for t in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]
        if all(e4):
            bm.faces.new(e4)
    return _card(bm, strength, color)


def reflection(obj, corners, y, strength, shine, dist=3.0, n=40, dome=None, color='#E2F7FF'):
    """Studio card seen only by reflections.

    It is placed by following the reflected camera ray on the object's y=const plane, so
    `corners` (x, z) says where the shine appears. shine(u, v) gives the intensity 0..1.
    """
    bpy.context.view_layer.update()
    cam = bpy.context.scene.camera
    # Effective optical position: lens shift does not move the projection centre
    eye = cam.matrix_world.translation
    m = obj.matrix_world

    def normal(x, z):
        if not dome:
            return Vector((0, -1, 0))
        k, w, h, z0 = dome
        X, Z = 2 * x / w, 2 * (z - z0 - h / 2) / h
        if w == h:   # round lens
            return Vector((k * 4 * X / w, -1, k * 4 * Z / h))
        return Vector((k * 4 * X / w * (1 - Z * Z), -1, k * 4 * Z / h * (1 - X * X)))
    a, b, c, d = [Vector(e) for e in corners]
    bm = bmesh.new()
    layer = bm.verts.layers.float_color.new('shine')
    g = []
    for j in range(n + 1):
        row = []
        for i in range(n + 1):
            u, v = i / n, j / n
            q = (a * (1 - u) + b * u) * (1 - v) + (d * (1 - u) + c * u) * v
            P = m @ Vector((q.x, y, q.y))
            V = (P - eye).normalized()
            N = (m.to_3x3() @ normal(q.x, q.y)).normalized()
            vt = bm.verts.new(P + (V - 2 * V.dot(N) * N) * dist)
            k = shine(u, v)
            vt[layer] = (k, k, k, 1)
            row.append(vt)
        g.append(row)
    for j in range(n):
        for i in range(n):
            bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
    return _card(bm, strength, color)


def _card(bm, strength, color):
    mat = bpy.data.materials.new('card')
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    at = nt.nodes.new('ShaderNodeAttribute')
    at.attribute_name = 'shine'
    mu = _mattes(nt, 'MULTIPLY', at.outputs['Fac'], strength)
    em = nt.nodes.new('ShaderNodeEmission')
    tr = nt.nodes.new('ShaderNodeBsdfTransparent')
    su = nt.nodes.new('ShaderNodeAddShader')
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    em.inputs[0].default_value = lin(color)
    nt.links.new(mu, em.inputs['Strength'])
    nt.links.new(em.outputs[0], su.inputs[0])
    nt.links.new(tr.outputs[0], su.inputs[1])
    nt.links.new(su.outputs[0], out.inputs[0])
    mat.cycles.emission_sampling = 'NONE'
    o = _mesh('card', bm, None, mat, weigh=False)
    o.visible_camera = o.visible_diffuse = o.visible_transmission = o.visible_shadow = False
    return o


def strip(azimuth, width, height, z, strength, dist=4.0, color='#F4FBFF'):
    """Vertical strip light for reflections only: the long edge of solids of revolution.
    azimuth in degrees from the camera, negative to the left."""
    a = math.radians(azimuth)
    p = Vector((math.sin(a) * dist, -math.cos(a) * dist, z))
    side = Vector((math.cos(a), math.sin(a), 0)) * width / 2
    bm = bmesh.new()
    bm.faces.new([bm.verts.new(p + side * i + Vector((0, 0, j * height / 2))) for i, j in
                  ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    mat = bpy.data.materials.new('strip')
    mat.use_nodes = True
    nt = mat.node_tree
    em = nt.nodes.new('ShaderNodeEmission')
    em.inputs[0].default_value, em.inputs[1].default_value = lin(color), strength
    nt.links.new(em.outputs[0], nt.nodes['Material Output'].inputs[0])
    mat.cycles.emission_sampling = 'NONE'
    o = _mesh('strip', bm, None, mat, weigh=False)
    o.visible_camera = o.visible_diffuse = o.visible_transmission = o.visible_shadow = False
    return o


# ---------------------------------------------------------------- materials

def _ramp(nt, stops):
    r = nt.nodes.new('ShaderNodeValToRGB')
    e = r.color_ramp.elements
    while len(e) < len(stops):
        e.new(.5)
    for el, (p, c) in zip(e, stops):
        el.position = p
    for el, (p, c) in zip(e, stops):
        el.color = lin(c) if isinstance(c, str) else c if isinstance(c, tuple) else (c, c, c, 1)
    return r


def _mattes(nt, op, a, b):
    n = nt.nodes.new('ShaderNodeMath')
    n.operation = op
    for i, x in enumerate((a, b)):
        if isinstance(x, (int, float)):
            n.inputs[i].default_value = x
        else:
            nt.links.new(x, n.inputs[i])
    return n.outputs[0]


def gradient(nt, stops, axis='Z'):
    """Ramp along the object's bounding box (0 bottom, 1 top)."""
    tc = nt.nodes.new('ShaderNodeTexCoord')
    s = nt.nodes.new('ShaderNodeSeparateXYZ')
    nt.links.new(tc.outputs['Generated'], s.inputs[0])
    r = _ramp(nt, stops)
    nt.links.new(s.outputs[axis], r.inputs[0])
    return r.outputs[0]


def _place(nt, env, v):
    if hasattr(v, 'is_output'):
        nt.links.new(v, env)
    elif isinstance(v, str):
        env.default_value = lin(v)
    else:
        env.default_value = v


def new(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    return m, m.node_tree, m.node_tree.nodes['Principled BSDF']


def solid(name, color, rug=.3, metal=0, varnish=0, emission=None, strength=0, grad=None):
    m, nt, p = new(name)
    _place(nt, p.inputs['Base Color'], gradient(nt, grad) if grad else color)
    p.inputs['Roughness'].default_value = rug
    p.inputs['Metallic'].default_value = metal
    p.inputs['Coat Weight'].default_value = varnish
    p.inputs['Coat Roughness'].default_value = .04
    if emission:
        p.inputs['Emission Color'].default_value = lin(emission)
        p.inputs['Emission Strength'].default_value = strength
    return m


def aluminium(name, color='#DCE3EA', rug=.25, brushed=True, grain=(.55, 60, 60), tones=('#A9B4BF', '#E2E8EE')):
    m, nt, p = new(name)
    p.inputs['Metallic'].default_value = .92
    p.inputs['Base Color'].default_value = lin(color)
    p.inputs['Roughness'].default_value = rug
    if brushed:
        tc = nt.nodes.new('ShaderNodeTexCoord')
        mp = nt.nodes.new('ShaderNodeMapping')
        mp.inputs['Scale'].default_value = grain
        no = nt.nodes.new('ShaderNodeTexNoise')
        no.inputs['Scale'].default_value = 1.6
        no.inputs['Detail'].default_value = 3
        nt.links.new(tc.outputs['Object'], mp.inputs[0])
        nt.links.new(mp.outputs[0], no.inputs['Vector'])
        r = _ramp(nt, [(.30, tones[0]), (.70, tones[1])])
        nt.links.new(no.outputs['Fac'], r.inputs[0])
        nt.links.new(r.outputs[0], p.inputs['Base Color'])
        rr = _ramp(nt, [(.3, rug + .06), (.7, rug - .03)])
        nt.links.new(no.outputs['Fac'], rr.inputs[0])
        nt.links.new(rr.outputs[0], p.inputs['Roughness'])
    return m


def glass(name, color='#F4FBFF', rug=.05, ior=1.48, body=0, tint=None, light=None,
           light_color='#FFFFFF', shadow=None, varnish=.5,
           rim=None):
    """Real glass with two studio aids.

    body: share of its own colour (gel), so it reads on light and dark backgrounds.
    rim: (colour, strength) darkening the profile, like thick glass seen edge on.
    light: ramp of inner light (the edge caustic). Shadows pass through it tinted.
    """
    m, nt, p = new(name)
    n, L = nt.nodes, nt.links
    _place(nt, p.inputs['Base Color'], gradient(nt, color) if isinstance(color, list) else color)
    p.inputs['Transmission Weight'].default_value = 1
    p.inputs['Roughness'].default_value = rug
    p.inputs['IOR'].default_value = ior
    p.inputs['Coat Weight'].default_value = varnish
    p.inputs['Coat Roughness'].default_value = .02
    out = p.outputs[0]
    if body:
        q = n.new('ShaderNodeBsdfPrincipled')
        t = tint or color
        _place(nt, q.inputs['Base Color'], gradient(nt, t) if isinstance(t, list) else t)
        q.inputs['Roughness'].default_value = .25
        q.inputs['Coat Weight'].default_value = varnish
        q.inputs['Coat Roughness'].default_value = .02
        mx = n.new('ShaderNodeMixShader')
        _place(nt, mx.inputs[0], body(nt) if callable(body) else gradient(nt, body) if isinstance(body, list) else body)
        L.new(out, mx.inputs[1])
        L.new(q.outputs[0], mx.inputs[2])
        out = mx.outputs[0]
    if rim:
        lw = n.new('ShaderNodeLayerWeight')
        lw.inputs[0].default_value = .5
        q = n.new('ShaderNodeBsdfPrincipled')
        q.inputs['Base Color'].default_value = lin(rim[0])
        q.inputs['Roughness'].default_value = .2
        q.inputs['Coat Weight'].default_value = 1
        q.inputs['Coat Roughness'].default_value = .02
        mx = n.new('ShaderNodeMixShader')
        L.new(_mattes(nt, 'MULTIPLY', _mattes(nt, 'POWER', lw.outputs['Facing'], 3.5), rim[1]), mx.inputs[0])
        L.new(out, mx.inputs[1])
        L.new(q.outputs[0], mx.inputs[2])
        out = mx.outputs[0]
    if light:
        em = n.new('ShaderNodeEmission')
        em.inputs[0].default_value = lin(light_color)
        L.new(gradient(nt, light), em.inputs[1])
        ad = n.new('ShaderNodeAddShader')
        L.new(out, ad.inputs[0])
        L.new(em.outputs[0], ad.inputs[1])
        out = ad.outputs[0]
    lp = n.new('ShaderNodeLightPath')
    tr = n.new('ShaderNodeBsdfTransparent')
    s = shadow or (color if isinstance(color, str) else '#9FDCFF')
    tr.inputs[0].default_value = lin(s)
    fx = n.new('ShaderNodeMixShader')
    L.new(_mattes(nt, 'MAXIMUM', lp.outputs['Is Shadow Ray'], lp.outputs['Is Diffuse Ray']), fx.inputs[0])
    L.new(out, fx.inputs[1])
    L.new(tr.outputs[0], fx.inputs[2])
    L.new(fx.outputs[0], n['Material Output'].inputs[0])
    return m


def glowing(name, core, color, edge, seen=1.0, cast=6):
    """Lit glass tube: bright core, saturated rim. 'cast' is how much it illuminates."""
    m, nt, p = new(name)
    lw = nt.nodes.new('ShaderNodeLayerWeight')
    lw.inputs[0].default_value = .5
    r = _ramp(nt, [(0, core), (.22, color), (.60, color), (1, edge)])
    nt.links.new(lw.outputs['Facing'], r.inputs[0])
    p.inputs['Base Color'].default_value = lin(edge)
    p.inputs['Roughness'].default_value = .12
    p.inputs['Coat Weight'].default_value = 1
    nt.links.new(r.outputs[0], p.inputs['Emission Color'])
    lp = nt.nodes.new('ShaderNodeLightPath')
    dif = _mattes(nt, 'MULTIPLY', lp.outputs['Is Diffuse Ray'], cast - seen)
    nt.links.new(_mattes(nt, 'ADD', dif, seen), p.inputs['Emission Strength'])
    return m


def chrome(name, color='#E8EEF3', rug=.16, aniso=.8, axis='Y'):
    """Turned metal: circular grain fans out the reflections, like real steel."""
    m, nt, p = new(name)
    p.inputs['Metallic'].default_value = 1
    p.inputs['Base Color'].default_value = lin(color)
    p.inputs['Roughness'].default_value = rug
    p.inputs['Anisotropic'].default_value = aniso
    t = nt.nodes.new('ShaderNodeTangent')
    t.direction_type, t.axis = 'RADIAL', axis
    nt.links.new(t.outputs[0], p.inputs['Tangent'])
    return m


def opal(name, edge='#2E9BE0', color='#FFFFFF', light=.34):
    """White opal glass with its own light and a tinted rim: the emblems."""
    m, nt, p = new(name)
    lw = nt.nodes.new('ShaderNodeLayerWeight')
    lw.inputs[0].default_value = .5
    r = _ramp(nt, [(0, color), (.30, color), (.85, edge)])
    nt.links.new(lw.outputs['Facing'], r.inputs[0])
    nt.links.new(r.outputs[0], p.inputs['Base Color'])
    nt.links.new(r.outputs[0], p.inputs['Emission Color'])
    p.inputs['Emission Strength'].default_value = light
    p.inputs['Roughness'].default_value = .22
    p.inputs['Coat Weight'].default_value = 1
    return m


def gel(name, pale, half, deep, body=.62, light=.45):
    """Gel in the colour of the set: deep at the top, lit at the bottom."""
    return glass(name, color=[(0, pale), (.4, half), (1, half)], rug=.05, body=body,
                  tint=[(0, pale), (.35, half), (.8, deep), (1, half)],
                  light=[(0, light), (.12, light * .6), (.40, 0)], light_color=pale, shadow='#E8F4FA', varnish=1)


def crumpled_paper(name, pale='#FFFEFA', deep='#6F8CA6'):
    """Paper with creases marked by occlusion: it reads even when small."""
    m, nt, p = new(name)
    ao = nt.nodes.new('ShaderNodeAmbientOcclusion')
    ao.inputs['Distance'].default_value, ao.samples = .28, 8
    r = _ramp(nt, [(.30, deep), (.78, pale)])
    nt.links.new(ao.outputs['AO'], r.inputs[0])
    nt.links.new(r.outputs[0], p.inputs['Base Color'])
    p.inputs['Roughness'].default_value = .85
    return m


def flutes(nt, how_many, low, height, pale, dense):
    """Vertical frosted stripes with round ends, only on the half facing the camera."""
    tc = nt.nodes.new('ShaderNodeTexCoord')
    x = nt.nodes.new('ShaderNodeSeparateXYZ')
    nt.links.new(tc.outputs['Object'], x.inputs[0])
    ang = _mattes(nt, 'MULTIPLY', _mattes(nt, 'ARCTAN2', x.outputs['Y'], x.outputs['X']), how_many)
    wave = _mattes(nt, 'COSINE', ang, 0)
    center, half = (low + height) / 2, (height - low) / 2
    far = _mattes(nt, 'DIVIDE', _mattes(nt, 'ABSOLUTE', _mattes(nt, 'SUBTRACT', x.outputs['Z'], center), 0), half)
    tip = _mattes(nt, 'POWER', far, 14)
    v = _mattes(nt, 'SUBTRACT', wave, _mattes(nt, 'MULTIPLY', tip, 1.6))
    r = _ramp(nt, [(.50, pale), (.62, dense)])
    g = nt.nodes.new('ShaderNodeNewGeometry')
    gp = nt.nodes.new('ShaderNodeSeparateXYZ')
    nt.links.new(g.outputs['Position'], gp.inputs[0])
    front = _mattes(nt, 'LESS_THAN', gp.outputs['Y'], 0)
    f = _mattes(nt, 'ADD', _mattes(nt, 'MULTIPLY', v, .5), .5)
    nt.links.new(_mattes(nt, 'MULTIPLY', f, front), r.inputs[0])
    return r.outputs[0]


def paper(name, color='#FBF8F0'):
    # A touch of own light: paper gives back light from inside and does not grey in shadow
    return solid(name, color, rug=.85, emission=color, strength=.13)
