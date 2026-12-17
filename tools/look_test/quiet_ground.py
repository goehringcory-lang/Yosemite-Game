"""Candidate B's ground: the painted grounds repainted calm and clean.

Works on a shipped ground picture (assets/sprites/**/ground_*.png), whose
every pixel is a step of one of the ground's ramps (tools/art32/ground32/
ramps.py) or one of its single motif colours (flowers, pebbles, road paint).
At the art-pixel grain (2x2 screen pixels) it:

1. reads each art pixel as (kind, step): grass step 4, trail step 2, ...;
2. sweeps lone art pixels of another kind into their surroundings, so
   borders between grass, dirt, sand and water are clean lines;
3. lays each kind out in broad, flat fills: the step is averaged over a
   wide neighbourhood of the same kind and rounded back onto the ramp, so
   the fine speckle and dither become a few soft tonal pools;
4. keeps the painted detail (tufts, seed heads, pebbles, flowers) only in
   clusters: soft patches covering about a quarter of each turf or dirt,
   so motifs gather in deliberate groups with plain fill between, and the
   figures standing in the open have a calm ground behind them;
5. keeps the painted structure exactly: road lines, curbs, the lips and
   cast shadows along every edge (finish.py), water (its own shader draws it);
6. draws a crisp one-art-pixel edge where turf meets bare ground: a lit
   lip on the turf, a darker line on the dirt below it.

Then Scale2x back to screen pixels, as the art pipeline does.
"""
from __future__ import annotations

import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "art32"))
sys.path.insert(0, os.path.join(ROOT, "tools", "art32", "ground32"))

import ramps as GR  # noqa: E402
from pixel32 import scale2x  # noqa: E402

NAMES = list(GR.RAMPS.keys())
TURF = {"grass", "alpine", "dryturf", "sedge", "dryslope"}
BARE = {"duff", "needles", "litter", "straw", "soil", "firduff", "trail", "sand", "camp", "bed"}
CALM_ONLY = {"asphalt", "concrete", "granite", "hornfels"}   # smoothed, no motif patches
LEAVE = {"water", "lake", "wood"}                           # drawn by their own shader, or planks
PATCH_SHARE = 0.2        # share of a turf kept as tuft clusters
SMOOTH = 5                # art px: half-width of the tone pool


def _hex(h: str) -> int:
    return int(h, 16)


def _tables():
    color_kind: dict[int, tuple[int, int]] = {}
    for k, name in enumerate(NAMES):
        for s, h in enumerate(GR.RAMPS[name]):
            color_kind.setdefault(_hex(h), (k, s))
    dot = len(NAMES)
    for h in GR.COLORS.values():
        color_kind.setdefault(_hex(h), (dot, 0))
    return color_kind, dot


COLOR_KIND, DOT = _tables()


def is_ground(rel: str) -> bool:
    base = os.path.basename(rel)
    return rel.startswith("assets/sprites/") and base.startswith("ground_") and base.endswith(".png")


def _box(a: np.ndarray, r: int) -> np.ndarray:
    """Sum over a (2r+1)^2 box, by integral image."""
    p = np.pad(a, ((r + 1, r), (r + 1, r)), mode="constant")
    c = p.cumsum(0).cumsum(1)
    return c[2 * r + 1:, 2 * r + 1:] - c[:-2 * r - 1, 2 * r + 1:] - c[2 * r + 1:, :-2 * r - 1] + c[:-2 * r - 1, :-2 * r - 1]


