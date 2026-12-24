#!/usr/bin/env python3
"""Lights the backpack icons in Blender.

Every icon is a list of shapes (tools/icons/native/specs). Here each shape is
raised into a solid: a ball bulges, a strap is a round cord, a plate has a
bevelled edge, and shapes painted later lie on the ones below them. The whole
relief gets a surface (wood grain, weave, grit, crust) and is lit by one sun
from the upper left, so shapes throw shadows on each other.

Only the light is kept: tools/icons/native/light.npz, one small grey picture
an icon. tools/icons/icon_set.py picks each pixel's palette tone by it, so the
icons keep their drawings, their 46 colours and their closed rim, and drawing
them needs no Blender.

    python tools/blender/props/icon_light.py [key ...] [--jobs N]
    python3 tools/icons/icon_set.py
"""
from __future__ import annotations

import argparse
import math
import os
import sys
from multiprocessing import get_context

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path[:] = [os.path.join(ROOT, "tools", "icons", "native")] + [p for p in sys.path if "/bpy/" not in p.replace(os.sep, "/")]

import numpy as np  # noqa: E402

UP = 6                  # relief points to an icon unit
CELL = 32 * UP
COLS = 6
OUT = 128               # light kept, pixels to an icon
# how each material breaks up the light: (kind, how strong)
SKIN = {
    "wood": ("grain", .30), "brown": ("grit", .16), "choc": ("grit", .18), "crust": ("grit", .34), "rust": ("grit", .30),
    "straw": ("grain", .24), "khaki": ("weave", .16), "tan": ("weave", .15), "cream": ("grit", .10), "paper": ("grit", .07),
    "stone": ("grit", .36), "leaf": ("grit", .20), "pine": ("grit", .30), "lime": ("grit", .18), "sage": ("grit", .20),
    "olive": ("weave", .18), "red": ("weave", .12), "crimson": ("weave", .12), "purple": ("weave", .12), "blue": ("weave", .12),
    "navy": ("weave", .12), "sky": ("weave", .08), "rose": ("grit", .12), "pink": ("grit", .12), "iron": ("grit", .10),
    "orange": ("grit", .14), "white": ("grit", .06),
}


def lumps(shape, sx, sy, seed):
    from scipy import ndimage as ndi  # noqa: PLC0415
    r = np.random.default_rng(seed)
    h, w = shape
    a = r.random((int(h / sy) + 3, int(w / sx) + 3))
    return ndi.zoom(a, (sy, sx), order=1)[:h, :w]


def relief(shapes, seed):
    """The icon as heights and lightness, UP points to a unit."""
    from painter import Cut, Detail  # noqa: PLC0415
    from scipy import ndimage as ndi  # noqa: PLC0415
    c = (np.arange(CELL) + .5) / UP
    X, Y = np.meshgrid(c, c)
    H, A = np.zeros((CELL, CELL)), np.zeros((CELL, CELL))
    for n, s in enumerate(shapes):
        if isinstance(s, Detail):
            continue
        m = s.mask(X, Y, 1 / 2)
        if isinstance(s, Cut):
            H[m], A[m] = 0, 0
            continue
        if not m.any():
            continue
        d = ndi.distance_transform_edt(np.pad(m, 1))[1:-1, 1:-1] / UP
        R = d.max()
        x0, x1, y0, y1 = X[m].min(), X[m].max(), Y[m].min(), Y[m].max()
        nx = np.clip((X - (x0 + x1) / 2) / max((x1 - x0) / 2, .5), -1, 1)
        ny = np.clip((Y - (y0 + y1) / 2) / max((y1 - y0) / 2, .5), -1, 1)
        edge = np.clip(d / min(1.3, R), 0, 1)
        lip = np.sqrt(1 - (1 - edge) ** 2) * min(1.1, R)
        if s.shade == "ball":
            h = .68 * R * np.sqrt(np.clip(1 - (1 - d / R) ** 2, 0, 1))
            h = ndi.gaussian_filter(np.where(m, h, 0), UP * .35)
        elif s.shade == "cyl":
            h = .8 * min((x1 - x0) / 2, 7) * np.sqrt(1 - .96 * nx ** 2) + lip * .5
        elif s.shade == "roll":
            h = .8 * min((y1 - y0) / 2, 7) * np.sqrt(1 - .96 * ny ** 2) + lip * .5
        else:
            h = lip
        # it lies on what is under it
        under = H[m & (H > 0)]
        base = .75 * float(np.percentile(under, 60)) + .35 if len(under) > .2 * m.sum() else .3
        kind, much = SKIN.get(s.mat, ("smooth", 0))
        g = np.zeros_like(H)
        if kind == "grain":
            long = (x1 - x0) >= (y1 - y0)
            g = lumps(H.shape, UP * (6 if long else .8), UP * (.8 if long else 6), seed + n) - .5
        elif kind == "grit":
            g = (lumps(H.shape, UP * 1.5, UP * 1.5, seed + n) + lumps(H.shape, UP * .8, UP * .8, seed + n + 99)) / 2 - .5
        elif kind == "weave":
            g = lumps(H.shape, UP * 3.4, UP * 2.2, seed + n) - .5
        H[m] = (base + h + g * much * 1.6)[m]
        A[m] = (.6 * (1 + g * much * 2))[m]
    return H, A


