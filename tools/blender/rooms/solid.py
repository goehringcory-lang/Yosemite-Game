"""Building kit for the park's furniture and rooms in Blender, and the step that
turns its render into 32px pixel art.

Everything is laid out in picture pixels: x to the right, z up, y back into the
room, and a point lands on the picture's column x and z + y rows above its foot.
So a table top 14 deep shows as 14 rows of top over its front edge, as the
game's furniture has always been drawn. (Behind it is a camera tilted 45
degrees over a scene stretched by root two in y and z.)

A Model gathers shapes, each with a Mat: a flat colour from the game's palette
and how the stuff takes light (wood grain, cloth, stone, metal). Blender lights
it all as one neutral material; the picture is then coloured, pixel by pixel,
by moving the material's own colour up or down its palette ladder (kit.step) in
half steps.
"""
from __future__ import annotations

import math
import os
import sys
import tempfile
from collections import namedtuple

import bpy
import mathutils
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path[:0] = [os.path.join(ROOT, "tools", "hubs", "interiors32"), os.path.join(ROOT, "tools", "hubs", "ahwahnee32")]

import kit  # noqa: E402

R2 = math.sqrt(2)
SUPER = 3       # the render is this many times the picture's size
STEPS = 2       # tones to a step of the palette ladder
CONTRAST = 1.45  # ladder steps for each doubling of the light

# kind: wood, cloth, stone, slab (stone worn smooth), metal, gloss, plain, glow (its own light: never shaded)
Mat = namedtuple("Mat", "color kind lift")


def mat(color, kind="plain", lift=0.0):
    """A stuff: palette name, hex or RGB; lift is a tone it is moved by."""
    if isinstance(color, str) and len(color) == 6 and color not in kit.C:
        color = tuple(int(color[i:i + 2], 16) for i in (0, 2, 4))
    c = kit.col(color)
    if kind in ("cloth", "gloss") and c in kit.C.values():
        # a hair off the palette: dyes keep their own hue in light and shade
        c = (c[0], c[1], c[2] + (1 if c[2] < 255 else -1))
    return Mat(c, kind, lift)


