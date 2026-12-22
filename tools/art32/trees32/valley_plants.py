"""The Valley's older plants, painted with the trees' kit: ferns and bracken,
tall grass and cattails, lupine, paintbrush and corn lily, the wildflower
patches, mushrooms, and the shrubs (manzanita, toyon, chamise, wild rose,
gooseberry and the low willows).

They were the last plants drawn before trees32, in flat colours with
checkerboard dither. Canvas, foot and seasons are what they were, so the
scenes, SeasonalDressing and the ground's shadows need nothing. The tall
meadow plants stand lower than they did, about knee to hip high.
"""
from __future__ import annotations

import math

import numpy as np

import broadleaf as B
from broadleaf import Look
from kit import S, Art, cells
from plants32 import flower_spike, shrub

B.RAMPS.update({
    "fern_leaf": ["17351f", "1f4726", "2b5c2c", "3b7233", "50893b", "6aa146", "88b856"],
    "fern_fall": ["5a3a10", "7c5214", "a06f1c", "c08d28", "d8aa3a", "ecc858"],
    "fern_dead": ["33261a", "49382a", "62503c", "7c6a52", "96856b", "b0a086"],
    "brack_leaf": ["1c3a1c", "284e23", "38652a", "4c7d32", "659539", "82ad46", "a2c45a"],
    "brack_fall": ["5c2410", "803614", "a44e1a", "c46c22", "dc8e30", "eeb048"],
    "grass_leaf": ["1c3a1e", "284f26", "38662c", "4d7e34", "67963e", "86ae4c", "a8c662"],
    "grass_fall": ["5a4418", "7a6020", "9a7d2c", "b8983c", "d2b352", "e8cf72"],
    "grass_winter": ["4c4436", "665c4a", "827660", "9e9178", "b8ac92", "d2c8b0"],
    "grass_seed": ["8a7434", "a88f42", "c4aa56", "dcc672"],
    "cat_head": ["3a2012", "54301a", "704324", "8c5830", "a87040"],
    "corn_leaf": ["1e4420", "2a5a28", "3b7230", "50893a", "6aa046", "88b656", "a8cc6c"],
    "corn_fall": ["5c4214", "80601e", "a4802c", "c4a03e", "dcbc58", "eed47c"],
    "rose_leaf": ["1c3c1e", "285226", "38692e", "4c8038", "669844", "84b054"],
    "rose_fall": ["5e2a10", "843e14", "a85a1c", "c87c28", "e0a03a", "f0c058"],
    "goose_leaf": ["1e4020", "2b5828", "3c7030", "52883a", "6ea048", "8eb85a"],
    "goose_fall": ["64400e", "8a5c12", "b07c1c", "cc9c2c", "e2b944", "f2d468"],
    "toyon_leaf": ["12301e", "1a4226", "26562e", "346b38", "468044", "5e9652"],
    "chamise_leaf": ["16301f", "204227", "2e5630", "3f6a3a", "547f46", "6d9454"],
    "cap": ["7a2a10", "9c3c14", "c05220", "da7030", "ee9448"],
    "gill": ["a89474", "c8b694", "e2d4b4", "f4ead2"],
})


def _finish_foot(art: Art) -> Art:
    art.mat[cells(art.h - 1):, :] = -1
    return art


# ------------------------------------------------------------------ ferns

