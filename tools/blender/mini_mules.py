"""The closing string at Glen Aulin: the pack mules, their side packs and
what goes in them, modelled and lit in Blender."""

import math

import bpy
import numpy as np

from pixel_scene import INK, Scene

# Tule, Rosie, Biscuit, Juniper and Dot
COATS = [
    ["22150f", "38241a", "533626", "6e4a32", "8a6244", "a67e5a"],
    ["37180e", "5a2b18", "804526", "a8643a", "c4824e", "dca26c"],
    ["151218", "231f26", "342e34", "4a4244", "645a58", "82766e"],
    ["45444e", "65646c", "878488", "a8a4a0", "c4c0b6", "dedace"],
    ["1e110e", "32201a", "482e24", "5e3e30", "785442", "946e56"],
]
PALE = ["6a5a48", "8f7d62", "b3a07e", "d0be9a", "e8dabc"]
MANE = ["0e0a0c", "1c1412", "2e221c", "46362a"]
HOOF = ["1c1816", "322c26", "4c443a", "6a6052"]
WOOD = ["3f2c1c", "664a2c", "8a6a44", "ae8c60", "cbab7e", "e6cda2"]
ROPE = ["5e1a18", "8a2822", "b8382c", "d85c44"]
LEATHER = ["22130c", "3e2414", "5e3a20", "825530", "a87846"]
BLANKETS = [["3e1614", "5e241c", "8a3a2a", "a95640", "c27a5c"], ["182a36", "263f4e", "3a5a6a", "557a88", "7a9ca4"]]
CANVAS = ["4c3f2c", "6e5d42", "93805c", "b49e74", "cfbb90", "e6d6b0"]
DULL = ["3a3024", "544734", "6e5f46", "887859", "9e8e6c", "b4a482"]
BRASS = ["6a4416", "a8741a", "d8a63b", "f8e090"]


