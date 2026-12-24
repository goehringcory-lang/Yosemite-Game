"""A small Blender studio for props: model in game pixels, light with one sun,
and cut the render into flat tones of the game's own ramps.

Units are game pixels. x runs right, y runs away from you, z runs up; the foot
of a prop's front is at y = 0, z = 0. The camera looks down so that z shows at
full height and depth y at DEPTH of its length, the way the park's art stands.

What Blender works out is the light: which way each face leans, what shades
what, the dark in the joints. The colours stay the game's: every material is a
ramp of six tones (outdoor32/draw.py), and the light only picks the tone.
"""
from __future__ import annotations

import math
import os
import sys
import tempfile

import bpy
import numpy as np
from mathutils import Matrix, Vector, noise as mnoise
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "art32", "outdoor32"))
import draw  # noqa: E402
from draw import Canvas, rgba  # noqa: E402

DEPTH = 0.5             # how much of a prop's depth shows
SS = 4                  # render pixels to a game pixel, each way
SAMPLES = 24
# where one tone ends and the next begins, in light on a plain grey face
CUTS = (0.085, 0.19, 0.335, 0.53, 0.76)

# ramps the props need beyond draw.RAMPS, dark to light
draw.RAMPS.update({
    "bark": ["241a1c", "3a2824", "54392c", "6f4e38", "8c6748", "ab855f"],
    "cut": ["6e4a2c", "94683a", "b98a4e", "d6ab69", "ebc98a", "f8e2b0"],
    "rubber": ["17161d", "22222b", "30313c", "454752", "5f6370", "838896"],
    "glass": ["142034", "1f3550", "325674", "4e7f9c", "86b7c6", "d3efee"],
    "water": ["12384a", "1b5468", "2a7688", "479cab", "82c6cc", "d2f0ee"],
    "rust": ["2e170f", "4a2416", "5f301f", "7c4124", "97532a", "b87440"],
    "fire": ["7c2418", "b83c1c", "e0641e", "f59a34", "ffd05e", "fff3bc"],
    "ember": ["241e24", "4a1c1c", "8c2c1c", "d0521e", "f79a38", "ffe08a"],
    "hay": ["5c4218", "86641f", "ae8a2c", "cfae44", "e8cf6c", "f8ebA4"],
    "snow": ["7488a0", "8ea2b6", "b0c0d2", "d0dce8", "e8eff5", "f8fbfd"],
    "tail": ["4a141c", "6e1c24", "9c262a", "cc3c30", "f0644a", "ffa884"],
    "brass": ["4a2c14", "775020", "a5772c", "cda23e", "ecce6a", "fff2b4"],
})

# material name -> (ramp, surface, settings). Any ramp name also works as a
# material, with the surface SURFACE gives it.
SURFACE = {
    "wood": "grain", "oldwood": "grain", "darkwood": "grain", "cut": "grain", "bark": "bark",
    "iron": "metal", "steel": "metal", "brass": "metal", "rust": "rusty",
    "stone": "stone", "canvas": "cloth", "white": "paint", "soil": "earth",
    "leaf": "leaf", "hay": "straw", "char": "earth", "rubber": "matte", "glass": "glass", "water": "water",
    "glow": "light", "fire": "light", "ember": "light",
}


def paintwork(base: str) -> str:
    """A six-tone ramp round one car colour, by its hex; gives its name."""
    import colorsys  # noqa: PLC0415
    name = "p" + base
    if name not in draw.RAMPS:
        h, l, s = colorsys.rgb_to_hls(*(int(base[i:i + 2], 16) / 255 for i in (0, 2, 4)))
        turn = -1 if .07 < h < .22 else 1     # a yellow goes brown in the shade, not green
        out = []
        for dl, dh, ds in ((-.30, .05, .02), (-.19, .03, .03), (-.09, .012, .02), (0, 0, 0), (.10, -.012, -.02), (.21, -.025, -.06)):
            c = colorsys.hls_to_rgb((h + dh * turn) % 1, min(max(l + dl, .07), .95), min(max(s + ds, 0), 1))
            out.append("%02x%02x%02x" % tuple(int(v * 255) for v in c))
        draw.RAMPS[name] = out
    return name