def _frond(art: Art, pts: list[tuple[float, float]], width: float, light: float, m: str = "leaf") -> None:
    """One fern frond along [param pts]: a tapering blade cut into leaflets
    that sweep toward the tip, two pixels of leaf to one of dark gap, the
    half that faces the sky a tone lighter. It lays its own shadow on the
    fronds behind it first, so each one stands clear of the next."""
    total = sum(math.dist(a, b) for a, b in zip(pts, pts[1:]))
    # every pixel's place on the frond: how far along (t), how far off the
    # rib (d), and whether it is on the upper side
    near, info = art.polyline(pts, width, width)
    t, d = info[0], np.hypot(info[1], info[2]) * width
    sky = info[2] < 0
    half = width * np.minimum(1.0, 0.25 + t * 3.0) * (1.0 - t) ** 0.7 + 0.45
    blade = near & (d <= half)
    under = np.zeros_like(blade)
    under[2:] = blade[:-2]
    art.put(under & ~blade & (art.mat >= 0), m, 0.08)
    gap = (np.floor(t * total - d * 0.8) % 3 == 0) & (d > 0.75)
    v = light + np.where(sky, 0.13, -0.13) + 0.12 * t
    # at the very edge the gap is open air: the outline of the frond is cut
    art.put(blade & ~(gap & (d > half - 0.9)), m, np.where(gap, v - 0.42, v).astype(np.float32))


def _arc(x0: float, y0: float, a: float, ln: float, droop: float, n: int = 7) -> list[tuple[float, float]]:
    """An arching stem: sets off at [param a] from upright and falls over."""
    pts = [(x0, y0)]
    x, y, ang = x0, y0, a
    for _ in range(n):
        x += math.sin(ang) * ln / n
        y -= math.cos(ang) * ln / n
        ang += math.copysign(droop / n, a if abs(a) > 1e-3 else 1.0)
        pts.append((x, y))
    return pts


def fern(W, H, variant, season):
    """Lady fern: a fountain of arching, feathery fronds from one crown.
    Gold in fall; in winter a few brown fronds lie collapsed."""
    seed = 7111 if variant == "a" else 7122
    leaf = {"fall": "fern_fall", "winter": "fern_dead"}.get(season, "fern_leaf")
    art = Art(W, H, B.ramps(leaf=leaf), seed)
    art.massed = False
    rng = np.random.default_rng(seed)
    # back to front: the tall ones standing behind, the long ones falling to
    # either side, the short ones toward the viewer
    # (angle from upright, length in canvas heights, how far it falls over)
    fronds = [(0.1, 0.72, 1.3), (-0.24, 0.76, 1.4), (0.3, 0.76, 1.6), (-0.62, 0.72, 1.6), (0.78, 0.72, 1.5), (-1.05, 0.64, 1.2), (1.2, 0.6, 1.0),
              (0.12, 0.42, 1.9)]
    if variant == "b":
        fronds = [(-a, ln * 0.95, d) for a, ln, d in fronds] 
    if season == "winter":
        fronds = [(-0.55, 0.6, 1.9), (0.7, 0.6, 1.8), (-1.15, 0.6, 0.7), (1.25, 0.58, 0.55), (0.1, 0.42, 2.2)]
    for a, ln, d in fronds:
        pts = _arc(W / 2 + a * 1.4, H - 4.0, a + rng.normal() * 0.05, ln * H * rng.uniform(0.94, 1.04), d)
        pts = [(min(max(x, 2.5), W - 3.5), min(max(y, 2.5), H - 3.5)) for x, y in pts]
        _frond(art, pts, 4.0 if season != "winter" else 2.5, (0.6 if season != "winter" else 0.42) - 0.12 * math.sin(a))
    return _finish_foot(art)


