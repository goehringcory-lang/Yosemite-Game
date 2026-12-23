"""How rock, snow, boulders and far trees are painted in the calm style of
docs/LOOK_TEST.md (Look Test C): a few flat tones with clean edges, cool in
the shade and warm in the sun, detail in clusters with plain rock between,
and nothing smaller than a few pixels. Shared by massif.py and walls_calm.py.
"""
from __future__ import annotations

import numpy as np
from scipy import ndimage as ndi

LIGHT = np.array([-0.62, 0.60, 0.50], np.float32)  # picture right, up, toward the viewer
LIGHT /= np.linalg.norm(LIGHT)

# dark (deep shade) to light (full sun)
ROCK = {
    "granite": ["2a2d42", "3b405a", "50566f", "6a7086", "898b98", "a8a5a5", "c3bdb3", "dad3c4", "ece6d6"],
    # Kuna Crest and Donohue: granite weathered tawny
    "tawny": ["2c2a3f", "423d54", "5c546a", "7a6e7c", "988888", "b5a295", "ccb9a4", "dfcfb7", "efe4cf"],
    # the metamorphic rust of Mount Dana and Mount Gibbs
    "rust": ["2e2438", "443145", "5d404c", "795451", "936a5b", "ab846d", "c19f85", "d5b99d", "e8d3b9"],
    # water-stained and overhung rock
    "stain": ["20223a", "2c3049", "3b405a", "4d536c", "62677e", "7a7d8f", "8f909c", "a19fa6", "b2aeb0"],
}
SNOW = ["7f9fc4", "a3bfd9", "c6dae8", "e2edf2", "f8fafa"]
PINE = ["152f33", "1c423e", "265845", "36724a", "4e8c4f", "72a65a"]
RIM = "fbf5e6"


def hexes(cols: list[str]) -> np.ndarray:
    return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in cols], np.uint8)


def fold(w: int, h: int, cx: float, cy: float, seed: int) -> np.ndarray:
    """Smooth noise 0..1, its bumps about cx across and cy tall."""
    rng = np.random.default_rng(seed)
    gh, gw = int(h / cy) + 4, int(w / cx) + 4
    a = rng.random((gh, gw)).astype(np.float32)
    yy = np.arange(h, dtype=np.float32) / cy + 1.0
    xx = np.arange(w, dtype=np.float32) / cx + 1.0
    return np.clip(ndi.map_coordinates(a, np.meshgrid(yy, xx, indexing="ij"), order=3, mode="nearest"), 0, 1)


def tidy(mask: np.ndarray, n: int) -> np.ndarray:
    """[mask] with its specks and pinholes under n pixels gone."""
    for want in (True, False):
        lab, k = ndi.label(mask == want)
        if k:
            small = np.bincount(lab.ravel(), minlength=k + 1) < n
            small[0] = False
            mask = np.where(small[lab], not want, mask)
    return mask


def steps(tone: np.ndarray, n: int, speck: int) -> np.ndarray:
    """tone (0..1) as n flat levels, each patch of them at least speck pixels."""
    lv = np.zeros(tone.shape, np.int32)
    for k in range(1, n):
        lv += tidy(tone > k / n, speck)
    return lv


class Canvas:
    def __init__(self, h: int, w: int) -> None:
        self.rgb = np.zeros((h, w, 3), np.uint8)
        self.a = np.zeros((h, w), bool)
        self.level = np.zeros((h, w), np.int32)
        self.ramp = hexes(ROCK["granite"])
        self.is_rock = np.zeros((h, w), bool)

    def put(self, mask: np.ndarray, col) -> None:
        self.rgb[mask] = col
        self.a |= mask

    def repaint(self, mask: np.ndarray) -> None:
        """Rock pixels take their level's colour again."""
        m = mask & self.is_rock
        self.rgb[m] = self.ramp[np.clip(self.level[m], 0, len(self.ramp) - 1)]

    def out(self) -> np.ndarray:
        return np.dstack([self.rgb, np.where(self.a, 255, 0).astype(np.uint8)])


def _fill(a: np.ndarray, ok: np.ndarray) -> np.ndarray:
    """[a] with everything outside [ok] taking its nearest good value."""
    if ok.all():
        return a
    i = ndi.distance_transform_edt(~ok, return_distances=False, return_indices=True)
    return a[tuple(i)]


