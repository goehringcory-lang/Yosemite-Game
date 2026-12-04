"""Boulders and rocks, repainted inside the outline they already have.

The shipped rocks were drawn at 16px with a fine speckle, so at 32px they
read as noise. Each is repainted on its own silhouette (so it stands and
blocks exactly where it did): a few broad faceted planes lit from the upper
left, a lit rim along the top, the front face falling into shade, a dark
ground contact, a crease or two between planes and a dark granite outline.
Mossy rocks carry a cap of moss on their upward faces; river rocks keep the
water and foam drawn around their feet and go dark and wet low down.
"""
from __future__ import annotations

import numpy as np

from canvas import Art, art_of, rgba, rng, C

GRANITE = ["G1", "G2", "G3", "G4", "G5"]
MOSS = ["P1", "P2", "P3", "M0", "M1"]


def _n4(m: np.ndarray) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
    p = np.pad(m, 1)
    return p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]  # up, down, left, right


def _dist(m: np.ndarray) -> np.ndarray:
    d = np.zeros(m.shape, np.float32)
    cur = m.copy()
    while cur.any():
        d += cur
        u, dn, l, r = _n4(cur)
        cur = cur & u & dn & l & r
    return d


def _blur(f: np.ndarray, n: int) -> np.ndarray:
    for _ in range(n):
        p = np.pad(f, 1, mode="edge")
        f = (p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:] + 2 * p[1:-1, 1:-1]) / 6.0
    return f


def _mode(tone: np.ndarray, m: np.ndarray) -> np.ndarray:
    """Majority filter over the 3x3 around each pixel of the mask."""
    best = tone.copy()
    count = np.zeros(tone.shape, np.int32)
    for t in range(5):
        p = np.pad((tone == t) & m, 1).astype(np.int32)
        c = sum(p[1 + dy:p.shape[0] - 1 + dy, 1 + dx:p.shape[1] - 1 + dx] for dy in (-1, 0, 1) for dx in (-1, 0, 1))
        better = c > count
        best = np.where(better, t, best)
        count = np.where(better, c, count)
    return np.where(m, best, tone)


def _is_ramp(a: np.ndarray, letter: str) -> np.ndarray:
    out = np.zeros(a.shape[:2], bool)
    for k, v in C.items():
        if k[0] == letter:
            out |= np.all(a[..., :3] == np.array(v, np.uint8), axis=-1) & (a[..., 3] > 0)
    return out


