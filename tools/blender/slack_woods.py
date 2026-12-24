"""The slackline's trees, close enough to touch: the boughs SlackAtlas hangs
round the trunks, needle by needle, and the relief of the bark that
slack_trunk.gdshader wraps round them.

A sheet of boughs is laid out as tools/slackline/paint_woods.py has it (that
still paints the broadleaved trees and what lies on the ground). The sun is on
the right on the slackline.
"""

import math

import numpy as np
from PIL import Image

from pixel_scene import Scene, looped
from mathutils import Vector  # (Blender's own, there once pixel_scene has it up)

RIGHT = (0.5, -0.42, 0.78)
PPM = 64
CELL, ROOT = (208, 136), (4, 78)
BOUGHS, CLUMPS = 5, 3
WOOD = ["2a1b18", "4a3022", "744a30", "9a6a44"]
NEEDLES = {
    # outline, then shade to sunlit, as the painted sheets had them
    "pine": ["12241f", "1d4030", "2f6638", "57923f", "9cc04e"],
    "fir": ["10222a", "1a3c3a", "27604a", "3f8a58", "7cb872"],
    "cedar": ["17261c", "2a4a28", "447034", "6f9a3e", "b0c654"],
}
SNOW = ["7c92b8", "b8cce4", "f2f7fb", "ffffff"]


class _Slivers:
    """Needles in their thousands, as one mesh. Each is a thin leaf from a
    root to a point, lit not as the sliver it is but as the part of the tuft
    or twig it grows on ([normal]), so foliage has form and not glitter."""

    def __init__(self):
        self.v, self.f, self.n = [], [], []

    def needle(self, at, way, wide, normal):
        # turned flat to the camera
        side = way.cross(Vector((0, -1, 0)))
        if side.length < 1e-3:
            return
        side = side.normalized() * wide
        n = len(self.v)
        self.v += [at - side * 0.6, at + side * 0.6, at + way * 0.55 + side, at + way, at + way * 0.55 - side]
        self.f.append([n, n + 1, n + 2, n + 3, n + 4])
        normal = normal.normalized()
        # (nothing you can see faces away from you)
        normal = Vector((normal.x, min(normal.y, -0.12), normal.z)).normalized()
        self.n += [normal] * 5

    def into(self, s, mat, shadows):
        ob = s.mesh(self.v, self.f, mat, smooth=True)
        ob.data.normals_split_custom_set_from_vertices([tuple(n) for n in self.n])
        ob.visible_shadow = shadows
        return ob


def _brush(s, slivers, at, out, r, rng, leaf, count=170):
    """A pine's tuft: long needles bursting forward and up off a twig's end.
    A ball no one sees throws its shadow on the tufts behind and below."""
    mid = at + out * r * 0.15
    for _ in range(count):
        d = Vector(rng.normal(size=3)).normalized()
        d = (d + out * 0.6 + Vector((0, 0, 0.22))).normalized()
        root = at - out * r * rng.uniform(0.0, 0.5) + d * r * 0.1
        tip = root + d * r * rng.uniform(0.72, 1.08)
        slivers.needle(root, tip - root, 0.016, (tip - mid) / r + Vector(rng.normal(size=3)) * 0.22)
    s.ball(mid, r * 0.36, leaf, detail=2).visible_camera = False


def _comb(slivers, a, b, long, rng, tilt=None):
    """A fir's twig from [a] to [b]: short needles combed out on both sides of
    it, like a roof with the twig along its ridge."""
    way = b - a
    n = max(int(way.length / 0.02), 3)
    ahead = way.normalized()
    flat = Vector((0, -0.62, 0.78))
    side = ahead.cross(flat).normalized()
    lean = tilt or Vector((0, 0, 0))
    for i in range(n):
        t = i / n
        reach = long * (1.0 - 0.6 * t ** 2) * rng.uniform(0.8, 1.15)
        for s in (-1, 1):
            d = (side * s + ahead * 0.7 - flat * 0.12).normalized() * reach
            slivers.needle(a + way * t, d, 0.017, flat * 0.8 + side * s * 0.85 + lean + Vector(rng.normal(size=3)) * 0.12)
    slivers.needle(b - ahead * 0.02, ahead * long, 0.02, flat + lean)