def bracken(W, H, variant, season):
    """Bracken: stiff bare stalks, each holding one broad, level, three-part
    frond, in a colony. Rust and gold in fall, a brown mat in winter."""
    leaf = {"fall": "brack_fall", "winter": "fern_dead"}.get(season, "brack_leaf")
    art = Art(W, H, B.ramps(leaf=leaf, stem="fern_dead" if season == "winter" else "stem"), 7211)
    art.massed = False
    rng = np.random.default_rng(7211)
    by = H - 2.5
    tops = [(0.5, 0.4), (0.27, 0.56), (0.74, 0.55), (0.42, 0.74), (0.62, 0.78), (0.14, 0.8), (0.87, 0.8)]
    if season == "winter":
        tops = [(0.56, 0.62), (0.24, 0.78), (0.8, 0.8)]
    for fx, fy in tops:
        x, y = fx * W, fy * by
        m, _i = art.polyline([(W / 2 + (x - W / 2) * 0.55, by), (x, y)], 0.55, 0.45)
        art.put(m, "stem", 0.45)
    for fx, fy in tops:
        x, y = fx * W, fy * by
        light = 0.66 - 0.42 * (fx - 0.3) - 0.22 * (fy - 0.4)
        r = 8.5 * rng.uniform(0.9, 1.05)
        for a, k in ((-1.35, 1.0), (1.35, 1.0), (0.15 * (1 if fx < 0.5 else -1), 0.8)):
            pts = _arc(x, y, a, r * k, 0.75)
            pts = [(min(max(u, 1.5), W - 2.5), min(max(v, 2.0), by)) for u, v in pts]
            _frond(art, pts, 3.6 if season != "winter" else 2.3, light - (0.16 if season == "winter" else 0.0))
    return _finish_foot(art)


# ------------------------------------------------------------------ grasses

def _blade(art: Art, x: float, by: float, a: float, ln: float, r: float, v: float, m: str = "leaf", bend: float = 0.5) -> tuple[float, float]:
    pts = [(min(max(u, 1.5), art.w - 2.5), max(w, 1.5)) for u, w in _arc(x, by, a, ln, bend, 5)]
    mask, info = art.polyline(pts, r, 0.4)
    # lit toward the tip, dark in the thick of the clump
    art.put(mask, m, v - 0.28 * (1 - info[0]))
    return pts[-1]


def tall_grass(W, H, variant, season):
    """A bunch of meadow grass, some of it in seed; straw by fall and
    bleached and thinner in winter."""
    seed = 7311 if variant == "a" else 7322
    leaf = {"fall": "grass_fall", "winter": "grass_winter"}.get(season, "grass_leaf")
    art = Art(W, H, B.ramps(leaf=leaf, seed=leaf if season in ("fall", "winter") else "grass_seed"), seed)
    art.massed = False
    rng = np.random.default_rng(seed)
    by = H - 1.5
    n = 13 if season != "winter" else 9
    # back row first: long thin blades, dark and light by turns so each one
    # reads, then short ones that arch out over the foot and hide its edge
    for j, i in enumerate(sorted(range(n), key=lambda i: (i * 5) % n)):
        f = (i + 0.5) / n - 0.5
        ln = H * rng.uniform(0.56, 0.74) * (1.0 - 0.3 * abs(f))
        x, y = _blade(art, W / 2 + f * W * 0.34, by - 1.0, f * 1.25 + rng.uniform(-0.08, 0.08), ln, 0.5,
                      0.92 if j % 2 else 0.5, bend=0.15 + 0.7 * abs(f))
        if j % 4 == (3 if variant == "a" else 1):
            m, _i = art.capsule(x, y, x + f * 1.5, y - 2.0, 0.6, 0.4)
            art.put(m, "seed", 0.75)
    for k, f in enumerate((-0.5, 0.5, -0.32, 0.34, -0.12, 0.14)):
        _blade(art, W / 2 + f * W * 0.3, by, f * 1.9, H * rng.uniform(0.3, 0.4), 0.55, 0.8 if k % 2 == 0 else 0.45, bend=0.5 * abs(f) + 0.2)
    return _finish_foot(art)


