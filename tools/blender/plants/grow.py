"""How the park's plants grow: each function builds one plant in 3D, the way
its kind is put together, and returns its Mesh.

- pine(), fir(), cedar(), giant(): the conifers, limb by limb up a trunk.
- broadleaf(): oaks, maples, aspens and every shrub. The branches grow toward
  the light: they reach into the crown's clumps of foliage a step at a time and
  fork where they part ways, so the same tree stands bare in winter.
- mat(): ground covers. herb(), blades(): wildflowers and grasses.

Sizes are painting units (2 picture pixels). Heights up the tree are z.
"""
from __future__ import annotations

import math

import numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree

from mesh import UP, Mesh, ball, norm

TAU = 2 * math.pi


# --------------------------------------------------------------------- bark

def wrap_noise(rng, around: int, tall: float):
    """Smooth noise round a trunk: [around] swells to a turn, each [tall]."""
    a = rng.random((max(8, int(400 / tall) + 4), max(3, around)))

    def at(ang, s):
        return ndi.map_coordinates(a, [s / tall % a.shape[0], ang / TAU * a.shape[1]], order=1, mode="grid-wrap")
    return at


def plates(rng, wide: float, tall: float, deep: float = 0.35, gap: float = 0.34, vary: float = 0.16):
    """Bark in plates parted by dark furrows (pines, oaks, firs)."""
    def relief(ang, s, r):
        r0 = float(np.median(r))
        cols = max(3, round(TAU * r0 / wide))
        w = TAU * r0 / cols
        rows = int(s.max() / tall) + 3
        jx, jy, tone = rng.random((3, rows, cols))
        wob = wrap_noise(rng, cols * 2, tall * 0.4)(ang, s) - 0.5
        x, y = ang / TAU * cols + wob * 0.5, s / tall + (wrap_noise(rng, cols, tall)(ang, s) - 0.5) * 0.5
        best = np.full((2,) + ang.shape, 1e9)
        own = np.zeros(ang.shape)
        for di in (-1, 0, 1):
            for dj in (-1, 0, 1):
                i, j = np.floor(y).astype(int) + di, np.floor(x).astype(int) + dj
                ii, jj = np.clip(i, 0, rows - 1), j % cols
                cx = j + 0.5 + (jx[ii, jj] - 0.5) * 0.8 + 0.5 * (i % 2)
                cy = i + 0.5 + (jy[ii, jj] - 0.5) * 0.8
                d = np.hypot(x - cx, y - cy) * w
                near = d < best[0]
                best[1] = np.where(near, best[0], np.minimum(best[1], d))
                own = np.where(near, tone[ii, jj], own)
                best[0] = np.where(near, d, best[0])
        edge = (best[1] - best[0]) / 2
        split = edge < gap
        out = np.where(split, -deep, 0.0) + np.clip(edge / wide, 0, 0.4) * deep
        return out, np.where(split, 0.3, 0.5 + (own - 0.5) * 2 * vary), split.astype(float)
    return relief


def fibres(rng, wide: float, tall: float = 16.0, deep: float = 0.6, dark: float = 0.3, vary: float = 0.2):
    """Bark in long ropes and furrows that wander up the trunk (sequoia,
    cedar, juniper)."""
    def relief(ang, s, r):
        r0 = float(np.median(r))
        n = max(5, round(TAU * r0 / wide))
        sway = (wrap_noise(rng, 5, tall * 1.3)(ang, s) - 0.5) * 5.0 / n
        a = wrap_noise(rng, n, tall)(ang + sway * 2, s)
        b = wrap_noise(rng, n * 2, tall * 0.6)(ang + sway * 2, s)
        ridge = np.abs(np.sin((ang / TAU * n + (a - 0.5) * 1.3) * math.pi + sway * 9))
        h = ridge ** 0.6 * 0.75 + b * 0.25
        split = h < dark
        return (h - 0.6) * deep, 0.5 + (h - 0.62) * vary * 2 + (a - 0.5) * vary, split.astype(float)
    return relief


def smooth(rng, marks: float = 0.0, scars: float = 0.0, band: float = 2.2):
    """Smooth bark with dark lenticels, or the black eyes of an aspen."""
    def relief(ang, s, r):
        split = wrap_noise(rng, 7, 0.8)(ang, s) > 1 - marks
        if scars:
            # each scar its own height, width and side, no two bands alike
            z = 1.0
            while z < s.max():
                wide, tall = rng.uniform(0.9, 2.1), rng.uniform(0.35, 0.95)
                off = np.abs((ang - rng.uniform(0.3, 2.8) + math.pi) % TAU - math.pi) / wide
                split = split | (off ** 2 + ((s - z) / tall) ** 2 < 1)
                z += band * rng.uniform(0.4, 1.4) / max(scars * 2, 0.2)
        return np.zeros_like(r), 0.5 + (wrap_noise(rng, 4, 9.0)(ang, s) - 0.5) * 0.2, split.astype(float)
    return relief


def trunk(m: Mesh, pts, r0: float, r1: float, relief, bark: str = "bark", crack: str = "fissure", flare: float = 0.8,
          flare_h: float = 6.0, fine: float = 0.45, power: float = 0.85) -> None:
    """The bole: tapering, its foot spreading into the ground."""
    pts = np.asarray(pts, float)
    run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    n = max(8, int(run[-1] / fine))
    s = np.linspace(0, run[-1], n)
    p = np.stack([np.interp(s, run, pts[:, k]) for k in range(3)], 1)
    f = s / run[-1]
    r = r0 + (r1 - r0) * f ** power + flare * np.clip(1 - s / flare_h, 0, 1) ** 2.2
    m.tube(p, r, bark, max(14, int(TAU * r0 / fine)), relief, crack=crack)


def bole(rng, top: float, lean: float, wander: float = 0.6, n: int = 9) -> np.ndarray:
    f = np.linspace(0, 1, n)
    a = rng.random(2) * 6
    return np.stack([lean * f ** 2 + np.sin(f * 5 + a[0]) * wander * f, np.sin(f * 4 + a[1]) * wander * f, f * top], 1)


def along(path: np.ndarray, z: float) -> np.ndarray:
    return np.array([np.interp(z, path[:, 2], path[:, 0]), np.interp(z, path[:, 2], path[:, 1]), z])


def env(points, t: float) -> float:
    return float(np.interp(t, [p[0] for p in points], [p[1] for p in points]))


def limb(at, az: float, length: float, drop: float, lift: float, rng, n: int = 7, wander: float = 0.05) -> np.ndarray:
    """A limb out from the trunk: it leaves level or falling by [drop] (of its
    length), then its end turns up by [lift]."""
    s = np.linspace(0, 1, n)
    d = np.array([math.cos(az), math.sin(az), 0.0])
    side = np.array([-d[1], d[0], 0.0])
    p = np.asarray(at) + d * (length * s)[:, None]
    p[:, 2] += length * (-drop * s + lift * s ** 2.4)
    p += side * (np.sin(s * 4 + rng.random() * 6) * length * wander)[:, None]
    return p


