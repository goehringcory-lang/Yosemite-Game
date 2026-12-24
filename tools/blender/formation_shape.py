"""How a formation's rock stands: from the real surface the park's lidar
survey shows (tools/art32/walls32/elevation.py's views) to how far each
picture pixel stands toward the viewer, for formation_model.py to build.

The lidar knows where El Capitan's Nose is and how the Arches step back, but
looks down from above: on an upright face it has one sample every ten metres
and more, so the face itself comes out smooth or combed into streaks. So the
real surface gives the masses, and the way granite breaks gives the rest:

1. ground(): the real slopes, added up into a low relief. A great drop
   behind an edge is squeezed to a few dozen pixels, so a buttress throws
   its shadow beside it and not half a mile off.
2. planes(): the face split into flat planes, which follow the real corners
   and ridges where there are any, each then leaning a little its own way:
   big ones first, smaller ones let into some of those.
3. corners(), roofs(), arches(), joints(): the long lines rock breaks on.
4. blocks along the foot and trees where they grow (spots, for the model).
"""

import math

import numpy as np
from numba import njit, prange
from scipy import fft as sfft
from scipy import ndimage as ndi


def fold(w, h, cx, cy, seed):
    """Smooth noise, about -1..1, its swells cx px across and cy tall."""
    rng = np.random.default_rng(seed)
    a = rng.normal(0, 0.5, (int(h / cy) + 4, int(w / cx) + 4)).astype(np.float32)
    yy, xx = np.arange(h, dtype=np.float32) / cy + 1, np.arange(w, dtype=np.float32) / cx + 1
    return ndi.map_coordinates(a, np.meshgrid(yy, xx, indexing="ij"), order=3, mode="nearest")


def fill(a, ok):
    """[a] with everything outside [ok] taking its nearest good value."""
    if ok.all():
        return a
    return a[tuple(ndi.distance_transform_edt(~ok, return_distances=False, return_indices=True))]


# ------------------------------------------------------- 1. the real ground

def squeeze(g, soft, most):
    """Steps up to [soft] stay; taller ones are eased toward [most]."""
    a = np.abs(g)
    over = np.maximum(a - soft, 0)
    return np.sign(g) * np.where(a <= soft, a, soft + (most - soft) * (1 - np.exp(-over / (most - soft))))


def add_up(gx, gy):
    """The surface whose steps come nearest to gx (across) and gy (down)."""
    h, w = gx.shape[0], gy.shape[1]
    div = np.zeros((h, w), np.float64)
    div[:, :-1] += gx
    div[:, 1:] -= gx
    div[:-1] += gy
    div[1:] -= gy
    d = sfft.dctn(div, type=2, norm="ortho", workers=4)
    den = (2 * np.cos(np.pi * np.arange(w) / w) - 2)[None, :] + (2 * np.cos(np.pi * np.arange(h) / h) - 2)[:, None]
    den[0, 0] = 1
    d /= den
    d[0, 0] = 0
    return sfft.idctn(d, type=2, norm="ortho", workers=4).astype(np.float32)


