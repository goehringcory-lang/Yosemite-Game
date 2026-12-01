#!/usr/bin/env python3
"""Paints the Lyell Canyon / Donohue Pass peaks as lit 3/4-view massifs.

The first Lyell art (tools/hubs/lyell_art.gd, via vogelsang_art.gd _massif)
drew each peak as a row of striped cones, which read as map icons next to
the shaded Tuolumne domes (cathedral_peak.png, fairview_dome.png). This
paints them the way those look instead: a height field (a crest line with a
steep headwall under it, ribs and gullies running down the face, a talus
apron at the foot) seen from the front and a little above, lit from the
upper left, in the same granite and forest ramps as Cathedral Peak. Glaciers
(Lyell, Maclure) are smooth ice aprons with crevasses, a bergschrund under
the summit rocks and a moraine at the snout; north-facing gullies keep late
snow.

Each sprite keeps its size, and its foot stays the bottom row, so the
scenes' nodes and the CLIFF/TALUS under each peak are unchanged.

    python3 tools/art32/walls32/high_peaks.py [names...]

Writes assets/sprites/lyell/<name>.png (all seven peaks by default). Run by
tools/hubs/rebuild_lyell.sh after the GDScript art.
"""
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
OUT = os.path.join(ROOT, "assets", "sprites", "lyell")


def hexes(*cols):
    return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in cols], np.float32)


# Cathedral Peak's granite, darkest to lightest (tuolumne/cathedral_peak.png).
GRANITE = hexes("2a2d38", "383c48", "494d59", "5c5f69", "717379", "88888a",
                "a09d9a", "b7b2aa", "ccc6ba", "dfd9cb", "eeeadc")
# The darker, browner metamorphic rock of the Kuna Crest and Donohue Peak.
DARK_ROCK = hexes("262428", "35302f", "463e3a", "574d46", "6b5f55", "807265",
                  "958676", "a99a89", "bcae9c", "cfc2b0", "e0d5c4")
ICE = hexes("4f6478", "6a8297", "86a0b3", "a3bccb", "bfd3de", "d8e6ec", "ecf3f5", "f8fbfa")
SNOW = hexes("8d9cb0", "a8b8c8", "c4d2dd", "dbe6ec", "eef4f5", "fbfcfa")
FOREST = hexes("10241a", "173220", "204127", "2b512d", "386134", "48723b", "5b8443")
MORAINE = hexes("3c3a3e", "55524f", "706a63", "8a837a", "a49c90", "bcb3a5")

# the foot's ragged lower edge: up to this many (16px-scale) pixels high,
# wandering every FOOT_STEP columns
FOOT_RAGGED = 10
FOOT_STEP = 14

BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]],
                  np.float32) + 0.5) / 16.0