def on(path: np.ndarray, s) -> np.ndarray:
    k = np.linspace(0, 1, len(path))
    return np.stack([np.interp(s, k, path[:, i]) for i in range(3)], -1)


class Crown:
    """Gathers the tufts of a crown, to be built together."""

    def __init__(self, middle, size) -> None:
        self.middle, self.size = np.asarray(middle, float), np.asarray(size, float)
        self.c, self.r, self.a, self.o = [], [], [], []

    def add(self, c, r: float, a, o=None) -> None:
        self.c.append(c)
        self.r.append(r)
        self.a.append(a)
        self.o.append(np.zeros(3) if o is None else o)

    def build(self, m: Mesh, mat: str, rng, half: float, **kw) -> None:
        """[half]: the room there is either side of the foot."""
        c, r = np.array(self.c), np.array(self.r)
        over = np.abs(c[:, 0]) + r - half
        c[:, 0] -= np.sign(c[:, 0]) * np.maximum(over, 0)
        out = norm((c - self.middle) / self.size) + np.array([0, 0, 0.25]) + np.array(self.o)
        m.tufts(c, r, mat, rng, out=out, along=np.array(self.a), **kw)


# ----------------------------------------------------------------- conifers

def pine(rng, *, top: float, low: float, shape, half: float, needle: str, r0: float, r1: float = 0.8, relief, lean: float = 0.0,
         gap: float = 1.6, tuft=(2.2, 3.6), tufts: int = 5, start: float = 0.4, drop=(0.35, 0.0), lift=(0.35, 0.45), per: int = 34,
         wide: float = 0.17, limb_r: float = 0.85, stubs: int = 4, flat_top: float = 0.0, side: float = 0.0, arms: int = 0,
         cones: int = 0, hang: int = 0, fork: float = 0.0, thin: float = 0.0, flare: float = 0.8, side_twigs: float = 0.45,
         limb_mat: str = "limb", soft: float = 0.45, stand: float = 0.5, flat: float = 1.0, crack: str = "fissure") -> Mesh:
    """A trunk with limbs spiralling up it from [low] to [top], needles in
    brushes out along the limbs and their side twigs."""
    m = Mesh()
    path = bole(rng, top, lean)
    trunk(m, path, r0, r1, relief, flare=flare, crack=crack)
    if fork:
        a = along(path, top * fork)
        b = np.stack([a, a + [-lean * 0.35 - 2, -1, top * 0.2], a + [-lean * 0.7 - 5, -1.5, top * (0.95 - fork)]])
        trunk(m, b, r0 * 0.6, r1, relief, flare=0, crack=crack)
    crown = Crown([along(path, (top + low) / 2)[0], 0, low + (top - low) * 0.4], [max(p[1] for p in shape), max(p[1] for p in shape), (top - low) * 0.62])
    tall = top - low
    limbs = []
    z, az = low, rng.random() * TAU
    while z < top - 2:
        t = (z - low) / tall
        az += 2.4 + rng.normal() * 0.35
        ln = env(shape, t) * rng.uniform(0.75, 1.12) * (1 + side * math.cos(az))
        limbs.append((z, az, ln, drop[0] + (drop[1] - drop[0]) * t, lift[0] + (lift[1] - lift[0]) * t, t))
        z += gap * rng.uniform(0.6, 1.4)
    for k in range(arms):
        t = 0.15 + 0.6 * (k + rng.random()) / arms
        a = (0 if (k % 2 == 0) == (side >= 0) else math.pi) + rng.normal() * 0.3
        limbs.append((low + tall * t, a, half * rng.uniform(0.86, 0.97), 0.08, 0.06, t))
    big = arms and len(limbs) - arms
    for k, (z, az, ln, dn, up, t) in enumerate(limbs):
        at = along(path, z)
        if fork and z > top * fork + 6 and k % 2:
            at = on(b, (z - top * fork) / (top * (0.95 - fork)))
        ln = min(ln, max(half - 2.5 - at[0] * np.sign(math.cos(az)), 6) / max(abs(math.cos(az)), 0.2))
        p = limb(at, az, ln, dn, up, rng)
        arm = big and k >= big
        rr = limb_r * (1.25 if arm else 1 - 0.55 * t)
        m.tube(p, np.linspace(rr, rr * 0.3, len(p)), limb_mat, 6)
        d = norm(p[-1] - p[-3])
        ahead = np.array([math.cos(az), math.sin(az), 0.0])
        across = np.array([-ahead[1], ahead[0], 0.0])
        bare = rng.random() < thin
        n = max(2, round(tufts * ln / 18)) if not bare else 1
        for i, s in enumerate(np.linspace(max(start, 0.6) if arm else start, 1.0, n + 1)[1:]):
            c = on(p, s)
            r = rng.uniform(*tuft)
            crown.add(c + UP * r * stand, r, d + UP * 0.4)
            tw = side_twigs * (1.15 - 0.5 * s) * min(ln, 16)
            for sd in (-1, 1):
                if bare or rng.random() < 0.2:
                    continue
                q = c + across * sd * tw * rng.uniform(0.7, 1.1) + ahead * tw * 0.45 + UP * tw * rng.uniform(0.0, 0.25)
                m.tube(np.stack([c, (c + q) / 2 - UP * 0.2, q]), [rr * 0.35, rr * 0.3, 0.15], limb_mat, 4)
                r = rng.uniform(*tuft) * 0.95
                crown.add(q + UP * r * stand, r, across * sd * 0.6 + ahead * 0.5 + UP * 0.4)
        if arm:
            for _ in range(hang):
                c = on(p, rng.uniform(0.86, 1.0)) + rng.normal(size=3) * [0.9, 0.9, 0]
                m.ellipsoid(c - UP * 2.6, [0.75, 0.75, 2.4], "cone", 0.5)
    for i in range(5):
        r = rng.uniform(*tuft) * 0.85
        crown.add(along(path, top - 1 - i * 1.6) + rng.normal(size=3) * [1.2, 1.2, 0.3], r, UP)
    if flat_top:
        for c in crown.c + m.v:
            c[..., 2] = np.where(c[..., 2] > top - 7, top - 7 + (c[..., 2] - top + 7) * (1 - flat_top), c[..., 2])
    for _ in range(stubs):
        z = rng.uniform(top * 0.12, low)
        p = limb(along(path, z), rng.random() * TAU, rng.uniform(2.5, 5.0), 0.25, 0.0, rng, 3)
        m.tube(p, [0.4, 0.3, 0.15], "deadlimb", 4)
    for i in rng.permutation(len(crown.c))[:cones]:
        c = crown.c[i] + np.array([rng.normal() * 0.8, -crown.r[i] * 0.8, -crown.r[i] * 0.5])
        m.ellipsoid(c, [0.8, 0.8, 1.05], "cone", 0.5)
    crown.build(m, needle, rng, half, per=per, wide=wide, soft=soft, flat=flat)
    return m