def relief(v, tall: float, keep: np.ndarray, norm: dict | None = None) -> dict:
    """The light on the rock, from the real surface as the picture shows it
    ([tall] times taller than life, so its faces are that much steeper).
    [norm]: another picture's own "norm", to be lit as that one is."""
    ok = v.hit & keep
    nx, ny, nz = (_fill(a, ok) for a in (v.nx, v.ny, v.nz))
    ny = ny / max(1.0, tall)

    def lambert(s: float) -> np.ndarray:
        a, b, c = (ndi.gaussian_filter(q, s) for q in (nx, ny, nz))
        ln = np.sqrt(a * a + b * b + c * c) + 1e-6
        return (a * LIGHT[0] + b * LIGHT[1] + c * LIGHT[2]) / ln

    big, mid, fine = lambert(12.0), lambert(4.0), lambert(1.4)
    # the mass first, then its buttresses, then their edges
    lam = 0.36 * big + 0.40 * mid + 0.24 * fine
    dist = _fill(v.dist, ok)
    # sheltered ground: farther off than what stands round it
    d0 = ndi.gaussian_filter(dist, 1.0)
    dd = ndi.gaussian_filter(dist, 14.0) - d0
    dn = ndi.gaussian_filter(dist, 4.0) - d0
    if norm is None:
        lo, hi = np.percentile(lam[keep], (4, 96))
        norm = {"hollow": np.percentile(np.abs(dd[keep]), 85) + 1e-3, "seam": np.percentile(np.abs(dn[keep]), 90) + 1e-3,
                "dark": lo, "light": hi}
    hollow = np.clip(-dd / norm["hollow"], -1, 1)
    seam = np.clip(-dn / norm["seam"], 0, 2)
    proud = np.clip(dn / norm["seam"], 0, 2)
    lo, hi = norm["dark"], norm["light"]
    t = np.clip((lam - lo) / (hi - lo + 1e-6), 0, 1)
    tone = 0.10 + 0.80 * t ** 0.9 - 0.10 * np.clip(hollow, 0, 1)
    return {"tone": tone, "lam": t, "seam": seam, "proud": proud, "ok": ok, "dist": dist, "hollow": hollow, "norm": norm}


def rock(lit: dict, keep: np.ndarray, kind: str, seed: int, speck: int = 26) -> Canvas:
    H, W = keep.shape
    im = Canvas(H, W)
    im.ramp = hexes(ROCK[kind])
    n = len(im.ramp)
    # weathering: broad, tall drifts a shade lighter or darker, never grain
    drift = fold(W, H, 34, 80, seed + 1) - 0.5
    tone = lit["tone"] + drift * 0.10
    tone = ndi.median_filter(tone, 5)
    im.level = steps(np.where(keep, tone, 0.5), n, speck)
    im.is_rock = keep.copy()
    im.a = keep.copy()
    # gullies: a dark seam, a level down (two in the deepest)
    for cut, least in ((0.85, 14), (1.5, 10)):
        im.level -= tidy((lit["seam"] > cut) & keep, least)
    # the sunny side of a rib: a level up
    im.level += tidy((lit["proud"] > 0.9) & (lit["lam"] > 0.5) & keep, 10)
    im.level = np.clip(im.level, 0, n - 1)
    im.repaint(keep)
    return im


def snow(im: Canvas, lit: dict, v, keep: np.ndarray, much: float, seed: int) -> None:
    """Glacier and last winter's snow: in the high, shaded, gentler hollows."""
    H, W = keep.shape
    z = _fill(v.z, lit["ok"])
    slope = ndi.gaussian_filter(_fill(v.slope, lit["ok"]), 2.0)
    top = float(z[keep].max())
    low = float(np.percentile(z[keep], 15))
    high = np.clip((z - low) / (top - low + 1.0), 0, 1)
    want = 1.25 * np.clip((47.0 - slope) / 22.0, -1, 1) + 0.55 * lit["hollow"]
    want += (fold(W, H, 40, 16, seed + 5) - 0.5) * 0.7 - 1.5 * np.abs(high - 0.6)
    m = tidy(ndi.gaussian_filter(want, 3.0) > 1.75 - 1.05 * much, 260) & keep
    if not m.any():
        return
    cols = hexes(SNOW)
    t = np.clip(0.35 + 0.65 * lit["lam"], 0, 0.999)
    # the wind lays it in long shelves: a few soft bands along the slope
    band = fold(W, H, 60, 9, seed + 6) - 0.5
    lv = steps(np.where(m, t + band * 0.35, 0.5), len(cols), 30)
    im.rgb[m] = cols[np.clip(lv, 0, len(cols) - 1)][m]
    im.is_rock &= ~m
    # the shaded lip where it meets the rock below it
    lip = m & ~np.vstack([m[1:], np.zeros((1, W), bool)])
    im.rgb[lip] = cols[0]