def cattails(W, H, variant, season):
    """Cattails: strap leaves and stout brown heads, each at its own height,
    a thin spike above the head."""
    leaf = {"fall": "grass_fall", "winter": "grass_winter"}.get(season, "grass_leaf")
    art = Art(W, H, B.ramps(leaf=leaf, head="cat_head", stem=leaf), 7411)
    art.massed = False
    art.accents.add("head")
    rng = np.random.default_rng(7411)
    by = H - 1.5
    n = 11
    for i in sorted(range(n), key=lambda i: -abs(i - 5)):
        f = (i + 0.5) / n - 0.5
        _blade(art, W / 2 + f * W * 0.62, by, f * 0.55 + rng.normal() * 0.04, H * rng.uniform(0.56, 0.78), 1.0,
               0.66 - 0.35 * f + (0.14 if i % 2 else -0.14), bend=0.35)
    for fx, ht in ((-0.27, 0.76), (0.02, 0.92), (0.28, 0.7), (-0.1, 0.6)):
        x, top = W / 2 + fx * W, by - (H - 5) * ht
        m, _i = art.polyline([(W / 2 + fx * W * 0.8, by), (x, top)], 0.5, 0.45)
        art.put(m, "stem", 0.55)
        m, info = art.capsule(x, top + 1.5, x, top + 6.5, 1.35, 1.35)
        art.put(m, "head", 0.5 - 0.4 * info[1])
        m, _i = art.capsule(x, top - 1.2, x, top + 0.4, 0.45, 0.45)
        art.put(m, "stem", 0.9)
    return _finish_foot(art)


# ------------------------------------------------------------------ flowers

def _leaf_fan(art: Art, x: float, y: float, r: float, v: float, m: str = "leaf") -> None:
    """A lupine's leaf: narrow fingers spread from one point."""
    for a in (-1.5, -0.85, -0.2, 0.45, 1.1):
        k, info = art.capsule(x, y, x + math.sin(a) * r, y - math.cos(a) * r * 0.7, 0.6, 0.4)
        art.put(k, m, v - 0.12 * math.sin(a) + 0.12 * info[0])


def lupine(W, H, variant, season):
    """Meadow lupine: blue-violet spikes at different heights over a mound of
    fingered leaves; by fall dry stalks with tan pods."""
    fall = season == "fall"
    art = Art(W, H, B.ramps(leaf="herb_dry" if fall else "herb_leaf", stem="herb_dry" if fall else "stem",
                            f_purple="grass_fall" if fall else "f_purple", f_white="f_white"), 7511)
    art.massed = False
    rng = np.random.default_rng(7511)
    by = H - 2.0
    spikes = [(-0.1, 0.80, 1.0), (0.18, 0.72, 1.0), (-0.3, 0.56, 0.8), (0.34, 0.5, 0.75), (0.04, 0.5, 0.8)]
    for fx, ht, _k in spikes:
        m, _i = art.polyline([(W / 2 + fx * W * 0.5, by), (W / 2 + fx * W, by - ht * H)], 0.5, 0.5)
        art.put(m, "stem", 0.45)
    for _ in range(9):
        fx = rng.uniform(-0.34, 0.34)
        _leaf_fan(art, W / 2 + fx * W, by - rng.uniform(0, H * 0.2), rng.uniform(3.0, 4.2), 0.6 - 0.4 * fx)
    for fx, ht, k in spikes:
        flower_spike(art, W / 2 + fx * W, by - ht * H, (10 if not fall else 7) * k, 1.9 * k if not fall else 1.2, "f_purple",
                      0.56 - 0.2 * fx, "" if fall else "f_white")
    return _finish_foot(art)