class Model:
    def __init__(self):
        self.v, self.f = [], []            # vertices, faces (index lists)
        self.fm, self.fo, self.fs = [], [], []  # each face's material, object, smooth
        self.g = []                        # each vertex's place in the grain (grain runs along x)
        self.n = 0
        self.mats: list[Mat] = []
        self.oid = 0
        self.rng = np.random.default_rng(7)
        self.decals = []
        self.air = False  # nothing under it: it stands on another piece
        self.fire = None  # painted flames (h, w, 4) laid over the finished picture
        self.after = None  # a last touch: takes the finished picture, returns it

    def decal(self, art, x, row, lit=True, oid=None):
        """Flat art (h, w, 4) on the last shape's surface, its corner at
        picture column x and row; it takes the light that falls there."""
        self.decals.append((np.asarray(art), int(x), int(row), lit, oid or self.oid))

    # -------------------------------------------------------------- basics

    def add(self, verts, faces, m: Mat, smooth=False, grain="x", part=False):
        """Adds a mesh. part=True keeps it in the last shape's object."""
        verts = np.asarray(verts, np.float32).reshape(-1, 3)
        if m not in self.mats:
            self.mats.append(m)
        if not part:
            self.oid += 1
        k = self.mats.index(m)
        self.v.append(verts)
        off = self.rng.uniform(0, 900, 3).astype(np.float32)
        order = {"x": (0, 1, 2), "z": (2, 0, 1), "y": (1, 0, 2)}[grain]
        self.g.append(verts[:, order] + off)
        for f in faces:
            self.f.append([int(i) + self.n for i in f])
            self.fm.append(k)
            self.fo.append(self.oid)
            self.fs.append(smooth)
        self.n += len(verts)

    def box(self, x0, x1, y0, y1, z0, z1, m, ch=0.8, grain=None, turn=0.0, tilt=0.0):
        """A block with its edges taken off by ch. turn: about its foot's
        middle, seen from the front (degrees); tilt: about x, leaning back."""
        s = np.array([x1 - x0, y1 - y0, z1 - z0], np.float32) / 2
        c = np.array([x1 + x0, y1 + y0, z1 + z0], np.float32) / 2
        ch = min(ch, *(s * 0.8))
        v, idx = [], {}
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    for ax in range(3):
                        p = np.array([sx, sy, sz]) * (s - ch)
                        p[ax] = (sx, sy, sz)[ax] * s[ax]
                        idx[sx, sy, sz, ax] = len(v)
                        v.append(p)
        f = []
        for ax in range(3):
            a, b = [k for k in range(3) if k != ax]
            for sgn in (-1, 1):
                ring = []
                for sa, sb in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    key = [0, 0, 0]
                    key[ax], key[a], key[b] = sgn, sa, sb
                    ring.append(idx[(*key, ax)])
                f.append(ring)
        for ax in range(3):  # the edges that run along ax
            a, b = [k for k in range(3) if k != ax]
            for sa in (-1, 1):
                for sb in (-1, 1):
                    k0, k1 = [0, 0, 0], [0, 0, 0]
                    k0[a], k0[b], k0[ax] = sa, sb, -1
                    k1[a], k1[b], k1[ax] = sa, sb, 1
                    f.append([idx[(*k0, a)], idx[(*k1, a)], idx[(*k1, b)], idx[(*k0, b)]])
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    f.append([idx[sx, sy, sz, 0], idx[sx, sy, sz, 1], idx[sx, sy, sz, 2]])
        v = np.array(v, np.float32)
        v = _spin(v, turn, tilt, s) + c
        if grain is None:
            grain = "xyz"[int(np.argmax(s))]
        self.add(v, f, m, grain=grain)

    def lathe(self, cx, cy, prof, m, flat=1.0, seg=20, grain="z", smooth=True, axis="z", part=False, lump=0.0):
        """A turned shape: prof is (radius, height) from the foot up. flat
        squashes it front to back. axis x or y lays it down."""
        a = np.linspace(0, 2 * math.pi, seg, endpoint=False)
        v, f = [], []
        for r, z in prof:
            rr = r * (1 + lump * self.rng.uniform(-1, 1, seg))
            v.append(np.stack([np.cos(a) * rr, np.sin(a) * rr * flat, np.full(seg, z)], 1))
        n = len(prof)
        for j in range(n - 1):
            for i in range(seg):
                k = (i + 1) % seg
                f.append([j * seg + i, j * seg + k, (j + 1) * seg + k, (j + 1) * seg + i])
        f.append(list(range(seg))[::-1])
        f.append([(n - 1) * seg + i for i in range(seg)])
        v = np.concatenate(v)
        if axis == "x":
            v = v[:, [2, 1, 0]] + [0, cy, cx]
        elif axis == "y":
            v = v[:, [0, 2, 1]] + [cx, 0, cy]
        else:
            v = v + [cx, cy, 0]
        self.add(v, f, m, smooth=smooth, grain=grain, part=part)

    def cyl(self, cx, cy, z0, z1, r, m, r1=None, flat=1.0, ch=0.7, **kw):
        r1 = r if r1 is None else r1
        ch = min(ch, r * 0.4, abs(z1 - z0) * 0.4)
        self.lathe(cx, cy, [(r - ch, z0), (r, z0 + ch), (r1, z1 - ch), (r1 - ch, z1)], m, flat=flat, **kw)

    def rod(self, x0, x1, y, z, r, m, **kw):
        """A round bar lying along x."""
        ch = min(0.7, r * 0.4)
        self.lathe(z, y, [(r - ch, x0), (r, x0 + ch), (r, x1 - ch), (r - ch, x1)], m, axis="x", grain="x", **kw)

    def disc(self, cx, cz, y0, y1, r, m, tall=1.0, **kw):
        """A round thing facing you: a clock, a wheel hub, a knob."""
        ch = min(0.7, r * 0.4, abs(y1 - y0) * 0.4)
        self.lathe(cx, cz, [(r - ch, y0), (r, y0 + ch), (r, y1)], m, axis="y", flat=tall, **kw)

    def ball(self, cx, cy, cz, r, m, ry=None, rz=None, sq=1.0, part=False, lump=0.0, seg=18):
        """A ball, squashed by ry and rz; sq under 1 squares it off like a cushion."""
        ry, rz = ry or r * 0.72, rz or r * 0.72
        nu, nv = seg, max(8, seg // 2)
        u = np.linspace(-math.pi, math.pi, nu, endpoint=False)
        w = np.linspace(-math.pi / 2, math.pi / 2, nv + 1)
        p = lambda t, e: np.sign(t) * np.abs(t) ** e
        v = [[p(np.cos(b), sq) * p(np.cos(a), sq), p(np.cos(b), sq) * p(np.sin(a), sq), p(np.sin(b), sq)] for b in w for a in u]
        v = np.array(v, np.float32)
        if lump:
            v *= (1 + lump * self.rng.uniform(-1, 1, len(v)))[:, None]
        v = v * [r, ry, rz] + [cx, cy, cz]
        f = [[j * nu + i, j * nu + (i + 1) % nu, (j + 1) * nu + (i + 1) % nu, (j + 1) * nu + i] for j in range(nv) for i in range(nu)]
        self.add(v, f, m, smooth=True, part=part)

    def cushion(self, x0, x1, y0, y1, z0, z1, m, sq=0.35, part=False, seg=36):
        self.ball((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, (x1 - x0) / 2, m, (y1 - y0) / 2, (z1 - z0) / 2, sq=sq, part=part, seg=seg)

    def tube(self, pts, r, m, r1=None, seg=8, part=False, grain="x"):
        """A round bar bent through pts: a leg, a cable, a stem, a horn."""
        pts = np.asarray(pts, np.float64)
        r1 = r if r1 is None else r1
        n = len(pts)
        v = []
        for i, p in enumerate(pts):
            d = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
            d /= np.linalg.norm(d) + 1e-9
            up = np.array([0, 1.0, 0]) if abs(d[1]) < 0.9 else np.array([1.0, 0, 0])
            a = np.cross(d, up)
            a /= np.linalg.norm(a)
            b = np.cross(d, a)
            rr = r + (r1 - r) * i / max(1, n - 1)
            for k in range(seg):
                t = 2 * math.pi * k / seg
                v.append(p + (a * math.cos(t) + b * math.sin(t)) * rr)
        f = [[i * seg + k, i * seg + (k + 1) % seg, (i + 1) * seg + (k + 1) % seg, (i + 1) * seg + k] for i in range(n - 1) for k in range(seg)]
        f += [list(range(seg))[::-1], [(n - 1) * seg + k for k in range(seg)]]
        self.add(v, f, m, smooth=True, part=part, grain=grain)

    def bar(self, p, q, w, m, d=None, part=False):
        """A squared stick from p to q, w wide and d deep."""
        self.tube([p, q], w / 2 * 1.25, m, seg=4, part=part)

    def sheet(self, fn, nu, nv, m, smooth=True, thick=0.0, grain="x", part=False):
        """A surface: fn(u, v) for u, v in 0..1 gives a point."""
        v = np.array([fn(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + 1)], np.float32)
        f = [[j * (nu + 1) + i, j * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i] for j in range(nv) for i in range(nu)]
        self.add(v, f, m, smooth=smooth, grain=grain, part=part)

    def plate(self, ring, y0, y1, m, grain="z", part=False):
        """A flat shape cut out of board: ring is (x, z) round its edge, y0 its
        front face and y1 its back."""
        n = len(ring)
        v = [(x, y0, z) for x, z in ring] + [(x, y1, z) for x, z in ring]
        f = [list(range(n)), [n + i for i in range(n)][::-1]] + [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)]
        self.add(v, f, m, grain=grain, part=part)

    def join(self, other: "Model", dx=0.0, dy=0.0, dz=0.0):
        """Stands another model in this one."""
        remap = []
        for mm in other.mats:
            if mm not in self.mats:
                self.mats.append(mm)
            remap.append(self.mats.index(mm))
        for v in other.v:
            self.v.append(v + np.array([dx, dy, dz], np.float32))
        self.g += other.g
        self.f += [[i + self.n for i in f] for f in other.f]
        self.fm += [remap[k] for k in other.fm]
        self.fo += [o + self.oid for o in other.fo]
        self.fs += other.fs
        self.decals += [(a, x + int(dx), r - int(round(dy + dz)), lit, o + self.oid) for a, x, r, lit, o in other.decals]
        self.n += other.n
        self.oid += other.oid


def _spin(v, turn, tilt, s):
    if tilt:
        t = math.radians(tilt)
        z = v[:, 2] + s[2]
        y = v[:, 1].copy()
        v = np.stack([v[:, 0], y * math.cos(t) + z * math.sin(t), z * math.cos(t) - y * math.sin(t) - s[2]], 1)
    if turn:
        t = math.radians(turn)
        z = v[:, 2] + s[2]
        x = v[:, 0].copy()
        v = np.stack([x * math.cos(t) + z * math.sin(t), v[:, 1], z * math.cos(t) - x * math.sin(t) - s[2]], 1)
    return v


# ------------------------------------------------------------------ Blender

KINDS = ["plain", "wood", "cloth", "stone", "metal", "gloss", "glow", "slab"]


def _materials():
    """One neutral Blender material for each kind of stuff: only how it takes
    the light differs, and the grain that shows in it."""
    out = []
    for kind in KINDS:
        m = bpy.data.materials.new(kind)
        m.use_nodes = True
        nt = m.node_tree
        bsdf = nt.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (0.5, 0.5, 0.5, 1)
        bsdf.inputs["Roughness"].default_value = {"metal": 0.38, "gloss": 0.22, "wood": 0.6}.get(kind, 0.95)
        bsdf.inputs["Specular IOR Level"].default_value = {"metal": 0.9, "gloss": 0.7, "wood": 0.25}.get(kind, 0.0)
        look = {"wood": ((0.03, 0.55, 0.55), 0.17, 2.0), "stone": ((0.16, 0.16, 0.16), 0.22, 3.0),
                "cloth": ((0.07, 0.07, 0.07), 0.04, 1.0), "slab": ((0.05, 0.05, 0.05), 0.06, 1.0)}.get(kind)
        if look:
            scale, much, detail = look
            at = nt.nodes.new("ShaderNodeAttribute")
            at.attribute_name = "grain"
            mp = nt.nodes.new("ShaderNodeMapping")
            mp.inputs["Scale"].default_value = scale
            nz = nt.nodes.new("ShaderNodeTexNoise")
            nz.inputs["Scale"].default_value = 1.0
            nz.inputs["Detail"].default_value = detail
            rm = nt.nodes.new("ShaderNodeMapRange")
            rm.inputs["From Min"].default_value, rm.inputs["From Max"].default_value = 0.3, 0.7
            rm.inputs["To Min"].default_value, rm.inputs["To Max"].default_value = 0.5 * (1 - much), 0.5 * (1 + much)
            nt.links.new(at.outputs["Vector"], mp.inputs["Vector"])
            nt.links.new(mp.outputs["Vector"], nz.inputs["Vector"])
            nt.links.new(nz.outputs["Fac"], rm.inputs["Value"])
            nt.links.new(rm.outputs["Result"], bsdf.inputs["Base Color"])
            if kind == "stone":
                bump = nt.nodes.new("ShaderNodeBump")
                bump.inputs["Strength"].default_value = 0.5
                bump.inputs["Distance"].default_value = 0.03
                nt.links.new(nz.outputs["Fac"], bump.inputs["Height"])
                nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
        out.append(m)
    ids = bpy.data.materials.new("ids")
    ids.use_nodes = True
    nt = ids.node_tree
    nt.nodes.clear()
    at = nt.nodes.new("ShaderNodeAttribute")
    at.attribute_name = "ids"
    em = nt.nodes.new("ShaderNodeEmission")
    o = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(at.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], o.inputs["Surface"])
    return out, ids


