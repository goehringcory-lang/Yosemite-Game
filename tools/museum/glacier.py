#!/usr/bin/env python3
"""The Museum's working model of how the Valley was made: five blocks of
country cut open at the front, modelled in Blender and brought down to the
game's pixels (tools/blender/rooms/art/block_<stage>.png;
tools/blender/rooms/museum_displays.py stands them on their table).

    python tools/museum/glacier.py [stage ...]     # pip install bpy numpy pillow

0 magma cooling under volcanoes, 1 the river's V-shaped canyon, 2 ice,
3 the last lake behind its moraine, 4 today.
"""
import math
import os
import sys

import bpy
import mathutils
import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "tools", "blender", "rooms", "art")
W, H = 208, 156          # the picture
NX, NY = 260, 170        # the ground's grid
SX, SY = 10.0, 6.5       # the block's size
DEEP = -2.3              # its underside

ROCK, LIT = (0.60, 0.58, 0.56), (0.74, 0.71, 0.66)
FOREST, MEADOW, ICE = (0.20, 0.33, 0.20), (0.50, 0.58, 0.27), (0.80, 0.90, 0.97)
WATER, SAND, OLD = (0.20, 0.45, 0.62), (0.72, 0.62, 0.42), (0.42, 0.34, 0.33)
SNOW, LAVA = (0.95, 0.96, 0.98), (0.93, 0.42, 0.14)


def noise(x, y, scale, seed):
    """Smooth value noise, 0 to 1."""
    rng = np.random.default_rng(seed)
    g = rng.random((64, 64))
    u, v = x * scale + 20, y * scale + 20
    i, j = np.floor(u).astype(int), np.floor(v).astype(int)
    fu, fv = u - i, v - j
    fu, fv = fu * fu * (3 - 2 * fu), fv * fv * (3 - 2 * fv)
    at = lambda a, b: g[a % 64, b % 64]
    return (at(i, j) * (1 - fu) + at(i + 1, j) * fu) * (1 - fv) + (at(i, j + 1) * (1 - fu) + at(i + 1, j + 1) * fu) * fv


def fractal(x, y, scale, seed, n=4):
    return sum(noise(x, y, scale * 2 ** k, seed + k) / 2 ** k for k in range(n)) / sum(1 / 2 ** k for k in range(n))


def bed(x, y, stage):
    """The rock itself, without what fills it."""
    r = fractal(x, y, 0.7, 5) - 0.5
    mid = 0.5 * np.sin(y * 0.75 + 0.4)
    d = np.abs(x - mid)
    if stage == 0:
        z = 0.15 + 0.5 * r
        for cx, cy, h, w in ((-2.7, 4.3, 1.9, 1.5), (0.6, 5.0, 2.3, 1.7), (3.3, 3.6, 1.7, 1.4)):
            q = np.hypot(x - cx, y - cy)
            cone = h * np.clip(1 - q / w, 0, 1) ** 1.25
            z += np.where(q < 0.16, cone - 0.22, cone)
        return z
    rim = 1.55 + 0.5 * r + 0.035 * y
    if stage == 1:
        return np.minimum(rim + 0.05, -0.55 + 1.35 * d ** 0.85 + 0.35 * r)
    # a trough: flat below, sheer above
    wide = 1.55 + 0.22 * np.sin(y * 2.1) + 0.25 * r
    wall = np.clip((d - wide) / 0.55, 0, 1)
    z = -1.35 + 0.25 * d ** 2 / 2.4 + (rim + 1.2) * wall ** 0.55
    z = np.minimum(z, rim)
    # a dome on the rim with its sheer face to the Valley, and a great prow opposite
    q = ((x - 3.0) / 0.95) ** 2 + ((y - 4.7) / 0.95) ** 2
    dome = rim + 1.25 * np.sqrt(np.clip(1 - q, 0, 1))
    z = np.where((q < 1) & (x > 2.45), np.maximum(z, dome), z)
    q = ((x + 2.7) / 0.9) ** 2 + ((y - 2.7) / 0.8) ** 2
    z = np.where(q < 1, np.maximum(z, rim + 0.35 * np.sqrt(np.clip(1 - q, 0, 1))), z)
    return z