def _pine(s, wood, leaf, slivers, rng, on, coming):
    tips = []
    if coming:
        for _ in range(9):
            t, d = rng.uniform(0, math.tau), math.sqrt(rng.random())
            p = Vector((math.cos(t) * d * 0.8, rng.uniform(-0.3, 0.3), math.sin(t) * d * 0.56))
            tips.append((p, Vector((p.x * 0.6, -0.6, p.z * 0.6 + 0.3)).normalized(), rng.uniform(0.27, 0.36)))
            s.tube([(0, 0.7, -0.1), p * 0.6 + Vector((0, 0.3, -0.05)), p], [0.045, 0.028, 0.014], wood, 6)
    else:
        long, lift = rng.uniform(2.45, 2.75), rng.uniform(0.26, 0.5)
        spine = [Vector((long * t, 0, lift * math.sin(t * 1.7) - 0.12 * t)) for t in np.linspace(0, 1, 9)]
        s.tube([(-0.2, 0, 0)] + spine, list(np.linspace(0.062, 0.018, 10)), wood, 8)
        for t in (0.36, 0.5, 0.62, 0.74, 0.86, 0.95):
            p = spine[int(t * 8)].lerp(spine[min(int(t * 8) + 1, 8)], t * 8 % 1)
            for turn in (rng.uniform(0.9, 2.2), rng.uniform(4.0, 5.5)):
                reach = rng.uniform(0.3, 0.56) * (1.25 - 0.5 * t)
                q = p + Vector((reach * 0.75, math.cos(turn) * reach, math.sin(turn) * reach * 0.8 + 0.05))
                s.tube([p, p.lerp(q, 0.55) + Vector((0, 0, -0.02)), q], [0.026, 0.018, 0.01], wood, 5)
                tips.append((q, (q - p).normalized(), rng.uniform(0.21, 0.3)))
        tips.append((spine[-1], Vector((1, 0, 0.3)).normalized(), 0.32))
    for p, out, r in tips:
        _brush(s, slivers, p, out, r, rng, leaf)
        if on and rng.random() < 0.8:
            s.ball(p + Vector((0.02, -0.03, r * 0.42)), (r * 0.72, r * 0.6, r * 0.26), on, 0.25, int(rng.integers(1 << 30)))


def _fir(s, wood, slivers, rng, on, coming, cedar):
    needle = 0.07 if cedar else 0.078
    sag = 0.75 if cedar else 0.14
    sprays = []
    if coming:
        for i in range(9):
            t = rng.uniform(0, math.tau)
            p = Vector((math.cos(t) * 0.3 * rng.random(), 0.1 * i - 0.4, rng.uniform(-0.3, 0.42)))
            way = Vector((math.cos(t) * 0.75, -0.7, -0.12 - 0.3 * cedar)).normalized()
            sprays.append((p, p + way * rng.uniform(0.75, 1.05)))
    else:
        long, fall = rng.uniform(2.5, 2.8), rng.uniform(0.18, 0.32) * (2.0 if cedar else 1.0)
        spine = [Vector((long * t, 0, 0.36 - fall * t * t - 0.3 * (1 - t) ** 4)) for t in np.linspace(0, 1, 12)]
        s.tube([(-0.2, 0.05, 0.0)] + [p + Vector((0, 0.05, 0)) for p in spine], list(np.linspace(0.045, 0.01, 13)), wood, 6)
        for i in range(26):
            t = 0.06 + 0.92 * (i + rng.uniform(-0.4, 0.4)) / 26
            side = 1 if i % 2 else -1
            at = spine[int(t * 11)].lerp(spine[min(int(t * 11) + 1, 11)], t * 11 % 1)
            reach = (0.9 - 0.62 * t) * rng.uniform(0.45, 1.2)
            way = Vector((rng.uniform(0.6, 1.0), side * 0.6, rng.uniform(-0.6, 0.12) - 0.36 * cedar)).normalized()
            sprays.append((at, at + way * reach))
        sprays.append((spine[-3], spine[-1] + Vector((0.12, 0, -0.02))))
    for a, b in sprays:
        way = b - a
        s.tube([a, a.lerp(b, 0.5) + Vector((0, 0, 0.02)), b], [0.012, 0.009, 0.005], wood, 5)
        # each spray leans its own way, so they part from one another
        tilt = Vector((rng.uniform(-0.5, 0.5), 0, rng.uniform(-0.45, 0.1)))
        _comb(slivers, a.lerp(b, 0.08), b, needle, rng, tilt)
        # its own side twigs, shorter toward the tip
        flat = Vector((0, -0.62, 0.78))
        out = way.normalized().cross(flat).normalized()
        for k in range(1, 5):
            t = k / 5 - 0.1
            root = a.lerp(b, t)
            for side in (-1, 1):
                twig = way.length * (0.5 - 0.34 * t) * rng.uniform(0.8, 1.15)
                d = (way.normalized() * 0.8 + out * side * 0.75 - Vector((0, 0, sag * 0.55))).normalized()
                _comb(slivers, root, root + d * max(twig, 0.06), needle, rng, tilt)
        if on and rng.random() < 0.85:
            for t in (0.2, 0.45, 0.68):
                r = way.length * rng.uniform(0.1, 0.19)
                s.ball(a.lerp(b, t + rng.uniform(-0.08, 0.08)) + Vector((0, 0.02, 0.03)), (r, r * 0.7, r * 0.42), on, 0.25, int(rng.integers(1 << 30)))