class Mat:
    def __init__(self, ramp, surface=None, axis="x", gain=1.0, spots=None, light=0.6, scale=1.0, edge=True, thin=1.0):
        self.ramp, self.surface = ramp, surface or SURFACE.get(ramp, "paint")
        self.axis, self.gain, self.spots = axis, gain, spots
        self.light, self.scale, self.edge, self.thin = light, scale, edge, thin

    def key(self):
        return (self.ramp, self.surface, self.axis, self.gain, self.spots, self.light, self.scale, self.edge, self.thin)


class Scene:
    """One picture being modelled."""

    def __init__(self, seed=0):
        self.seed, self.mats, self.keys, self.after, self.n = seed, [], {}, [], 0
        self.matrix = Matrix.Identity(4)


S: Scene = Scene()


def rnd(*k) -> float:
    """A steady random number 0..1 for these keys."""
    v = 144665 + S.seed * 2246822519
    for i, x in enumerate(k):
        v = (v ^ (int(x * 97) + 7919 * (i + 1))) * 1274126177 & 0xFFFFFFFF
        v ^= v >> 15
    return (v & 0xFFFF) / 65536.0


def material(m):
    """Blender's material for a Mat (or a ramp name, or "wood:z")."""
    if isinstance(m, str):
        name, _, axis = m.partition(":")
        m = Mat(name, axis=axis or "x")
    if m.key() in S.keys:
        return S.keys[m.key()]
    b = bpy.data.materials.new(m.ramp)
    b.use_nodes = True
    t = b.node_tree
    n, link = t.nodes, t.links
    p = n["Principled BSDF"]
    p.inputs["Roughness"].default_value = 0.85
    s = m.surface
    if s == "light":
        n.remove(p)
        e = n.new("ShaderNodeEmission")
        e.inputs["Strength"].default_value = m.light
        link.new(e.outputs[0], n["Material Output"].inputs[0])
    else:
        co = n.new("ShaderNodeTexCoord")
        mp = n.new("ShaderNodeMapping")
        link.new(co.outputs["Object"], mp.inputs["Vector"])
        no = n.new("ShaderNodeTexNoise")
        link.new(mp.outputs[0], no.inputs["Vector"])
        long = {"x": (0.045, 0.62, 0.62), "y": (0.62, 0.045, 0.62), "z": (0.62, 0.62, 0.045)}[m.axis]
        # scale of the marks; how far they darken and lighten
        sc, lo, hi, detail = {
            "grain": (long, 0.52, 1.22, 2), "bark": (tuple(v * 1.3 for v in long), 0.35, 1.35, 3),
            "metal": ((0.05, 0.05, 0.05), 0.86, 1.1, 1), "rusty": ((0.16, 0.16, 0.16), 0.62, 1.3, 4),
            "stone": ((0.19, 0.19, 0.19), 0.68, 1.2, 4), "cloth": ((0.08, 0.08, 0.08), 0.86, 1.1, 2),
            "paint": ((0.09, 0.09, 0.09), 0.88, 1.08, 2), "earth": ((0.4, 0.4, 0.4), 0.55, 1.35, 3),
            "leaf": ((0.42, 0.42, 0.42), 0.55, 1.45, 2), "straw": (tuple(v * 1.25 for v in long), 0.45, 1.35, 3),
            "matte": ((0.1, 0.1, 0.1), 0.9, 1.08, 1), "glass": ((0.03, 0.03, 0.03), 0.95, 1.05, 0),
            "water": ((0.05, 0.3, 0.3), 0.55, 1.6, 2)}[s]
        mp.inputs["Scale"].default_value = tuple(v * m.scale for v in sc)
        no.inputs["Scale"].default_value = 1.0
        no.inputs["Detail"].default_value = detail
        rg = n.new("ShaderNodeMapRange")
        rg.inputs["From Min"].default_value, rg.inputs["From Max"].default_value = 0.3, 0.7
        rg.inputs["To Min"].default_value, rg.inputs["To Max"].default_value = lo, hi
        link.new(no.outputs[0], rg.inputs["Value"])
        # each piece a little lighter or darker than its neighbour
        info = n.new("ShaderNodeObjectInfo")
        each = n.new("ShaderNodeMapRange")
        spread = {"grain": 0.17, "bark": 0.12, "stone": 0.15, "straw": 0.12, "leaf": 0.14}.get(s, 0.0)
        each.inputs["To Min"].default_value, each.inputs["To Max"].default_value = 1 - spread, 1 + spread
        link.new(info.outputs["Random"], each.inputs["Value"])
        mul = n.new("ShaderNodeMath")
        mul.operation = "MULTIPLY"
        link.new(rg.outputs[0], mul.inputs[0])
        link.new(each.outputs[0], mul.inputs[1])
        mu2 = n.new("ShaderNodeMath")
        mu2.operation = "MULTIPLY"
        mu2.inputs[1].default_value = 0.6 * m.gain
        link.new(mul.outputs[0], mu2.inputs[0])
        link.new(mu2.outputs[0], p.inputs["Base Color"])
        if s in ("stone", "bark", "earth", "leaf", "straw", "rusty", "grain"):
            bp = n.new("ShaderNodeBump")
            bp.inputs["Strength"].default_value = {"stone": 0.55, "grain": 0.3, "rusty": 0.3}.get(s, 0.8)
            bp.inputs["Distance"].default_value = 1.4
            link.new(no.outputs[0], bp.inputs["Height"])
            link.new(bp.outputs[0], p.inputs["Normal"])
        if s == "metal":
            p.inputs["Metallic"].default_value = 0.35
            p.inputs["Roughness"].default_value = 0.36
        elif s in ("glass", "water"):
            p.inputs["Metallic"].default_value = 0.3
            p.inputs["Roughness"].default_value = 0.12
        elif s == "paint":
            p.inputs["Roughness"].default_value = 0.42
        elif s == "matte":
            p.inputs["Roughness"].default_value = 0.6
    S.mats.append(m)
    b.pass_index = len(S.mats)
    S.keys[m.key()] = b
    return b