def fuse(parts, voxel):
    """Joins [parts] into one skin."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join()
    ob = bpy.context.object
    m = ob.modifiers.new("skin", "REMESH")
    m.mode, m.voxel_size, m.use_smooth_shade = "VOXEL", voxel, True
    k = ob.modifiers.new("soft", "SMOOTH")
    k.factor, k.iterations = 0.6, 7
    bpy.ops.object.convert(target="MESH")
    return bpy.context.object


def paint(ob, mats, pick):
    """Gives each face the material pick(x, y, z) names."""
    ob.data.materials.clear()
    for m in mats:
        ob.data.materials.append(m)
    n = len(ob.data.polygons)
    c = np.empty(n * 3, np.float32)
    ob.data.polygons.foreach_get("center", c)
    x, y, z = c.reshape(-1, 3).T
    ob.data.polygons.foreach_set("material_index", pick(x, y, z).astype(np.int32))


def leg(s, x, y, m, back):
    k = 0.05 if back else 0.0
    return s.tube([(x, y, 1.0), (x - k * 0.4, y, 0.78), (x - k * 1.9, y, 0.54), (x - k * 1.4, y, 0.46), (x - k, y, 0.18), (x + 0.02, y, 0.1), (x + 0.05, y, 0.0)],
                  [0.17, 0.125, 0.075, 0.07, 0.048, 0.055, 0.075], m, 10)


def mule(which, ear=0.0, tail=0.0):
    """One of the string, 132 x 116, side on with its nose to the right.
    [ear] lays its near ear back and [tail] swings its tail."""
    s = Scene(132, 116, 50, (54, 112), 7.0)
    coat = s.mat(COATS[which], 0.1, 0.07, (1, 1, 2))
    pale, mane, hoof = s.mat(PALE), s.mat(MANE, 0.03, 0.2), s.mat(HOOF)
    body = [
        s.ball((-0.50, 0, 1.08), (0.30, 0.27, 0.32), coat), s.ball((-0.05, 0, 1.02), (0.50, 0.31, 0.33), coat),
        s.ball((0.36, 0, 1.06), (0.28, 0.25, 0.33), coat), s.ball((0.46, 0, 0.94), (0.2, 0.22, 0.22), coat),
        s.tube([(0.36, 0, 1.14), (0.62, 0, 1.38), (0.86, 0, 1.62)], [0.28, 0.215, 0.15], coat, 14, squash=(0.7, 1)),
        s.tube([(0.84, 0, 1.68), (0.98, 0, 1.58), (1.14, 0, 1.42), (1.25, 0, 1.31)], [0.145, 0.155, 0.11, 0.095], coat, 14, squash=(0.8, 1)),
        s.ball((0.93, 0, 1.55), (0.14, 0.1, 0.13), coat), s.ball((1.24, 0, 1.31), (0.1, 0.08, 0.1), coat),
    ]
    for x, y, back in ((-0.56, -0.15, True), (0.44, -0.14, False)):
        body.append(leg(s, x, y, coat, back))
    skin = fuse(body, 0.022)
    paint(skin, [coat, pale, hoof], lambda x, y, z: np.where(z < 0.085, 2, np.where(
        (x - 1.27) ** 2 + (z - 1.29) ** 2 < 0.0135, 1, np.where((z < 0.74) & (np.abs(x) < 0.3), 1, 0))))
    far = fuse([leg(s, -0.36, 0.15, coat, True), leg(s, 0.27, 0.14, coat, False)], 0.022)
    paint(far, [coat, pale, hoof], lambda x, y, z: np.where(z < 0.085, 2, 0))
    # ears as long as its face
    for y, back in ((0.07, 0.25), (-0.07, ear)):
        tip = (0.86 - 0.05 - 0.34 * back, y * 1.4, 2.13 - 0.16 * back)
        base = (0.83, y, 1.74)
        mid = [(a + b) / 2 for a, b in zip(base, tip)]
        s.tube([base, (mid[0] + 0.02, mid[1], mid[2] - 0.05), (mid[0] + 0.01, mid[1], mid[2] + 0.06), tip], [0.045, 0.072, 0.062, 0.012], coat, 10, squash=(0.6, 1))
        s.tube([(mid[0] + 0.03, mid[1] - 0.045, mid[2] - 0.08), (mid[0] + 0.02, mid[1] - 0.05, mid[2] + 0.08)], [0.03, 0.02], mane, 6)
        s.ball(tip, 0.022, mane, detail=1)
    # the roached mane, the tail and its tassel
    for i in range(15):
        t = i / 14
        x, z = 0.46 + 0.36 * t, 1.36 + 0.40 * t
        s.tube([(x, 0, z), (x - 0.07, 0, z + 0.10)], [0.04, 0.018], mane, 5)
    w = tail * 0.22
    s.tube([(-0.76, 0, 1.2), (-0.86, -0.02, 1.08), (-0.89 - w * 0.4, -0.02, 0.86), (-0.88 - w, -0.02, 0.66)], [0.05, 0.04, 0.035, 0.03], coat, 8)
    s.tube([(-0.885 - w * 0.6, -0.02, 0.8), (-0.90 - w, -0.03, 0.6), (-0.88 - w * 1.25, -0.03, 0.34)], [0.035, 0.068, 0.012], mane, 8)
    # eye, nostril, halter and lead
    s.ball((1.00, -0.108, 1.63), (0.032, 0.02, 0.03), s.mat(["0a0808", "0a0808", "0a0808", "0a0808", "f5eee0"]), detail=2)
    s.ball((1.27, -0.066, 1.33), (0.018, 0.012, 0.022), mane, detail=1)
    red = s.mat(ROPE)
    s.tube([(0.92, -0.10, 1.76), (0.93, -0.125, 1.62), (1.00, -0.11, 1.44), (1.03, -0.04, 1.38)], 0.018, red, 6)
    s.tube([(1.19, 0.0, 1.47), (1.15, -0.09, 1.41), (1.08, -0.07, 1.31)], 0.018, red, 6)
    s.tube([(0.99, -0.12, 1.47), (1.15, -0.095, 1.41)], 0.016, red, 6)
    s.tube([(1.10, -0.07, 1.33), (1.10, -0.08, 1.1), (1.2, -0.1, 0.9), (1.34, -0.1, 0.92)], 0.018, red, 6)
    # the blanket, its stripes, the cinch and the sawbuck
    wool = s.mat(BLANKETS[which % 2], 0.03, 0.1)
    stripe = s.mat(PALE)
    v, f, k = [], [], []
    for i in range(15):
        a = math.radians(-20 + 220 * i / 14)
        for j in range(11):
            v.append((-0.32 + 0.066 * j, -0.335 * math.cos(a), 1.03 + 0.345 * math.sin(a) + 0.006 * math.sin(j * 2.0 + i)))
    for i in range(14):
        for j in range(10):
            f.append([i * 11 + j, i * 11 + j + 1, i * 11 + j + 12, i * 11 + j + 11])
            k.append(1 if i in (1, 3) else 0)
    s.mesh(v, f, [wool, stripe], True, k)
    s.tube([(0.02, -0.33, 1.0), (0.02, -0.29, 0.82), (0.02, -0.1, 0.68)], 0.034, s.mat(LEATHER), 6, squash=(1, 0.5))
    wood = s.mat(WOOD, 0.05, 0.1)
    for x in (-0.2, 0.2):
        for side in (-1, 1):
            s.tube([(x, 0.2 * side, 1.30), (x, -0.13 * side, 1.68)], 0.034, wood, 8)
    for y in (-0.19, 0.19):
        s.box((0, y, 1.35), (0.56, 0.035, 0.09), wood, 0.012)
    return s.shot(tidy=1, outline=INK)


def pack(laden):
    """A canvas side pack hanging open toward you, 72 x 92."""
    s = Scene(72, 92, 60, (36, 90), 9.0)
    cloth = s.mat(CANVAS if laden else DULL, 0.02, 0.08, (1, 1, 1), 0.002)
    inside = s.mat(["1c1610", "2a2118", "3a2f22", "4a3d2c"], 0.05, 0.1)
    hide, brass = s.mat(LEATHER, 0.03, 0.1), s.mat(BRASS)
    n, m = 25, 31
    v, f = [], []
    for i in range(m):
        for j in range(n):
            x, z = (j / (n - 1) - 0.5) * 1.13, i / (m - 1) * 1.34
            belly = math.sin(z / 1.34 * math.pi) ** 0.7 * math.cos(x / 1.13 * math.pi) * (0.10 if laden else 0.03)
            fold = 0.014 * math.sin(x * 17 + z * 5) * (1 - z / 1.4) + 0.012 * math.sin(z * 14 + x * 4)
            v.append((x * (1 + 0.02 * math.sin(z * 5)), -0.2 - belly - fold, z + 0.03))
    for i in range(m - 1):
        for j in range(n - 1):
            f.append([i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j])
    s.mesh(v, f, cloth, True)
    s.box((0, 0, 0.66), (1.12, 0.36, 1.28), cloth, 0.05)
    s.box((0, 0.0, 1.33), (1.02, 0.3, 0.05), inside)
    s.tube([(-0.565, -0.21, 1.36), (0, -0.23, 1.35), (0.565, -0.21, 1.36)], 0.028, cloth, 8)
    for x in (-0.38, 0.38):
        s.tube([(x, 0.05, 1.45), (x, -0.22, 1.42), (x, -0.27, 1.25), (x, -0.29 if laden else -0.26, 0.98)], 0.042, hide, 6, squash=(1, 0.35))
        s.box((x, -0.30, 1.2), (0.12, 0.03, 0.10), brass, 0.012)
        s.box((x, -0.32, 1.2), (0.05, 0.03, 0.045), hide)
    for x in (-0.53, 0.53):
        s.tube([(x, -0.24, 1.3), (x, -0.23, 0.05)], 0.011, hide, 5)
    s.tube([(-0.54, -0.24, 0.09), (0.54, -0.24, 0.09)], 0.011, hide, 5)
    return s.shot(tidy=1, outline=INK)


# in PackLoad.CARGO's order: a colour, and how it's made
CARGO = [
    ("8e9296", "tins"), ("b4b8b8", "tins"), ("a8784a", "crate"), ("b08a58", "crate"), ("5a5860", "pipes"), ("8a4a3a", "rolls"),
    ("d8d0bc", "sacks"), ("a8b0b4", "bottles"), ("8e6038", "crate"), ("4e4a52", "ovens"), ("4a6a9a", "duffel"),
    ("c99a5e", "cots"), ("6a7a4a", "rolls"), ("45424c", "griddle"),
]


def shades(hexa, n=6):
    c = np.array([int(hexa[i:i + 2], 16) for i in (0, 2, 4)], float)
    cold, warm = np.array([26, 20, 36.0]), np.array([255, 244, 214.0])
    out = []
    for i in range(n):
        t = i / (n - 1) * 2 - 1.15
        p = c + (cold - c) * min(-t * 0.68, 0.85) if t < 0 else c + (warm - c) * t * 0.5
        out.append("%02x%02x%02x" % tuple(int(v) for v in np.clip(p, 0, 255)))
    return out


def cargo(i):
    """What goes in a pack, lashed with a hitch: 58 x 64. The screen shows as
    many rows of it as the piece weighs."""
    hexa, kind = CARGO[i]
    s = Scene(58, 64, 60, (29, 63), 6.0)
    m = s.mat(shades(hexa), 0.05, 0.09, bump=0.004)
    line = s.mat(["6e5f3e", "a8966a", "d8c894", "f4e8c0"])
    if kind == "crate":
        for k in range(5):
            s.box((0, 0, 0.1 + k * 0.215), (0.95, 0.4, 0.2), m, 0.012)
        for x in (-0.42, 0.42):
            s.box((x, -0.22, 0.53), (0.09, 0.05, 1.04), m, 0.01)
    elif kind == "ovens":
        for k in range(3):
            z = k * 0.355
            s.tube([(0, 0, z), (0, 0, z + 0.05), (0, 0, z + 0.23), (0, 0, z + 0.25)], [0.34, 0.4, 0.42, 0.42], m, 24)
            s.tube([(0, 0, z + 0.25), (0, 0, z + 0.29), (0, 0, z + 0.33)], [0.45, 0.45, 0.2], m, 24)
            s.tube([(-0.44, 0, z + 0.2), (-0.3, -0.36, z + 0.08), (0, -0.44, z + 0.05), (0.3, -0.36, z + 0.08), (0.44, 0, z + 0.2)], 0.018, m, 6)
    elif kind == "pipes":
        for k in range(5):
            z = 0.1 + k * 0.215
            s.tube([(-0.49, 0, z), (0.49, 0, z)], 0.105, m, 14)
            s.tube([(-0.3, 0, z), (-0.27, 0, z)], 0.112, m, 14)
    elif kind in ("griddle", "tins"):
        for k in range(8):
            s.box((0, 0, 0.066 + k * 0.133), (0.96, 0.4, 0.10), m, 0.03)
    elif kind == "bottles":
        for x in (-0.25, 0.25):
            s.tube([(x, 0, 0), (x, 0, 0.06), (x, 0, 0.8), (x, 0, 0.9), (x, 0, 0.95)], [0.18, 0.225, 0.225, 0.17, 0.06], m, 18)
            s.tube([(x, 0, 0.94), (x, 0, 1.05)], 0.06, s.mat(BRASS), 8)
    elif kind == "cots":
        for k in range(6):
            z = 0.09 + k * 0.178
            s.tube([(-0.48, -0.1, z), (0.48, -0.1, z)], 0.085, m if k % 2 else s.mat(shades("6a7a5a"), 0.05, 0.1), 10)
    else:
        count = {"duffel": 2, "rolls": 4, "sacks": 3}[kind]
        for k in range(count):
            r = 1.08 / count / 2
            z = r + k * r * 1.96
            if kind == "duffel":
                s.tube([(-0.49, 0, z), (-0.46, 0, z), (0.46, 0, z), (0.49, 0, z)], [r * 0.7, r * 1.02, r * 1.02, r * 0.7], m, 16)
            elif kind == "rolls":
                s.tube([(-0.48, 0, z), (0.0, -0.02, z), (0.48, 0, z)], [r * 1.0, r * 1.06, r], m, 14)
                for q in (0.4, 0.7):
                    s.tube([(0.47, -0.02, z), (0.49, -0.02, z)], r * q, m, 12)
            else:
                s.ball((0, 0, z), (0.5, 0.3, r * 1.12), m, 0.12, k + i, detail=4)
    for x in (-0.2, 0.22):
        s.tube([(x, -0.33, 0.0), (x + 0.02, -0.36, 0.5), (x, -0.32, 1.08)], 0.022, line, 6)
    return s.shot(tidy=1, outline=INK)
