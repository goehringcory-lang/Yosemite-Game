"""Piles up the pieces of a plant (tubes of wood, needles, leaves, petals) as
plain triangles, ready to hand to Blender in one go.

World units are painting units: 1 unit = 2 picture pixels (as in
tools/art32/trees32). x runs right, y away from you, z up; the foot is at 0.

Every corner carries the normal it is lit by (foliage is lit as the soft clump
it belongs to, not as a thousand separate flat blades), the number of its
material and a value: how light or dark that bit of bark or leaf is in itself,
0.5 being plain.
"""
from __future__ import annotations

import numpy as np

UP = np.array([0.0, 0.0, 1.0])


def norm(v: np.ndarray) -> np.ndarray:
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def ball(rng, n: int) -> np.ndarray:
    """n directions, evenly spread."""
    return norm(rng.normal(size=(n, 3)))


def side_of(d: np.ndarray, rng) -> np.ndarray:
    """For each direction, some direction square to it."""
    return norm(np.cross(d, ball(rng, len(d))))


class Mesh:
    def __init__(self) -> None:
        self.mats: list[str] = []
        self.v, self.n, self.m, self.val = [], [], [], []

    def mat(self, name: str) -> int:
        if name not in self.mats:
            self.mats.append(name)
        return self.mats.index(name)

    def tris(self, v: np.ndarray, n: np.ndarray, mat: str, val) -> None:
        """v, n: (k, 3, 3); val: a number, (k,) or (k, 3)."""
        k = len(v)
        if not k:
            return
        val = np.asarray(val, float)
        if val.ndim == 1:
            val = val[:, None]
        self.v.append(np.asarray(v, np.float32))
        self.n.append(norm(n).astype(np.float32))
        self.m.append(np.full(k, self.mat(mat), np.int32))
        self.val.append(np.broadcast_to(val, (k, 3)).astype(np.float32))

    def grid(self, p: np.ndarray, mat: str, val, n: np.ndarray | None = None, crack: tuple | None = None) -> None:
        """A sheet of points (a, b, 3); lit by its own shape unless told.
        crack: (where, material) for the parts made of something else."""
        if n is None:
            du = np.gradient(p, axis=1)
            dv = np.gradient(p, axis=0)
            n = norm(np.cross(du, dv))
        val = np.broadcast_to(np.asarray(val, float), p.shape[:2])
        for idx in (((0, 0), (0, 1), (1, 1)), ((0, 0), (1, 1), (1, 0))):
            pick = lambda a: np.stack([a[i:a.shape[0] - 1 + i, j:a.shape[1] - 1 + j].reshape((-1,) + a.shape[2:]) for i, j in idx], 1)
            if crack is None:
                self.tris(pick(p), pick(n), mat, pick(val))
                continue
            c = pick(crack[0]).mean(1) > 0.5
            for of, name in ((~c, mat), (c, crack[1])):
                self.tris(pick(p)[of], pick(n)[of], name, pick(val)[of])

    # ------------------------------------------------------------- wood

    def tube(self, pts, radii, mat: str, sides: int = 7, relief=None, val: float = 0.5, crack: str = "") -> None:
        """A round limb through [pts]. relief(angle, height, radius) -> (how
        far the bark stands out, its value, where it is cracked), arrays
        alike; the cracks are made of [crack]."""
        pts = np.asarray(pts, float)
        radii = np.broadcast_to(np.asarray(radii, float), len(pts))
        t = norm(np.gradient(pts, axis=0))
        a = norm(np.cross(t, np.where(np.abs(t[:, 1:2]) < 0.9, [[0.0, 1.0, 0.0]], [[1.0, 0.0, 0.0]])))
        b = np.cross(t, a)
        ang = np.linspace(0, 2 * np.pi, sides + 1)
        r = np.repeat(radii[:, None], sides + 1, 1)
        value = np.full(r.shape, val)
        if relief:
            length = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
            out, value, split = relief(np.broadcast_to(ang, r.shape), np.broadcast_to(length[:, None], r.shape), r)
            r = r + out
        ring = a[:, None] * np.cos(ang)[None, :, None] + b[:, None] * np.sin(ang)[None, :, None]
        p = pts[:, None] + ring * r[..., None]
        if relief:
            du, dv = np.gradient(p, axis=1), np.gradient(p, axis=0)
            du[:, 0] = du[:, -1] = (p[:, 1] - p[:, -2]) / 2
            n = norm(np.cross(du, dv))
            n *= np.sign((n * ring).sum(-1, keepdims=True) + 1e-9)
        else:
            n = ring
        self.grid(p, mat, value, n, (split, crack) if relief and crack else None)

    def ellipsoid(self, c, r, mat: str, val=0.5, lat: int = 6, lon: int = 9) -> None:
        r = np.broadcast_to(np.asarray(r, float), 3)
        th, ph = np.linspace(0.02, np.pi - 0.02, lat), np.linspace(0, 2 * np.pi, lon)
        d = np.stack([np.sin(th)[:, None] * np.cos(ph), np.sin(th)[:, None] * np.sin(ph), np.cos(th)[:, None] * np.ones(lon)], -1)
        self.grid(np.asarray(c, float) + d * r, mat, val, norm(d / r))

    # ---------------------------------------------------------- foliage

    def blades(self, base, tip, wide, mat: str, n, val=0.5, rng=None) -> None:
        """Needles or leaves: a thin diamond from each base to its tip."""
        base, tip = np.asarray(base, float), np.asarray(tip, float)
        k = len(base)
        if not k:
            return
        rng = rng or np.random.default_rng(1)
        d = norm(tip - base)
        # turned mostly to face you, or it would vanish edge on
        face = norm(np.array([0.0, -1.0, 0.25]) + rng.normal(size=(k, 3)) * 0.45)
        s = norm(np.cross(d, face)) * np.broadcast_to(np.asarray(wide, float), k)[:, None]
        mid = base + (tip - base) * 0.45
        n = np.broadcast_to(np.asarray(n, float), (k, 3))
        nn = np.repeat(n[:, None], 3, 1)
        self.tris(np.stack([base, mid + s, tip], 1), nn, mat, val)
        self.tris(np.stack([base, tip, mid - s], 1), nn, mat, val)

    def tufts(self, c, r, mat: str, rng, *, per: int = 26, wide: float = 0.22, out=None, along=None, soft=0.5, rough=0.25,
              val=0.5, flat: float = 1.0, inner: float = 0.15, tone: float = 0.07) -> None:
        """Brushes of needles (or sprays of leaves), one round each centre.
        out: which way the crown faces there, which lights the tuft by [soft];
        along: the way the twig points, so the needles sweep forward."""
        c = np.asarray(c, float)
        k = len(c)
        if not k:
            return
        r = np.broadcast_to(np.asarray(r, float), k)
        d = ball(rng, k * per).reshape(k, per, 3)
        if along is not None:
            d = norm(d + np.asarray(along)[:, None] * 0.55)
        d[..., 2] *= flat
        ln = r[:, None] * rng.uniform(0.7, 1.15, (k, per))
        base = c[:, None] + d * (r[:, None] * inner)[..., None]
        tip = c[:, None] + d * ln[..., None]
        n = norm(d)
        if out is not None:
            n = n * (1 - soft) + norm(out)[:, None] * soft
        n = norm(n + rng.normal(size=n.shape) * rough * 0.5)
        v = np.broadcast_to(np.asarray(val, float), k)[:, None] + rng.normal(size=(k, 1)) * tone + rng.normal(size=(k, per)) * tone * 0.5
        self.blades(base.reshape(-1, 3), tip.reshape(-1, 3), wide, mat, n.reshape(-1, 3), v.reshape(-1), rng)

    def arrays(self):
        return np.concatenate(self.v), np.concatenate(self.n), np.concatenate(self.m), np.concatenate(self.val)