def paintbrush(W, H, variant, season):
    """Giant red paintbrush: ragged scarlet brushes on leafy stems."""
    fall = season == "fall"
    art = Art(W, H, B.ramps(leaf="herb_dry" if fall else "herb_leaf", stem="herb_dry" if fall else "stem_red",
                            f_red="grass_fall" if fall else "f_red", f_orange="grass_fall" if fall else "f_orange"), 7611)
    art.massed = False
    rng = np.random.default_rng(7611)
    by = H - 1.5
    for fx, ht in ((-0.02, 0.78), (-0.26, 0.64), (0.25, 0.7), (0.12, 0.5), (-0.14, 0.46)):
        x0, x1, top = W / 2 + fx * W * 0.55, W / 2 + fx * W, by - ht * H
        m, _i = art.polyline([(x0, by), (x1, top + 3)], 0.6, 0.5)
        art.put(m, "stem", 0.5)
        for j in range(3):
            f = 0.12 + 0.17 * j
            px, py = x0 + (x1 - x0) * f, by + (top - by) * f
            for sd in (-1, 1):
                m, _i = art.capsule(px, py, px + sd * 2.6, py - 1.8, 0.7, 0.4)
                art.put(m, "leaf", 0.55 - 0.18 * sd)
        # bracts: short tongues fanned up and out, the tips the brightest
        for j in range(5 if not fall else 3):
            y = top + 5 - j * 1.4
            w = 2.7 - j * 0.45
            for sd in (-1, 1):
                m, info = art.capsule(x1, y, x1 + sd * w, y - 2.0, 0.75, 0.5)
                art.put(m, "f_red", 0.5 - 0.2 * sd + 0.12 * info[0])
        m, _i = art.capsule(x1, top + 1.0, x1 + rng.normal() * 0.3, top - 1.0, 0.7, 0.5)
        art.put(m, "f_orange", 0.7)
    return _finish_foot(art)


def cornlily(W, H, variant, season):
    """Corn lily: broad pleated leaves stacked up one thick stalk, a plume of
    cream stars at the top; tan and folding over in fall."""
    fall = season == "fall"
    art = Art(W, H, B.ramps(leaf="corn_fall" if fall else "corn_leaf", f_cream="grass_fall" if fall else "f_cream"), 7711)
    art.massed = False
    by = H - 1.5
    cx = W / 2
    # nothing is dithered here, so each leaf can carry its own midrib
    top = by - H * 0.56
    m, _i = art.polyline([(cx, by), (cx, top - 8)], 1.1, 0.6)
    art.put(m, "leaf", 0.4)
    leaves = [(0.98, -1, 9.0), (0.96, 1, 9.0), (0.74, 1, 12.5), (0.70, -1, 12.5), (0.45, -1, 10.5), (0.42, 1, 10.5), (0.2, 1, 7.0), (0.16, -1, 7.0)]
    for f, sd, ln in leaves:
        y0 = top + (by - top) * f
        rise = 0.55 if f < 0.9 else 0.95
        pts = _arc(cx, y0, sd * rise, ln, 1.25 if not fall else 1.8, 6)
        m, info = art.polyline([(min(max(x, 2.2), W - 3.2), min(y, by - 1.0)) for x, y in pts], 2.3, 0.6)
        art.put(m, "leaf", 0.56 - 0.13 * sd + 0.3 * -info[2] + 0.06 * info[0])
        art.shade(m & (np.abs(info[2]) < 0.2) & (info[0] > 0.12) & (info[0] < 0.85), -0.2)
    flower_spike(art, cx, top - 10, 10, 2.0, "f_cream", 0.66)
    if not fall:
        for sd in (-1, 1):
            flower_spike(art, cx + sd * 3, top - 4, 5, 0.9, "f_cream", 0.6 - 0.12 * sd)
    return _finish_foot(art)