def fir(rng, *, top: float, low: float, shape, half: float, needle: str, r0: float, relief, whorl: float = 3.2, limbs: int = 7,
        droop: float = 0.12, tip: float = 0.08, tuft=(1.5, 2.3), per: int = 24, wide: float = 0.17, stubs: int = 2, flat: float = 0.45,
        nod: float = 0.0, step: float = 1.7, hang: float = 0.0, round_top: float = 0.0, soft: float = 0.4) -> Mesh:
    """Whorl on whorl of level limbs carrying flat layered sprays, up to a
    spire. [nod]: how far the leader hangs over (mountain hemlock)."""
    m = Mesh()
    path = bole(rng, top - abs(nod) * 0.4, 0.0, 0.2)
    trunk(m, path, r0, 0.25, relief, flare=0.7)
    tall = top - low
    wide_at = max(p[1] for p in shape)
    crown = Crown([0, 0, low + tall * 0.3], [wide_at, wide_at, tall * 0.8])
    z, turn = low, rng.random() * TAU
    while z < top - 2.5:
        t = (z - low) / tall
        turn += 0.7
        for k in range(limbs if t < 0.8 else max(4, limbs - 2)):
            az = turn + k * TAU / limbs + rng.normal() * 0.18
            ln = env(shape, t) * rng.uniform(0.78, 1.08)
            fall = droop * (1.25 - t)
            p = limb(along(path, z + rng.normal() * whorl * 0.18), az, ln, fall, tip, rng, 6)
            m.tube(p, np.linspace(0.6 - 0.35 * t, 0.14, 6), "limb", 4)
            ahead = np.array([math.cos(az), math.sin(az), 0.0])
            across = np.array([-ahead[1], ahead[0], 0.0])
            for s in np.linspace(1.0, 0.14, max(2, int(ln / step) + 1)):
                c = on(p, s)
                spread = ln * 0.32 * (1.15 - s)
                for sd in ((-1, 0, 1) if spread > 0.9 else (0,)):
                    q = c + across * sd * (spread + 0.5) + rng.normal(size=3) * 0.25 - UP * abs(sd) * hang
                    crown.add(q - UP * hang * 0.6, rng.uniform(*tuft) * (1 - 0.35 * t), ahead + across * sd * 0.7 - UP * hang)
        z += whorl * (1 - 0.35 * t) * rng.uniform(0.88, 1.12)
    for i in range(6):
        c = along(path, path[-1, 2] - i * 1.1)
        crown.add(c, 0.7 + i * 0.22 + round_top, UP)
    if nod:
        a = path[-1]
        bend = np.stack([a - UP * 2, a, a + [nod * 0.35, 0, abs(nod) * 0.35], a + [nod, 0, abs(nod) * 0.1], a + [nod * 1.25, 0, -abs(nod) * 0.35]])
        m.tube(bend, [0.5, 0.45, 0.4, 0.3, 0.2], needle, 5)
        for s in np.linspace(0.25, 1, 7):
            crown.add(on(bend, s), 0.95, UP * -0.3)
    for _ in range(stubs):
        p = limb(along(path, rng.uniform(top * 0.08, max(low, top * 0.1))), rng.random() * TAU, rng.uniform(2, 4), 0.2, 0, rng, 3)
        m.tube(p, [0.35, 0.25, 0.12], "deadlimb", 4)
    crown.build(m, needle, rng, half, per=per, wide=wide, soft=soft, flat=flat)
    return m


def cedar(rng, *, top: float, low: float, shape, half: float, r0: float, needle: str = "cedar_spray", lean: float = 0.0, gap: float = 0.85) -> Mesh:
    """Incense cedar: limbs that sag and sweep up, hung with flat lacy sprays,
    round a fast-tapering trunk with a buttressed foot."""
    m = Mesh()
    path = bole(rng, top, lean, 0.4)
    trunk(m, path, r0, 0.3, fibres(rng, 1.5, 12, 0.5), "bark", "fissure", flare=1.6, flare_h=9, power=0.75)
    tall = top - low
    crown = Crown([0, 0, low + tall * 0.25], [half, half, tall * 0.8])
    z, az = low, 0.0
    while z < top - 2:
        t = (z - low) / tall
        az += 2.4 + rng.normal() * 0.3
        ln = env(shape, t) * rng.uniform(0.72, 1.12)
        p = limb(along(path, z), az, ln, 0.45 - 0.2 * t, 0.5, rng, 6)
        m.tube(p, np.linspace(0.7 - 0.4 * t, 0.15, 6), "limb_red", 4)
        ahead = np.array([math.cos(az), math.sin(az), 0.0])
        across = np.array([-ahead[1], ahead[0], 0.0])
        for s in np.linspace(1.0, 0.25, max(2, int(ln / 1.8))):
            c = on(p, s)
            for sd in (-1, 0, 1):
                w = ln * 0.24 * (1.2 - s)
                q = c + across * sd * (w + 0.5) + rng.normal(size=3) * 0.4
                crown.add(q - UP * 0.5, rng.uniform(1.7, 2.7) * (1 - 0.35 * t), ahead * 0.7 + across * sd * 0.5 - UP * 0.9)
        z += gap * rng.uniform(0.7, 1.3)
    for i in range(6):
        crown.add(along(path, top - i * 1.3), 0.8 + 0.25 * i, UP)
    crown.build(m, needle, rng, half, per=22, wide=0.3, soft=0.42)
    return m