class Ground:
    """The real surface as the picture shows it."""

    def __init__(self, view, keep, m_px, tall, smooth=1.5, drop=20.0):
        """[view]: elevation.View; [m_px]: metres a pixel across; [tall]: how
        much taller than life the picture is; [drop]: the most px a buttress
        stands in front of what is behind it."""
        ok = view.hit & keep
        nx, ny, nz = (ndi.gaussian_filter(fill(a, ok), smooth) for a in (view.nx, view.ny, view.nz))
        ny = ny / max(1.0, tall)
        ln = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
        self.nx, self.ny, self.nz = nx / ln, ny / ln, nz / ln
        self.keep, self.m_px, self.tall = keep, m_px, tall
        self.dist = fill(view.dist, ok)
        self.slope = fill(view.slope, ok)
        self.height = fill(view.z, ok)
        sx = squeeze(-self.nx / np.maximum(self.nz, 0.05), 2.5, 5.0)
        sy = squeeze(self.ny / np.maximum(self.nz, 0.05), 3.0, 6.0)
        gx, gy = 0.5 * (sx[:, 1:] + sx[:, :-1]), 0.5 * (sy[1:] + sy[:-1])
        bx, by = -np.diff(self.dist, axis=1) / m_px, -np.diff(self.dist, axis=0) / m_px
        gx = np.where(np.abs(bx - gx) > 14, squeeze(bx, 6, drop), gx)
        gy = np.where(np.abs(by - gy) > 14, squeeze(by, 6, drop), gy)
        gx[~(ok[:, 1:] & ok[:, :-1])] = 0
        gy[~(ok[1:] & ok[:-1])] = 0
        self.z = add_up(gx, gy)
        # how upright the rock is, 0 (a slope trees grow on) to 1 (a cliff)
        self.steep = np.clip((ndi.gaussian_filter(self.slope, 2.0) - 38.0) / 24.0, 0, 1)


# ------------------------------------------------------------ 2. the planes

@njit(parallel=True, fastmath=True, cache=True)
def _nearest(px, py, f, ok, sx, sy, sf, rx, ry, cw, ch, head, nxt, lam, hard, sh, pen, lab):
    H, W = ok.shape
    gh, gw = head.shape
    for y in prange(H):
        for x in range(W):
            lab[y, x] = -1
            if not ok[y, x]:
                continue
            qx, qy = px[y, x], py[y, x]
            gx, gy = int(qx / cw), int(qy / ch)
            best = 1e18
            for j in range(max(0, gy - 2), min(gh, gy + 3)):
                for i in range(max(0, gx - 2), min(gw, gx + 3)):
                    s = head[j, i]
                    while s >= 0:
                        dx, dy = (qx - sx[s]) / rx[s], (qy - sy[s]) / ry[s]
                        d = dx * dx + dy * dy + pen * min(abs(hard[y, x] - sh[s]), 6.0)
                        for k in range(f.shape[0]):
                            e = f[k, y, x] - sf[k, s]
                            d += lam * e * e
                        if d < best:
                            best = d
                            lab[y, x] = s
                        s = nxt[s]


@njit(cache=True)
def _pieces(lab):
    H, W = lab.shape
    up = np.arange(H * W, dtype=np.int32)

    def root(a):
        while up[a] != a:
            up[a] = up[up[a]]
            a = up[a]
        return a
    for y in range(H):
        for x in range(W):
            i = y * W + x
            if x and lab[y, x - 1] == lab[y, x]:
                a, b = root(i), root(i - 1)
                up[max(a, b)] = min(a, b)
            if y and lab[y - 1, x] == lab[y, x]:
                a, b = root(i), root(i - W)
                up[max(a, b)] = min(a, b)
    out = np.empty((H, W), np.int32)
    for y in range(H):
        for x in range(W):
            out[y, x] = root(y * W + x)
    return out


def merge_scraps(lab, ok, least):
    """Pieces under [least] px join what is round them. Labels run 0, 1, 2..."""
    p = _pieces(lab)
    small = (np.bincount(p.ravel())[p] < least) & ok
    if small.any() and (ok & ~small).any():
        p = np.where(small, p[tuple(ndi.distance_transform_edt(~(ok & ~small), return_distances=False, return_indices=True))], p)
    out = np.full(lab.shape, -1, np.int32)
    out[ok] = np.unique(p[ok], return_inverse=True)[1]
    return out