def edges(im: Canvas, lit: dict, v, keep: np.ndarray) -> None:
    """The outline: lit where it faces the sun, a dark line where it turns
    away; and where a near rib stands in front of rock farther off, the far
    rock falls a step darker along it, so the layers read apart."""
    H, W = keep.shape
    d = np.where(lit["ok"], v.dist, np.nan)
    # near ribs
    jump = max(40.0, 0.02 * float(np.nanmedian(d)))
    far = np.zeros((H, W), bool)
    for dy, dx in ((1, 0), (1, 1), (1, -1), (0, 1), (0, -1), (2, 0)):
        nb = np.roll(d, (-dy, -dx), (0, 1))
        far |= np.nan_to_num(d - nb, nan=0.0) > jump
    far = tidy(far & keep, 8)
    im.level[far] = np.maximum(im.level[far] - 2, 0)
    im.repaint(far)
    up = np.vstack([np.zeros((1, W), bool), keep[:-1]])
    left = np.hstack([np.zeros((H, 1), bool), keep[:, :-1]])
    right = np.hstack([keep[:, 1:], np.zeros((H, 1), bool)])
    rim = keep & (~up | ~left | ~right)
    inner = keep & ~rim & ndi.binary_dilation(rim, iterations=1)
    sunny = lit["lam"] > 0.42
    im.rgb[rim & im.is_rock] = im.ramp[1]
    lit_in = inner & sunny & im.is_rock
    im.rgb[lit_in] = hexes([RIM])[0] if im.ramp[-1][0] > 236 else im.ramp[-1]


def _stone(im: Canvas, cx: float, cy: float, rx: float, ry: float, ramp: np.ndarray, rng) -> None:
    H, W = im.a.shape
    y0, y1 = max(0, int(cy - ry - 1)), min(H, int(cy + ry + 2))
    x0, x1 = max(0, int(cx - rx - 1)), min(W, int(cx + rx + 2))
    if y1 <= y0 or x1 <= x0:
        return
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    dx, dy = (xx + 0.5 - cx) / rx, (yy + 0.5 - cy) / ry
    # a block, not a ball: its own few corners
    ang = np.arctan2(dy, dx)
    k, ph = rng.integers(4, 7), rng.random() * 6.28
    r = np.hypot(dx, dy) * (1.0 + 0.13 * np.cos(ang * k + ph)) * np.where(dy > 0.45, 1.12, 1.0)
    body = r < 1.0
    if not body.any():
        return
    sub = im.rgb[y0:y1, x0:x1]
    tilt = -dx * 0.55 - dy * 0.85
    lv = np.full(body.shape, 5)
    lv[tilt > 0.28] = 7
    lv[tilt < -0.18] = 3
    lv[tilt < -0.62] = 2
    core = ndi.binary_erosion(body, border_value=0)
    lv[body & ~core] = np.where(tilt[body & ~core] > 0.45, 6, 1)
    sub[body] = ramp[np.clip(lv[body], 0, len(ramp) - 1)]
    im.a[y0:y1, x0:x1] |= body
    im.is_rock[y0:y1, x0:x1] &= ~body