def ground(x, y, stage):
    """Heights of what you see from above, and its colours."""
    b = bed(x, y, stage)
    r, fine = fractal(x, y, 1.6, 40), fractal(x, y, 5.0, 60, 2)
    mid = 0.5 * np.sin(y * 0.75 + 0.4)
    d = np.abs(x - mid)
    gy, gx = np.gradient(b, SY / (NY - 1), SX / (NX - 1))
    steep = np.hypot(gx, gy)
    col = np.where((fine > 0.5)[..., None], LIT, ROCK).astype(np.float64)
    z = b.copy()

    def paint(m, c):
        col[m] = c
    if stage == 0:
        paint(steep >= 0, OLD)
        paint((b < 0.55) & (r > 0.42), FOREST)
        paint(b > 1.55, SNOW)
        for cx, cy in ((-2.7, 4.3), (0.6, 5.0), (3.3, 3.6)):
            paint(np.hypot(x - cx, y - cy) < 0.17, LAVA)
        return z, col
    flat = steep < 1.1
    paint(flat & (b > 0.4) & (r > 0.42), FOREST)
    if stage == 1:
        paint(~flat & (r > 0.56), FOREST)
        river = d < 0.13
        z[river] -= 0.05
        paint(river, WATER)
    elif stage == 2:
        top = 1.12 + 0.05 * y - 0.05 * d ** 2 + 0.05 * (fine - 0.5)
        ice = top > b
        z = np.where(ice, top, z)
        paint(ice, ICE)
        crack = np.sin(y * 13 + 1.7 * d ** 2 + 3 * r) > 0.9
        z[ice & crack] -= 0.07
        paint(ice & crack, (0.45, 0.68, 0.84))
        for off in (-0.45, 0.6):
            paint(ice & (np.abs(x - mid - off - 0.15 * (r - 0.5)) < 0.05), (0.42, 0.40, 0.40))
        paint(flat & ~ice & (r > 0.35), SNOW)
        paint(flat & ~ice & (r <= 0.35), LIT)
    elif stage == 3:
        level = -0.55
        lake = b < level
        ridge = level + (0.55 + 0.25 * (r - 0.5)) * np.exp(-((y - 1.45 - 0.15 * d ** 2) / 0.24) ** 2)
        moraine = lake & (ridge > level + 0.03)
        z = np.where(lake, np.maximum(level, np.where(moraine, ridge, level)), z)
        paint(lake, WATER)
        paint(lake & (np.abs(b - level) < 0.12), (0.36, 0.62, 0.70))
        paint(moraine, (0.50, 0.44, 0.38))
        below = lake & (y < 1.4) & ~moraine
        z[below] = level - 0.12
        paint(below, SAND)
        paint(below & (np.abs(x - 0.35 * np.sin(y * 5)) < 0.1), WATER)
    else:
        level = -0.45
        floor = b < level
        z = np.where(floor, level + 0.03 * r, z)
        paint(floor, MEADOW)
        paint(floor & (r > 0.52), FOREST)
        # rubble at the walls' feet
        talus = (b >= level) & (b < level + 0.35)
        z[talus] = level + 0.2 * (1 - (b[talus] - level) / 0.35) + 0.12 * fine[talus]
        paint(talus, (0.55, 0.52, 0.49))
        river = np.abs(x - mid - 0.5 * np.sin(y * 2.6)) < 0.11
        z[river & floor] -= 0.05
        paint(river & floor, WATER)
    return z, col