def split(g, cell, tall, seed, alike=12.0, inside=None, plain=0.0, vary=0.5, rough=1.0, rounds=5):
    """Labels every pixel with the plane of rock it is on. [cell]: a plane's
    area in px, [tall] times as tall as wide; [alike]: how strongly a plane
    keeps to rock that faces one way; [inside]: bigger planes these must not
    cross, [plain] of which stay whole; [rough]: how much their edges wander."""
    H, W = g.keep.shape
    rng = np.random.default_rng(seed)
    wide = math.sqrt(cell / tall)
    high = wide * tall
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    px = xs + (fold(W, H, wide * 1.6, high * 0.8, seed + 1) * 0.30 * wide + fold(W, H, 9, 12, seed + 2) * 2.2) * rough
    py = ys + (fold(W, H, wide * 2.2, high * 0.6, seed + 3) * 0.22 * high + fold(W, H, 12, 9, seed + 4) * 2.8) * rough
    # sites on a loose grid, closer together in some places than in others
    much = np.clip(fold(W, H, wide * 5, high * 2.2, seed + 5) * vary + 0.72, 0.25, 1.0)
    gx, gy = np.meshgrid(np.arange(-0.5, W / wide + 1), np.arange(-0.5, H / high + 1))
    sx = (gx + rng.uniform(-0.48, 0.48, gx.shape)).ravel() * wide
    sy = (gy + rng.uniform(-0.48, 0.48, gy.shape)).ravel() * high
    xi, yi = np.clip(sx, 0, W - 1).astype(int), np.clip(sy, 0, H - 1).astype(int)
    if not g.keep.all():
        near = ndi.distance_transform_edt(~g.keep, return_distances=False, return_indices=True)
        yi, xi = near[0][yi, xi], near[1][yi, xi]
    want = rng.random(len(sx)) < much[yi, xi]
    feats = [g.nx, g.ny, g.nz]
    if inside is not None:
        n = int(inside.max()) + 1
        l = np.maximum(inside, 0)
        whole = rng.random(n) < plain
        want &= ~whole[l[yi, xi]] | (rng.random(len(sx)) < 0.25)
        feats += [(rng.normal(0, 1.2, n)[l]), (rng.normal(0, 1.2, n)[l])]
    sx, sy, xi, yi = (a[want] for a in (sx, sy, xi, yi))
    feats = np.stack(feats).astype(np.float32)
    hard = (np.log2(np.maximum(g.dist, 50.0)) * 14).astype(np.float32)  # a step is 5% farther off
    n = len(sx)
    size = rng.uniform(0.75, 1.35, n)
    rx, ry = (wide * size).astype(np.float32), (high * size * rng.uniform(0.8, 1.25, n)).astype(np.float32)
    sf, sh = feats[:, yi, xi].copy(), hard[yi, xi].copy()
    sx, sy = sx.astype(np.float32), sy.astype(np.float32)
    lab = np.empty((H, W), np.int32)
    gw, gh = int(W / wide) + 3, int(H / high) + 3
    for r in range(rounds):
        head, nxt = np.full((gh, gw), -1, np.int32), np.full(n, -1, np.int32)
        cx, cy = np.clip((sx / wide).astype(int), 0, gw - 1), np.clip((sy / high).astype(int), 0, gh - 1)
        for s in range(n):
            nxt[s] = head[cy[s], cx[s]]
            head[cy[s], cx[s]] = s
        _nearest(px, py, feats, g.keep, sx, sy, sf, rx, ry, wide, high, head, nxt, alike, hard, sh, 0.35, lab)
        if r == rounds - 1:
            break
        m = lab >= 0
        l = lab[m]
        c = np.bincount(l, minlength=n)
        for a, v in [(sx, px), (sy, py), (sh, hard)] + [(sf[k], feats[k]) for k in range(len(feats))]:
            a[c > 1] = (np.bincount(l, v[m], n)[c > 1] / c[c > 1]).astype(np.float32)
    lab[(lab < 0) & g.keep] = 0
    return merge_scraps(lab, g.keep, 24)