def giant(rng, *, top: float, low: float, half: float, r0: float, crown_w: float, lean: float = 0.0, scars=(), spike: bool = False,
          elbow=None, tunnel=None, gap: float = 3.0, clump=(3.4, 5.4), needle: str = "sequoia_leaf", r1: float = 0.32, flare: float = 0.5,
          split=None) -> Mesh:
    """Giant sequoia: a vast fluted column of cinnamon bark, bare for half its
    height, then crooked limbs as thick as trees, bent upward and carrying
    rounded clouds of scale leaves. scars: (side, how high, how wide) of the
    fire scars; elbow: (height, side, thickness) of one great bent limb."""
    m = Mesh()
    path = bole(rng, top - (7 if spike else 4), lean, 0.8)
    rope = fibres(rng, 2.6, 26, 1.3, 0.24, 0.24)

    def bark(ang, s, r):
        out, val, crack = rope(ang, s, r)
        # the great flutes of the foot
        out = out + np.cos(ang * 5 + 1.0) * r * 0.10 * np.clip(1 - s / 34, 0, 1)
        return out, val, crack
    trunk(m, path, r0, r0 * r1, bark, "bark", "fissure", flare=r0 * flare, flare_h=24, fine=0.5, power=0.9)
    tall = top - low
    crown = Crown([lean * 0.5, 0, low + tall * 0.35], [crown_w, crown_w, tall * 0.7])
    shape = [(0, crown_w * 0.75), (0.3, crown_w), (0.65, crown_w * 0.92), (0.9, crown_w * 0.6), (1, crown_w * 0.3)]
    limit = top - (16 if spike else 3)
    arms = []
    z, az = low, rng.random() * TAU
    while z < limit - 3:
        t = (z - low) / tall
        az += 2.4 + rng.normal() * 0.4
        arms.append((limb(along(path, z), az, env(shape, t) * rng.uniform(0.75, 1.08), 0.12, 0.5, rng, 8, 0.07), 2.0 - 1.0 * t))
        z += gap * rng.uniform(0.7, 1.3)
    if elbow:
        f, sd, thick = elbow
        a = along(path, top * f)
        reach = half - abs(a[0]) - 6 if a[0] * sd > 0 else half + abs(a[0]) - 6
        arms.append((np.stack([a, a + [sd * reach * 0.4, -3, 5], a + [sd * reach * 0.78, -5, 13], a + [sd * reach * 0.95, -5, 25], a + [sd * reach, -5, 40]]), r0 * thick))
    for k, (p, r) in enumerate(arms):
        great = elbow and k == len(arms) - 1
        m.tube(p if not great else on(p, np.linspace(0, 1, 24)), np.linspace(r, r * 0.35, len(p) if not great else 24), "bark" if great else "limb_red", 10)
        ln = np.linalg.norm(p[-1] - p[0])
        d = norm(p[-1] - p[-2])
        for s in np.linspace(0.45 if great else 0.4, 1.0, max(3, int(ln / 3.2))):
            for _ in range(3 if s > 0.6 else 2):
                rr = rng.uniform(*clump)
                crown.add(on(p, s) + rng.normal(size=3) * [2.6, 2.6, 1.6] + UP * rr * 0.6, rr, d * 0.3 + UP * 0.3, UP * 0.3)
    for _ in range(int(crown_w * 0.45)):
        z = rng.uniform(low + 4, limit)
        crown.add(along(path, z) + [rng.normal() * r0 * 0.6, rng.uniform(-1.2, 0.6) * r0, 0], rng.uniform(*clump) * 0.9, UP * 0.4)
    if spike:
        a = path[-1]
        m.tube(np.stack([a - UP * 9, a, a + [0.8, 0, 6]]), [1.9, 1.2, 0.35], "deadlimb", 8)
        for dz, sd in ((-3, -1), (0, 1)):
            m.tube(np.stack([a + UP * dz, a + [sd * 4, -1, dz + 2.4]]), [0.7, 0.3], "deadlimb", 5)
    else:
        for _ in range(5):
            crown.add(path[-1] + rng.normal(size=3) * [2.6, 2, 1.0], rng.uniform(*clump) * 0.8, UP)
    for sd, high, w in scars:
        # a black hollow burnt into the foot, narrowing as it climbs
        zs = np.linspace(-0.5, high, 26)
        k = np.clip(1 - zs / high, 0, 1) ** 0.75
        x = r0 * sd
        edge = np.stack([-k * w + rng.normal(size=26) * 0.25 * k, np.zeros(26), k * w + rng.normal(size=26) * 0.25 * k], 1)
        ctr = np.array([along(path, max(z, 0))[0] for z in zs])
        rr = (r0 + r0 * flare * np.clip(1 - zs / 24, 0, 1) ** 2.2) * 1.12 + 1
        px = ctr[:, None] + x + edge
        py = -np.sqrt(np.maximum(rr[:, None] ** 2 - (px - ctr[:, None]) ** 2, 4.0))
        p = np.stack([px, py, np.repeat(zs[:, None], 3, 1)], -1)
        nn = np.broadcast_to(norm(np.array([0.5, -0.8, 0.1])), p.shape).copy()
        nn[:, 0] = norm(np.array([0.95, -0.2, 0.0]))
        m.grid(p, "char", 0.5, nn)
    if tunnel:
        tw, th = tunnel
        front = -(r0 * (1 + flare)) - 2.5
        lift = -front * math.sin(math.radians(12))  # it stands forward of the foot
        for grow, mat, y, dark in ((1.16, "cut_wood", front, 0.5), (1.0, "char", front - 0.4, 0.12)):
            a = np.linspace(0, math.pi, 15)
            xs = np.concatenate([[tw / 2 * grow], tw / 2 * grow * np.cos(a), [-tw / 2 * grow]])
            zs = np.concatenate([[0], th * 0.6 + th * 0.4 * grow * np.sin(a), [0]])
            p = np.stack([np.stack([xs, np.full(17, y), zs + lift], 1), np.stack([xs * 0, np.full(17, y), np.minimum(zs, th * 0.6) + lift], 1)])
            m.grid(p, mat, dark, np.broadcast_to(norm(np.array([-0.3, -0.9, 0.3])), p.shape))
        x = tw * 0.21
        for z0, z1, mat in ((lift, lift + th * 0.18, "tunnel_grass"), (lift + th * 0.18, lift + th * 0.5, "tunnel_light")):
            p = np.array([[[-x, front - 0.8, z0], [x, front - 0.8, z0]], [[-x, front - 0.8, z1], [x, front - 0.8, z1]]])
            m.grid(p, mat, 0.6, np.broadcast_to(norm(np.array([-0.5, -0.6, 0.6])), p.shape))
    crown.build(m, needle, rng, half, per=70, wide=0.42, soft=0.5, rough=0.35, inner=0.45)
    return m