# ------------------------------------------------------------------ shapes
def _object(verts, faces, mat, smooth=False, bevel=0.0, seg=1):
    me = bpy.data.meshes.new("m")
    me.from_pydata([tuple(S.matrix @ Vector(v)) for v in verts], [], faces)
    me.validate()
    me.update()
    S.n += 1
    ob = bpy.data.objects.new("p%04d" % S.n, me)
    ob.pass_index = S.n
    bpy.context.collection.objects.link(ob)
    me.materials.append(material(mat))
    if smooth:
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    if bevel > 0:
        b = ob.modifiers.new("b", "BEVEL")
        b.width, b.segments, b.limit_method = bevel, seg, "ANGLE"
    return ob


class at:
    """with at(x, y, z, turn=(rx, ry, rz)): draw in a moved, turned frame.
    Turns are degrees."""

    def __init__(self, x=0, y=0, z=0, turn=(0, 0, 0), scale=1.0):
        rx, ry, rz = (math.radians(a) for a in turn)
        s = (scale,) * 3 if isinstance(scale, (int, float)) else scale
        self.m = (Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(ry, 4, "Y")
                  @ Matrix.Rotation(rx, 4, "X") @ Matrix.Diagonal((*s, 1)))

    def __enter__(self):
        self.old = S.matrix
        S.matrix = self.old @ self.m

    def __exit__(self, *a):
        S.matrix = self.old


def box(x, y, z, w, d, h, mat, bevel=0.7, taper=0.0):
    """A box from its low left front corner. taper draws the top in."""
    t = taper
    v = [(x, y, z), (x + w, y, z), (x + w, y + d, z), (x, y + d, z),
         (x + t, y + t, z + h), (x + w - t, y + t, z + h), (x + w - t, y + d - t, z + h), (x + t, y + d - t, z + h)]
    f = [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (3, 2, 1, 0)]
    return _object(v, f, mat, bevel=min(bevel, w / 3, d / 3, h / 3))


def _frame(a, b):
    d = (b - a).normalized()
    u = d.cross(Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))).normalized()
    return u, d.cross(u).normalized()