def tilt(z, lab, g, lean, dip, proud, cap, seed):
    """[z] with each plane of [lab] made flat, leaning its own way: [lean]
    across, [dip] down, standing [proud] px in or out, by how upright the
    rock is there; never more than [cap] px off where it was."""
    rng = np.random.default_rng(seed)
    m = lab >= 0
    l, n = lab[m], int(lab.max()) + 1
    H, W = lab.shape
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    x, y, v = xs[m].astype(np.float64), ys[m].astype(np.float64), z[m].astype(np.float64)
    c = np.bincount(l, minlength=n).astype(np.float64)

    def mean(a):
        return np.bincount(l, a, n) / c
    mx, my, mz = mean(x), mean(y), mean(v)
    dx, dy, dz = x - mx[l], y - my[l], v - mz[l]
    xx, yy, xy, xz, yz = mean(dx * dx) + 1, mean(dy * dy) + 1, mean(dx * dy), mean(dx * dz), mean(dy * dz)
    det = xx * yy - xy * xy
    k = np.clip(mean(g.steep[m]), 0.12, 1)
    gx = (xz * yy - yz * xy) / det + rng.normal(0, lean, n) * k
    gy = (yz * xx - xz * xy) / det + rng.normal(0, dip, n) * k
    at = mz + rng.normal(0, proud, n) * k
    q = np.maximum(lab, 0)
    flat = (at[q] + gx[q] * (xs - mx[q]) + gy[q] * (ys - my[q])).astype(np.float32)
    return np.where(m, z + cap * np.tanh((flat - z) / cap), z)


# ------------------------------------------------- 3. the lines it breaks on

def _starts(g, seed, count, above=0.75):
    """[count] places on the upright rock, picked evenly."""
    rng = np.random.default_rng(seed)
    ys, xs = np.nonzero(g.keep & (g.steep > above))
    if not len(ys):
        return []
    i = rng.integers(0, len(ys), count)
    return list(zip(xs[i].tolist(), ys[i].tolist()))


def _window(z, x0, x1, y0, y1):
    H, W = z.shape
    a, b, c, d = max(0, int(y0)), min(H, int(y1) + 1), max(0, int(x0)), min(W, int(x1) + 1)
    if b - a < 2 or d - c < 2:
        return None
    return (slice(a, b), slice(c, d)), np.arange(a, b, dtype=np.float32)[:, None], np.arange(c, d, dtype=np.float32)[None, :]


def corners(z, g, much, seed, long=(90, 340), deep=(4, 11)):
    """Long upright corners: along a wandering line the face steps in, then
    comes slowly out again to one side. [much]: 1 for a well broken face."""
    rng = np.random.default_rng(seed)
    count = int(much * float((g.keep & (g.steep > 0.75)).sum()) / 9000)
    for x0, y0 in _starts(g, seed + 1, count):
        tall, d, reach = rng.uniform(*long) * rng.uniform(0.5, 1), rng.uniform(*deep), rng.uniform(16, 60)
        side = 1 if rng.random() < 0.62 else -1
        lean, wave, turn = rng.normal(0, 0.13), rng.uniform(1, 5), rng.uniform(0, 6.28)
        y0 -= tall * rng.uniform(0.2, 0.8)
        far = abs(lean) * tall + wave + reach * 2.4
        win = _window(z, x0 - far, x0 + far, y0, y0 + tall)
        if win is None:
            continue
        at, ys, xs = win
        k = (ys - y0) / tall
        path = x0 + lean * (ys - y0 - tall / 2) + wave * np.sin(k * 5.0 + turn) + np.sin(k * 23.0 + turn) * 0.8
        off = (xs - path) * side
        fade = np.clip(k / 0.35, 0, 1) * np.clip((1 - k) / 0.12, 0, 1)
        off = np.maximum(off, 0)
        z[at] -= d * fade * np.clip(off / 1.5, 0, 1) * np.exp(-(off / reach) ** 1.4) * g.steep[at]