# Each peak:
#   crest   [(x fraction, crest top as a fraction of the sprite height)]
#   depth   how far back the crest stands, px (its CLIFF base reaches this
#           far behind the foot; lyell_art.gd LY_PEAKS z, at 32px)
#   rock    GRANITE or DARK_ROCK
#   ice     glacier lobes [(x fraction, half width fraction, top t, snout t)]
#           where t runs 0 at the crest to 1 at the foot
#   snow    how much late snow the gullies hold (0..1)
#   trees   how many trees stand round the foot (0..1)
PEAKS = {
    # Mount Lyell (13,114 ft): a broad crest, the summit a little west of
    # center and the lower east summit beyond; the Lyell Glacier under it,
    # its west lobe wide under the summit, the east lobe a remnant.
    "mount_lyell": dict(
        crest=[(0.0, 0.1), (0.06, 0.4), (0.16, 0.56), (0.27, 0.72), (0.35, 0.86), (0.41, 0.97),
               (0.47, 0.9), (0.53, 0.84), (0.6, 0.83), (0.67, 0.89), (0.72, 0.84), (0.8, 0.66),
               (0.9, 0.46), (1.0, 0.1)],
        depth=240, rock=GRANITE, ice=[(0.42, 0.2, 0.2, 0.82), (0.7, 0.075, 0.26, 0.7)],
        snow=0.7, trees=0.0, seed=1871),
    # Mount Maclure (about 12,880 ft): sharper, a pyramid with its small
    # glacier under the north-east face.
    "mount_maclure": dict(
        crest=[(0.0, 0.1), (0.1, 0.45), (0.22, 0.7), (0.3, 0.86), (0.37, 0.98), (0.44, 0.87),
               (0.55, 0.76), (0.68, 0.64), (0.82, 0.5), (1.0, 0.1)],
        depth=220, rock=GRANITE, ice=[(0.6, 0.13, 0.28, 0.8)], snow=0.6, trees=0.0, seed=1872),
    # Donohue Peak (12,023 ft), north of the pass: a blocky summit over
    # broken, darker rock.
    "donohue_peak": dict(
        crest=[(0.0, 0.1), (0.14, 0.5), (0.28, 0.74), (0.38, 0.9), (0.46, 0.96), (0.55, 0.94),
               (0.62, 0.82), (0.78, 0.6), (1.0, 0.1)],
        depth=180, rock=DARK_ROCK, ice=[], snow=0.45, trees=0.0, seed=1886),
    # Mammoth Peak, at the north end of the Kuna Crest: a rounded summit
    # over a broad face, lodgepoles round its foot.
    "mammoth_peak": dict(
        crest=[(0.0, 0.1), (0.14, 0.5), (0.28, 0.76), (0.4, 0.92), (0.5, 0.96), (0.6, 0.9),
               (0.75, 0.68), (0.88, 0.5), (1.0, 0.1)],
        depth=180, rock=DARK_ROCK, ice=[], snow=0.35, trees=0.55, seed=1930),
    # The Kuna Crest: a long serrated wall, one tooth after another, snow
    # in its chutes.
    "kuna_crest": dict(
        crest="kuna", depth=180, rock=DARK_ROCK, ice=[], snow=0.6, trees=0.4, seed=1931),
    # Potter Point, on the canyon's west side above the lodgepoles: pale
    # granite, rounded.
    "potter_point": dict(
        crest=[(0.0, 0.1), (0.18, 0.56), (0.36, 0.82), (0.5, 0.94), (0.62, 0.95), (0.76, 0.74),
               (0.9, 0.5), (1.0, 0.1)],
        depth=160, rock=GRANITE, ice=[], snow=0.15, trees=0.8, seed=1932),
    # Amelia Earhart Peak, on the west wall near the canyon's head.
    "amelia_earhart_peak": dict(
        crest=[(0.0, 0.1), (0.16, 0.52), (0.3, 0.76), (0.4, 0.92), (0.46, 0.97), (0.54, 0.88),
               (0.68, 0.72), (0.84, 0.52), (1.0, 0.1)],
        depth=180, rock=GRANITE, ice=[], snow=0.4, trees=0.5, seed=1937),
}
SIZES = {
    "mount_lyell": (1360, 840), "mount_maclure": (800, 760), "donohue_peak": (680, 520),
    "mammoth_peak": (800, 540), "kuna_crest": (1120, 560), "potter_point": (600, 400),
    "amelia_earhart_peak": (720, 540),
}
Q = 0.5   # how far up the screen one px of depth climbs


def value_noise(shape, cell, rng, cell_y=None):
    """Smooth noise in [0, 1] over a 2D grid, one random value per cell
    (cells [param cell_y] tall when given, stretched downhill)."""
    h, w = shape
    cy = cell_y or cell
    gy, gx = int(h / cy) + 2, int(w / cell) + 2
    grid = rng.random((gy, gx)).astype(np.float32)
    ys = np.arange(h, dtype=np.float32) / cy
    xs = np.arange(w, dtype=np.float32) / cell
    y0 = ys.astype(int)
    x0 = xs.astype(int)
    fy = ys - y0
    fx = xs - x0
    fy = fy * fy * (3 - 2 * fy)
    fx = fx * fx * (3 - 2 * fx)
    a = grid[y0][:, x0]
    b = grid[y0][:, x0 + 1]
    c = grid[y0 + 1][:, x0]
    d = grid[y0 + 1][:, x0 + 1]
    top = a + (b - a) * fx[None, :]
    bot = c + (d - c) * fx[None, :]
    return top + (bot - top) * fy[:, None]


def fbm(shape, cell, rng, octaves=4, stretch=1.0):
    out = np.zeros(shape, np.float32)
    amp, total = 1.0, 0.0
    for _ in range(octaves):
        out += value_noise(shape, max(2.0, cell), rng, max(2.0, cell * stretch)) * amp
        total += amp
        amp *= 0.5
        cell /= 2.0
    return out / total