def face(stage, w=1200, h=620, ztop=2.6):
    """The cut front of the block, as a picture: what lies under what."""
    x = np.linspace(-SX / 2, SX / 2, w)
    y0 = np.zeros_like(x)
    zz = np.linspace(ztop, DEEP, h)[:, None]
    xx = np.broadcast_to(x, (h, w))
    top = np.interp(x, np.linspace(-SX / 2, SX / 2, NX), ground(*np.meshgrid(np.linspace(-SX / 2, SX / 2, NX), np.linspace(0, SY, NY)), stage)[0][0])
    b = bed(x, y0, stage)
    n = fractal(xx, np.broadcast_to(zz, (h, w)), 1.1, 90)
    spk = np.random.default_rng(3).random((h // 5 + 1, w // 5 + 1)).repeat(5, 0).repeat(5, 1)[:h, :w]
    col = np.where((n > 0.5)[..., None], (0.66, 0.62, 0.60), (0.58, 0.55, 0.55)).astype(np.float64)
    col[spk > 0.95] = (0.34, 0.33, 0.36)
    col[spk < 0.05] = (0.85, 0.80, 0.76)
    # old seams in the granite
    seam = np.abs(np.sin(xx * 0.9 + zz * 1.4 + 2 * n)) < 0.02
    col[seam] = (0.44, 0.42, 0.44)
    if stage == 0:
        col[:] = np.where((np.sin(zz * 9 + 3 * n + xx * 0.4) > 0)[..., None], OLD, (0.50, 0.40, 0.36))
        for cx, cz, rx, rz, heat in ((-2.6, -1.35, 1.7, 0.75, 0), (0.7, -1.55, 1.9, 0.62, 1), (3.3, -1.15, 1.35, 0.8, 0.45)):
            q = ((xx - cx) / rx) ** 2 + ((zz - cz) / rz) ** 2 + 0.7 * (n - 0.5)
            cool, hot = np.array((0.70, 0.62, 0.58)), np.array(LAVA)
            c = cool * (1 - heat) + hot * heat
            m = q < 1
            col[m] = c
            col[m & (spk > 0.86)] = c * 0.72
            col[m & (q > 0.86)] = c * 0.8
            col[m & (q < 0.35)] = c * (1 - 0.5 * heat) + np.array((1.0, 0.78, 0.30)) * 0.5 * heat
            pipe = (np.abs(xx - cx - 0.12 * np.sin(zz * 5)) < 0.07) & (zz > cz)
            col[pipe] = LAVA
    fill = zz > b
    if stage == 2:
        col[fill] = np.where((np.sin(zz * 26 + 2 * n) > 0.2)[..., None], (0.66, 0.83, 0.94), (0.76, 0.90, 0.97))[fill]
        col[fill & (zz < b + 0.12)] = (0.45, 0.50, 0.56)
    elif stage in (3, 4):
        band = np.sin(zz * 21 + 2.4 * n)
        col[fill] = np.where((band > 0.1)[..., None], SAND, (0.58, 0.48, 0.34))[fill]
        col[fill & (zz < b + 0.14)] = (0.47, 0.44, 0.42)
    a = (zz <= top + 0.004).astype(np.float64)
    edge = (zz > top - 0.035) & (zz <= top)
    col[edge] = col[edge] * 0.65
    return np.dstack([col, a])


def srgb(c):
    c = np.asarray(c, np.float64)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def material(name, build):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    build(nt, out)
    return m


def scene(stage):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    x, y = np.meshgrid(np.linspace(-SX / 2, SX / 2, NX), np.linspace(0, SY, NY))
    z, col = ground(x, y, stage)
    me = bpy.data.meshes.new("land")
    verts = np.dstack([x, y, z]).reshape(-1, 3)
    i = np.arange(NX * NY).reshape(NY, NX)
    quads = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
    me.from_pydata(verts.tolist(), [], quads.tolist())
    attr = me.color_attributes.new("c", "FLOAT_COLOR", "POINT")
    attr.data.foreach_set("color", np.concatenate([srgb(col).reshape(-1, 3), np.ones((NX * NY, 1))], 1).astype(np.float32).ravel())

    def land(nt, out):
        a, b = nt.nodes.new("ShaderNodeVertexColor"), nt.nodes.new("ShaderNodeBsdfDiffuse")
        a.layer_name = "c"
        nt.links.new(a.outputs[0], b.inputs[0])
        nt.links.new(b.outputs[0], out.inputs[0])
    me.materials.append(material("land", land))
    sc.collection.objects.link(bpy.data.objects.new("land", me))

    # the cut front
    art = face(stage)
    h, w = art.shape[:2]
    img = bpy.data.images.new("face", w, h, alpha=True, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(np.dstack([srgb(art[..., :3]), art[..., 3:]])[::-1].astype(np.float32).ravel())

    def cut(nt, out):
        t, d, c, mix = (nt.nodes.new("ShaderNode" + k) for k in ("TexImage", "BsdfDiffuse", "BsdfTransparent", "MixShader"))
        t.image, t.interpolation = img, "Closest"
        nt.links.new(t.outputs[0], d.inputs[0])
        nt.links.new(t.outputs[1], mix.inputs[0])
        nt.links.new(c.outputs[0], mix.inputs[1])
        nt.links.new(d.outputs[0], mix.inputs[2])
        nt.links.new(mix.outputs[0], out.inputs[0])
    me = bpy.data.meshes.new("cut")
    me.from_pydata([(-SX / 2, 0, DEEP), (SX / 2, 0, DEEP), (SX / 2, 0, 2.6), (-SX / 2, 0, 2.6)], [], [(0, 1, 2, 3)])
    uv = me.uv_layers.new()
    for k, c in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))):
        uv.data[k].uv = c
    me.materials.append(material("cut", cut))
    sc.collection.objects.link(bpy.data.objects.new("cut", me))

    # its right-hand side, seen a little
    side_v, side_f = [], []
    for k in range(NY):
        side_v += [(SX / 2, y[k, -1], z[k, -1]), (SX / 2, y[k, -1], DEEP)]
        if k:
            side_f.append((2 * k - 2, 2 * k - 1, 2 * k + 1, 2 * k))

    def plain(c):
        def build(nt, out):
            b = nt.nodes.new("ShaderNodeBsdfDiffuse")
            b.inputs[0].default_value = (*srgb(c), 1)
            nt.links.new(b.outputs[0], out.inputs[0])
        return build

    def solid(name, v, f, c):
        m = bpy.data.meshes.new(name)
        m.from_pydata(v, [], f)
        m.materials.append(material(name, plain(c)))
        sc.collection.objects.link(bpy.data.objects.new(name, m))
    solid("side", side_v, side_f, OLD if stage == 0 else (0.56, 0.53, 0.53))
    # the walnut tray it stands in
    a, b, t = SX / 2 + 0.3, SY + 0.3, DEEP - 0.3
    box = [(sx * a, yy, zz) for zz in (t, DEEP) for sx, yy in ((-1, -0.3), (1, -0.3), (1, b), (-1, b))]
    solid("tray", box, [(0, 1, 5, 4), (1, 2, 6, 5), (4, 5, 6, 7)], (0.40, 0.25, 0.16))

    # trees, small cones; and the waterfall today
    if stage in (1, 4):
        rng = np.random.default_rng(11)
        green = np.all(np.isclose(col, FOREST), -1)
        ys, xs = np.nonzero(green)
        pick = rng.choice(len(ys), min(700, len(ys)), replace=False)
        v, f = [], []
        for k in pick:
            cx, cy, cz = x[ys[k], xs[k]], y[ys[k], xs[k]], z[ys[k], xs[k]]
            s = rng.uniform(0.7, 1.25)
            n0 = len(v)
            v += [(cx + 0.055 * s * math.cos(q), cy + 0.055 * s * math.sin(q), cz) for q in np.arange(5) * math.tau / 5] + [(cx, cy, cz + 0.24 * s)]
            f += [(n0 + q, n0 + (q + 1) % 5, n0 + 5) for q in range(5)]
        solid("trees", v, f, (0.17, 0.30, 0.19))
    if stage == 4:
        yy = 4.0
        row = int(yy / SY * (NY - 1))
        xs = np.arange(NX)[(x[row] < -1.2) & (x[row] > -2.7)]
        path = [(x[row, k] + 0.03, z[row, k] + 0.04) for k in xs if z[row, k] > -0.42]
        v = [(px, yy + s, pz) for px, pz in path for s in (-0.07, 0.07)]
        solid("fall", v, [(2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2) for k in range(len(path) - 1)], SNOW)

    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.data.angle = 3.1, 0.03
    sun.data.color = (1.0, 0.94, 0.84)
    sun.rotation_euler = mathutils.Vector((0.75, 0.55, -1.0)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(sun)
    sc.world = bpy.data.worlds.new("w")
    sc.world.use_nodes = True
    sc.world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.66, 0.9, 1)
    sc.world.node_tree.nodes["Background"].inputs[1].default_value = 0.75
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", 12.4
    aim, eye = mathutils.Vector((0.25, 3.0, -0.35)), mathutils.Vector((3.4, -14.0, 11.0))
    cam.location = eye
    cam.rotation_euler = (aim - eye).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.engine = "CYCLES"
    sc.cycles.samples, sc.cycles.use_denoising = 24, True
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = W * 2, H * 2
    return sc


def pixels(path):
    """Down to the picture's own pixels: colours in even steps, a dark rim."""
    im = np.asarray(Image.open(path).convert("RGBA").resize((W, H), Image.BOX)).astype(np.float64)
    a = im[..., 3] > 127
    rgb = im[..., :3] / np.maximum(im[..., 3:] / 255, 1e-3)
    q = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).quantize(96, dither=Image.Dither.NONE).convert("RGB")
    rgb = np.asarray(q).astype(np.uint8).copy()
    pad = np.pad(a, 1)
    near = pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]
    rim = near & ~a
    rgb[rim] = (42, 31, 26)
    return Image.fromarray(np.dstack([rgb, np.where(a | rim, 255, 0).astype(np.uint8)]), "RGBA")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for s in [int(a) for a in sys.argv[1:]] or range(5):
        sc = scene(s)
        sc.render.filepath = "/tmp/museum_glacier.png"
        bpy.ops.render.render(write_still=True)
        pixels("/tmp/museum_glacier.png").save(os.path.join(OUT, "block_%d.png" % s))
