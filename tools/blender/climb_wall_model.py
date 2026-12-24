"""Models a pitch of climbing granite in Blender, lights it, and renders it.

The render is not used as it is: climb_wall_pixels.py turns it into the tone
numbers ClimbWall paints with, and the game still draws the line you climb
(cracks, holds, ledges, chalk) on top. bake_all.py runs the two together.

What Blender gives the wall that flat noise can't: granite broken into real
planes that each catch the light at their own angle, joints and exfoliation
shells with cast shadows under their lips, and loose flakes standing off the
face, all lit by one sun.

Scale: 1 cm = 1 picture pixel, so a 644 x 1104 pitch is a 6.44 m x 11.04 m
wall. The hold grid in the middle of the picture is kept low relief so the
holds stay easy to read.
"""

import math

import bpy
import mathutils
import numpy as np
from PIL import Image

# The hold grid in picture pixels (ClimbLayout.GRID_X * 2 .. + 5 columns).
GRID_L, GRID_R = 236, 536

# How each rock breaks. cell: picture area of a block; tall: how much taller
# than wide it is; ax, ay: how far blocks lean across and down; off: how far
# they stand proud of each other (cm); joints, shells, flakes: how many in a
# 1100 px pitch; span, thick: size of a shell (px, cm); bulge: slow swells (cm).
SAMPLE = {"cell": 26000, "tall": 3.3, "ax": 0.30, "ay": 0.08, "off": 4.0, "joints": 6, "shells": 5,
          "span": (90, 260), "thick": (8, 16), "flakes": 4, "bulge": 0.0}
ROCKS = {
    "golden": {},
    "orange": {"cell": 20000, "tall": 2.6, "ay": 0.11, "flakes": 6, "shells": 3},
    "dark": {"cell": 17000, "tall": 3.0, "off": 5.5, "joints": 9, "flakes": 5, "shells": 3},
    "pale": {"cell": 32000, "tall": 4.6, "ax": 0.26, "ay": 0.05, "joints": 7, "flakes": 3, "shells": 3},
    "elcap": {"cell": 46000, "tall": 5.0, "ax": 0.24, "ay": 0.05, "joints": 5, "flakes": 2, "shells": 3, "span": (160, 380)},
    "arches": {"cell": 48000, "tall": 2.4, "ax": 0.17, "joints": 3, "flakes": 1, "shells": 9, "span": (200, 480), "thick": (10, 20)},
    "apron": {"cell": 62000, "tall": 2.6, "ax": 0.15, "ay": 0.06, "joints": 3, "flakes": 1, "shells": 4, "span": (180, 420), "bulge": 7.0},
    "polished": {"cell": 90000, "tall": 2.0, "ax": 0.11, "ay": 0.05, "off": 2.0, "joints": 2, "flakes": 0, "shells": 3, "span": (200, 460), "thick": (5, 9), "bulge": 10.0},
    "dome": {"cell": 90000, "tall": 2.2, "ax": 0.12, "ay": 0.05, "off": 2.0, "joints": 2, "flakes": 0, "shells": 5, "span": (240, 520), "thick": (6, 11), "bulge": 9.0},
    "knobby": {"cell": 48000, "tall": 2.0, "ax": 0.18, "joints": 4, "flakes": 1, "shells": 2, "bulge": 5.0, "knobs": 46},
    "columbia": {"cell": 60000, "tall": 1.2, "ax": 0.2, "ay": 0.14, "off": 3.0, "joints": 1, "flakes": 0, "shells": 4, "span": (120, 300), "bulge": 16.0},
    "roof": {"cell": 20000, "tall": 0.7, "ax": 0.14, "ay": 0.2, "joints": 4, "flakes": 0, "shells": 2},
}