def roofs(z, g, much, seed, span=(26, 120), deep=(5, 13)):
    """Where a sheet has come away: under a curved lip the face steps back,
    then comes out again lower down."""
    rng = np.random.default_rng(seed)
    count = int(much * float((g.keep & (g.steep > 0.75)).sum()) / 14000)
    for x0, y0 in _starts(g, seed + 1, count):
        wide = rng.uniform(*span) * rng.uniform(0.5, 1)
        roof(z, g, x0, y0, wide, wide * rng.uniform(0.15, 0.45), rng.uniform(*deep), rng.uniform(1.0, 2.2) * wide, rng.uniform(-0.35, 0.35))


def roof(z, g, x0, y0, wide, rise, d, fall, skew=0.0):
    win = _window(z, x0 - wide / 2, x0 + wide / 2, y0 - rise - abs(skew) * wide, y0 + fall + abs(skew) * wide)
    if win is None:
        return
    at, ys, xs = win
    t = np.clip((xs - x0) / wide + 0.5, 0, 1)
    arch = np.sin(t * math.pi) ** 0.8
    down = ys - (y0 - rise * arch + (t - 0.5) * skew * wide + np.sin(xs * 0.21 + x0) * 1.1)
    z[at] -= np.where(down > 0, d * np.clip(down / 2.0, 0, 1) * np.clip(1 - down / fall, 0, 1) * np.minimum(1, arch * 1.6), 0) * g.steep[at]


def joints(z, g, much, seed):
    """A few long cracks, nearly plumb, close together, then plain rock."""
    rng = np.random.default_rng(seed)
    count = int(much * float((g.keep & (g.steep > 0.75)).sum()) / 26000)
    for x0, y0 in _starts(g, seed + 1, count):
        lean = rng.normal(0, 0.09)
        for _ in range(rng.integers(1, 4)):
            x, y, tall, turn = x0 + rng.uniform(-24, 24), y0 + rng.uniform(-30, 30), rng.uniform(30, 130), rng.uniform(0, 6.28)
            win = _window(z, x - 20, x + 20, y - tall / 2, y + tall / 2)
            if win is None:
                continue
            at, ys, xs = win
            path = x + lean * (ys - y) + np.sin((ys - y) * 0.09 + turn) * 1.4
            z[at] -= np.clip(1 - np.abs(xs - path) / 1.5, 0, 1) * 4.0 * g.steep[at]


def gully(z, x, bottom, seed):
    """The cleft a waterfall comes down: the face cut back round column [x],
    from the top to row [bottom]."""
    H, W = z.shape
    bend = fold(1, H, 1, 40, seed)[:, :1] * 7 + fold(1, H, 1, 13, seed + 1)[:, :1] * 3
    ys, xs = np.arange(H, dtype=np.float32)[:, None], np.arange(W, dtype=np.float32)[None]
    off = np.abs(xs - x - bend) / 26.0
    z -= 15.0 * np.clip(1.35 - off, 0, 1) ** 0.7 * np.clip((bottom + 8 - ys) / 16.0, 0, 1)


# ------------------------------------------------------ 4. blocks and trees