def _vnoise(h: int, w: int, cell: float, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    gh, gw = int(h / cell) + 2, int(w / cell) + 2
    g = rng.random((gh, gw))
    y = np.arange(h) / cell
    x = np.arange(w) / cell
    y0, x0 = y.astype(int), x.astype(int)
    fy, fx = (y - y0)[:, None], (x - x0)[None, :]
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    a = g[y0][:, x0]
    b = g[y0][:, x0 + 1]
    c = g[y0 + 1][:, x0]
    d = g[y0 + 1][:, x0 + 1]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def _mode_kind(kind: np.ndarray, n: int) -> tuple[np.ndarray, np.ndarray]:
    """For each art px, the commonest kind in its 3x3 and how many share it."""
    h, w = kind.shape
    best = np.full((h, w), -1, dtype=np.int32)
    best_n = np.zeros((h, w), dtype=np.int32)
    for k in np.unique(kind):
        m = _box((kind == k).astype(np.int32), 1)
        better = m > best_n
        best[better] = k
        best_n[better] = m[better]
    return best, best_n


def _put(out: np.ndarray, y: int, x: int, v: int, m: np.ndarray) -> None:
    if 0 <= y < out.shape[0] and 0 <= x < out.shape[1] and m[y, x]:
        out[y, x, 0], out[y, x, 1], out[y, x, 2] = (v >> 16) & 255, (v >> 8) & 255, v & 255


FLOWER_SETS = [("lupine", "lupine_hi"), ("yarrow", "white_dk"), ("poppy", "yellow"), ("shooting", "yarrow"),
               ("buttercup", "yellow_dk")]
SPACING = 5


def _tuft(out, y, x, s, ramp, m, rng) -> None:
    n = len(ramp)
    lo, mid_, hi = int(ramp[max(0, s - 2)]), int(ramp[min(n - 1, s + 1)]), int(ramp[min(n - 1, s + 2)])
    # three blades from a shaded root, lit tips (5-7 screen px across)
    for dx in (-1, 0, 1):
        _put(out, y, x + dx, lo, m)
    _put(out, y - 1, x - 1, mid_, m)
    _put(out, y - 1, x + 1, mid_, m)
    _put(out, y - 1, x, hi, m)
    _put(out, y - 2, x + (1 if rng.random() < 0.5 else -1), hi, m)


def _stamp(out, m, tone, ramp, turf, rng, spacing: int) -> None:
    """Motifs in deliberate clusters with plain ground between: on a jittered
    grid, a clump of 3-5 tufts (turf) or 2-3 pebbles (bare ground); now and
    then a clump of one wildflower instead."""
    h, w = m.shape
    for gy in range(spacing // 2, h, spacing):
        for gx in range(spacing // 2, w, spacing):
            cy = gy + int(rng.integers(-spacing // 3, spacing // 3 + 1))
            cx = gx + int(rng.integers(-spacing // 3, spacing // 3 + 1))
            if not (0 <= cy < h and 0 <= cx < w) or not m[cy, cx] or rng.random() > 0.75:
                continue
            s = int(tone[cy, cx])
            if turf and rng.random() < 0.22:
                a, b = FLOWER_SETS[int(rng.integers(0, len(FLOWER_SETS)))]
                ca, cb = _hex(GR.COLORS[a]), _hex(GR.COLORS[b])
                stem = int(ramp[max(0, s - 2)])
                for _ in range(int(rng.integers(4, 7))):
                    fy, fx = cy + int(rng.integers(-2, 3)), cx + int(rng.integers(-3, 4))
                    _put(out, fy + 1, fx, stem, m)
                    _put(out, fy, fx, ca, m)
                    _put(out, fy - 1, fx, cb, m)
                continue
            spots = [(0, 0), (-2, 3), (1, -3), (3, 2), (-3, -2), (2, 5), (-1, -5)]
            k = int(rng.integers(3, 6)) if turf else int(rng.integers(2, 4))
            for dy, dx in spots[:k]:
                y, x = cy + dy, cx + dx
                if not (0 <= y < h and 0 <= x < w) or not m[y, x]:
                    continue
                if turf:
                    _tuft(out, y, x, s, ramp, m, rng)
                else:
                    pa, pb, sh = _hex(GR.COLORS["peb_a"]), _hex(GR.COLORS["peb_b"]), int(ramp[max(0, s - 2)])
                    _put(out, y + 1, x + 1, sh, m)
                    _put(out, y, x + 1, pb, m)
                    _put(out, y, x, pa, m)


def _edge_tufts(out, m, tone, ramp, rng) -> None:
    """Tufts along the edges of the tone pools, so a pool's edge reads as
    grass, not as a cut-out shape."""
    edge = m & ((np.roll(tone, 1, 0) != tone) | (np.roll(tone, 1, 1) != tone))
    ys, xs = np.nonzero(edge)
    pick = rng.random(len(ys)) < 0.07
    for y, x in zip(ys[pick], xs[pick]):
        _tuft(out, int(y), int(x), int(tone[y, x]), ramp, m, rng)


def quiet(art: np.ndarray, seed: int = 3) -> np.ndarray:
    """art: (h, w, 4) uint8 at the art-pixel grain -> quieted, same shape."""
    h, w = art.shape[:2]
    keys = (art[..., 0].astype(np.int64) << 16) | (art[..., 1].astype(np.int64) << 8) | art[..., 2]
    uniq, inv = np.unique(keys, return_inverse=True)
    kinds = np.array([COLOR_KIND.get(int(k), (-1, 0))[0] for k in uniq], dtype=np.int32)
    steps = np.array([COLOR_KIND.get(int(k), (-1, 0))[1] for k in uniq], dtype=np.int32)
    kind = kinds[inv].reshape(h, w)
    step = steps[inv].reshape(h, w)
    known = kind >= 0
    # what a dot (flower, pebble, road paint) sits on: the commonest ramp kind round it
    ramp_kind = np.where((kind == DOT) | ~known, -1, kind)
    base, base_n = _mode_kind(np.where(ramp_kind < 0, 999, ramp_kind), 1)
    base = np.where(base == 999, -1, base)

    # 2. lone pixels of another kind go to their surroundings
    same = np.zeros((h, w), dtype=np.int32)
    for k in np.unique(ramp_kind[ramp_kind >= 0]):
        m = ramp_kind == k
        same[m] = _box(m.astype(np.int32), 1)[m]
    lone = (ramp_kind >= 0) & (same <= 2) & (base >= 0) & (base != ramp_kind) & (base_n >= 5)
    region = np.where(lone, base, ramp_kind)                  # each art px's ground kind
    region = np.where(region < 0, base, region)

    out = art.copy()
    patch = _vnoise(h, w, 9.0, seed) * 0.7 + _vnoise(h, w, 3.5, seed + 1) * 0.3
    # pixels at a border between kinds keep their paint (lips, rims, cast shadows)
    border = np.zeros((h, w), dtype=bool)
    for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
        border |= np.roll(region, (dy, dx), axis=(0, 1)) != region
    near_border = _box(border.astype(np.int32), 1) > 0

    rng = np.random.default_rng(seed)
    flowers = _vnoise(h, w, 14.0, seed + 7)
    turf_ids = [NAMES.index(n) for n in TURF if n in NAMES]
    for k in np.unique(region[region >= 0]):
        name = NAMES[k] if k < len(NAMES) else None
        if name is None or name in LEAVE:
            continue
        m = region == k
        ramp = [_hex(x) for x in GR.RAMPS[name]]
        own = m & (kind == k)
        if not own.any():
            continue
        # 3. broad tone pools: the mean step over a wide window of the same
        # kind, held to three tones round the kind's own middle
        st = np.where(own, step, 0).astype(np.float64)
        wgt = own.astype(np.float64)
        mean = _box(st, SMOOTH) / np.maximum(_box(wgt, SMOOTH), 1e-6)
        mean2 = _box(st, SMOOTH * 3) / np.maximum(_box(wgt, SMOOTH * 3), 1e-6)
        mid = int(np.round(np.median(step[own])))
        # two tones a step apart: soft pools, not camouflage
        sm = mean * 0.3 + mean2 * 0.7
        cut = np.quantile(sm[own], 0.55)
        tone = np.where(sm > cut, mid + 1, mid)
        low = np.quantile(sm[own], 0.06)
        tone = np.where(sm < low, mid - 1, tone)
        tone = np.clip(tone, 0, len(ramp) - 1).astype(np.int32)
        fill = np.array(ramp, dtype=np.int64)[tone]
        # 4. the paint is kept only at the edges (lips, rims, shadows) and in
        # long painted lines (road paint, curbs); the rest is the plain fill
        keep = m & near_border
        dots = m & ((kind == DOT) | (kind < 0))
        if dots.any():
            if name in CALM_ONLY:
                keep |= dots          # road paint, lot stripes, oil: all kept
            else:
                keep |= dots & (_box(dots.astype(np.int32), 2) >= 9)
        if name in CALM_ONLY:
            # rock and pavement keep their own painted joints and cracks, calmer
            dark = own & (step <= mid - 2)
            keep |= dark & (_box(dark.astype(np.int32), 1) >= 3)
        repl = m & ~keep
        fr = (fill >> 16) & 255, (fill >> 8) & 255, fill & 255
        for c in range(3):
            out[..., c] = np.where(repl, fr[c], out[..., c])
        # 5. motifs in deliberate clusters on the plain fill
        if name in TURF:
            _stamp(out, m & ~near_border, tone, ramp, True, rng, 26)
            _edge_tufts(out, m & ~near_border, tone, ramp, rng)
        elif name in BARE:
            _stamp(out, m & ~near_border, tone, ramp, False, rng, 34)
    # 6. crisp edges where turf meets bare ground below it (light from the upper left)
    turf = np.isin(region, [NAMES.index(n) for n in TURF if n in NAMES])
    bare = np.isin(region, [NAMES.index(n) for n in BARE if n in NAMES])
    below_bare = np.roll(bare, -1, axis=0)
    lip = turf & below_bare & ~np.roll(turf, -1, axis=0)
    under = bare & np.roll(lip, 1, axis=0)
    for mask, delta in ((lip, +2), (under, -2)):
        ys, xs = np.nonzero(mask)
        for y, x in zip(ys, xs):
            k = region[y, x]
            ramp = GR.RAMPS[NAMES[k]]
            key = (int(out[y, x, 0]) << 16) | (int(out[y, x, 1]) << 8) | int(out[y, x, 2])
            ck = COLOR_KIND.get(key)
            s = ck[1] if ck and ck[0] == k else len(ramp) // 2
            v = _hex(ramp[max(0, min(len(ramp) - 1, s + delta))])
            out[y, x, 0], out[y, x, 1], out[y, x, 2] = (v >> 16) & 255, (v >> 8) & 255, v & 255
    return out


def _to_art(arr: np.ndarray) -> np.ndarray:
    """The art-pixel grain: each 2x2 block's top-left pixel, unless the
    block's other three agree on another colour."""
    a = arr[0::2, 0::2]
    b, c, d = arr[0::2, 1::2], arr[1::2, 0::2], arr[1::2, 1::2]
    agree = np.all(b == c, -1) & np.all(c == d, -1) & ~np.all(a == b, -1)
    out = a.copy()
    out[agree] = b[agree]
    return out


SHORTER = {"plant_tall_grass_a": 0.7, "plant_tall_grass_b": 0.7, "plant_sedge": 0.72, "plant_lupine": 0.78,
           "plant_cornlily": 0.78, "plant_goldenrod": 0.8, "plant_cow_parsnip": 0.8, "plant_milkweed": 0.8}


def tidy_plant(rel: str, arr: np.ndarray) -> np.ndarray | None:
    """B's meadow plants: flat colour instead of dither, and the tall ones
    knee to hip high."""
    import tidy
    base = os.path.splitext(os.path.basename(rel))[0]
    if not (rel.startswith("assets/sprites/") and base.startswith("plant_")) or arr.shape[0] % 2 or arr.shape[1] % 2:
        return None
    art = tidy.dedither(tidy.to_art(arr))
    if base in SHORTER:
        art = tidy.shorten(art, SHORTER[base])
    return tidy.up(art)


def apply(rel: str, arr: np.ndarray) -> np.ndarray | None:
    plant = tidy_plant(rel, arr)
    if plant is not None:
        return plant
    if not is_ground(rel) or arr.shape[0] % 2 or arr.shape[1] % 2:
        return None
    art = _to_art(arr)
    q = quiet(art, seed=3)
    # pixels the pass left alone keep their exact screen paint (water, rims)
    changed = np.any(q != art, axis=-1)
    up = scale2x(q)
    ch2 = np.repeat(np.repeat(changed, 2, 0), 2, 1)
    # a changed art px takes the smoothed up-scale; others keep the original 2x2
    res = np.where(ch2[..., None], up, arr)
    return res.astype(np.uint8)