def _bloom(art: Art, x: float, y: float, kind: str, m: str, eye: str, v: float) -> None:
    xi, yi = int(x * S), int(y * S)

    def dot(dx: int, dy: int, mm: str, vv: float) -> None:
        # one petal: two pixels square with its corner rounded off and its
        # own light on it
        for a, b, dv in ((0, 0, 0.1), (1, 0, 0.0), (0, 1, -0.02), (1, 1, -0.16)):
            px, py = xi + dx * S + a, yi + dy * S + b
            corner = (a == (1 if dx > 0 else 0)) and (b == (1 if dy > 0 else 0)) and (dx or dy) and not (dx and dy)
            if art.inside(px, py) and not (corner and art.mat[py, px] < 0 and abs(dx) + abs(dy) > 1):
                art.mat[py, px] = art.m(mm)
                art.layer[py, px] = art._shapes + 1
                art.val[py, px] = vv + dv
    if kind == "daisy":  # a plus of petals round an eye, seen a little from above
        for dx, dy, dv in ((-1, 0, 0.1), (1, 0, -0.1), (0, -1, 0.2), (0, 1, -0.25), (-2, 0, -0.05), (2, 0, -0.25)):
            dot(dx, dy, m, v + dv)
        dot(0, 0, eye, 0.7)
    elif kind == "cup":  # a poppy or a mariposa: an open bowl
        for dx, dy, dv in ((-1, -1, 0.25), (1, -1, 0.05), (-1, 0, 0.05), (0, 0, 0.0), (1, 0, -0.15), (0, 1, -0.3), (0, -1, -0.1)):
            dot(dx, dy, m, v + dv)
    else:  # a small spray
        for dx, dy, dv in ((0, -2, 0.25), (-1, -1, 0.15), (1, -1, 0.0), (0, 0, 0.1), (-1, 1, 0.0), (1, 1, -0.2)):
            dot(dx, dy, m, v + dv)
        dot(0, -1, eye, 0.6)
    art._shapes += 1


def wildflowers(W, H, variant, season):
    """A patch of mixed meadow flowers over low leaves: (a) asters and white
    yarrow, (b) orange poppies and blue flax, (c) pink checkerbloom and white
    mariposa. Brown stalks and seed heads in fall."""
    fall = season == "fall"
    seed = {"a": 7811, "b": 7822, "c": 7833}[variant]
    mix = {"a": [("daisy", "f_purple", "f_yellow"), ("cup", "f_white", "f_yellow")],
           "b": [("cup", "f_orange", "f_yellow"), ("daisy", "f_blue", "f_white")],
           "c": [("spray", "f_pink", "f_white"), ("cup", "f_white", "f_yellow")]}[variant]
    names = {m: m for _k, m, e in mix} | {e: e for _k, _m, e in mix}
    if fall:
        names = {k: "grass_fall" for k in names}
    art = Art(W, H, B.ramps(leaf="herb_dry" if fall else "herb_leaf", stem="herb_dry" if fall else "stem", **names), seed)
    art.massed = False
    rng = np.random.default_rng(seed)
    by = H - 1.5
    n = 9 if variant != "c" else 8
    spots = []
    for i in range(n):
        x = 3.5 + (W - 7.0) * (i + 0.5) / n + rng.normal() * 0.5
        edge = 1.0 - abs((i + 0.5) / n - 0.5) * 0.7
        spots.append((x, by - (H - 6) * edge * (0.95 if i % 2 else 0.6) * rng.uniform(0.92, 1.05), i))
    for i in range(int(W * 0.55)):
        x = 3 + (W - 6) * rng.random()
        _blade(art, x, by, rng.normal() * 0.45, rng.uniform(3.0, 6.0), 0.8, 0.62 - 0.2 * (x / W - 0.5) + rng.normal() * 0.06)
    for x, y, _i in spots:
        m, _info = art.polyline([(x + rng.normal() * 0.6, by), (x, y)], 0.5, 0.45)
        art.put(m, "stem", 0.55)
    for x, y, i in sorted(spots, key=lambda s: s[1]):
        kind, m, eye = mix[0 if i % 3 else 1]
        _bloom(art, x, y, "spray" if fall else kind, m, eye, 0.62)
    return _finish_foot(art)