def snag(rng, *, top: float, half: float, r0: float, r1: float, limbs: int = 7, lean: float = 0.5, bark: str = "bark", crack: str = "fissure",
         length=(4, 9), relief=None, holes: int = 4) -> Mesh:
    """A dead conifer still standing: silver, checked, its top snapped."""
    m = Mesh()
    path = bole(rng, top, lean, 0.5)
    trunk(m, path, r0, r1, relief or fibres(rng, 1.4, 14, 0.35, 0.2, 0.14), bark, crack, flare=0.8, power=1.0)
    a = path[-1]
    for k in range(5):
        x = (k / 4 - 0.5) * 2 * r1 * 0.8
        m.tube(np.stack([a + [x, 0, -1], a + [x * 0.9, 0, rng.uniform(1.0, 3.6)]]), [r1 * 0.35, 0.1], bark, 4)
    for _ in range(limbs):
        z = rng.uniform(top * 0.3, top * 0.95)
        ln = min(rng.uniform(*length), half - 1)
        p = limb(along(path, z), rng.random() * TAU, ln, 0.15, rng.uniform(-0.1, 0.35), rng, 5, 0.08)
        m.tube(p, np.linspace(0.75, 0.2, 5), "deadlimb", 5)
        if ln > 5:
            c = on(p, 0.6)
            m.tube(np.stack([c, c + norm(rng.normal(size=3)) * 2.4]), [0.35, 0.15], "deadlimb", 4)
    for _ in range(holes):
        z = rng.uniform(top * 0.45, top * 0.9)
        r = r0 + (r1 - r0) * z / top
        m.ellipsoid(along(path, z) + [rng.uniform(-0.4, 0.4) * r, -r * 0.95, 0], [0.7, 0.5, 0.85], "char", 0.3, 5, 7)
    return m


# --------------------------------------------------------------- broadleaves

class Skeleton:
    """Branches that grew toward a cloud of points."""

    def __init__(self, rng, roots: list[np.ndarray], goals: np.ndarray, step: float, reach: float, near: float, rise: float = 0.05,
                 wobble: float = 0.12) -> None:
        self.p, self.up = [], []
        for path in roots:
            last = -1
            for q in path:
                self.p.append(np.asarray(q, float))
                self.up.append(last)
                last = len(self.p) - 1
        goals = goals.copy()
        for _ in range(260):
            if not len(goals):
                break
            pts = np.array(self.p)
            d, i = cKDTree(pts).query(goals)
            goals, i = goals[d > near], i[d > near]
            if not len(goals):
                break
            # the ones too far off still pull the nearest twig a little
            pull = np.zeros((len(pts), 3))
            v = norm(goals - pts[i])
            np.add.at(pull, i, v)
            grown = 0
            for k in np.unique(i):
                q = pts[k] + norm(norm(pull[k]) + UP * rise + rng.normal(size=3) * wobble) * step
                if np.min(np.linalg.norm(np.array(self.p[len(pts):] or [[1e6] * 3]) - q, axis=1)) < step * 0.35:
                    continue
                self.p.append(q)
                self.up.append(int(k))
                grown += 1
            # a goal two twigs keep circling is given up
            if grown == 0 or len(self.p) > 5200:
                break
            keep = rng.random(len(goals)) > 0.02
            goals = goals[keep]
        self.p, self.up = np.array(self.p), np.array(self.up)
        self.kids = [[] for _ in self.p]
        for k, u in enumerate(self.up):
            if u >= 0:
                self.kids[u].append(k)

    def thickness(self, tip: float, power: float) -> np.ndarray:
        """Each branch as thick as the twigs it feeds (da Vinci's rule)."""
        a = np.zeros(len(self.p))
        for k in range(len(self.p) - 1, -1, -1):
            a[k] = max(a[k], tip ** power)
            if self.up[k] >= 0:
                a[self.up[k]] += a[k]
        return a ** (1 / power)

    def limbs(self):
        """The skeleton as runs of points, each branch carrying on along its
        thickest child."""
        seen = np.zeros(len(self.p), bool)
        for k in range(len(self.p)):
            if seen[k]:
                continue
            run = [self.up[k]] if self.up[k] >= 0 else []
            while True:
                run.append(k)
                seen[k] = True
                nxt = [c for c in self.kids[k] if not seen[c]]
                if not nxt:
                    break
                k = max(nxt, key=lambda c: self.r[c])
            yield run


def clumps(rng, n: int, centre, size, r, *, shell: float = 0.55, floor: float = 0.0, tiers: float = 0.0, taper: float = 0.0,
           dome: bool = False):
    """Where the crown's clumps of foliage sit: spread through the outer part
    of an egg. tiers: pulled into level layers that far apart; dome: a bush,
    leafy to the ground: only the top half of the egg, [centre] on its floor."""
    centre, size = np.asarray(centre, float), np.asarray(size, float)
    out: list = []
    tries = 0
    while len(out) < n and tries < 6000:
        tries += 1
        d = ball(rng, 1)[0] * rng.uniform(shell, 1.0) ** 0.6
        if dome:
            d[2] = abs(d[2])
        elif d[2] < -0.75:
            continue
        rr = rng.uniform(*r)
        d[:2] *= 1 - taper * max(0.0, d[2])
        c = centre + d * np.maximum(size - rr * 0.85, 1.0)
        if tiers:
            c[2] = round(c[2] / tiers) * tiers + rng.normal() * 0.4
        if c[2] < floor:
            continue
        if any(np.linalg.norm((c - q) * [1, 0.75, 1.1]) < (rr + qr) * 0.62 for q, qr in out) and tries < 3000:
            continue
        out.append((c, rr))
    return out