def talus(g, z, foot, seed, much=1.0, big=20.0, up=0.16):
    """Spots for the blocks at the foot of the rock: in fans up from the
    ground line [foot] (a row for every column), and all along the line, so
    the picture never ends on a ruled edge. [up]: how far up the fans reach,
    as a share of the rock's height."""
    H, W = g.keep.shape
    rng = np.random.default_rng(seed)
    have = g.keep.any(axis=0)
    tall = np.where(have, foot - g.keep.argmax(axis=0), 0)
    fans = np.clip(0.5 + fold(W, 1, 90, 1, seed + 1)[0] * 0.7 + fold(W, 1, 24, 1, seed + 2)[0] * 0.35, 0, 1)
    reach = np.minimum(up * tall.max() * (0.25 + fans ** 1.5), tall * 0.5) * much
    clump = 0.5 + fold(W, H, 46, 22, seed + 3) * 0.6
    out = []

    def put(x, y, s):
        xi, yi = int(np.clip(x, 0, W - 1)), int(np.clip(y, 0, H - 1))
        if have[xi]:
            out.append((x, y, z[min(yi, max(int(foot[xi]) - 1, 0)), xi] + s * 0.15, s, rng.integers(0, 24), rng.uniform(-0.7, 0.7)))
    for _ in range(int(W * float(reach.mean() + 6) * 0.014 * much)):
        x = rng.uniform(2, W - 2)
        xi = int(x)
        t = rng.random() ** 1.6
        y = foot[xi] + 1 - t * (reach[xi] + 4)
        if rng.random() < 0.05 + 1.6 * (clump[int(np.clip(y, 0, H - 1)), xi] - 0.40):
            put(x, y, min(big, (5.0 + 6.0 * (1 - t)) * (0.75 + rng.pareto(3.0)), max(5.0, tall[xi] * 0.28)))
    x = 1.0
    while x < W - 1:
        s = rng.uniform(7.0, 13.0) if rng.random() < 0.7 else rng.uniform(13.0, big)
        s = min(s, max(5.0, tall[int(x)] * 0.35))
        put(x, foot[int(x)] - s * 0.24 + rng.uniform(-1.0, 1.0), s)
        x += s * rng.uniform(0.55, 0.9)
    return out


def grove(g, z, woods, foot, size, seed, much=1.0):
    """Spots for the trees: in stands that close up in the middle and thin
    out to single trees on the rock. [woods]: 0..1, how likely a tree is;
    [size]: a tree's middling height in px (bigger along the ground line,
    where they stand nearest)."""
    H, W = g.keep.shape
    rng = np.random.default_rng(seed)
    dens = ndi.gaussian_filter(woods.astype(np.float32), 4.0)
    stand = 0.5 + fold(W, H, 30, 18, seed + 1) * 0.55 + fold(W, H, 110, 50, seed + 2) * 0.35
    step = size * 0.40
    out = []
    for gy in np.arange(3, H - 1, step * 0.70):
        gx = np.arange(2, W - 2, step)
        xs = np.clip((gx + rng.uniform(-0.5, 0.5, len(gx)) * step), 1, W - 2).astype(int)
        ys = np.clip((gy + rng.uniform(-0.5, 0.5, len(gx)) * step * 0.7), 0, H - 2).astype(int)
        p = dens[ys, xs] * much * np.clip(2.3 * (stand[ys, xs] - 0.24), 0, 1.15)
        want = rng.random(len(gx)) < p
        for x, y in zip(xs[want].tolist(), ys[want].tolist()):
            if g.keep[y, x] and y <= foot[x]:
                near = max(0.0, 1.0 - (foot[x] - y) / 70.0)
                s = size * rng.uniform(0.62, 1.30) * (0.72 + 0.28 * min(1.0, dens[y, x] * 1.4)) * (1.0 + 0.30 * near)
                out.append((x + 0.5, y + 0.5, z[y, x] + s * 0.10 * (0.4 + g.steep[y, x]), s, rng.integers(0, 30), rng.uniform(0, 6.28)))
    return out


def skyline(g, z, wooded, size, seed, much=1.0):
    """Spots for trees along the rim, small against the sky: [wooded] (0..1
    for every column) is how much forest really stands there."""
    H, W = g.keep.shape
    rng = np.random.default_rng(seed)
    top = np.where(g.keep.any(axis=0), g.keep.argmax(axis=0), H)
    clump = np.clip(0.5 + fold(W, 1, 26, 1, seed + 1)[0] * 0.9, 0, 1)
    out = []
    x = 2.0
    while x < W - 2:
        xi = int(x)
        s = size * rng.uniform(0.45, 1.0)
        if 2 < top[xi] < H - 4 and rng.random() < much * wooded[xi] * clump[xi] * 1.5:
            y = top[xi] + rng.uniform(1.0, 3.0)
            out.append((x, y, z[min(H - 1, int(y)), xi] - 1.0, s, rng.integers(0, 30), rng.uniform(0, 6.28)))
        x += size * rng.uniform(0.18, 0.42)
    return out