def mushrooms(W, H, variant, season):
    """Orange-capped mushrooms in a cluster, cream stems below."""
    art = Art(W, H, B.ramps(cap="cap", gill="gill"), 7911)
    art.massed = False
    art.accents.update({"cap", "gill"})
    by = H - 1.0
    for x, y, r in ((11.8, 5.6, 3.6), (4.8, 6.6, 3.4), (8.6, 9.0, 3.2)):
        m, info = art.capsule(x, y + 1, x, min(by, y + 5.0), 1.1, 1.3)
        art.put(m, "gill", 0.6 - 0.45 * info[1])
        dome = art.ellipse(x, y, r, r * 0.72) & (art.Y + 0.5 <= y + 1.0)
        nx, ny = (art.X + 0.5 - x) / r, (art.Y + 0.5 - y) / (r * 0.8)
        art.put(dome, "cap", 0.12 + 0.85 * Art.diffuse(np.clip(nx, -1, 1), np.clip(ny, -1, 1)))
        art.put(dome & (art.Y + 0.5 > y + 0.2) & (np.abs(nx) < 0.75), "gill", 0.35)
    return _finish_foot(art)


# ------------------------------------------------------------------ shrubs

def manzanita(W, H, variant, season):
    """Mariposa manzanita: grey-green leaves on smooth, crooked, blood-red
    limbs that show below the crown; a few pale bells."""
    look = Look(leaves=[("manz_green", 1.0)], dots=[("f_pink", 0.2, 1.0)])
    return shrub(W, H, 8111, "manz_green", "manz_bark", stems=5, trunk_h=13, first_len=10, look=look, spikes=6, spike=0.25,
                 spread=0.62, clump_r=(2.0, 3.0))


def toyon(W, H, variant, season):
    """Toyon: dark, leathery, dense, with bunches of scarlet berries."""
    look = Look(leaves=[("toyon_leaf", 1.0)], dots=[("berry", 0.3, 1.5)])
    return shrub(W, H, 8211, "toyon_leaf", "twig", stems=6, trunk_h=9, look=look, spikes=7, spike=0.35, clump_r=(2.0, 2.9))


def chamise(W, H, variant, season):
    """Chamise: wiry wands of tiny needle leaves with cream flower plumes."""
    look = Look(leaves=[("chamise_leaf", 1.0)], dots=[("f_cream", 0.4, 1.5)])
    return shrub(W, H, 8311 if variant == "a" else 8322, "chamise_leaf", "twig", stems=8, trunk_h=6, lobe=(2.4, 3.8),
                 clump_r=(1.5, 2.3), look=look, spikes=12, spike=0.7, spread=0.9, wide=2.2)


def bare_bush(W, H, seed, bark, stems: int = 6):
    """A bush in winter: thin wands fanned up from one foot, each forked near
    the top, with air between them."""
    art = Art(W, H, B.ramps(stem=bark), seed)
    art.massed = False
    rng = np.random.default_rng(seed)
    by = H - 2.0
    for i in sorted(range(stems), key=lambda i: -abs(i - stems / 2 + 0.5)):
        f = (i + 0.5) / stems - 0.5
        ln = (H - 6) * rng.uniform(0.62, 1.0) * (1.0 - 0.2 * abs(f))
        pts = _arc(W / 2 + f * W * 0.4, by - rng.uniform(0, 1.5), f * 2.0, ln, -0.5 * abs(f), 5)
        pts = [(min(max(x, 2.0), W - 3.0), max(y, 2.0)) for x, y in pts]
        v = 0.55 - 0.45 * f
        m, _i = art.polyline(pts, 0.75, 0.45)
        art.put(m, "stem", v)
        for k, sd in ((3, 1 if (i % 2) else -1),):
            x, y = pts[k]
            m, _i = art.capsule(x, y, min(max(x + sd * 3.0, 2.0), W - 3.0), max(2.0, y - 3.0), 0.45, 0.4)
            art.put(m, "stem", v + 0.12)
    return _finish_foot(art)