def bough(kind, i, snowy=False):
    """Cell [i] of a sheet: a bough reaching right from its trunk, or for the
    last CLUMPS of them, one coming straight at you."""
    coming = i >= BOUGHS
    origin = (CELL[0] / 2, ROOT[1] - 8) if coming else ROOT
    s = Scene(*CELL, PPM, origin, 6.0, RIGHT, sky=0.4, samples=32)
    ramp = NEEDLES[kind]
    wood = s.mat(WOOD, 0.1, 0.12, (0.4, 1, 1))
    leaf = s.mat(ramp[1:], 0.5, 0.06)
    on = s.mat(SNOW) if snowy else None
    rng = np.random.default_rng(sum(map(ord, kind)) * 31 + i)
    slivers = _Slivers()
    if kind == "pine":
        _pine(s, wood, leaf, slivers, rng, on, coming)
    else:
        _fir(s, wood, slivers, rng, on, coming, kind == "cedar")
    slivers.into(s, leaf, kind != "pine")
    return s.shot(tidy=1, outline=ramp[0], gain={"pine": 1.0, "fir": 0.68, "cedar": 0.65}[kind], crumbs=14)


def boughs(kind, snowy=False):
    pics = [bough(kind, i, snowy) for i in range(BOUGHS + CLUMPS)]
    out = Image.new("RGBA", (CELL[0] * len(pics), CELL[1]))
    for i, p in enumerate(pics):
        # nothing may touch a cell's edge, or it bleeds into the next when shrunk
        a = np.asarray(p).copy()
        a[:1], a[-1:], a[:, -1:] = 0, 0, 0
        out.paste(Image.fromarray(a, "RGBA"), (i * CELL[0], 0))
    return out


# -------------------------------------------------------------------- bark

BARK = (256, 512)  # 2 m round the trunk by 4 m up it, meeting itself


def _cells(across, up, seed, ragged):
    """A patchwork over the bark, [across] by [up] pieces: how far each pixel
    is from its piece's edge (metres), and each piece's number."""
    w, h = BARK
    rng = np.random.default_rng(seed)
    x, y = np.meshgrid(np.arange(w) / w * across, np.arange(h) / h * up)
    x = x + looped(w, h, 9, 23, seed + 1) * ragged + looped(w, h, 29, 71, seed + 2) * ragged * 0.45
    y = y + looped(w, h, 17, 19, seed + 3) * ragged * 0.7
    jx, jy = rng.uniform(0.1, 0.9, (up, across)), rng.uniform(0.05, 0.95, (up, across))
    best, second, which = np.full((h, w), 9.0), np.full((h, w), 9.0), np.zeros((h, w), int)
    for dy in (-2, -1, 0, 1, 2):
        for dx in (-2, -1, 0, 1, 2):
            cx, cy = np.floor(x).astype(int) + dx, np.floor(y).astype(int) + dy
            px, py = cx + jx[cy % up, cx % across], cy + jy[cy % up, cx % across]
            d = np.hypot(px - x, (py - y) * 0.95)
            second = np.where(d < best, best, np.minimum(second, d))
            which = np.where(d < best, (cy % up) * across + cx % across, which)
            best = np.minimum(best, d)
    return second - best, which


def bark(kind):
    """The light on a flat patch of bark, in grey: plates (ponderosa), long
    furrowed ridges (fir, oak, cedar) or a lodgepole's thin scales."""
    w, h = BARK
    rng = np.random.default_rng(len(kind))
    if kind == "plates":
        # a jigsaw of plates, themselves built of flakes let down in steps
        edge, which = _cells(11, 7, 4, 0.34)
        flake, part = _cells(26, 34, 9, 0.5)
        z = np.clip(edge / 0.2, 0, 1) ** 0.6 * 0.055 + rng.random(77)[which] * 0.02
        z += np.floor(rng.random(26 * 34)[part] * 3) * 0.006 * (edge > 0.12) + np.clip(flake / 0.12, 0, 1) * 0.004
    elif kind == "furrows":
        edge, which = _cells(18, 4, 11, 0.3)
        fine, part = _cells(40, 26, 5, 0.6)
        z = np.sqrt(np.clip(edge / 0.55, 0, 1)) * 0.06 + rng.random(72)[which] * 0.012 + np.clip(fine / 0.3, 0, 1) * 0.008
    else:
        edge, which = _cells(30, 46, 7, 0.4)
        z = np.clip(edge / 0.16, 0, 1) * 0.008 + rng.random(30 * 46)[which] * 0.016
        # a scale lifts at its lower edge
    s = Scene(w, h, 128, (w / 2, h / 2), 90.0, (0.8, 0.42, 0.55), samples=32)
    # laid out past its edges on every side, so the shadows meet too
    pad = 48
    big = np.pad(z, pad, mode="wrap")[::-1]
    xs = (np.arange(w + 2 * pad) + 0.5 - pad - w / 2) / 128
    ys = (np.arange(h + 2 * pad) + 0.5 - pad - h / 2) / 128
    greys = ["%02x%02x%02x" % ((16 + 32 * k,) * 3) for k in range(8)]
    s.field(xs, ys, big * 1.4, s.mat(greys))
    return s.shot(tidy=0).convert("L")


def barks():
    """The three in one picture, a colour channel each."""
    return Image.merge("RGB", [bark(k) for k in ("plates", "furrows", "scales")])