def repaint(rel: str, kind: str = "granite") -> Art:
    src = art_of(rel)
    h, w = src.shape[:2]
    art = Art(w, h)
    r = rng(rel)
    keep = np.zeros((h, w), bool)
    if kind == "river":
        # the water and foam around the rock's feet stay as drawn
        keep = (_is_ramp(src, "W") | _is_ramp(src, "X")) & (np.arange(h)[:, None] > h * 0.6)
    m = (src[..., 3] > 0) & ~keep
    # the outline ring the old art had: the rock is what lies inside it
    u, d, l, rt = _n4(m)
    inner = m & u & d & l & rt
    edge = m & ~inner
    ys, xs = np.mgrid[0:h, 0:w]
    rows = np.where(inner.any(axis=1))[0]
    top, bot = (rows[0], rows[-1]) if len(rows) else (0, h - 1)
    tall = max(bot - top, 1)

    # a dome over the silhouette, its slopes scaled to the rock's size
    dist = _dist(inner)
    maxd = max(float(dist.max()), 1.0)
    hgt = _blur(np.sqrt(dist / maxd) * maxd * 1.6, 4)
    gy, gx = np.gradient(hgt)

    # broad planes: seeds scattered over the rock, each tilted a little
    area = int(inner.sum())
    nseeds = max(3, area // 90)
    pts = np.argwhere(inner)
    if len(pts) == 0:
        return art
    pick = pts[r.choice(len(pts), size=min(nseeds, len(pts)), replace=False)]
    # nearest seed, stretched sideways so planes run long and level
    dy = (ys[..., None] - pick[None, None, :, 0]) * 1.4
    dx = (xs[..., None] - pick[None, None, :, 1]) * 0.8
    facet = np.argmin(dx * dx + dy * dy, axis=-1)
    tilt = r.normal(0.0, 0.3, (len(pick), 2))
    fx = gx.copy()
    fy = gy.copy()
    for i in range(len(pick)):
        sel = (facet == i) & inner
        if sel.any():
            fx[sel] = gx[sel] * 0.3 + gx[sel].mean() * 0.7 + tilt[i, 0]
            fy[sel] = gy[sel] * 0.3 + gy[sel].mean() * 0.7 + tilt[i, 1]
    nx, ny, nz = -fx, -fy, np.ones_like(fx)
    norm = np.sqrt(nx * nx + ny * ny + nz * nz)
    L = np.array([-0.85, -0.6, 0.62])
    L = L / np.linalg.norm(L)
    shade = (nx * L[0] + ny * L[1] + nz * L[2]) / norm
    # seen from above and the front: the low part of the rock turns away
    rel_y = (ys - top) / tall
    shade = shade - np.clip(rel_y - 0.7, 0, 1) * 0.5
    # tones by share of the rock, so every rock gets the same rich spread
    vals = shade[inner]
    cuts = np.quantile(vals, [0.24, 0.5, 0.78, 0.95])
    tone = np.digitize(shade, cuts)  # 0..4
    tone = np.where(inner, tone, 0)
    # no lone specks: each pixel takes the most common tone around it
    for _ in range(2):
        tone = _mode(tone, inner)

    # rims: lit just inside the top-left edge, shaded inside the bottom-right
    iu, idn, il, ir = _n4(inner)
    lit_rim = inner & (~iu | ~il) & (rel_y < 0.6)
    dark_rim = inner & (~idn | ~ir) & ~lit_rim
    tone = np.where(lit_rim, np.minimum(tone + 1, 4), tone)
    tone = np.where(dark_rim, np.maximum(tone - 1, 0), tone)
    # ground contact: the bottom row of each column sinks into shade
    below = np.pad(inner, ((0, 1), (0, 0)))[1:]
    tone = np.where(inner & ~below & (rel_y > 0.6), 0, tone)
    # creases where a plane meets a darker one below or right of it
    fd = np.pad(facet, ((0, 1), (0, 1)), mode="edge")
    td = np.pad(tone, ((0, 1), (0, 1)), mode="edge")
    crease = inner & (((fd[1:, :-1] != facet) & (td[1:, :-1] < tone)) | ((fd[:-1, 1:] != facet) & (td[:-1, 1:] < tone)))
    tone = np.where(crease, np.maximum(tone - 1, 0), tone)
    # a crack or two running down and away from the light, lit on its lower lip
    for _ in range(1 + area // 500):
        y0, x0 = pts[r.integers(len(pts))]
        if rel_y[y0, x0] > 0.5:
            continue
        x, y = float(x0), float(y0)
        ang = r.uniform(0.6, 1.3)
        for step in range(int(r.integers(4, 4 + tall // 2))):
            ix, iy = int(round(x)), int(round(y))
            if not (0 <= iy < h and 0 <= ix < w) or not inner[iy, ix] or dark_rim[iy, ix]:
                break
            tone[iy, ix] = max(int(tone[iy, ix]) - 2, 0)
            if iy + 1 < h and inner[iy + 1, ix] and ix - 1 >= 0:
                tone[iy + 1, ix - 1] = min(int(tone[iy + 1, ix - 1]) + 1, 4) if inner[iy + 1, ix - 1] else tone[iy + 1, ix - 1]
            ang += r.normal(0, 0.35)
            x += np.cos(ang)
            y += np.sin(ang)

    ramp = GRANITE
    for t in range(5):
        art.paint_mask(inner & (tone == t), ramp[t])
    # a few warm lichen and quartz flecks on the lit planes
    fleck = inner & (tone >= 2) & (r.random((h, w)) < 0.012) & ~lit_rim
    art.paint_mask(fleck & (r.random((h, w)) < 0.5), "T2")
    art.paint_mask(fleck & (r.random((h, w)) >= 0.5) & (tone == 2), "G4")

    if kind == "mossy":
        # moss on the faces that look up, thickest on top, ragged at its foot
        noise = _blur(r.random((h, w)).astype(np.float32), 2)
        upness = gy / (np.abs(gy).max() + 1e-6)
        moss = inner & (upness + (0.5 - rel_y) * 1.2 + (noise - 0.5) * 0.9 > 0.3)
        for t in range(5):
            art.paint_mask(moss & (tone == t), MOSS[t])
        # tufts hanging over the moss's lower edge
        md = np.pad(moss, ((1, 0), (0, 0)))[:-1]
        drip = inner & ~moss & md & (r.random((h, w)) < 0.45)
        art.paint_mask(drip, "P2")
    if kind == "river":
        wet = inner & (rel_y > 0.8)
        for t, c in ((0, "G0"), (1, "G1"), (2, "G1"), (3, "G2"), (4, "G2")):
            art.paint_mask(wet & (tone == t), c)

    art.paint_mask(edge, "G0")
    # the old outline's bottom row, where it touched water, stays water
    out = art.a
    out[keep] = src[keep]
    return art