def _deciduous(W, H, seed, season, leaf, turned, dots, **kw):
    if season == "winter":
        return bare_bush(W, H, seed, kw.get("bark", "twig"))
    if season == "fall":
        look = Look(leaves=[(turned, 0.88), (leaf, 0.12)], density=0.92, dots=[d for d in dots if d[0] == "berry"])
    else:
        look = Look(leaves=[(leaf, 1.0)], dots=[d for d in dots if d[0] != "berry"])
    return shrub(W, H, seed, leaf, kw.pop("bark", "twig"), look=look, twigs=3, **kw)


def gooseberry(W, H, variant, season):
    """Sierra gooseberry: a rounded, fresh-green bush; gold in fall, a tangle
    of bare stems in winter."""
    return _deciduous(W, H, 8411, season, "goose_leaf", "goose_fall", [], stems=8, trunk_h=7, spread=0.8, clump_r=(1.9, 2.8),
                      spikes=7, spike=0.35, wide=2.0)


def wild_rose(W, H, variant, season):
    """Interior rose: pink flowers over light leaves, scarlet hips in fall."""
    return _deciduous(W, H, 8422, season, "rose_leaf", "rose_fall", [("f_pink", 0.36, 1.6), ("berry", 0.3, 1.0)], stems=9,
                      trunk_h=7, spread=0.8, clump_r=(1.8, 2.7), spikes=7, spike=0.4, wide=2.0, bark="stem_red")


def low_willow(W, H, variant, season):
    """The knee-high willows of wet meadows: upright red-brown wands in
    narrow grey-green leaves, yellow in fall."""
    return _deciduous(W, H, 8511 if variant == "a" else 8522, season, "willow_leaf", "willow_fall", [], stems=9, trunk_h=9,
                      spread=0.62, lobe=(2.4, 3.8), clump_r=(1.5, 2.4), spikes=11, spike=0.7, wide=1.9, bark="willow_bark")


def _v(painter, variant: str = "a"):
    return lambda w, h, s: painter(w, h, variant, s)


FW = ("fall", "winter")
# name -> (size, painter, the season its base sprite shows, seasons with their own drawing)
PLANTS = {
    "plant_fern_a": ((80, 64), _v(fern, "a"), "summer", FW),
    "plant_fern_b": ((80, 64), _v(fern, "b"), "summer", FW),
    "plant_bracken": ((68, 60), _v(bracken), "summer", FW),
    "plant_tall_grass_a": ((48, 44), _v(tall_grass, "a"), "summer", FW),
    "plant_tall_grass_b": ((48, 44), _v(tall_grass, "b"), "summer", FW),
    "plant_cattails": ((52, 72), _v(cattails), "summer", FW),
    "plant_lupine": ((48, 60), _v(lupine), "summer", ("fall",)),
    "plant_paintbrush": ((48, 56), _v(paintbrush), "summer", ("fall",)),
    "plant_cornlily": ((60, 76), _v(cornlily), "summer", ("fall",)),
    "plant_wildflowers_a": ((64, 36), _v(wildflowers, "a"), "summer", ("fall",)),
    "plant_wildflowers_b": ((64, 36), _v(wildflowers, "b"), "summer", ("fall",)),
    "plant_wildflowers_c": ((64, 36), _v(wildflowers, "c"), "summer", ("fall",)),
    "plant_mushrooms": ((36, 28), _v(mushrooms), "summer", ()),
    "plant_manzanita": ((72, 60), _v(manzanita), "summer", ()),
    "plant_toyon": ((60, 48), _v(toyon), "summer", ()),
    "plant_chamise_a": ((56, 40), _v(chamise, "a"), "summer", ()),
    "plant_chamise_b": ((44, 34), _v(chamise, "b"), "summer", ()),
    "plant_shrub_a": ((60, 44), _v(gooseberry), "summer", FW),
    "plant_shrub_b": ((60, 44), _v(wild_rose), "summer", FW),
    "plant_willow_low_a": ((64, 44), _v(low_willow, "a"), "summer", FW),
    "plant_willow_low_b": ((48, 36), _v(low_willow, "b"), "summer", FW),
}