def ridged(shape, cell, rng, octaves=4, stretch=1.0):
    """Sharp-crested ridges (1 on a ridge, 0 in a gully), branching."""
    out = np.zeros(shape, np.float32)
    amp, total = 1.0, 0.0
    for _ in range(octaves):
        n = value_noise(shape, max(2.0, cell), rng, max(2.0, cell * stretch))
        out += (1.0 - np.abs(n - 0.5) * 2.0) * amp
        total += amp
        amp *= 0.5
        cell /= 2.0
    return out / total


def crest_line(spec, w, h, rng):
    pts = spec["crest"]
    if pts == "kuna":
        pts = [(0.0, 0.12)]
        x = 0.05
        i = 0
        while x < 0.95:
            pts.append((x, 0.66 + rng.random() * 0.06))
            pts.append((x + 0.04, 0.76 + rng.random() * 0.14))
            x += 0.08 + rng.random() * 0.05
            i += 1
        pts.append((1.0, 0.12))
    xs = np.array([p[0] for p in pts]) * (w - 1)
    ys = np.array([p[1] for p in pts]) * h
    col = np.arange(w, dtype=np.float32)
    # a smooth line through the points (Catmull-Rom by resampling)
    top = np.interp(col, xs, ys)
    k = max(3, w // 60)
    kernel = np.ones(k) / k
    top = np.convolve(np.pad(top, k, mode="edge"), kernel, mode="same")[k:-k]
    # the crest's broken rock: jagged steps, sharper for the dark rock
    jag = fbm((1, w), 16, rng, 3)[0] - 0.5
    top += jag * h * 0.035
    return np.clip(top, 8, h - 4)


def paint(name):
    spec = PEAKS[name]
    # painted at the art's 16px scale (one art pixel = 2 world pixels, as
    # every upgraded sprite), then doubled
    w, h = SIZES[name][0] // 2, SIZES[name][1] // 2
    rng = np.random.default_rng(spec["seed"])
    top = crest_line(spec, w, h, rng)              # crest height on screen, px
    s = (top - top.min()) / max(1.0, top.max() - top.min())
    dc = spec["depth"] * 0.5 * (0.45 + 0.55 * s)          # how far back the crest stands
    zc = top - dc * Q                               # the crest's height above its own base
    D = int(dc.max()) + 20
    d = np.arange(D, dtype=np.float32)[:, None]     # rows: depth, front (0) to back
    t = np.clip(1.0 - d / dc[None, :], 0.0, 1.0)    # 0 at the crest, 1 at the foot
    # the face: a steep headwall under the crest easing into the apron
    # (finite at the crest, so a row of depth never smears down the screen)
    e = 0.05
    prof = 1.0 - (np.power(t + e, 0.7) - e ** 0.7) / ((1.0 + e) ** 0.7 - e ** 0.7)
    # ribs and gullies running down the face (ridged noise stretched
    # downhill, so spurs branch off the summits), deeper lower down
    big = ridged((D, w), max(90.0, w / 6.0), rng, 2, stretch=1.6)
    rid = ridged((D, w), 24, rng, 3, stretch=1.5)
    detail = fbm((D, w), 8, rng, 2)
    Z = zc[None, :] * prof
    # the detail fades out toward the crest so the skyline stays clean
    near = np.clip(t * 4.0, 0.0, 1.0)
    Z *= (0.72 + 0.18 * big + (0.1 * rid + (detail - 0.5) * 0.04) * near) / 0.88
    gully = rid
    # behind the crest the rock drops away out of sight
    back = np.clip((d - dc[None, :]) / 15.0, 0.0, 1.0)
    ci = np.clip(dc.astype(int), 0, D - 1)
    zcrest = Z.max(axis=0)
    Z = np.where(d > dc[None, :], zcrest[None, :] * (1.0 - back) - back * 10.0, Z)
    Z = np.maximum(Z, 0.0)
    # glacier ice: smooth the surface where it lies
    ice_mask = np.zeros((D, w), bool)
    xx = np.arange(w, dtype=np.float32)[None, :] / w
    for cx, hw, t0, t1 in spec["ice"]:
        f = np.clip((t - t0) / max(0.01, t1 - t0), 0.0, 1.0)
        half = hw * (0.35 + 0.65 * np.power(f, 0.6))
        half = np.where(f > 0.85, half * np.sqrt(np.clip(1 - ((f - 0.85) / 0.15) ** 2, 0, 1)), half)
        edge = (fbm((D, w), 24, rng, 3, stretch=0.6) - 0.5) * hw * 1.1
        inside = (np.abs(xx - cx) < half + edge) & (t >= t0) & (t <= t1)
        # up high the ice lies only in the gullies, ribs of rock between
        inside &= (rid < 0.55 + f * 0.6) | (f > 0.45)
        ice_mask |= inside
    if ice_mask.any():
        smooth = zc[None, :] * prof * (0.72 + 0.18 * big) / 0.88
        # ribs standing well above the ice show through it as rock
        ice_mask &= ~(Z > smooth + zc[None, :] * 0.05)
        Z = np.where(ice_mask, smooth + 2.0, Z)

    # light: from the upper left and a little in front
    zx = np.gradient(Z, axis=1)
    zd = np.gradient(Z, axis=0)
    n = np.stack([-zx * 1.7, -zd * 0.6, np.ones_like(Z)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    L = np.array([-0.72, -0.3, 0.62], np.float32)
    L /= np.linalg.norm(L)
    lit = np.clip((n * L).sum(-1), 0.0, 1.0)
    slope = 1.0 - n[..., 2]                         # 0 flat, 1 sheer

    # render front to back, each column keeping its highest drawn row
    sy = (h - 1) - d * Q - Z                        # screen row of each cell's top
    owner = np.full((h, w), -1, np.int32)
    ybuf = np.full(w, float(h), np.float32)
    rows = np.arange(h, dtype=np.float32)[:, None]
    for i in range(D):
        y = sy[i]
        newer = y < ybuf
        if not newer.any():
            continue
        m = (rows >= np.floor(y)[None, :]) & (rows < ybuf[None, :]) & newer[None, :]
        owner[m] = i
        ybuf = np.minimum(ybuf, np.floor(y))
    alpha = owner >= 0
    # a clean skyline: each column's top is the median of its neighbours,
    # so no comb of one-pixel spires along a steep flank; a column cut
    # down loses its spike, one raised takes the colour just below
    first = np.where(alpha.any(axis=0), np.argmax(alpha, axis=0), h)
    pad = np.pad(first, 3, mode="edge")
    smooth = np.median(np.stack([pad[i:i + w] for i in range(7)]), axis=0).astype(int)
    for x in range(w):
        f, m_ = first[x], smooth[x]
        if f < m_:
            alpha[f:m_, x] = False
            owner[f:m_, x] = -1
        elif m_ < f < h:
            owner[m_:f, x] = owner[f, x]
            alpha[m_:f, x] = True
    di = np.clip(owner, 0, D - 1)
    cols = np.broadcast_to(np.arange(w)[None, :], (h, w))
    L_ = lit[di, cols]
    S_ = slope[di, cols]
    T_ = t[di, cols]
    G_ = gully[di, cols]
    ICE_ = ice_mask[di, cols]
    DEP = di.astype(np.float32)
    DC = np.broadcast_to(dc[None, :], (h, w))
    behind = DEP > DC                               # the drop behind the crest
    fine = fbm((h, w), 4, rng, 3)
    grain = rng.random((h, w)).astype(np.float32)
    dither = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]

    # mostly flat bands of colour (as the hand-shaded Tuolumne domes), the
    # dither only in a thin seam between two steps
    def pick(ramp, v):
        v = np.clip(v, 0.0, 0.999) * (len(ramp) - 1)
        lo = np.floor(v).astype(int)
        frac = v - lo
        frac = np.clip((frac - 0.5) * 3.0 + 0.5, 0.0, 1.0)
        idx = np.clip(lo + (frac > dither), 0, len(ramp) - 1)
        return ramp[idx]

    # rock: lit faces warm and pale, the shadowed side cool and dark,
    # gullies darker, a little grain; the foot greyer and broken
    v = 0.08 + L_ * 0.95
    v -= (1.0 - G_) * 0.12 * (1.0 - T_ * 0.5)
    # hard-edged facets: the light smoothed over a few pixels, then cut
    # into six flat tones with no dither (as the hand-shaded domes)
    k = 2
    vp = np.pad(v, k, mode="edge")
    v = sum(vp[k + dy:k + dy + h, k + dx:k + dx + w] for dy in range(-k, k + 1) for dx in range(-k, k + 1)) / (2 * k + 1) ** 2
    ramp6 = spec["rock"][[1, 3, 5, 7, 8, 9]]
    out = ramp6[np.clip((v * 6.0).astype(int), 0, 5)]
    # talus apron: broken blocks at the foot, under the gullies most
    apron = (T_ > 0.8 - (1.0 - G_) * 0.12) & ~ICE_
    # (rounded stones: the nearest of a jittered grid of points, each lit
    # on its upper left, with dark cracks where two stones meet)
    cw, ch = 4, 3
    gy, gx = h // ch + 3, w // cw + 3
    px_ = (np.arange(gx)[None, :] + rng.random((gy, gx))) * cw
    py_ = (np.arange(gy)[:, None] + rng.random((gy, gx))) * ch
    tone_g = rng.random((gy, gx))
    yy_, xx2 = np.mgrid[0:h, 0:w]
    cy0, cx0 = yy_ // ch, xx2 // cw
    best = np.full((h, w), 1e9, np.float32)
    second = np.full((h, w), 1e9, np.float32)
    ddx = np.zeros((h, w), np.float32)
    ddy = np.zeros((h, w), np.float32)
    tone = np.zeros((h, w), np.float32)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            cy_ = np.clip(cy0 + oy, 0, gy - 1)
            cx_ = np.clip(cx0 + ox, 0, gx - 1)
            dx_ = xx2 - px_[cy_, cx_]
            dy_ = (yy_ - py_[cy_, cx_]) * 1.4
            dist = np.sqrt(dx_ * dx_ + dy_ * dy_)
            closer = dist < best
            second = np.where(closer, best, np.minimum(second, dist))
            best = np.where(closer, dist, best)
            ddx = np.where(closer, dx_, ddx)
            ddy = np.where(closer, dy_, ddy)
            tone = np.where(closer, tone_g[cy_, cx_], tone)
    tv = 0.42 + L_ * 0.3 + (tone - 0.5) * 0.35 - (ddy + ddx * 0.5) / 7.0
    tv = np.where(second - best < 1.2, tv - 0.3, tv)
    blocks = value_noise((h, w), 3, rng)
    tal = pick(MORAINE if spec["rock"] is DARK_ROCK else GRANITE[1:10], tv)
    out = np.where(apron[..., None], tal, out)
    # late snow in the north-facing gullies, lying where the slope eases
    snowy = ((1.0 - G_) > 0.55 + (1.0 - spec["snow"]) * 0.4) & (S_ < 0.78) & (T_ > 0.08) & (T_ < 0.75)
    snowy &= (fine > 0.42 - spec["snow"] * 0.2)
    sv = 0.35 + L_ * 0.7
    # (only patches big enough to read as snow, not speckles: a pixel keeps
    # its snow when most of its neighbourhood is snow too)
    sp = np.pad(snowy.astype(np.float32), 3)
    near = sum(sp[3 + dy:3 + dy + h, 3 + dx:3 + dx + w] for dy in range(-3, 4) for dx in range(-3, 4)) / 49.0
    snowy &= near > 0.6
    out = np.where(snowy[..., None], SNOW[np.clip((sv * 4).astype(int), 1, 4)], out)
    # glacier ice: its own light, crevasses bowed downhill, a bergschrund
    # where it pulls off the rock, dirty at the snout
    if ICE_.any():
        iv = 0.25 + L_ * 0.75 + (fine - 0.5) * 0.18 - T_ * 0.12
        ip = np.pad(iv, 2, mode="edge")
        iv = sum(ip[2 + dy:2 + dy + h, 2 + dx:2 + dx + w] for dy in range(-2, 3) for dx in range(-2, 3)) / 25.0
        ice = ICE[np.clip((iv * 5).astype(int) + 2, 2, 7)]
        Zi = Z[di, cols]
        band = np.mod(DEP * 0.9 + Zi * 0.35 + np.abs(cols - w * 0.5) * 0.02, 7.0)
        brk = value_noise((h, w), 5, rng) > 0.62
        crev = ICE_ & (band < 1.0) & brk & (T_ > 0.3) & (T_ < 0.75)
        ice = np.where(crev[..., None], ICE[1], ice)
        lip = ICE_ & (band >= 1.0) & (band < 2.0) & brk & (T_ > 0.3) & (T_ < 0.75)
        ice = np.where(lip[..., None], ICE[7], ice)
        out = np.where(ICE_[..., None], ice, out)
        # bergschrund: the ice's upper edge
        up = np.roll(ICE_, 1, axis=0)
        up[0] = False
        schrund = ICE_ & ~np.roll(ICE_, 2, axis=0)
        out = np.where(schrund[..., None], ICE[0], out)
        # moraine under the snout
        below = np.zeros_like(ICE_)
        for k in range(1, 11):
            below[k:] |= ICE_[:-k]
        moraine = below & ~ICE_ & alpha & (T_ > 0.6)
        mv = 0.25 + L_ * 0.5 + (blocks - 0.5) * 0.6
        out = np.where(moraine[..., None], pick(MORAINE, mv), out)
    # trees round the foot: little dark spires, thinning upward
    if spec["trees"] > 0:
        tree = np.zeros((h, w), bool)
        trng = np.random.default_rng(spec["seed"] + 7)
        count = int(w * spec["trees"] * 0.5)
        for _ in range(count):
            x = int(trng.integers(4, w - 4))
            col = alpha[:, x]
            if not col.any():
                continue
            foot = h - 1
            ridge = np.argmax(col)
            span = foot - ridge
            if span < 20:
                continue
            y = foot - int(abs(trng.normal(0, 0.12)) * span)
            if y <= ridge + 6:
                continue
            th = int(trng.integers(5, 9))
            for k in range(th):
                half = max(0, int((k / th) * 2.2))
                yy = y - th + k
                for xx_ in range(x - half, x + half + 1):
                    if 0 <= yy < h and 0 <= xx_ < w and alpha[yy, xx_]:
                        tree[yy, xx_] = True
                        lit_side = xx_ <= x
                        out[yy, xx_] = FOREST[4 if lit_side else 1] if (xx_ + yy) % 3 else FOREST[2 if lit_side else 0]
    # a dark rim along the skyline so the peak reads against the sky
    first = np.argmax(alpha, axis=0)
    has = alpha.any(axis=0)
    for x in np.nonzero(has)[0]:
        y = first[x]
        out[y, x] = spec["rock"][1]
    # sides: the outermost pixel of each row dark too
    left = alpha & ~np.roll(alpha, 1, axis=1)
    right = alpha & ~np.roll(alpha, -1, axis=1)
    out = np.where((left | right)[..., None], spec["rock"][1], out)
    rgba = np.zeros((h, w, 4), np.uint8)
    rgba[..., :3] = np.clip(out, 0, 255).astype(np.uint8)
    # the outermost columns are only the apron's edge: trimmed, so no tab
    # of talus sticks out at the base corners
    edge = max(2, w // 40)
    alpha[:, :edge] = False
    alpha[:, -edge:] = False
    out[:, edge] = spec["rock"][1]
    out[:, w - edge - 1] = spec["rock"][1]
    # a ragged foot: the apron's lower edge wanders up and down (talus
    # spilling out between bays), so the peak doesn't stand on a ruled line
    # across the walkable ground. Its lowest row is still the foot.
    frng = np.random.default_rng(spec["seed"] + 101)
    knots = np.arange(0, w + FOOT_STEP, FOOT_STEP)
    lift = np.interp(np.arange(w), knots, frng.random(knots.size))
    lift = (lift - lift.min()) / max(1e-6, lift.max() - lift.min())
    lift = (lift * FOOT_RAGGED + frng.integers(0, 2, w)).astype(int)
    rows = np.arange(h)[:, None]
    cut = rows >= (h - lift)[None, :]
    alpha &= ~cut
    # the new lower edge dark, as the sides are
    below = alpha & ~np.roll(alpha, -1, axis=0)
    below[-1] = alpha[-1]
    rgba[..., :3] = np.where(below[..., None], spec["rock"][1], rgba[..., :3]).astype(np.uint8)
    rgba[..., 3] = np.where(alpha, 255, 0)
    im = Image.fromarray(rgba, "RGBA")
    return im.resize((w * 2, h * 2), Image.NEAREST)


def main(names):
    for name in names or PEAKS:
        im = paint(name)
        path = os.path.join(OUT, name + ".png")
        im.save(path)
        print("wrote", os.path.relpath(path, ROOT), im.size)


if __name__ == "__main__":
    main(sys.argv[1:])
