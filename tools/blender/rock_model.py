"""Models the boulders in Blender: each keeps the outline it stands and blocks
in, swelled up into a rock with broken planes, cracks and grain, and lit by the
game's sun. The light goes back to tools/art32/rocks32.py as tone numbers.

    python tools/art32/rocks32.py --outlines /tmp/rocks
    python tools/blender/rock_model.py /tmp/rocks
    python tools/art32/rocks32.py

Needs bpy, numpy, scipy and Pillow.
"""

import glob
import math
import os
import sys
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy
import mathutils
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

import ground_model as G

OUT = os.path.join(HERE, "../art32/rock_tones")
PAD = 12
FINE = 3  # the rock is modelled this many times finer than its picture


def smooth_noise(shape, size, rng):
    f = ndi.gaussian_filter(rng.standard_normal(shape).astype(np.float32), size / 2.6)
    return f / (f.std() * 2 + 1e-9)


def swell(mask, rng):
    """How far the rock comes toward the eye at each pixel of its outline."""
    inside = ndi.distance_transform_edt(mask)
    deep = min(inside.max(), 90.0 * FINE)
    t = np.clip(inside / deep, 0, 1)
    h, w = mask.shape
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    warp = 2.0 * FINE
    xw, yw = xs + smooth_noise(mask.shape, 16 * FINE, rng) * warp, ys + smooth_noise(mask.shape, 16 * FINE, rng) * warp
    # an egg as wide and tall as the rock, with flat planes cut off it
    i, j = np.nonzero(mask)
    cy, cx = (i.min() + i.max()) / 2, (j.min() + j.max()) / 2
    axes = np.array([np.ptp(j) / 2 * 1.12, np.ptp(i) / 2 * 1.12, deep * 0.95])
    z = deep * 1.15 * np.sqrt(1 - (1 - t) ** 2)
    n = int(np.clip(math.sqrt(mask.sum()) / FINE / 7, 7, 17))
    for k in range(n):
        # turned a golden angle each time, so the planes spread evenly
        nz = 1.0 - (k + 0.5) / n * 0.86
        turn = k * 2.39996 + rng.normal(0, 0.35)
        r = math.sqrt(1 - nz * nz)
        face = np.array([r * math.cos(turn), r * math.sin(turn), nz])
        reach = np.linalg.norm(axes * face) * rng.uniform(0.76, 0.93)
        z = np.minimum(z, (reach - face[0] * (xw - cx) - face[1] * (yw - cy)) / nz)
    at = np.argwhere(inside > deep * 0.12)
    z = np.maximum(z, 0) * mask
    z = ndi.gaussian_filter(z, 0.5 * FINE)
    # cracks run down through it
    for _ in range(max(1, int(deep / FINE / 13))):
        y, x = at[rng.integers(len(at))].astype(float)
        a = rng.uniform(0.8, 2.3)
        for _ in range(int(deep * rng.uniform(0.5, 1.3))):
            a += rng.normal(0, 0.07)
            x, y = x + math.cos(a), y + math.sin(a)
            i, j = int(y), int(x)
            if not (3 < i < h - 4 and 3 < j < w - 4 and mask[i, j]):
                break
            r = int(0.6 * FINE)
            z[i - r:i + r + 1, j - r:j + r + 1] -= 0.5 * FINE
    rough = smooth_noise(mask.shape, 11 * FINE, rng) * 0.3 + smooth_noise(mask.shape, 3 * FINE, rng) * 0.13
    return z + rough * FINE * mask


def light(z, mask, path):
    """Renders the rock at its picture's size, face on."""
    h, w = z.shape
    G.begin(64, 32)
    sc = bpy.context.scene
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    # past the outline the rock drops straight away
    v = np.stack([xs.ravel(), -ys.ravel(), np.where(mask, z, -40 * FINE).ravel()], 1).astype(np.float32) * G.U
    i = np.arange(h * w, dtype=np.int32).reshape(h, w)
    f = np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 4)
    me = bpy.data.meshes.new("rock")
    me.vertices.add(len(v))
    me.vertices.foreach_set("co", v.ravel())
    me.loops.add(f.size)
    me.loops.foreach_set("vertex_index", f.ravel())
    me.polygons.add(len(f))
    me.polygons.foreach_set("loop_start", np.arange(len(f), dtype=np.int32) * 4)
    me.update(calc_edges=True)
    me.materials.append(G.material("ground", 0.6))
    sc.collection.objects.link(bpy.data.objects.new("rock", me))
    pw, ph = w // FINE, h // FINE
    sc.render.resolution_x, sc.render.resolution_y = pw, ph
    cam = sc.camera
    cam.data.ortho_scale = max(w, h) * G.U
    cam.rotation_euler = (0, 0, 0)
    cam.location = ((w - 1) / 2 * G.U, -(h - 1) / 2 * G.U, 30)
    bpy.data.objects["sun"].rotation_euler = mathutils.Vector((-0.62, 0.62, 0.55)).to_track_quat("Z", "Y").to_euler()
    G.render(path)
    return np.asarray(Image.open(path)).astype(np.float32)


# How much of a rock falls in each of rocks32's granite tones 1..8.
SHARES = np.array([0.06, 0.11, 0.14, 0.15, 0.17, 0.19, 0.13, 0.05])


def tones(lum, mask):
    lum = ndi.median_filter(lum, 5) * 0.65 + ndi.median_filter(lum, 3) * 0.35
    v = lum[mask]
    t = np.zeros(lum.shape, np.int32)
    t[mask] = 1 + np.searchsorted(np.quantile(v, np.cumsum(SHARES)[:-1]), v)
    for _ in range(2):  # lone pixels take the tone round them
        n = np.stack([np.roll(t, (dy, dx), (0, 1)) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx])
        most = np.stack([(n == n[k]).sum(0) for k in range(8)]).argmax(0)
        new = np.take_along_axis(n, most[None], 0)[0]
        t = np.where(mask & ((n == t).sum(0) <= 1) & (new > 0), new, t)
    return t


def main():
    os.makedirs(OUT, exist_ok=True)
    for f in sorted(glob.glob(os.path.join(sys.argv[1], "*.png"))):
        name = os.path.basename(f)
        if name.startswith("raw_"):  # a render left here by an earlier run
            continue
        mask = np.pad(np.asarray(Image.open(f).convert("L")) > 0, PAD)
        rng = np.random.default_rng(zlib.crc32(name.encode()))
        big = np.repeat(np.repeat(mask, FINE, 0), FINE, 1)
        big = ndi.gaussian_filter(big.astype(np.float32), FINE * 0.6) > 0.5
        lum = light(swell(big, rng), big, os.path.join(sys.argv[1], "raw_" + name[:-4] + ".tif.png"))
        t = tones(lum, mask)[PAD:-PAD, PAD:-PAD]
        Image.fromarray(t.astype(np.uint8), "L").save(os.path.join(OUT, name), optimize=True)
        print("lit", name, flush=True)


if __name__ == "__main__":
    main()