def broadleaf(rng, look: dict, *, roots, crown, bark: str, r0: float, relief=None, crack: str = "fissure", leaf: float = 0.85, wide: float = 0.34,
              tuft: float = 1.7, per: int = 22, goals: int = 34, step: float = 1.5, tip: float = 0.16, power: float = 2.25, half: float = 40.0,
              squash: float = 0.85, soft: float = 0.55, flare: float = 0.8, twig: str = "", rise: float = 0.05, wobble: float = 0.16,
              fill: float = 1.0, inner: float = 0.35, max_r: float | None = None, bead: float = 1.0) -> Mesh:
    """[crown]: the clumps, from clumps(). [roots]: the paths of the stems.
    look: this season's dress:
      leaves: [(ramp, share)] or none; density: how many are still on;
      flowers: [(ramp, how many a clump, size, kind)]; hang: (ramp, chance, size)."""
    m = Mesh()
    g = []
    for c, r in crown:
        k = max(5, int(goals * (r / 6.0) ** 1.6))
        g.append(c + ball(rng, k) * (r * rng.uniform(0.2, 0.92, k) ** 0.8)[:, None] * [1, 1, squash])
    sk = Skeleton(rng, roots, np.concatenate(g), step, 0, step * 1.05, rise, wobble)
    r = sk.thickness(tip, power)
    r = r * min(1.0, r0 / r[0]) if r[0] > r0 else r
    # the stems keep the girth the kind has, however few twigs they feed
    n0 = sum(len(p) for p in roots)
    k = 0
    for path in roots:
        top = r[k + len(path) - 1]
        r[k:k + len(path)] = np.maximum(r[k:k + len(path)], np.linspace(r0, max(top, r0 * 0.6), len(path)))
        k += len(path)
    sk.r = r
    bare = not look.get("leaves")
    for run in sk.limbs():
        p, rr = sk.p[run].copy(), sk.r[run].copy()
        if len(run) < 2:
            continue
        if sk.up[run[0]] >= 0 or run[0] >= n0:
            rr[0] = min(rr[0], rr[1] * 1.25)
        if not bare and rr.max() < 0.34:
            continue  # lost among the leaves
        if run[0] < n0 and sk.up[run[0]] < 0:
            # a stem: real bark, and a foot
            trunk(m, p, rr[0], rr[-1], None, flare=flare) if relief is None else _stem(m, p, rr, relief, bark, crack, flare)
        elif rr.max() > 1.0 and relief is not None:
            _stem(m, p, rr, relief, bark, crack, 0.0)
        else:
            m.tube(p, np.maximum(rr, 0.13 if not bare else 0.17), twig if twig and rr.max() < 0.45 else bark, 6 if rr.max() > 0.4 else 4)
    ends = np.array([k for k in range(n0, len(sk.p)) if sk.r[k] < 0.5 or not sk.kids[k]])
    if not len(ends):
        ends = np.arange(len(sk.p))
    centres, sizes = np.array([c for c, _r in crown]), np.array([r for _c, r in crown])
    mid = (centres * sizes[:, None]).sum(0) / sizes.sum()
    span = np.maximum(np.abs(centres - mid).max(0) + sizes.mean(), 1.0)
    near = cKDTree(centres).query(sk.p[ends])[1]
    outward = norm((sk.p[ends] - centres[near]) / sizes[near][:, None]) * 0.75 + norm((sk.p[ends] - mid) / span) * 0.6 + UP * 0.2

    def inside(c, r):
        c = c.copy()
        c[:, 0] = np.clip(c[:, 0], -half + r, half - r)
        return c
    if not bare:
        weights = np.array([w for _n, w in look["leaves"]], float)
        keep = rng.random(len(crown)) < look.get("density", 1.0) + 0.0
        # a clump turns together, but for a twig here and there
        hue = rng.choice(len(weights), len(crown), p=weights / weights.sum())[near]
        stray = rng.random(len(ends)) < 0.4
        hue[stray] = rng.choice(len(weights), stray.sum(), p=weights / weights.sum())
        tone = rng.normal(size=len(crown)) * 0.05
        stay = (keep[near] | (rng.random(len(ends)) < 0.25)) & (rng.random(len(ends)) < fill)
        for i, (name, _w) in enumerate(look["leaves"]):
            of = stay & (hue == i)
            m.tufts(inside(sk.p[ends][of], tuft), rng.uniform(0.75, 1.2, of.sum()) * tuft, name, rng, per=per, wide=wide, out=outward[of],
                    soft=soft, flat=0.8, inner=inner, val=0.5 + tone[near][of], rough=0.3)
    front = outward @ norm(np.array([-0.25, -1.0, 0.45]))
    for name, many, size, kind in look.get("flowers", []):
        order = ends[np.argsort(-front + rng.random(len(ends)) * 0.9)]
        put: list = []
        for e in order:
            if len(put) >= many:
                break
            q = sk.p[e] + norm(outward[np.where(ends == e)[0][0]]) * tuft * 0.8
            if abs(q[0]) > half - size or any(np.hypot(q[0] - a[0], q[2] - a[2]) < size * 2.3 for a in put):
                continue
            put.append(q)
            bloom(m, rng, q, size, name, kind)
    if look.get("hang"):
        name, chance, size = look["hang"]
        for e in ends:
            if not sk.kids[e] and rng.random() < chance:
                m.ellipsoid(sk.p[e] - UP * size * 1.1, [size * 0.55, size * 0.55, size * 1.1], name, 0.5, 5, 7)
    return m


def _stem(m: Mesh, p, rr, relief, bark, crack, flare: float) -> None:
    run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    s = np.linspace(0, run[-1], max(6, int(run[-1] / 0.45)))
    q = np.stack([np.interp(s, run, p[:, k]) for k in range(3)], 1)
    q = ndi.gaussian_filter1d(q, 1.6, axis=0, mode="nearest")
    r = ndi.gaussian_filter1d(np.interp(s, run, rr), 2.0, mode="nearest") + flare * np.clip(1 - s / 5.0, 0, 1) ** 2
    m.tube(q, r, bark, max(12, int(TAU * r.max() / 0.45)), relief, crack=crack)


# ------------------------------------------------------------------- flowers

def petals(m: Mesh, c, face, size: float, name: str, n: int, *, wide: float = 0.42, cup: float = 0.25, val: float = 0.55, turn: float = 0.0) -> None:
    """n petals round [c], the flower looking along [face]."""
    face = norm(np.asarray(face, float))
    a = norm(np.cross(face, [0.0, 0.0, 1.0] if abs(face[2]) < 0.9 else [1.0, 0.0, 0.0]))
    b = np.cross(a, face)
    t = turn + np.arange(n) / n * TAU
    d = a * np.cos(t)[:, None] + b * np.sin(t)[:, None]
    s = -a * np.sin(t)[:, None] + b * np.cos(t)[:, None]
    c = np.asarray(c, float)
    tip = c + (d + face * cup) * size
    mid = c + (d * 0.62 + face * cup * 0.4) * size
    w = s * size * wide
    nn = norm(face * 0.8 + d * 0.35)
    nn = np.repeat(nn[:, None], 3, 1)
    v = val + 0.1 * (np.arange(n) % 2)
    base = np.broadcast_to(c, tip.shape)
    m.tris(np.stack([base, mid + w, mid - w], 1), nn, name, v)
    m.tris(np.stack([mid + w, tip + w * 0.45, mid - w], 1), nn, name, v)
    m.tris(np.stack([mid - w, tip + w * 0.45, tip - w * 0.45], 1), nn, name, v)


def bloom(m: Mesh, rng, c, size: float, name: str, kind: str, eye: str = "", face=None) -> None:
    """One flower or fruit of a kind."""
    c = np.asarray(c, float)
    face = norm(np.array([rng.normal() * 0.25 - 0.15, -1.0, 0.55])) if face is None else norm(face)
    if kind == "bract":
        petals(m, c, face, size, name, 4, wide=0.5, cup=0.1, val=0.6, turn=rng.random())
        m.ellipsoid(c + face * size * 0.3, size * 0.26, eye or "herb_leaf", 0.7, 5, 6)
    elif kind == "star":
        petals(m, c, face, size, name, 5, val=0.58, turn=rng.random())
        if eye:
            m.ellipsoid(c + face * size * 0.25, size * 0.3, eye, 0.55, 5, 6)
    elif kind == "daisy":
        petals(m, c, face, size, name, 11, wide=0.17, cup=0.05, val=0.56, turn=rng.random())
        m.ellipsoid(c + face * size * 0.12, size * 0.36, eye or name, 0.5, 5, 7)
    elif kind == "candle":
        for i in range(8):
            f = i / 7
            for k in range(5):
                a = k * TAU / 5 + i
                rr = size * 0.34 * (1 - 0.75 * f)
                m.ellipsoid(c + [math.cos(a) * rr, math.sin(a) * rr, size * 2.0 * f], size * 0.24, name, 0.5 + 0.1 * (i % 2), 4, 6)
    elif kind == "puff":
        for _ in range(9):
            m.ellipsoid(c + rng.normal(size=3) * size * [0.45, 0.3, 0.4], size * 0.36, name, 0.55 + rng.normal() * 0.06, 4, 6)
    else:  # berry, fruit, bell
        m.ellipsoid(c, [size, size, size * (1.25 if kind == "bell" else 1.0)], name, 0.5, 7, 9)