def foot(im: Canvas, keep: np.ndarray, foot_row, kind: str, seed: int, height: float = 0.0, much: float = 1.0) -> None:
    """The apron: scree in fans up the foot of the rock, and along the ground
    ([foot_row], one row or one for each column) blocks of every size in
    clusters, the biggest standing out in front. [height]: how tall the rock
    counts as being, if not the whole picture."""
    H, W = keep.shape
    height = height or H
    line = np.broadcast_to(np.asarray(foot_row, np.float32), (W,))
    rng = np.random.default_rng(seed + 40)
    ramp = hexes(ROCK[kind])
    ys = np.arange(H, dtype=np.float32)[:, None]
    have = keep.any(axis=0)
    tall = np.where(have, line - keep.argmax(axis=0), 0)
    fans = fold(W, 1, 90, 1, seed + 41)[0] * 0.7 + fold(W, 1, 24, 1, seed + 42)[0] * 0.3
    up = np.minimum(height * (0.05 + 0.17 * fans ** 1.6), tall * 0.55) * much
    scree = keep & (ys > (line - up)[None, :])
    # scree is plain: two tones, following the light above it, with blocks in it
    patch = fold(W, H, 22, 9, seed + 43)
    lv = np.where(patch + 0.25 * (fans[None, :] - 0.5) > 0.52, 5, 4)
    side = ndi.gaussian_filter(np.where(keep, im.level, 5).astype(np.float32), 24)
    lv = lv + np.clip(np.round((side - 5.0) * 0.6), -2, 1).astype(int)
    im.rgb[scree] = ramp[np.clip(lv, 1, 7)][scree]
    im.level[scree] = lv[scree]
    clump = fold(W, H, 46, 22, seed + 44)
    stones = []
    for _ in range(int(W * float(up.mean() + 6) * 0.018) + 40):
        x = rng.uniform(4, W - 4)
        xi = int(x)
        if not have[xi]:
            continue
        y = line[xi] + 5 - rng.random() ** 1.5 * (up[xi] + 6)
        yi = int(np.clip(y, 0, H - 1))
        near = 1.0 - np.clip((line[xi] - y) / (up[xi] + 6), 0, 1)
        if rng.random() > 0.10 + 1.5 * (clump[yi, xi] - 0.38) + 0.35 * (near > 0.8):
            continue
        size = (2.6 + 4.5 * near) * (0.7 + rng.pareto(3.2))
        size = min(size, 15.0, max(3.0, tall[xi] * 0.22))
        stones.append((y, x, size))
    # along the ground there is always something: no ruled bottom edge
    x = 3.0
    while x < W - 3:
        s = rng.uniform(3.5, 8.0)
        if have[int(x)]:
            stones.append((line[int(x)] + rng.uniform(-1.5, 3.0), x, min(s, max(3.0, tall[int(x)] * 0.3))))
        x += s * rng.uniform(1.1, 1.9)
    for y, x, s in sorted(stones):
        s = min(s, x - 1, W - 1 - x, (H - 1 - y) / 0.75 if y < H - 3 else 3.0)
        if s >= 2.2:
            _stone(im, x, y - s * 0.25, s, s * 0.72, ramp, rng)


def joints(im: Canvas, lit: dict, steep: np.ndarray, m: float, seed: int) -> None:
    """The cracks granite breaks along: a few long, nearly plumb lines close
    together, then plain rock for a while; and here and there the curved
    edge of a sheet that has peeled away. [m]: how many, 1 for plenty."""
    H, W = steep.shape
    rng = np.random.default_rng(seed + 80)
    ok = steep & im.is_rock
    down = np.zeros((H, W), bool)
    glow = np.zeros((H, W), bool)
    ys, xs = np.nonzero(ok)
    if not len(ys):
        return
    for _ in range(int(ok.sum() / 5200 * m) + 1):
        i = rng.integers(len(ys))
        cx, cy = float(xs[i]), float(ys[i])
        lean = rng.normal() * 0.10
        for _ in range(rng.integers(2, 5)):
            x, y = cx + rng.uniform(-22, 22), cy + rng.uniform(-16, 16)
            wob = rng.random() * 6.28
            for k in range(int(rng.uniform(14, 62))):
                xi, yi = int(x + np.sin(k * 0.11 + wob) * 1.6), int(y + k)
                x += lean
                if 1 <= xi < W - 1 and 0 <= yi < H and ok[yi, xi]:
                    down[yi, xi] = True
                    glow[yi, xi + 1] = True
    for _ in range(int(ok.sum() / 9000 * m)):
        i = rng.integers(len(ys))
        r, bow = rng.uniform(12, 34), rng.uniform(0.25, 0.6)
        for k in np.arange(-r, r, 0.7):
            xi, yi = int(xs[i] + k), int(ys[i] + bow * k * k / r)
            if 0 <= xi < W and 1 <= yi < H - 1 and ok[yi, xi]:
                down[yi, xi] = True
                glow[yi - 1, xi] = True
    im.level[glow & ~down] += 1
    im.level[down] -= 2
    im.level = np.clip(im.level, 0, len(im.ramp) - 1)
    im.repaint(down | glow)