def sheet(job):
    """Render a few icons side by side; gives {key: light}."""
    keys, seeds = job
    import bpy  # noqa: PLC0415
    import render as icons  # noqa: PLC0415
    from mathutils import Vector  # noqa: PLC0415
    specs = icons.load()
    rows = math.ceil(len(keys) / COLS)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    mat = bpy.data.materials.new("m")
    mat.use_nodes = True
    nt = mat.node_tree
    p = nt.nodes["Principled BSDF"]
    p.inputs["Roughness"].default_value = .5
    at = nt.nodes.new("ShaderNodeAttribute")
    at.attribute_name = "light"
    nt.links.new(at.outputs["Fac"], p.inputs["Base Color"])
    for i, k in enumerate(keys):
        H, A = relief(specs[k](), seeds[i])
        ox, oy = (i % COLS) * 32, -(i // COLS) * 32
        c = (np.arange(CELL) + .5) / UP
        X, Y = np.meshgrid(c, c)
        co = np.stack([X + ox, -Y + oy, H], -1).reshape(-1, 3).astype(np.float32)
        q = np.arange(CELL * CELL).reshape(CELL, CELL)
        f = np.stack([q[1:, :-1], q[1:, 1:], q[:-1, 1:], q[:-1, :-1]], -1).reshape(-1, 4)
        me = bpy.data.meshes.new(k)
        me.vertices.add(len(co))
        me.vertices.foreach_set("co", co.ravel())
        me.loops.add(f.size)
        me.loops.foreach_set("vertex_index", f.ravel().astype(np.int32))
        me.polygons.add(len(f))
        me.polygons.foreach_set("loop_start", np.arange(0, f.size, 4, dtype=np.int32))
        at_ = me.attributes.new("light", "FLOAT", "POINT")
        at_.data.foreach_set("value", A.ravel().astype(np.float32))
        me.update()
        me.materials.append(mat)
        sc.collection.objects.link(bpy.data.objects.new(k, me))
    sc.render.engine = "CYCLES"
    sc.cycles.samples, sc.cycles.use_denoising, sc.cycles.max_bounces = 24, True, 2
    sc.render.threads_mode, sc.render.threads = "FIXED", 1
    sc.view_settings.view_transform = "Raw"
    W, Hh = COLS * 32, rows * 32
    k = OUT // 32
    sc.render.resolution_x, sc.render.resolution_y = W * k, Hh * k
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.sensor_fit, cam.data.ortho_scale = "ORTHO", "HORIZONTAL", W
    cam.location = (W / 2, -Hh / 2, 200)
    cam.data.clip_end = 900
    sc.collection.objects.link(cam)
    sc.camera = cam
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.data.angle = 3.6, math.radians(4)
    sun.rotation_euler = Vector((-.62, .78, .95)).to_track_quat("Z", "Y").to_euler()
    sc.collection.objects.link(sun)
    world = bpy.data.worlds.new("sky")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = .42
    sc.world = world
    path = os.path.join(os.environ.get("TMPDIR", "/tmp"), "icon_light_%d.png" % os.getpid())
    im = sc.render.image_settings
    im.file_format, im.color_mode, im.color_depth = "PNG", "BW", "16"
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    from PIL import Image  # noqa: PLC0415
    a = np.array(Image.open(path)).astype(np.float32) / 65535
    os.unlink(path)
    return {key: np.clip(a[(i // COLS) * OUT:(i // COLS + 1) * OUT, (i % COLS) * OUT:(i % COLS + 1) * OUT] * 200, 0, 255).astype(np.uint8)
            for i, key in enumerate(keys)}


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("keys", nargs="*")
    ap.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 2)))
    args = ap.parse_args()
    import zlib  # noqa: PLC0415

    import painter  # noqa: PLC0415
    import render as icons  # noqa: PLC0415
    specs = icons.load()
    keys = [k for k in sorted(specs) if not args.keys or k in args.keys]
    lots = [keys[i:i + COLS * 3] for i in range(0, len(keys), COLS * 3)]
    jobs = [(lot, [zlib.crc32(k.encode()) % 99991 for k in lot]) for lot in lots]
    kept = dict(np.load(painter.LIGHT_FILE)) if os.path.exists(painter.LIGHT_FILE) else {}
    made = {}
    with get_context("spawn").Pool(args.jobs, maxtasksperchild=1) as pool:
        for d in pool.imap_unordered(sheet, jobs):
            made.update(d)
    kept = {n: a for n, a in kept.items() if n.split(":")[0] not in made and n.split(":")[0] in specs}
    kept.update({"%s:%08x" % (k, painter.stamp(specs[k]())): a for k, a in made.items()})
    np.savez_compressed(painter.LIGHT_FILE, **{k: kept[k] for k in sorted(kept)})
    print("lit %d icons" % len(made))


if __name__ == "__main__":
    main()