def _mesh(model: Model, name: str, mats):
    v = np.concatenate(model.v) * np.array([1, R2, R2], np.float32) * 0.01
    me = bpy.data.meshes.new(name)
    lens = np.array([len(f) for f in model.f], np.int32)
    loops = np.concatenate([np.asarray(f, np.int32) for f in model.f])
    me.vertices.add(len(v))
    me.vertices.foreach_set("co", v.ravel())
    me.loops.add(len(loops))
    me.loops.foreach_set("vertex_index", loops)
    me.polygons.add(len(lens))
    me.polygons.foreach_set("loop_start", np.concatenate([[0], np.cumsum(lens)[:-1]]).astype(np.int32))
    kinds = np.array([KINDS.index(m.kind) for m in model.mats], np.int32)
    for m in mats:
        me.materials.append(m)
    me.polygons.foreach_set("material_index", kinds[np.array(model.fm)])
    me.polygons.foreach_set("use_smooth", np.array(model.fs, bool))
    me.update(calc_edges=True)
    ga = me.attributes.new("grain", "FLOAT_VECTOR", "POINT")
    ga.data.foreach_set("vector", np.concatenate(model.g).ravel())
    ia = me.attributes.new("ids", "FLOAT_COLOR", "FACE")
    fo, fm = np.array(model.fo), np.array(model.fm)
    ia.data.foreach_set("color", np.stack([fm + 1, fo % 256, fo // 256, np.ones(len(fo))], 1).astype(np.float32).ravel() / np.array([256, 256, 256, 1] * len(fo), np.float32))
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def _pixels(path, w, h):
    im = bpy.data.images.load(path)
    im.colorspace_settings.name = "Non-Color"
    a = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    return a.reshape(h, w, 4)[::-1]


def render(model: Model, w: int, h: int, hidden: Model | None = None, floor=True, samples=20, up=1.0, sup=SUPER, soft=9.0, fill=0.34, sun_from=(-0.55, -0.42, 1.0), over: Model | None = None, quick=False):
    """Lights the model and returns (light, material, object, seen) at sup
    times the picture's size. up: how far the model's foot stands over the
    picture's bottom edge. hidden: things that only cast shadows. over: things
    that cast none (it shares model's list of stuffs)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    mats, ids = _materials()
    _mesh(model, "model", mats)
    if hidden and hidden.n:
        _mesh(hidden, "hidden", mats).visible_camera = False
    if over and over.n:
        ob = _mesh(over, "over", mats)
        ob.visible_shadow = ob.visible_diffuse = False
    if floor:
        g = Model()
        g.add([(-400, -300, 0), (w + 400, -300, 0), (w + 400, 300, 0), (-400, 300, 0)], [[0, 1, 2, 3]], mat("G3"))
        _mesh(g, "ground", mats).visible_camera = False
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.max_bounces = 3
    # one thread each: bake.py works on as many pieces at once as there are cores
    sc.render.threads_mode = "FIXED"
    sc.render.threads = int(os.environ.get("ROOM_THREADS", "1"))
    sc.render.resolution_x, sc.render.resolution_y = w * sup, h * sup
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Raw"
    sc.render.image_settings.file_format = "OPEN_EXR"
    sc.render.image_settings.color_depth = "32"
    sc.render.use_persistent_data = True
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(w, h) * 0.01
    cam.data.clip_end = 200
    # the middle of the picture is (w/2, h/2 - up) in x and z + y
    q = (h / 2 - up) * 0.01 / R2
    cam.location = (w * 0.005, q - 35, q + 35)
    cam.rotation_euler = (math.radians(45), 0, 0)
    sc.collection.objects.link(cam)
    sc.camera = cam
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.0
    sun.data.angle = math.radians(soft)
    sun.rotation_euler = mathutils.Vector(sun_from).to_track_quat("Z", "Y").to_euler()
    sc.collection.objects.link(sun)
    world = bpy.data.worlds.new("room")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (1, 1, 1, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = fill
    sc.world = world
    out = os.path.join(tempfile.gettempdir(), "solid_%d" % os.getpid())
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    if quick:
        sc.cycles.denoising_quality = "FAST"
        sc.cycles.denoising_prefilter = "NONE"
    sc.render.filepath = out + "_lit.exr"
    bpy.ops.render.render(write_still=True)
    sc.cycles.samples = 1
    sc.cycles.use_denoising = False
    sc.cycles.filter_width = 0.01
    sc.view_layers[0].material_override = ids
    sc.render.filepath = out + "_ids.exr"
    bpy.ops.render.render(write_still=True)
    W, H = w * sup, h * sup
    lit, idp = _pixels(out + "_lit.exr", W, H), _pixels(out + "_ids.exr", W, H)
    for e in ("_lit.exr", "_ids.exr"):
        os.remove(out + e)
    ii = np.round(idp * 256).astype(np.int32)
    seen = idp[..., 3] > 0.5
    return lit[..., 0] / np.maximum(lit[..., 3], 0.05), np.where(seen, ii[..., 0] - 1, -1), ii[..., 1] + ii[..., 2] * 256


# what an upright face in open light renders at: the material's own colour
FRONT = 0.42


def shade(m: Mat, amount: float):
    """The material's colour moved by its light. Palette colours climb their
    ladder; dyes and glazes keep their hue, a little warmer in the light and
    cooler in the shade."""
    if m.kind not in ("cloth", "gloss"):
        return kit.step(m.color, amount)
    return dye(m.color, amount)


def dye(color, amount):
    c = np.array(color, np.float32)
    if amount >= 0:
        c = c + (np.minimum(c * [1.42, 1.36, 1.22] + [14, 12, 4], 255) - c) * (1 - 0.6 ** amount)
    else:
        c = c * np.array([0.73, 0.7, 0.78], np.float32) ** -amount
    return tuple(int(v) for v in np.clip(np.round(c), 0, 255))


def shrink(light, mid, oid, sup=SUPER):
    """To picture size: each pixel is the thing that fills most of it, lit as
    that thing is there. Returns light, material (-1 nothing), object."""
    H, W = mid.shape[0] // sup, mid.shape[1] // sup
    cut = lambda a: a.reshape(H, sup, W, sup).transpose(0, 2, 1, 3).reshape(H, W, sup * sup)
    l, m, o = cut(light), cut(mid), cut(oid)
    key = np.where(m < 0, -1, m * 65536 + o)
    count = (key[..., :, None] == key[..., None, :]).sum(-1)
    # nothing wins only where it fills over half
    count = np.where(key < 0, count - 1, count)
    best = count.argmax(-1)[..., None]
    win = np.take_along_axis(key, best, -1)
    same = key == win
    return (l * same).sum(-1) / same.sum(-1), np.take_along_axis(m, best, -1)[..., 0], np.take_along_axis(o, best, -1)[..., 0]


def clean(t, passes=2, keep=None):
    """Lone pixels take the commonest tone round them."""
    h, w = t.shape
    for _ in range(passes):
        p = np.pad(t, 1, mode="edge")
        n = np.stack([p[1 + dy:h + 1 + dy, 1 + dx:w + 1 + dx] for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx])
        most = np.stack([(n == n[k]).sum(0) for k in range(8)]).argmax(0)
        lone = (n == t).sum(0) <= 1
        if keep is not None:
            lone &= ~keep
        t = np.where(lone, np.take_along_axis(n, most[None], 0)[0], t)
    return t


def amounts(light, front=FRONT):
    """Light as steps up or down the palette ladder."""
    a = np.log2(np.maximum(light, 1e-3) / front) * CONTRAST
    # the brightest and darkest are eased in, so nothing burns out
    return np.clip(np.where(a > 0.8, 0.8 + (a - 0.8) * 0.5, a), -3.0, 2.0)


def lips(oid):
    """Each shape's top edge catches the light and its foot loses it, so parts
    of one colour still stand apart. Only on shapes three rows or more tall."""
    o = np.pad(oid, 2, mode="edge")
    at = lambda d: o[2 + d:o.shape[0] - 2 + d, 2:-2]
    top = (at(-1) != oid) & (at(1) == oid) & (at(2) == oid)
    foot = (at(1) != oid) & (at(-1) == oid) & (at(-2) == oid)
    return np.where(top, 0.45, np.where(foot, -0.45, 0.0))


def paint(amount, mid, oid, mats, passes=2, decals=()):
    """The picture (h, w, 4): every pixel its material's colour, moved by its light."""
    h, w = mid.shape
    lift = np.array([m.lift for m in mats] + [0.0], np.float32)[mid]
    glow = np.array([m.kind == "glow" for m in mats] + [False])[mid]
    soft = np.array([m.kind == "cloth" for m in mats] + [False])[mid]
    amount = np.where(soft, amount * 1.45 - 0.1, amount) + lips(oid)
    q = np.round(np.where(glow, 0.0, amount) * STEPS + lift * STEPS).astype(np.int32)
    # smooth tones only inside one shape, so small things keep their edges
    q = clean(q + 64 + oid * 256, passes) % 256 - 64
    out = np.zeros((h, w, 4), np.uint8)
    for k in np.unique(mid[mid >= 0]):
        for s in np.unique(q[mid == k]):
            out[(mid == k) & (q == s)] = (*shade(mats[k], s / STEPS), 255)
    for art, x, row, lit, ob in decals:
        ah, aw = art.shape[:2]
        x0, y0, x1, y1 = max(0, x), max(0, row), min(w, x + aw), min(h, row + ah)
        if x1 <= x0 or y1 <= y0:
            continue
        sub = art[y0 - row:y1 - row, x0 - x:x1 - x]
        on = (sub[..., 3] >= 128) & (oid[y0:y1, x0:x1] == ob) & (mid[y0:y1, x0:x1] >= 0)
        qq = q[y0:y1, x0:x1] if lit else np.zeros(on.shape, np.int32)
        key = (sub[..., 0].astype(np.int64) << 24) | (sub[..., 1].astype(np.int64) << 16) | (sub[..., 2].astype(np.int64) << 8) | (qq + 64)
        area = out[y0:y1, x0:x1]
        for k in np.unique(key[on]):
            c = (int(k >> 24) & 255, int(k >> 16) & 255, int(k >> 8) & 255)
            area[on & (key == k)] = (*dye(c, (int(k & 255) - 64) / STEPS), 255)
    return out


def rim(a):
    """The dark line round a piece, one pixel outside it, each part in the
    deep shade of the colour it runs along."""
    op = a[..., 3] >= 128
    p = np.pad(op, 1)
    edge = ~op & (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:])
    c = np.pad(a[..., :3].astype(np.int32), ((1, 1), (1, 1), (0, 0)))
    c[~p] = 0
    near = np.stack([c[:-2, 1:-1], c[2:, 1:-1], c[1:-1, :-2], c[1:-1, 2:]])
    n = np.stack([p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]]).sum(0)
    mean = near.sum(0) / np.maximum(n, 1)[..., None]
    ink = np.array(kit.C["B0"], np.float32)
    dark = ink + (mean * 0.42 - ink) * 0.35
    a[edge, :3] = np.clip(np.round(dark / 6) * 6, 0, 255)[edge].astype(np.uint8)
    a[edge, 3] = 255
    return a


def picture(model: Model, w: int, h: int, up=1.0, line=True, **kw):
    """The model as a finished sprite (h, w, 4)."""
    light, mid, oid = shrink(*render(model, w, h, up=up, floor=not model.air, **kw))
    a = paint(amounts(light), mid, oid, model.mats, decals=model.decals)
    if model.fire is not None:
        on = (model.fire[..., 3] > 0) & (a[..., 3] > 0)
        a[on] = model.fire[on]
    a = rim(a) if line else a
    return model.after(a) if model.after else a