def stains(im: Canvas, steep: np.ndarray, much: float, seed: int) -> None:
    """Where water runs off the rim: long tapering bands down the steep
    faces, a cool grey wash with a darker heart, in groups."""
    H, W = steep.shape
    rng = np.random.default_rng(seed + 90)
    ok = steep & im.is_rock
    if not ok.any():
        return
    acc = np.zeros((H, W), np.float32)
    x = rng.uniform(10, 60)
    while x < W - 6:
        for _ in range(rng.integers(1, 4)):
            c = int(np.clip(x + rng.normal() * 16, 2, W - 3))
            rows = np.nonzero(ok[:, c])[0]
            if len(rows) < 30:
                continue
            y0 = rows[0] + int(rng.uniform(0, 0.18) * len(rows))
            run = len(rows) * rng.uniform(0.35, 0.95)
            wide = rng.uniform(1.6, 5.2)
            wob = rng.random() * 6.28
            for k in range(int(run)):
                yy = y0 + k
                if yy >= H:
                    break
                f = k / run
                w = wide * min(1.0, 0.45 + f * 5) * (1.0 - f) ** 0.55 + 0.4
                cc = c + np.sin(k * 0.035 + wob) * 2.0
                a, b = int(max(0, cc - w)), int(min(W, cc + w + 1))
                acc[yy, a:b] = np.maximum(acc[yy, a:b], 1.0 - np.abs(np.arange(a, b) + 0.5 - cc) / (w + 0.5) * 0.6)
        x += rng.uniform(40, 170) / max(0.2, much)
    rag = (fold(W, H, 3, 14, seed + 91) - 0.5) * 0.5
    wash = tidy((acc + rag > 0.42) & ok, 16)
    heart = tidy((acc + rag > 0.86) & ok, 16)
    im.level[wash] -= 1
    im.level[heart] -= 1
    im.level = np.clip(im.level, 0, len(im.ramp) - 1)
    st = hexes(ROCK["stain"])
    im.rgb[wash] = st[np.clip(im.level[wash], 0, len(st) - 1)]


def pine(im: Canvas, x: int, y: int, h: int, tone: int, rng) -> None:
    """One conifer, h pixels tall, its foot at (x, y): boughs in tiers, lit on
    the left."""
    H, W = im.a.shape
    cols = PINES
    tier = max(3, h // 4)
    half_w = max(1.6, h * 0.21)
    for k in range(h):
        yy = y - h + 1 + k
        if not 0 <= yy < H:
            continue
        f = k / max(1, h - 1)
        saw = (k % tier) / tier
        w = half_w * (0.12 + 0.88 * f) * (0.72 + 0.42 * saw)
        x0, x1 = int(round(x - w)), int(round(x + w))
        for xx in range(max(0, x0), min(W, x1 + 1)):
            s = (xx - x) / (w + 0.5)
            lv = 3 if s < -0.15 else 2 if s < 0.4 else 1
            if saw > 0.72 or k == h - 1:
                lv -= 1
            elif s < -0.45 and saw < 0.5:
                lv += 1
            im.rgb[yy, xx] = cols[int(np.clip(lv + tone, 0, 5))]
            im.a[yy, xx] = True
            im.is_rock[yy, xx] = False


PINES = hexes(PINE)


def trees(im: Canvas, lit: dict, woods: np.ndarray, keep: np.ndarray, m_px: float, tall: float, much: float,
          foot_row, seed: int, tree_m: float = 15.0) -> None:
    """Conifers where the land cover has forest: in stands that close up in
    the middle and thin out to single trees on the granite."""
    H, W = keep.shape
    rng = np.random.default_rng(seed + 60)
    line = np.broadcast_to(np.asarray(foot_row, np.float32), (W,))
    dens = ndi.gaussian_filter(woods.astype(np.float32), 5.0)
    stand = fold(W, H, 26, 18, seed + 61)
    base = tree_m / m_px * min(1.7, tall)
    # a mountain far off has small trees, but never so small they turn to specks
    h_mid = float(np.clip(base, 9, 30))
    step = h_mid * 0.30
    spots = []
    for gy in np.arange(4, H - 2, step * 0.62):
        for gx in np.arange(3, W - 3, step):
            x = int(gx + rng.uniform(-0.5, 0.5) * step)
            y = int(gy + rng.uniform(-0.5, 0.5) * step * 0.6)
            if not (2 <= x < W - 2 and 0 <= y < H - 2) or not keep[y, x] or y > line[x]:
                continue
            p = dens[y, x] * 1.5 * much * np.clip(1.9 * (stand[y, x] - 0.22), 0, 1.0)
            if rng.random() < p:
                spots.append((y, x))
    for y, x in sorted(spots):
        h = int(round(h_mid * rng.uniform(0.7, 1.25)))
        if im.is_rock[y, min(W - 1, x + 2)] and dens[y, x] < 0.7:
            x1 = min(W, x + max(3, h // 3))
            sh = im.is_rock[y, x:x1]
            im.level[y, x:x1] -= 2 * sh
            im.rgb[y, x:x1][sh] = im.ramp[np.clip(im.level[y, x:x1][sh], 0, len(im.ramp) - 1)]
        pine(im, x, y, h, 0 if lit["lam"][y, x] > 0.35 else -1, rng)

