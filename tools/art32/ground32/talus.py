#!/usr/bin/env python3
"""Talus at full 32 px size: one array element is one game pixel.

Angular granite blocks of every size lie on grey grit, the big ones apart
and the small ones gathered round them. Each block is a few flat faces
meeting at ridges, lit from the upper left, with a bright arris on the sunny
edge, a dark one on the far side, and its shadow on the grit.

The ground painter calls one function:

    talus(tone, mask, seed)

[tone] is a float array of steps on the granite ramp (the one paint.py's
`tone` holds: 2 deep shadow, 3 grit, 8 the brightest stone), [mask] the
pixels that are talus. Only those pixels of [tone] are written. Needs numpy.

    python3 tools/art32/ground32/talus.py OUT.png     # a swatch to look at
"""
from __future__ import annotations

import numpy as np

# (radius in pixels, blocks per 1000 px of talus)
SIZES = ((15.0, 0.30), (10.0, 0.75), (6.5, 2.0), (4.0, 3.8), (2.5, 5.0))
VARIANTS = 24
LIGHT = np.array([-0.55, -0.65, 0.52])  # x right, y down, z toward the eye
LIGHT /= np.linalg.norm(LIGHT)


def _block(r: float, rng: np.random.Generator) -> tuple[np.ndarray, np.ndarray]:
    """One block about [r] across its half width: (tones, solid)."""
    n = int(rng.integers(5, 8))
    ang = np.sort((np.arange(n) + rng.uniform(-0.3, 0.3, n)) * 2 * np.pi / n + rng.uniform(0, 6.28))
    reach = r * rng.uniform(0.82, 1.12, n)
    squash = rng.uniform(0.62, 0.85)
    half = int(r * 1.35) + 2
    yy, xx = np.mgrid[-half:half + 1, -half:half + 1].astype(np.float32)
    ys = yy / squash
    solid = np.ones(xx.shape, bool)
    for a, d in zip(ang, reach):
        solid &= xx * np.cos(a) + ys * np.sin(a) <= d
    # the faces: a flat top set off centre toward the light, and one face
    # running from it down to each side of the outline
    px, py = rng.uniform(-0.3, 0.05) * r, rng.uniform(-0.35, -0.05) * r
    dist = np.stack([(xx - px) * np.cos(a) + (ys - py) * np.sin(a)
                     - 0.45 * (d - (px * np.cos(a) + py * np.sin(a))) for a, d in zip(ang, reach)])
    top = dist.max(axis=0) <= 0
    side = dist.argmax(axis=0)
    own = rng.choice([-0.6, 0.0, 0.0, 0.5])  # some stones paler, some darker
    face = []
    for a in ang:
        nrm = np.array([np.cos(a) * 0.85, np.sin(a) * 0.85, 0.5])
        lam = float(nrm @ LIGHT / np.linalg.norm(nrm))
        face.append(np.clip(np.round(4.6 + lam * 2.6 + own), 2.0, 7.0))
    tones = np.asarray(face, np.float32)[side]
    tones[top] = float(np.clip(np.round(6.4 + own), 4.0, 8.0))
    pad = np.pad(solid, 1)
    up, left = pad[:-2, 1:-1], pad[1:-1, :-2]
    down, right = pad[2:, 1:-1], pad[1:-1, 2:]
    far = solid & (~down | ~right)
    near = solid & (~up | ~left) & ~far
    if r >= 4.0:
        tones[near] = np.minimum(tones[near] + 1.0, 8.0)
    tones[far] = 2.0
    if r >= 9.0:
        # a crack across the bigger stones, and a fleck or two of lichen
        a = rng.uniform(0.6, 2.5)
        off = xx * np.cos(a) + ys * np.sin(a) + np.sin((xx - ys) * 0.35) * 1.2 - rng.uniform(-0.3, 0.4) * r
        crack = solid & (np.abs(off) < 0.55) & (np.hypot(xx, ys) < r * 0.75)
        tones[crack] = np.maximum(tones[crack] - 2.0, 2.0)
    return tones, solid


def _stamp(tone, mask, tones, solid, cy, cx, shadow: bool):
    H, W = tone.shape
    h, w = solid.shape
    y0, x0 = cy - h // 2, cx - w // 2
    drop = max(1, h // 9)
    for dy, dx, src, val in ((drop, drop, solid, None), (0, 0, solid, tones)) if shadow else ((0, 0, solid, tones),):
        ya, xa = max(0, y0 + dy), max(0, x0 + dx)
        yb, xb = min(H, y0 + dy + h), min(W, x0 + dx + w)
        if ya >= yb or xa >= xb:
            continue
        sel = (slice(ya - y0 - dy, yb - y0 - dy), slice(xa - x0 - dx, xb - x0 - dx))
        m = src[sel] & mask[ya:yb, xa:xb]
        view = tone[ya:yb, xa:xb]
        view[m] = 2.0 if val is None else val[sel][m]


def talus(tone: np.ndarray, mask: np.ndarray, seed: int) -> None:
    ys, xs = np.nonzero(mask)
    if not len(ys):
        return
    rng = np.random.default_rng(seed + 120)
    H, W = mask.shape
    # grit: a flat grey with a few small chips, lighter and darker
    tone[mask] = 3.0
    for val, share in ((4.0, 0.022), (2.0, 0.012)):
        pick = rng.choice(len(ys), int(len(ys) * share), replace=False)
        for i in pick:
            y, x = ys[i], xs[i]
            run = mask[y, x:x + 2 + (i & 1)]
            tone[y, x:x + len(run)][run] = val
    stones = []
    anchors = None
    for r, density in SIZES:
        count = int(len(ys) * density / 1000.0 + rng.random())
        if not count:
            continue
        pick = rng.integers(0, len(ys), count)
        at = np.stack([ys[pick], xs[pick]], axis=1)
        if anchors is None:
            anchors = at
        elif r < 8.0 and len(anchors):
            # half of the small stuff gathers at the foot of the big blocks
            k = rng.integers(0, len(anchors), count // 2)
            at[:count // 2] = anchors[k] + np.round(rng.normal(0, 1, (count // 2, 2)) * (7, 13) + (8, 0)).astype(int)
        kit = [_block(r, rng) for _ in range(VARIANTS)]
        which = rng.integers(0, VARIANTS, count)
        stones += [(int(y), int(x), r, kit[v]) for (y, x), v in zip(at, which)
                   if 0 <= y < H and 0 <= x < W and mask[y, x]]
    # farther (higher up) first, so nearer stones lie over them
    for y, x, r, (t, s) in sorted(stones, key=lambda q: q[0] + q[2] * 0.6):
        _stamp(tone, mask, t, s, y, x, r >= 4.0)


if __name__ == "__main__":
    import sys
    from PIL import Image
    grey = ["2a2d42", "33364d", "3b405a", "50566f", "6a7086", "898b98", "a8a5a5", "c3bdb3", "dad3c4", "ece6d6"]
    pal = np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in grey], np.uint8)
    t = np.zeros((180, 420), np.float32)
    m = np.ones(t.shape, bool)
    talus(t, m, 7)
    Image.fromarray(pal[np.clip(np.round(t), 0, 9).astype(int)]).resize((1260, 540), 0).save(sys.argv[1])