def tube(pts, r, mat, sides=12, close=False, r2=None, caps=True):
    """A round bar through points; r may be a list, one to a point."""
    pts = [Vector(p) for p in pts]
    n = len(pts)
    rs = r if isinstance(r, (list, tuple)) else [r + ((r2 if r2 is not None else r) - r) * i / max(n - 1, 1) for i in range(n)]
    verts, faces = [], []
    u = None
    for i, p in enumerate(pts):
        a = pts[(i - 1) % n] if close or i > 0 else p
        b = pts[(i + 1) % n] if close or i < n - 1 else p
        d = (b - a).normalized()
        if u is None:
            u, v = _frame(a, b)
        else:
            u = (u - d * u.dot(d)).normalized()
        v = d.cross(u)
        for k in range(sides):
            t = k / sides * math.tau
            verts.append(p + (u * math.cos(t) + v * math.sin(t)) * rs[i])
    for i in range(n if close else n - 1):
        j = (i + 1) % n
        for k in range(sides):
            l = (k + 1) % sides
            faces.append((i * sides + k, i * sides + l, j * sides + l, j * sides + k))
    smooth = len(faces)
    if caps and not close:
        faces += [tuple(range(sides))[::-1], tuple((n - 1) * sides + k for k in range(sides))]
    ob = _object(verts, faces, mat, smooth=False)
    ob.data.polygons.foreach_set("use_smooth", [i < smooth for i in range(len(ob.data.polygons))])
    return ob


def rod(a, b, r, mat, r2=None, sides=14):
    return tube([a, b], r, mat, sides, r2=r2)


def post(x, y, z, r, h, mat="wood:z", top=None):
    """An upright round post, its sawn top a paler ring."""
    ob = rod((x, y, z), (x, y, z + h), r, mat, r2=r * 0.94)
    if top is not False and r >= 1.6:
        rod((x, y, z + h - 0.2), (x, y, z + h + 0.5), r * 0.8, top or "cut")
    return ob


def ball(c, r, mat, seg=20):
    r = (r,) * 3 if isinstance(r, (int, float)) else r
    verts, faces = [], []
    ring = seg // 2
    for i in range(ring + 1):
        a = math.pi * i / ring
        for k in range(seg):
            t = k / seg * math.tau
            verts.append((c[0] + r[0] * math.sin(a) * math.cos(t), c[1] + r[1] * math.sin(a) * math.sin(t),
                          c[2] + r[2] * math.cos(a)))
    for i in range(ring):
        for k in range(seg):
            l = (k + 1) % seg
            faces.append((i * seg + k, (i + 1) * seg + k, (i + 1) * seg + l, i * seg + l))
    return _object(verts, faces, mat, smooth=True)


def lathe(x, y, prof, mat, sides=28, squash=1.0, smooth=True, a0=0.0, a1=360.0):
    """A turned shape: prof is (radius, z) from the foot up."""
    full = a1 - a0 >= 360
    n = sides if full else sides + 1
    verts = [(x + r * math.cos(t), y + r * math.sin(t) * squash, z) for r, z in prof
             for t in (math.radians(a0 + (a1 - a0) * k / sides) for k in range(n))]
    faces = []
    for i in range(len(prof) - 1):
        for k in range(sides):
            l = (k + 1) % n
            faces.append((i * n + k, i * n + l, (i + 1) * n + l, (i + 1) * n + k))
    if full:
        faces += [tuple(range(n))[::-1], tuple((len(prof) - 1) * n + k for k in range(n))]
    ob = _object(verts, faces, mat, smooth=smooth)
    if smooth:
        m = ob.modifiers.new("e", "EDGE_SPLIT")
        m.split_angle = math.radians(38)
    return ob


def plate(pts, y, d, mat, bevel=0.5):
    """An outline drawn in (x, z), y at its front face, d thick going back."""
    n = len(pts)
    v = [(x, y, z) for x, z in pts] + [(x, y + d, z) for x, z in pts]
    f = [tuple(range(n)), tuple(range(n, 2 * n))[::-1]] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    return _solid(v, f, mat, bevel)