def character(pitch):
    c = {**SAMPLE, **ROCKS.get(pitch["rock"], {})}
    if pitch["style"] in ("slab", "dike") and pitch["rock"] in ("golden", "orange", "dark", "pale", "elcap", "arches"):
        # lower angled than the rest of its route: broader, smoother planes
        c.update(cell=c["cell"] * 1.8, ax=c["ax"] * 0.6, joints=c["joints"] // 2, flakes=0, bulge=6.0)
    return c


# --------------------------------------------------------------- the rock

def calm(xs):
    """How much relief is allowed at picture x: low over the hold grid."""
    t = np.clip(np.minimum(xs - (GRID_L - 70), (GRID_R + 70) - xs) / 100.0, 0.0, 1.0)
    return 1.0 - 0.45 * t * t * (3 - 2 * t)


def noise(shape, across, down, rng):
    """Smooth noise, about -1..1, with swells [across] x [down] px."""
    h, w = shape
    small = rng.normal(0, 0.5, (int(h / down) + 4, int(w / across) + 4)).astype(np.float32)
    big = Image.fromarray(small).resize((int(small.shape[1] * across), int(small.shape[0] * down)), Image.BICUBIC)
    y0, x0 = int(down), int(across)
    return np.asarray(big)[y0:y0 + h, x0:x0 + w]


def blocks(xs, ys, w, h, c, rng):
    """Blocks cut by joints, each a plane leaning its own way. The lines they
    meet on wander and chip, as broken stone does."""
    shape = xs.shape
    wx = xs + noise(shape, 90, 130, rng) * 9 + noise(shape, 14, 18, rng) * 2.4
    wy = ys + noise(shape, 130, 90, rng) * 12 + noise(shape, 18, 14, rng) * 3
    n = max(int(w * h / c["cell"]), 6)
    cx, cy = rng.uniform(-40, w + 40, n), rng.uniform(-60, h + 60, n)
    best = np.full(shape, 1e12, np.float32)
    owner = np.zeros(shape, np.int32)
    for i in range(n):
        d = (wx - cx[i]) ** 2 + ((wy - cy[i]) / c["tall"]) ** 2
        near = d < best
        owner[near] = i
        best[near] = d[near]
    ax, ay = rng.normal(0, c["ax"], n), rng.normal(0, c["ay"], n)
    off = rng.normal(0, c["off"], n)
    z = ax[owner] * (xs - cx[owner]) + ay[owner] * (ys - cy[owner]) + off[owner]
    # no step is so tall that its shadow swallows the face beside it
    return 24.0 * np.tanh(z / 24.0)


def joints(z, xs, ys, w, h, count, rng):
    """Long wandering cracks a few cm deep, mostly clear of the hold grid so
    they aren't mistaken for the line."""
    for _ in range(count):
        x0 = rng.uniform(10, w - 60)
        if w < 1000 and GRID_L - 20 < x0 < GRID_R + 20 and rng.random() < 0.7:
            x0 = rng.choice([rng.uniform(10, GRID_L - 30), rng.uniform(GRID_R + 30, w - 50)])
        y0, long = rng.uniform(-100, h), rng.uniform(120, 520)
        k = (ys - y0) / long
        path = x0 + rng.normal(0, 0.12) * (ys - y0) + 6 * np.sin((ys - y0) * 0.02 + x0)
        fade = np.sqrt(np.clip(np.sin(np.clip(k, 0, 1) * math.pi), 0, 1))
        z -= np.clip(1 - np.abs(xs - path) / 3.0, 0, 1) * rng.uniform(3, 8) * fade


def shells(z, xs, ys, w, h, c, count, rng):
    """Exfoliation: under an arch-shaped lip the face steps back, then comes
    out again slowly, so only the lip shows."""
    for _ in range(count):
        span = rng.uniform(*c["span"])
        cx, cy = rng.uniform(0, w), rng.uniform(40, h - 40)
        rise = span * rng.uniform(0.18, 0.36)
        thick, long = rng.uniform(*c["thick"]), rng.uniform(140, 320)
        t = (xs - cx) / span + 0.5
        arch = np.sin(np.clip(t, 0, 1) * math.pi)
        d = ys - (cy - arch * rise + (t - 0.5) * span * rng.uniform(-0.2, 0.2))
        z -= np.where(d > 0, thick * np.clip(d / 3.0, 0, 1) * np.clip(1 - d / long, 0, 1) * arch ** 2, 0)


def knobs(z, xs, ys, w, h, count, rng):
    """Feldspar knobs, in loose clusters."""
    for _ in range(count):
        gx, gy = rng.uniform(20, w - 80), rng.uniform(20, h - 20)
        for _ in range(rng.integers(1, 5)):
            x, y, r = gx + rng.normal(0, 26), gy + rng.normal(0, 20), rng.uniform(4, 10)
            x0, x1, y0, y1 = (int(max(v, 0)) for v in (x - r, x + r + 1, y - r, y + r + 1))
            d = ((xs[y0:y1, x0:x1] - x) / r) ** 2 + ((ys[y0:y1, x0:x1] - y) / (r * 0.8)) ** 2
            z[y0:y1, x0:x1] += np.sqrt(np.clip(1 - d, 0, 1)) * r * 0.9


def snow(z, xs, ys, w, h, cups, rng):
    """Wind-packed drifts; with [cups], the bowls the summer sun melts."""
    z += noise(z.shape, 210, 90, rng) * 15 + noise(z.shape, 90, 26, rng) * 4
    if not cups:
        return
    bowl = np.full(z.shape, 1.0, np.float32)
    step = 84
    for gy in range(-step, h + step, int(step * 0.62)):
        for gx in range(-step, w + step, step):
            x, y, r = gx + rng.uniform(-40, 40), gy + rng.uniform(-24, 24), step * rng.uniform(0.8, 1.3)
            x0, x1, y0, y1 = (int(max(v, 0)) for v in (x - r, x + r, y - r, y + r))
            d = ((xs[y0:y1, x0:x1] - x) / r) ** 2 + ((ys[y0:y1, x0:x1] - y) / (r * 0.62)) ** 2
            bowl[y0:y1, x0:x1] = np.minimum(bowl[y0:y1, x0:x1], d)
    z += np.minimum(bowl, 0.7) * 24 * calm(xs) ** 1.6


def heightfield(pitch, rng):
    """Height of the face in cm at every pixel."""
    w, h = pitch["w"], pitch["h"]
    ys, xs = np.mgrid[0:h + 1, 0:w + 1].astype(np.float32)
    z = np.zeros(xs.shape, np.float32)
    many = w * h / (644 * 1104)
    if pitch["style"] == "snow":
        snow(z, xs, ys, w, h, "suncups" in pitch["deco"], rng)
    elif pitch["style"] == "ice":
        c = {"cell": 24000, "tall": 0.9, "ax": 0.2, "ay": 0.16, "off": 4.0}
        z += blocks(xs, ys, w, h, c, rng) + noise(z.shape, 60, 40, rng) * 4
        joints(z, xs, ys, w, h, 5, rng)
    else:
        c = character(pitch)
        z += blocks(xs, ys, w, h, c, rng) + noise(z.shape, 170, 230, rng) * c["bulge"]
        joints(z, xs, ys, w, h, round(c["joints"] * many), rng)
        shells(z, xs, ys, w, h, c, round(c["shells"] * many), rng)
        z -= z.mean()
        if w < 1000:
            z *= calm(xs)
        knobs(z, xs, ys, w, h, c.get("knobs", 0), rng)
    return z - z.mean()


def mesh(name, verts, faces):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def displace(ob, kind, scale, strength):
    tex = bpy.data.textures.new(kind, kind)
    tex.noise_scale = scale
    mod = ob.modifiers.new(kind, "DISPLACE")
    mod.texture = tex
    mod.strength = strength
    mod.texture_coords = "GLOBAL"


def wall(z):
    gh, gw = z.shape
    ys, xs = np.mgrid[0:gh, 0:gw].astype(np.float32)
    verts = np.stack([xs.ravel(), -ys.ravel(), z.ravel()], 1).astype(np.float32) * 0.01
    idx = np.arange(gh * gw, dtype=np.int32).reshape(gh, gw)
    faces = np.stack([idx[:-1, :-1], idx[1:, :-1], idx[1:, 1:], idx[:-1, 1:]], -1).reshape(-1, 4)
    me = bpy.data.meshes.new("wall")
    me.vertices.add(len(verts))
    me.vertices.foreach_set("co", verts.ravel())
    me.loops.add(faces.size)
    me.loops.foreach_set("vertex_index", faces.ravel())
    me.polygons.add(len(faces))
    me.polygons.foreach_set("loop_start", np.arange(len(faces), dtype=np.int32) * 4)
    me.update(calc_edges=True)
    ob = bpy.data.objects.new("wall", me)
    bpy.context.collection.objects.link(ob)
    # the stone's grain, from Blender's own textures: weathering and crystals
    displace(ob, "CLOUDS", 0.09, 0.002)
    displace(ob, "VORONOI", 0.035, 0.0015)


def flake(z, x, y, rng):
    """A loose flake: a tapering plate with broken edges, standing off the
    face at its foot."""
    tall, wide, thick = rng.uniform(80, 180), rng.uniform(16, 34), rng.uniform(5, 9)
    gh, gw = z.shape
    side = []
    for k in range(9):
        t = k / 8
        half = wide * (math.sin(min(t * 1.15 + 0.06, 1.0) * math.pi * 0.62) ** 0.8) * rng.uniform(0.82, 1.1) * min(1.0, (1.12 - t) * 3.2)
        side.append((t, half))
    lean = rng.normal(0, 0.1) * tall
    ring = [(x - half + lean * t, y - tall / 2 + tall * t) for t, half in side]
    ring += [(x + half + lean * t, y - tall / 2 + tall * t) for t, half in reversed(side)]
    def ground(px, py):
        return float(z[int(np.clip(py, 0, gh - 1)), int(np.clip(px, 0, gw - 1))])
    base = np.mean([ground(*p) for p in ring])
    n = len(ring)
    front = [(px * 0.01, -py * 0.01, (base + thick * (0.7 + 0.7 * (py - y + tall / 2) / tall)) * 0.01) for px, py in ring]
    back = [(px, py, (base - 30) * 0.01) for px, py, _ in front]
    faces = [list(range(n))] + [[i, i + n, (i + 1) % n + n, (i + 1) % n] for i in range(n)]
    ob = mesh("flake", front + back, faces)
    bev = ob.modifiers.new("bevel", "BEVEL")
    bev.width = 0.015


# --------------------------------------------------------------- the scene

def build(pitch, rng):
    """The pitch's whole scene, all but where the sun is."""
    w, h = pitch["w"], pitch["h"]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    z = heightfield(pitch, rng)
    wall(z)
    if pitch["style"] not in ("snow", "ice"):
        top = pitch["top"]
        ledges = [(top + 8.5) * 48 + 14, 8.5 * 48 + 14]
        for _ in range(character(pitch)["flakes"]):
            # beside the line and clear of the ledges
            x = rng.uniform(30, GRID_L - 50) if rng.random() < 0.85 else rng.uniform(GRID_R, GRID_R + 20)
            y = rng.uniform(60, h - 60)
            if min(abs(y - l) for l in ledges) > 95:
                flake(z, x, y, rng)

    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 12
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.view_settings.view_transform = "Standard"
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_depth = "16"
    sc.render.image_settings.color_mode = "BW"
    # one plain granite: the colour comes later, from the game's own ramp
    mat = bpy.data.materials.new("granite")
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.6, 0.6, 0.6, 1)
    bsdf.inputs["Roughness"].default_value = 0.95
    for ob in sc.objects:
        ob.data.materials.append(mat)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(w, h) * 0.01
    cam.location = (w * 0.005, -h * 0.005, 5.0)
    sc.collection.objects.link(cam)
    sc.camera = cam
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.6
    sun.data.angle = math.radians(1.5)
    sc.collection.objects.link(sun)
    world = bpy.data.worlds.new("sky")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (1, 1, 1, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.16
    sc.world = world


def render(path, from_right=False):
    """The sun stands high on the left, or on the right for the morning."""
    toward = mathutils.Vector((0.66 if from_right else -0.66, 0.5, 0.62))
    bpy.data.objects["sun"].rotation_euler = toward.to_track_quat("Z", "Y").to_euler()
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