def blade(m: Mesh, base, lean: float, az: float, ln: float, w: float, name: str, *, bend: float = 0.5, val: float = 0.5, n: int = 8, fold: float = 0.25,
          belly: float = 0.25) -> np.ndarray:
    """A strap leaf arching up and over. Returns its spine."""
    s = np.linspace(0, 1, n)
    d = np.array([math.cos(az), math.sin(az), 0.0])
    ang = lean + bend * s ** 1.5
    seg = ln / (n - 1)
    x = np.concatenate([[0], np.cumsum(np.sin(ang[1:]) * seg)])
    z = np.concatenate([[0], np.cumsum(np.cos(ang[1:]) * seg)])
    p = np.asarray(base, float) + d * x[:, None] + UP * z[:, None]
    # turned to show its face
    face = norm(np.array([0, -1.0, 0.4]) + d * 0.3)
    t = norm(np.gradient(p, axis=0))
    side = norm(np.cross(t, face))
    half = w * np.sin(np.pi * np.clip(s * (1 - belly) + belly, 0, 1)) ** 0.7
    half[0] = max(half[0], w * 0.4)
    front = norm(np.cross(side, t))
    front *= np.sign((front * face).sum(-1, keepdims=True) + 1e-9)
    sheet = np.stack([p - side * half[:, None], p + front * (half * fold)[:, None], p + side * half[:, None]], 1)
    nn = np.stack([norm(front - side * 0.7), front, norm(front + side * 0.7)], 1)
    m.grid(sheet, name, val, nn)
    return p


def stem(m: Mesh, base, tip, r: float, name: str, bow: float = 0.1, n: int = 7) -> np.ndarray:
    base, tip = np.asarray(base, float), np.asarray(tip, float)
    s = np.linspace(0, 1, n)
    p = base + (tip - base) * s[:, None]
    p[:, 2] += np.sin(s * math.pi) * np.linalg.norm(tip[:2] - base[:2]) * bow
    p[:, :2] = base[:2] + (tip[:2] - base[:2]) * (s ** (1 + bow * 4))[:, None]
    m.tube(p, np.linspace(r, r * 0.75, n), name, 5)
    return p


def frond(m: Mesh, rng, p: np.ndarray, w: float, name: str, *, n: int = 12, val: float = 0.5, start: float = 0.12) -> None:
    """A fern's leaf along the spine [p]: leaflets in pairs, longest a third
    of the way along."""
    for i, s in enumerate(np.linspace(start, 0.97, n)):
        c, d = on(p, s), norm(on(p, min(1, s + 0.05)) - on(p, max(0, s - 0.05)))
        side = norm(np.cross(d, norm(np.array([0.0, -1.0, 0.5]))))
        ln = w * math.sin(math.pi * min(1.0, 0.16 + s * 0.84)) ** 0.8
        for sd in (-1, 1):
            tip = c + (side * sd * 0.92 + d * 0.45) * ln - UP * ln * 0.15
            face = norm(np.array([0.0, -0.7, 0.9]) + side * sd * 0.5)
            m.blades([c], [tip], [w * 0.17], name, face, val + 0.06 * sd * -1, rng)
    m.tube(p, np.linspace(0.3, 0.12, len(p)), name, 4, val=0.4)


# ------------------------------------------------------------- ground covers

def mat(rng, look: dict, *, wide: float, tall: float, deep: float, leaf: str, n: int = 90, tuft: float = 1.2, per: int = 16, blade_w: float = 0.32,
        flat: float = 0.9, bumps: int = 7, twig: str = "", lop: float = 0.0, soft: float = 0.55) -> Mesh:
    """A low heap of leaves over the ground, humped where a stem has rooted.
    look: leaves [(ramp, share)], flowers as in broadleaf()."""
    m = Mesh()
    hump = [(rng.uniform(-0.75, 0.75), rng.uniform(-0.5, 0.5), rng.uniform(0.3, 0.55), rng.uniform(0.72, 1.0)) for _ in range(bumps)]
    hump.append((lop * 0.5, 0.0, 0.7, 1.0))

    def high(x, y):
        h = 0.45 * np.sqrt(np.clip(1 - x ** 2 - y ** 2, 0, 1))
        for hx, hy, hr, hh in hump:
            h = np.maximum(h, hh * np.sqrt(np.clip(1 - ((x - hx) ** 2 + (y - hy) ** 2) / hr ** 2, 0, 1)))
        return h * np.clip((1 - np.hypot(x, y)) * 3, 0, 1) ** 0.5
    a, d = rng.random(n * 3) * TAU, np.sqrt(rng.random(n * 3))
    x, y = np.cos(a) * d, np.sin(a) * d
    h = high(x, y)
    keep = h > 0.12
    x, y, h = x[keep], y[keep], h[keep]
    e = 0.04
    g = np.stack([-(high(x + e, y) - high(x - e, y)) / (2 * e) * tall / wide, -(high(x, y + e) - high(x, y - e)) / (2 * e) * tall / deep, np.ones_like(x)], 1)
    g = norm(np.clip(g, -3, 3))
    c = np.stack([x * (wide - tuft), (y + 1) * deep, h * (tall - tuft) * rng.uniform(0.75, 1.0, len(x)) + tuft * 0.25], 1)
    weights = np.array([w for _n, w in look["leaves"]], float)
    hue = rng.choice(len(weights), len(c), p=weights / weights.sum())
    for i, (name, _w) in enumerate(look["leaves"]):
        of = hue == i
        m.tufts(c[of], rng.uniform(0.75, 1.2, of.sum()) * tuft, name, rng, per=per, wide=blade_w, out=g[of] + UP * 0.2, soft=soft, flat=flat, inner=0.2)
    if twig:
        for _ in range(6):
            q = np.array([rng.uniform(-0.6, 0.6) * wide, deep * 0.1 - tuft, 0.3])
            m.tube(np.stack([q, q + [rng.uniform(-4, 4), -0.6, rng.uniform(0.4, 1.2)]]), [0.35, 0.25], twig, 4)
    vis = np.argsort(-(g @ norm(np.array([0, -0.8, 0.7]))) + rng.random(len(c)) * 1.6)
    for name, many, size, kind in look.get("flowers", []):
        put: list = []
        for i in vis:
            if len(put) >= many:
                break
            q = c[i] + g[i] * tuft
            if any(np.hypot(q[0] - b[0], (q[2] - b[2]) + (q[1] - b[1]) * 0.4) < size * 2.1 for b in put):
                continue
            put.append(q)
            bloom(m, rng, q, size, name, kind)
    return m