def slab(pts, z, h, mat, bevel=0.5):
    """An outline drawn on the ground in (x, y), h tall from z."""
    n = len(pts)
    v = [(x, y, z) for x, y in pts] + [(x, y, z + h) for x, y in pts]
    f = [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
    return _solid(v, f, mat, bevel)


def side(pts, x, w, mat, bevel=0.5):
    """An outline drawn in (y, z), w wide going right from x."""
    n = len(pts)
    v = [(x, y, z) for y, z in pts] + [(x + w, y, z) for y, z in pts]
    f = [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
    return _solid(v, f, mat, bevel)


def _solid(v, f, mat, bevel):
    ob = _object(v, f, mat)
    import bmesh  # noqa: PLC0415
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()
    if bevel:
        b = ob.modifiers.new("b", "BEVEL")
        b.width, b.segments, b.limit_method = bevel, 1, "ANGLE"
    return ob


def sheet(f, nu, nv, mat, thick=0.4):
    """Cloth or skin: f(u, v) gives a point, u and v 0..1."""
    v = [f(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + 1)]
    q = [(j * (nu + 1) + i, j * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i)
         for j in range(nv) for i in range(nu)]
    ob = _object(v, q, mat, smooth=True)
    if thick:
        m = ob.modifiers.new("t", "SOLIDIFY")
        m.thickness, m.offset = thick, 0
    return ob


def loft(stations, mat, r=3.0, crown=0.6, n=5, split=40, cx=0.0):
    """A body skinned over cross sections (y, half width, z low, z high):
    flat below, shoulders rounded by r, the top a little crowned."""
    verts, faces = [], []
    for st in stations:
        y, hw, z0, z1 = st[:4]
        q = min(r, hw * .9, (z1 - z0) * .9)
        ring = [(-hw, z0)]
        ring += [(-hw + q - q * math.cos(t), z1 - q + q * math.sin(t)) for t in (k / n * math.pi / 2 for k in range(n + 1))]
        ring += [(0, z1 + crown)]
        ring += [(hw - q + q * math.sin(t), z1 - q + q * math.cos(t)) for t in (k / n * math.pi / 2 for k in range(n + 1))]
        ring += [(hw, z0)]
        verts += [(cx + x, y, z) for x, z in ring]
    m = len(verts) // len(stations)
    for i in range(len(stations) - 1):
        faces += [(i * m + k, i * m + (k + 1) % m, (i + 1) * m + (k + 1) % m, (i + 1) * m + k) for k in range(m)]
    faces += [tuple(range(m)), tuple(range((len(stations) - 1) * m, len(stations) * m))[::-1]]
    ob = _solid(verts, faces, mat, 0)
    ob.data.polygons.foreach_set("use_smooth", [True] * len(ob.data.polygons))
    e = ob.modifiers.new("e", "EDGE_SPLIT")
    e.split_angle = math.radians(split)
    return ob


def rock(c, r, mat="stone", seed=0, rough=0.28, flat=0.0):
    """A lump of granite: a ball knocked into planes."""
    r = (r,) * 3 if isinstance(r, (int, float)) else r
    import bmesh  # noqa: PLC0415
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1)
    off = Vector((seed * 7.3 + S.seed * 0.37, seed * 3.1, seed * 1.7))
    cuts = []
    for k in range(9):          # planes that slice the ball, as rock breaks
        n = Vector((rnd(seed, k, 1) - 0.5, rnd(seed, k, 2) - 0.5, rnd(seed, k, 3) - 0.35))
        cuts.append((n.normalized(), 0.72 + 0.24 * rnd(seed, k, 4)))
    for v in bm.verts:
        p = v.co.copy()
        for n, d in cuts:
            over = p.dot(n) - d
            if over > 0:
                p -= n * over * 0.9
        p *= 1 + rough * mnoise.noise(v.co * 1.3 + off)
        v.co = p
    verts = [(c[0] + v.co.x * r[0], c[1] + v.co.y * r[1], max(c[2] + v.co.z * r[2], flat)) for v in bm.verts]
    faces = [tuple(v.index for v in f.verts) for f in bm.faces]
    bm.free()
    ob = _object(verts, faces, mat, smooth=True)
    m = ob.modifiers.new("e", "EDGE_SPLIT")
    m.split_angle = math.radians(22)
    return ob


def log(a, b, r, bark="bark", sides=14, cut="cut"):
    """A round of wood with bark and pale sawn ends."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    ax = "xyz"[max(range(3), key=lambda i: abs(d[i]))]
    rod(a, b, r, bark + ":" + ax if isinstance(bark, str) else bark, sides=sides)
    for p, s in ((a, -1), (b, 1)):
        q = p + d * s * 0.35
        rod(p, q, r * 0.84, cut, sides=sides)
        rod(q, q + d * s * 0.1, r * 0.52, Mat("wood", gain=1.2), sides=sides)
        rod(q + d * s * 0.1, q + d * s * 0.2, r * 0.36, cut, sides=sides)


def tuft(c, r, mat="leaf", n=26, size=2.2, seed=0):
    """A mass of leaves: small leaning blades over a dark heart."""
    r = (r,) * 3 if isinstance(r, (int, float)) else r
    ball(c, tuple(v * 0.78 for v in r), Mat(mat if isinstance(mat, str) else mat.ramp, "leaf", gain=0.45))
    for i in range(n):
        a, h = rnd(seed, i, 1) * math.tau, rnd(seed, i, 2) * 1.8 - 0.8
        k = math.sqrt(max(0, 1 - h * h))
        nrm = Vector((k * math.cos(a), k * math.sin(a), h))
        p = Vector(c) + Vector((nrm.x * r[0], nrm.y * r[1], nrm.z * r[2])) * (0.82 + 0.25 * rnd(seed, i, 3))
        s = size * (0.75 + 0.5 * rnd(seed, i, 4))
        ball(p, (s, s, s * 0.7), mat, seg=8)


def after(f):
    """Paint on the finished picture: f(canvas). For lettering and the like."""
    S.after.append(f)


# ------------------------------------------------------------------ picture
def _setup(w, h, depth, samples):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 3
    sc.cycles.pixel_filter_type = "BOX"
    sc.cycles.filter_width = 1.0
    sc.render.threads_mode = "FIXED"
    sc.render.threads = int(os.environ.get("PROP_THREADS", "1"))
    sc.render.film_transparent = True
    sc.render.resolution_x, sc.render.resolution_y = w * SS, h * SS
    sc.view_settings.view_transform = "Raw"
    vl = sc.view_layers[0]
    vl.use_pass_material_index = vl.use_pass_object_index = vl.use_pass_z = True
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.sensor_fit = "HORIZONTAL"
    cam.data.ortho_scale = w
    cam.data.clip_end = 9000
    pitch = math.asin(depth)
    cam.rotation_euler = (math.pi / 2 - pitch, 0, 0)
    # the picture's foot is z = 0, y = 0
    look = Vector((0, math.cos(pitch), -math.sin(pitch)))
    up = Vector((0, math.sin(pitch), math.cos(pitch)))
    cam.location = Vector((w / 2, 0, 0)) + up * (h / 2) - look * 4000
    sc.collection.objects.link(cam)
    sc.camera = cam
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 4.3
    sun.data.angle = math.radians(3)
    sun.rotation_euler = Vector((-0.62, -0.62, 0.86)).to_track_quat("Z", "Y").to_euler()
    sc.collection.objects.link(sun)
    world = bpy.data.worlds.new("sky")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    # brighter overhead than at the horizon, so metal and glass have a sky in them
    nt = world.node_tree
    co, sep, mr = nt.nodes.new("ShaderNodeTexCoord"), nt.nodes.new("ShaderNodeSeparateXYZ"), nt.nodes.new("ShaderNodeMapRange")
    nt.links.new(co.outputs["Generated"], sep.inputs[0])
    nt.links.new(sep.outputs["Z"], mr.inputs["Value"])
    mr.inputs["From Min"].default_value, mr.inputs["From Max"].default_value = -0.3, 0.9
    mr.inputs["To Min"].default_value, mr.inputs["To Max"].default_value = 0.10, 0.52
    nt.links.new(mr.outputs[0], bg.inputs["Strength"])
    sc.world = world


def _render(w, h, depth, samples):
    _setup(w, h, depth, samples)
    sc = bpy.context.scene
    path = tempfile.mktemp(suffix=".exr")
    im = sc.render.image_settings
    if hasattr(im, "media_type"):
        im.media_type = "MULTI_LAYER_IMAGE"
    im.file_format = "OPEN_EXR_MULTILAYER"
    im.color_depth = "32"
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    import OpenEXR  # noqa: PLC0415
    real = path if os.path.exists(path) else path + ".exr"
    ch = {}
    with OpenEXR.File(real, separate_channels=True) as f:
        for part in f.parts:            # Blender writes each pass as a part
            for k, c in part.channels.items():
                ch[k] = np.array(c.pixels, np.float32)

    def get(*ends):
        return ch[next(k for e in ends for k in ch if k.endswith(e))]
    lum = (get("Combined.R") + get("Combined.G") + get("Combined.B")) / 3
    out = (lum, np.rint(get("Material Index.X", "IndexMA.X", "Material Index.V")).astype(int),
           np.rint(get("Object Index.X", "IndexOB.X", "Object Index.V")).astype(int), get("Depth.Z", "Depth.V", ".Z"))
    os.unlink(real)
    return out


def _cells(a, h, w):
    """Render pixels gathered by game pixel: (h, w, SS*SS)."""
    return a.reshape(h, SS, w, SS).transpose(0, 2, 1, 3).reshape(h, w, SS * SS)


def _mottle(h, w, scale, seed):
    r = np.random.default_rng(seed)
    return ndi.zoom(r.random((int(h / scale) + 3, int(w / scale) + 3)), scale, order=1)[:h, :w]


def _settle(tone, ink, passes=2):
    """Lone pixels take the tone most of their neighbours have."""
    for _ in range(passes):
        t = np.pad(tone, 1, constant_values=-9)
        near = np.stack([t[:-2, 1:-1], t[2:, 1:-1], t[1:-1, :-2], t[1:-1, 2:]])
        lone = (near != tone).all(axis=0) & ~ink
        best, count = tone.copy(), np.zeros(tone.shape, int)
        for k in range(4):
            c = (near == near[k]).sum(axis=0) * (near[k] >= 0)
            better = c > count
            best[better], count[better] = near[k][better], c[better]
        tone = np.where(lone & (count >= 2), best, tone)
    return tone


def picture(w, h, outline=True, depth=DEPTH, samples=SAMPLES, cover=0.42, cuts=CUTS, crease=2.6, ink="ink"):
    """Render what has been modelled and cut it into pixels: a Canvas."""
    # z stands at its full height whatever the camera's tilt
    k = 1 / math.sqrt(1 - depth * depth)
    for ob in bpy.context.scene.objects:
        if ob.type == "MESH":
            ob.scale.z = k
    lum, mi, oi, z = _render(w, h, depth, samples)
    L, M, Z, O = (_cells(a, h, w) for a in (lum, mi, z, oi))
    on = M > 0
    weight = np.array([0.0] + [m.thin for m in S.mats])
    n = len(S.mats)
    votes = np.stack([((M == i) * weight[i]).sum(-1) for i in range(1, n + 1)], -1) if n else np.zeros((h, w, 1))
    mat = votes.argmax(-1) + 1
    solid = np.minimum(votes.sum(-1), SS * SS) >= cover * SS * SS
    same = M == mat[..., None]
    v = (L * same).sum(-1) / np.maximum(same.sum(-1), 1)
    dep = np.where(on, Z, 1e9).min(-1)
    tone = np.digitize(v, cuts)
    # what stands behind something else is dark along the edge it passes under
    d = np.where(solid, dep, np.nan)
    p = np.pad(d, 1, constant_values=np.nan)
    with np.errstate(invalid="ignore"):
        behind = np.zeros((h, w), bool)
        for q in (p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]):
            behind |= d - q > crease
    lit = np.array([True] + [m.edge and m.surface != "light" for m in S.mats])[mat]
    line = behind & solid & lit
    tone = _settle(np.where(solid, tone + mat * 10, -1), line | ~solid)
    tone = np.where(solid, tone % 10, 0)
    tone[line] = np.minimum(tone[line], 1) * (tone[line] > 2)
    cv = Canvas(w, h, S.seed)
    for i, m in enumerate(S.mats, 1):
        sel = solid & (mat == i)
        if not sel.any():
            continue
        lut = np.array([rgba(m.ramp, t) for t in range(6)], np.uint8)
        cv.a[sel] = lut[tone[sel]]
        if m.spots:             # moss, rust, chips: (ramp, share, size)
            ramp, share, size = m.spots
            mo = _mottle(h, w, size, S.seed + i)
            sp = sel & (mo > np.quantile(mo[sel], 1 - share))
            lut = np.array([rgba(ramp, t) for t in range(6)], np.uint8)
            cv.a[sp] = lut[tone[sp]]
    if outline:                 # flames and sparks have no ink round them
        firm = solid & np.array([True] + [m.edge for m in S.mats])[mat]
        cv.a[~solid & draw.grown(firm)] = rgba(ink)
    for f in S.after:
        f(cv)
    return cv


def plank(x, y, z, w, d, h, ramp="wood", bevel=0.6):
    return box(x, y, z, w, d, h, ramp + ":x", bevel)


def fresh(seed=0):
    global S
    bpy.ops.wm.read_factory_settings(use_empty=True)
    S = Scene(seed)
    sys.modules[__name__].S = S
    return S