# --------------------------------------------------------------------- herbs

def herb(rng, *, tall: float, stems: int = 4, height=(0.6, 0.95), fan: float = 0.35, spread: float = 5.0, stem_mat: str = "stem", leaf: str = "herb_leaf",
         leaves: str = "pair", leaf_len: float = 3.0, leaf_w: float = 0.7, basal: int = 0, basal_len: float = 6.0, basal_w: float = 1.0, basal_lean=(0.3, 1.2),
         head=None, bloom_on: bool = True, stem_r: float = 0.42, leaf_from: float = 0.12, leaf_to: float = 0.8, nod: float = 0.0, half: float = 30.0) -> Mesh:
    """Stems in a clump with leaves up them, a rosette at the foot, and at
    each top whatever [head](mesh, rng, tip, lean) builds."""
    m = Mesh()
    for i in range(basal):
        az = (i + rng.random() * 0.6) / basal * TAU
        blade(m, [math.cos(az) * spread * 0.25, math.sin(az) * 0.8, 0], rng.uniform(*basal_lean), az, basal_len * rng.uniform(0.75, 1.1), basal_w, leaf,
              bend=0.7, val=0.42 + 0.14 * rng.random())
    tops = []
    for i in range(stems):
        f = (i + 0.5) / stems - 0.5
        a = f * 2 * fan + rng.normal() * 0.06
        ln = tall * height[1] if i == stems // 2 else rng.uniform(*height) * tall
        base = np.array([f * 2 * spread * 0.5 + rng.normal() * 0.4, rng.uniform(-1.4, 1.4), 0])
        tip = base + np.array([math.sin(a) * ln, rng.normal() * 0.6, math.cos(a) * ln])
        tip[0] = np.clip(tip[0], -half, half)
        p = stem(m, base, tip, stem_r, stem_mat)
        k = max(2, int(ln / max(1.6, leaf_len * 0.75)))
        if leaves != "none":
            for j in range(k):
                s = leaf_from + (leaf_to - leaf_from) * (j + 0.3 * rng.random()) / k
                size = leaf_len * (1.15 - 0.55 * s) * rng.uniform(0.85, 1.1)
                turn = j * 2.4 if leaves == "spiral" else (j % 2) * 0.5
                for sd in ((0, math.pi) if leaves in ("pair", "blade") else (j * math.pi,)):
                    blade(m, on(p, s), 0.55 if leaves == "blade" else 0.95, sd + (rng.normal() * 0.35) + turn * 0.3, size, leaf_w, leaf,
                          bend=0.5, val=0.45 + 0.12 * rng.random(), n=5)
        if nod:
            c = p[-1]
            sd = 1 if a >= 0 else -1
            hook = np.stack([c, c + [sd * nod * 0.5, -0.2, nod * 0.45], c + [sd * nod, -0.3, 0.1]])
            m.tube(hook, [stem_r * 0.8] * 3, stem_mat, 4)
            tops.append((hook[-1], a))
        else:
            tops.append((p[-1], a))
    if bloom_on and head:
        for c, a in tops:
            head(m, rng, c, a)
    return m


def spike(size: float, w: float, name: str, tip: str = "", *, rows: float = 0.85, bead: float = 0.0, gap: float = 1.0):
    """A flower spike: whorls of buds and bells, smaller toward the top."""
    bead = bead or w * 0.52

    def head(m, rng, c, a):
        n = max(3, int(size / rows))
        for i in range(n):
            f = i / (n - 1)
            rr = w * (1 - 0.72 * f ** 1.3) * gap
            k = max(3, round(5 * rr / w + 1))
            q = c + np.array([math.sin(a) * 0.5 * f * size * 0.3, 0, -size * 0.35 + f * size])
            for j in range(k):
                t = j * TAU / k + i * 0.8
                m.ellipsoid(q + [math.cos(t) * rr * 0.6, math.sin(t) * rr * 0.6, 0], [bead * (1.1 - 0.5 * f)] * 2 + [bead * (1.0 - 0.4 * f)],
                            tip if tip and f > 0.72 else name, 0.5 + 0.09 * (i % 2), 5, 7)
    return head


def umbel(size: float, name: str, *, flat: float = 0.22, n: int = 26, bead: float = 0.55, ribs: str = "stem"):
    def head(m, rng, c, a):
        for _ in range(n):
            d, t = math.sqrt(rng.random()) * size, rng.random() * TAU
            q = c + np.array([math.cos(t) * d, math.sin(t) * d * 0.7, (1 - (d / size) ** 2) * size * flat + size * 0.35])
            m.tube(np.stack([c - UP * 0.3, q]), [0.16, 0.12], ribs, 3)
            m.ellipsoid(q, bead * rng.uniform(0.85, 1.15), name, 0.52 + rng.normal() * 0.06, 5, 7)
    return head


def flower(size: float, name: str, kind: str, eye: str = "", many: int = 1, up: float = 0.55):
    def head(m, rng, c, a):
        for k in range(many):
            q = c + (rng.normal(size=3) * size * [0.9, 0.5, 0.8] if k else 0)
            bloom(m, rng, q, size, name, kind, eye, [math.sin(a) * 0.8 - 0.1, -1.0, up])
    return head


def plume(size: float, name: str, w: float = 0.45):
    def head(m, rng, c, a):
        for _ in range(int(size * 14)):
            f = rng.random()
            m.ellipsoid(c + [rng.normal() * size * w * (1.1 - f) + f * size * 0.5 * np.sign(a + 0.01), rng.normal() * size * w * 0.6, size * (f * 1.6 - 0.5)],
                        size * 0.17, name, 0.5 + rng.normal() * 0.07, 4, 6)
    return head


def lantern(size: float, name: str, eye: str, *, back: float = 0.0, n: int = 5):
    """A hanging flower: petals down (columbine) or swept back (lily,
    shooting star) over its heart."""
    def head(m, rng, c, a):
        face = np.array([0.15 * np.sign(a + 0.01), -0.55, -0.6 if not back else -0.25])
        petals(m, c, face, size, name, n, wide=0.36, cup=0.9 if not back else -back, val=0.56, turn=rng.random())
        m.ellipsoid(c + norm(face) * size * (0.75 if not back else 0.35), size * 0.34, eye, 0.55, 5, 6)
    return head
