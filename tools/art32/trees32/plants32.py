"""The park's shrubs, ground covers and wildflowers, painted natively at
32px with the trees' kit, each as its real species and in its seasons.

Three ways of building a plant:
- shrub(): a many-stemmed woody skeleton with leaf clumps (the trees'
  Broadleaf, small): manzanitas, huckleberry oak, chinquapin, ceanothus,
  azalea, sagebrush.
- mat(): a low mound or carpet of small clumps: pinemat manzanita, mountain
  misery, red heather, dwarf bilberry, alpine cushion plants.
- herb(): stems from one base, with leaves and flower heads: the meadow,
  forest-floor and streamside wildflowers.

A painter returns None for a season the plant isn't there to be seen in
(SeasonalDressing.HIDDEN hides it then).
"""
from __future__ import annotations

import math

import numpy as np

import broadleaf as B
from broadleaf import Broadleaf, Look, Plan
from kit import S, cells, FOOT, Art

RAMPS = {
    # leaves
    "manz_green": ["13271a", "1b3620", "254627", "31582f", "3f6a37", "4f7d40", "62904a", "78a356", "90b565"],
    "manz_white": ["2a3a36", "384a44", "485b53", "5a6d63", "6e8074", "839386", "99a799", "b0bcad", "c6cfc1"],
    "manz_bark": ["2e0d0c", "471310", "641b15", "83261b", "a03524", "b84a30"],
    "hucko_leaf": ["17261f", "203327", "2a4130", "364f3a", "435e45", "526e52", "637f60", "779170"],
    "chinq_leaf": ["1a2a16", "25391b", "324a21", "405c28", "506e30", "63813a", "789446", "90a755"],
    "chinq_gold": ["5a4a18", "776320", "957d2a", "b29838", "cab24c"],
    "thorn_leaf": ["1f2e28", "2a3b33", "364a3f", "445a4c", "546b5a", "667c69", "7a8e7a", "90a08c"],
    "deer_leaf": ["14291c", "1c3823", "26482b", "315934", "3e6b3e", "4d7d49", "5f9056", "74a365"],
    "azalea_leaf": ["14291a", "1c3820", "264828", "325a30", "3f6c39", "4e7f43", "60924e", "76a65c", "8eb96c"],
    "azalea_fall": ["4a2410", "683414", "88481a", "a85f22", "c47a2e", "d99840", "e8b85a"],
    "misery_leaf": ["12261a", "1a3320", "23422a", "2e5234", "3a633f", "48744b", "58865a"],
    "heather_leaf": ["10221a", "17301f", "1f3e26", "294d2e", "345d37", "426e42"],
    "sage_leaf": ["38443e", "49564e", "5b6a60", "6f7e73", "849387", "9aa89b", "b0bcaf", "c5cfc3"],
    "bilberry": ["17291a", "213a20", "2d4c28", "3a5f31", "4a733c", "5c8748"],
    "bilberry_fall": ["3c0f12", "561418", "741b1e", "942624", "b0362c", "c84e38", "d86c48"],
    "sedge": ["1c2c16", "283d1b", "364f22", "45622a", "567633", "698a3e", "7f9f4b", "97b25c"],
    "sedge_fall": ["4a3a16", "63501c", "7e6824", "99812e", "b39a3c", "c9b250", "dbc86c"],
    # bleached under the snow: the gold is gone by winter
    "sedge_winter": ["3e382c", "554d3e", "6c6350", "857b66", "9d937c", "b3aa94", "c8c0ac"],
    "herb_leaf": ["13281a", "1b3720", "254828", "315a31", "3e6c3a", "4d7f45", "5f9351", "74a760", "8cba72"],
    "herb_grey": ["2c3a30", "3b4b3e", "4b5d4c", "5d705c", "71846e", "879882", "9dac97"],
    "herb_dry": ["3a2c18", "523f20", "6c552a", "876d36", "a18744", "b89f58", "ccb672"],
    "stem": ["1c2c18", "2a3f20", "3a542a", "4c6a35", "5f8042"],
    "stem_red": ["3a1418", "561c20", "74262a", "923436"],
    "twig": ["241a14", "35261c", "483427", "5c4433", "715540"],
    # flowers
    "f_white": ["8e968c", "b0b8ac", "d0d6ca", "e8ece2", "f8faf4"],
    "f_cream": ["9a9070", "bcb28c", "d8d0a8", "ece6c4", "f8f4de"],
    "f_pink": ["7a2c4c", "9c3e62", "bc577c", "d67898", "e99cb4", "f6c2d0"],
    "f_magenta": ["4e1238", "701a50", "94256a", "b83684", "d6529e", "ea7cb8", "f6a8d2"],
    "f_red": ["5a0c0c", "821410", "aa2016", "cc3420", "e25030", "f07448"],
    "f_orange": ["7a3408", "9e480c", "c26012", "de7c1c", "f09a30", "f8b850"],
    "f_yellow": ["7a5c08", "9e7a0c", "c29a12", "deb81c", "f0d230", "f8e660"],
    "f_purple": ["2c1a52", "3e2670", "53358e", "6b48aa", "8662c2", "a484d8", "c2aae8"],
    "f_blue": ["1c2c66", "283e88", "3852a8", "4e6cc4", "6c8cda", "92aeea"],
    "f_dark": ["241018", "3a1826", "522234", "6c3044"],
    "pod": B.RAMPS["pod"],
    "fluff": ["a8a49a", "c6c2b8", "e0ddd4", "f4f2ec"],
    "bur": ["4a4420", "6a622c", "8a8038", "a89c4a"],
    "snowp": ["6a0c10", "921414", "ba1e18", "dc3020", "f04c30", "f87850"],
}
B.RAMPS.update(RAMPS)


# ------------------------------------------------------------------ shrubs

def shrub(W: int, H: int, seed: int, leaf: str, bark: str = "twig", *, stems: int = 6, trunk_h: float = 9, spread: float = 0.7,
          lobe=(3.0, 4.6), clump_r=(1.7, 2.7), per_lobe=(4, 6), spikes: int = 8, spike: float = 0.35, levels: int = 2,
          first_len: float = 10, look: Look | None = None, twigs: int = 2, squash: float = 1.0, wide: float = 1.6,
          mats: dict | None = None, crown_top: float = 2.0) -> Art:
    if look is not None and not look.leaves:
        # bare: fewer and thinner stems than hold the leaves up, so each one
        # can be seen
        stems, levels, twigs, first_len = min(stems, 5), 1, 2, max(first_len, 14)
    plan = Plan(trunk_h=trunk_h * 0.6, trunk_r=0.7, levels=levels, children=(2, 2, 2), spread=((0.3, 0.7), (0.3, 0.7)),
                first_len=first_len, thin=0.7, tropism=0.05, wobble=0.25, stems=stems, stem_spread=spread)
    t = Broadleaf(W, H, seed, plan, bark, mats or {}, crown_w=W * 0.96, crown_top=crown_top, lobe=lobe, clump_r=clump_r,
                  per_lobe=per_lobe, along=0.9, spikes=spikes, spike=spike, twigs=twigs, twig_len=3.0, squash=squash, wide=wide)
    look = look or Look(leaves=[(leaf, 1.0)])
    dots, look.dots = look.dots, [(m, 0.0, size) for m, _per, size in look.dots]
    art = t.paint(look)
    # a bush is smaller than a tree's crown: its forms are smaller too
    art.soft = 1.3
    dress(art, dots, seed)
    return art


# flowers as pixels (dx, dy, shade): a five-petalled bloom with a dark eye, and
# a small four-pixel one
BIG_FLOWER = ((0, -2, 0.95), (1, -2, 0.85), (-1, -1, 0.95), (0, -1, 0.9), (1, -1, 0.75), (-2, 0, 0.85), (-1, 0, 0.8),
              (0, 0, 0.3), (1, 0, 0.62), (2, 0, 0.55), (-1, 1, 0.65), (0, 1, 0.55), (1, 1, 0.42))
SMALL_FLOWER = ((0, 0, 0.95), (1, 0, 0.75), (0, 1, 0.7), (1, 1, 0.4))

def dress(art: Art, dots: list, seed: int) -> None:
    """Flowers and berries on a bush, spaced out so each one can be seen:
    single pixels for size 1, small clusters above that. They sit where the
    leaves are lit, never on the bare stems."""
    rng = np.random.default_rng(seed + 41)
    leaf = np.isin(art.mat, art._leaf_ids())
    inside = leaf.copy()
    inside[1:] &= leaf[:-1]
    inside[:-1] &= leaf[1:]
    inside[:, 1:] &= leaf[:, :-1]
    inside[:, :-1] &= leaf[:, 1:]
    ys, xs = np.nonzero(inside)
    if not len(ys):
        return
    taken: list[tuple[float, float, float]] = []
    for m, per, size in dots:
        big = size > 1.0
        want = int(round(per * len(ys) / (13.0 if big else 9.0) / (S * S))) + 1
        for _ in range(want * 14):
            if want <= 0:
                break
            i = int(rng.integers(len(ys)))
            x, y = int(xs[i]), int(ys[i])
            gap = (3.6 if big else 2.4) * S
            if any((x - a) ** 2 + (y - b) ** 2 < max(gap, g) ** 2 for a, b, g in taken):
                continue
            taken.append((x, y, gap))
            want -= 1
            art._shapes += 1
            spots = BIG_FLOWER if big else SMALL_FLOWER
            for dx, dy, v in spots:
                if art.inside(x + dx, y + dy) and art.mat[y + dy, x + dx] >= 0:
                    art.mat[y + dy, x + dx] = art.m(m)
                    art.layer[y + dy, x + dx] = art._shapes
                    art.val[y + dy, x + dx] = v


def greenleaf_manzanita(W, H, variant, season):
    """Arctostaphylos patula: smooth mahogany-red limbs, round bright-green
    leaves held on edge; pink urn flowers in spring."""
    seed = 3111 if variant == "a" else 3122
    look = Look(leaves=[("manz_green", 1.0)], dots=[("f_pink", 0.3, 1.0)] if season == "spring" else [])
    return shrub(W, H, seed, "manz_green", "manz_bark", stems=6, trunk_h=10, look=look, spikes=6, spike=0.25)


def whiteleaf_manzanita(W, H, variant, season):
    """Arctostaphylos viscida: the same red limbs, taller, the leaves pale
    grey-white. The manzanita of the foothills and the Valley's dry edges."""
    look = Look(leaves=[("manz_white", 1.0)], dots=[("f_pink", 0.3, 1.0)] if season == "spring" else [])
    return shrub(W, H, 3133, "manz_white", "manz_bark", stems=5, trunk_h=14, first_len=12, look=look, spikes=6, spike=0.25,
                 spread=0.55)


def huckleberry_oak(W, H, variant, season):
    """Quercus vacciniifolia: the low, dense, grey-green oak scrub of granite
    slopes from the rims to timberline."""
    seed = 3211 if variant == "a" else 3222
    return shrub(W, H, seed, "hucko_leaf", "twig", stems=9, trunk_h=7, lobe=(2.6, 4.0), clump_r=(1.5, 2.3), per_lobe=(5, 8),
                 spikes=10, spike=0.45, spread=0.95, wide=2.2)


def chinquapin(W, H, variant, season):
    """Chrysolepis sempervirens: yellow-green leaves golden underneath, and
    spiny burs like little chestnuts. Under the red firs."""
    look = Look(leaves=[("chinq_leaf", 0.8), ("chinq_gold", 0.2)], dots=[("bur", 0.15, 1.0)])
    return shrub(W, H, 3311, "chinq_leaf", "twig", stems=7, trunk_h=8, look=look, spikes=9, spike=0.5, spread=0.8)


def whitethorn(W, H, variant, season):
    """Ceanothus cordulatus: a pale, spiny, flat-topped mound; white flower
    puffs in early summer."""
    look = Look(leaves=[("thorn_leaf", 1.0)], dots=[("f_white", 0.12, 1.5)] if season == "spring" else [])
    return shrub(W, H, 3411, "thorn_leaf", "twig", stems=8, trunk_h=6, lobe=(2.4, 3.6), clump_r=(1.4, 2.2), look=look,
                 spikes=11, spike=0.6, spread=1.0, wide=2.4)


def deerbrush(W, H, variant, season):
    """Ceanothus integerrimus: tall, loose and airy, plumes of white to
    pale-blue flowers in late spring; leaves yellow and drop in fall."""
    if season == "winter":
        look = Look(leaves=[])
    elif season == "fall":
        look = Look(leaves=[("deer_leaf", 0.5), ("azalea_fall", 0.5)], density=0.7)
    else:
        look = Look(leaves=[("deer_leaf", 1.0)], dots=[("f_white", 0.14, 1.7), ("f_blue", 0.1, 1.0)] if season == "spring" else [])
    return shrub(W, H, 3511, "deer_leaf", "twig", stems=6, trunk_h=16, first_len=13, lobe=(3.0, 4.6), look=look, spread=0.5,
                 twigs=3, wide=1.2)


def azalea(W, H, variant, season):
    """Rhododendron occidentale along the Valley's streams and meadow edges:
    big white and pink blossoms in late spring; orange and gold in fall."""
    seed = 3611 if variant == "a" else 3622
    if season == "winter":
        look = Look(leaves=[])
    elif season == "fall":
        look = Look(leaves=[("azalea_fall", 0.85), ("azalea_leaf", 0.15)], density=0.85)
    elif season == "spring":
        look = Look(leaves=[("azalea_leaf", 1.0)], dots=[("f_white", 0.12, 1.7), ("f_pink", 0.06, 1.5), ("f_yellow", 0.05, 1.0)])
    else:
        look = Look(leaves=[("azalea_leaf", 1.0)])
    return shrub(W, H, seed, "azalea_leaf", "twig", stems=7, trunk_h=11, first_len=11, look=look, spread=0.6, twigs=3)


def sagebrush(W, H, variant, season):
    """Artemisia: silver-grey, on the dry flats of the high meadows and the
    passes that look east."""
    return shrub(W, H, 3711, "sage_leaf", "twig", stems=8, trunk_h=7, lobe=(2.2, 3.4), clump_r=(1.3, 2.0), per_lobe=(5, 8),
                 spikes=12, spike=0.7, spread=0.8, wide=1.8)


def bush_lupine(W, H, variant, season):
    """Lupinus albifrons: a rounded silver-green bush of the Merced canyon,
    covered with blue-purple spikes in spring."""
    art = shrub(W, H, 3811, "herb_grey", "twig", stems=7, trunk_h=9, lobe=(2.6, 4.0), spikes=12, spike=0.7, spread=0.75,
                mats={"f_purple": "f_purple", "f_white": "f_white"}, crown_top=9 if season == "spring" else 3)
    if season == "spring":
        rng = np.random.default_rng(3812)
        top = np.where((art.mat >= 0).any(axis=1))[0].min() / S
        for i in range(6):
            x = W * (0.2 + 0.6 * (i + 0.5) / 6)
            col = np.where(art.mat[:, int(x * S)] >= 0)[0]
            y0 = (col.min() / S if col.size else top) + 1
            _spike(art, x, y0, 6 + rng.random() * 3, 0.8, "f_purple", rng, tip="f_white")
    return art


# ------------------------------------------------------------------ mats

def mat(W: int, H: int, seed: int, leaf: str, *, height: float = 0.75, n: int = 34, r=(1.6, 2.6), spikes: int = 8,
        spike: float = 0.4, dots: list | None = None, extra: dict | None = None, twig: str = "", second: tuple | None = None) -> Art:
    """A low mound: clumps scattered over an elliptical footprint, lit as
    one dome. [param height] is how much of the canvas height it fills."""
    mats = {"leaf": leaf}
    if second:
        mats["leaf2"] = second[0]
    for d in dots or []:
        mats[d[0]] = d[0]
    if twig:
        mats["twig"] = twig
    mats.update(extra or {})
    art = Art(W, H, B.ramps(**mats), seed)
    art.dither["leaf"] = 0.26
    rng = np.random.default_rng(seed)
    by = H - 2.0
    cx = W / 2.0
    rx = W / 2.0 - r[1] * 1.5 - 1
    top = by - (H - 3) * height
    cy = (by + top) / 2 + 1
    ry = max(1.5, (by - top) / 2 - r[1] * 0.6)
    clumps = []
    for _ in range(n):
        a = rng.random() * 6.283
        d = math.sqrt(rng.random())
        x = cx + math.cos(a) * rx * d
        y = cy + math.sin(a) * ry * d
        clumps.append((y, x, rng.uniform(*r), int(rng.integers(1 << 30)), rng.random()))
    if twig:
        for _ in range(5):
            x = cx + rng.normal() * rx * 0.4
            m, info = art.capsule(cx + rng.normal() * 2, by, x, cy, 0.7, 0.5)
            art.put(m, "twig", 0.4)
    for y, x, rr, sd, pick in sorted(clumps):
        m, nx, ny = art.blob(x, y, rr, spikes, spike, sd)
        dnx = np.clip((art.X + 0.5 - cx) / (rx + rr), -1, 1)
        dny = np.clip((art.Y + 0.5 - (by - 1)) / (by - top + rr), -1, 0.3)
        dome = Art.diffuse(dnx * 0.8, dny * 0.9)
        v = 0.12 + 0.5 * dome + 0.36 * (Art.diffuse(nx, ny) - 0.3)
        art.put(m, "leaf2" if second and pick < second[1] else "leaf", v)
    art.mat[cells(by + 1):, :] = -1
    for name, per, size in dots or []:
        k = int(per * n)
        ys, xs = np.where(art.mat >= 0)
        for _ in range(k):
            i = int(rng.integers(len(ys)))
            if ys[i] > (by - 1) * S:
                continue
            m = art.ellipse((xs[i] + 0.5) / S, (ys[i] + 0.5) / S, size * 0.6, size * 0.6) & (art.mat >= 0)
            art.put(m, name, 0.55 + 0.4 * rng.random())
    return art


def pinemat(W, H, variant, season):
    """Arctostaphylos nevadensis: a knee-high carpet of bright green over the
    granite, its red stems rooting as they creep."""
    return mat(W, H, 4111 if variant == "a" else 4122, "manz_green", n=40 if variant == "a" else 26, r=(1.4, 2.2), spikes=6,
               spike=0.25, twig="manz_bark", dots=[("f_pink", 0.25, 1.0)] if season == "spring" else None)


def krummholz(W, H, variant, season):
    """Whitebark and hemlock at the last treeline, pruned by the wind into a
    knee-high mat: tight needle clumps heaped against the weather, a few
    bleached twigs standing out of them."""
    height = {"0": 1.0, "1": 0.8, "2": 0.66}[variant]
    seed = 4811 + int(variant)
    art = Art(W, H, B.ramps(leaf="whitebark_needle", deadlimb="deadlimb"), seed)
    art.soft = 1.4
    rng = np.random.default_rng(seed)
    by = H - 2.0

    def top(f: float) -> float:
        # low on the side the wind comes from, highest past the middle
        return by - (H - 5) * height * (math.sin(math.pi * min(1.0, max(0.0, f)) ** 1.35) ** 0.62)
    clumps = []
    for i in range(int(W * 2.0)):
        f = 0.05 + 0.9 * rng.random()
        t = top(f)
        r = rng.uniform(2.0, 3.0)
        # more of them near the outline of the heap, where the light is
        y = t + r + (by - t - r) * rng.random() ** 1.2
        clumps.append((y, 2.5 + (W - 5) * f, r, int(rng.integers(1 << 30))))
    for y, x, r, sd in sorted(clumps):
        m, nx, ny = art.blob(x, min(y, by - 1), r, 11, 0.6, sd)
        f = x / W
        dome = Art.diffuse(np.full_like(nx, (f - 0.45) * 1.3), np.full_like(ny, -0.75 + 0.9 * (y - top(f)) / max(1.0, by - top(f))))
        art.put(m, "leaf", 0.1 + 0.62 * dome + 0.34 * (Art.diffuse(nx, ny) - 0.3))
    art.mat[cells(by + 1):, :] = -1
    for f in ((0.34, 0.7) if variant != "2" else (0.55,)):
        x, y = W * f, top(f)
        m, info = art.polyline([(x, y + 3.5), (x + 2.5, y + 0.8), (x + 5.0, y - 0.2)], 0.5, 0.4)
        art.put(m & (art.Y >= 1), "deadlimb", 0.8 - 0.3 * info[0])
    return art


def mountain_misery(W, H, variant, season):
    """Chamaebatia foliolosa, kit-kit-dizze: the dark, ferny, tar-scented
    carpet under the ponderosas of the west slope; white flowers like a
    strawberry's in late spring."""
    return mat(W, H, 4211 if variant == "a" else 4222, "misery_leaf", height=0.9, n=44 if variant == "a" else 30, r=(1.3, 2.0),
               spikes=13, spike=0.85, dots=[("f_white", 0.3, 1.0)] if season == "spring" else None)


def red_heather(W, H, variant, season):
    """Phyllodoce breweri round the high lakes: dark needle-leaved mats, rose
    bells in July."""
    return mat(W, H, 4311, "heather_leaf", n=34, r=(1.3, 2.0), spikes=14, spike=0.9,
               dots=[("f_pink", 0.5, 1.2), ("f_magenta", 0.2, 1.0)] if season == "summer" else None)


def bilberry(W, H, variant, season):
    """Vaccinium cespitosum: ankle-high in the high meadows, and the reason
    they turn crimson in September."""
    if season == "winter":
        return None
    return mat(W, H, 4411, "bilberry_fall" if season == "fall" else "bilberry", height=0.6, n=34, r=(1.2, 1.8), spikes=7,
               spike=0.3)


def cushion(W, H, variant, season):
    """The cushion plants of the alpine fell-fields (phlox, buckwheat,
    pussypaws): tight grey-green pads, flowered over in July."""
    if season == "winter":
        return None
    flowers = None
    if season == "summer":
        flowers = [("f_white", 0.7, 1.0), ("f_pink", 0.3, 1.0)] if variant == "a" else [("f_yellow", 0.7, 1.2), ("f_cream", 0.3, 1.0)]
    return mat(W, H, 4511 if variant == "a" else 4522, "herb_grey", height=0.55, n=30, r=(1.2, 1.8), spikes=6, spike=0.2,
               dots=flowers)


def mountain_pride(W, H, variant, season):
    """Penstemon newberryi: magenta trumpets spilling out of cracks in the
    granite all along the high roads and trails."""
    if season == "winter":
        return None
    return mat(W, H, 4611, "hucko_leaf", height=0.75, n=24, r=(1.4, 2.2), spikes=8, spike=0.4,
               dots=[("f_magenta", 0.9, 1.5)] if season == "summer" else None)


def sedge(W, H, variant, season):
    """A tussock of sedge in a wet meadow; gold after the first frosts."""
    leaf = {"fall": "sedge_fall", "winter": "sedge_winter"}.get(season, "sedge")
    art = Art(W, H, B.ramps(leaf=leaf), 4711)
    art.massed = False
    rng = np.random.default_rng(4711)
    by, cx = H - 2.0, W / 2.0
    blades = []
    for _ in range(26):
        a = rng.normal() * 0.75
        ln = rng.uniform(0.45, 1.0) * (H - 5) * (0.7 if season == "winter" else 1.0)
        blades.append((abs(a), a, ln))
    for _k, a, ln in sorted(blades, reverse=True):
        x0 = cx + rng.normal() * 2.5
        pts = [(x0, by), (x0 + math.sin(a) * ln * 0.5, by - math.cos(a) * ln * 0.6),
               (x0 + math.sin(a) * ln * 1.1, by - math.cos(a) * ln * 0.85 + abs(a) * 3)]
        m, info = art.polyline(pts, 0.8, 0.4)
        art.put(m, "leaf", 0.3 + 0.5 * rng.random() + 0.2 * (1 - info[0]) * -1 + 0.2)
    return art


# ------------------------------------------------------------------ herbs

def flower_spike(art: Art, x: float, top: float, ln: float, w: float, m: str, light: float, tip: str = "", lean: float = 0.0) -> None:
    """A flower spike as whorls: rows two pixels apart, each a lit bead on the
    left and a shaded one on the right, narrowing to the tip."""
    art._shapes += 1
    for i in range(int(ln * S)):
        f = i / max(1.0, ln * S - 1)
        half = max(0.5, w * min(1.0, 0.35 + f * 1.1))
        # whorls three pixels deep: the last row of each draws in
        if i % 3 == 2:
            half = max(0.5, half - 0.5)
        cx = x + lean * (1 - f)
        for px in range(int(math.floor((cx - half) * S + 0.5)), int(math.floor((cx + half) * S + 0.5))):
            py = int(top * S) + i
            if art.inside(px, py):
                side = ((px + 0.5) / S - cx) / (half + 0.5)
                bead = 0.14 if (px + i // 3) % 2 == 0 and i % 3 == 0 else 0.0
                art.mat[py, px] = art.m(tip if tip and f < 0.22 else m)
                art.layer[py, px] = art._shapes
                art.val[py, px] = light - 0.32 * side + 0.1 * (1 - f) - (0.2 if i % 3 == 2 else 0.0) + bead


def _spike(art: Art, x: float, y_top: float, length: float, width: float, mat_name: str, rng, tip: str = "") -> None:
    flower_spike(art, x, y_top, length, max(1.0, width * 1.15), mat_name, 0.6, tip)


def herb(W: int, H: int, seed: int, *, stems: int = 4, height=(0.6, 0.95), fan: float = 0.35, stem: str = "stem",
         leaf: str = "herb_leaf", leaves: str = "pair", leaf_len: float = 3.0, head: str = "ball", flower: str = "f_yellow",
         size: float = 1.6, center: str = "", basal: int = 0, basal_len: float = 6.0, heads_per: int = 1, bloom: bool = True,
         hang: bool = False, extra: dict | None = None, leaf_from: float = 0.15, leaf_to: float = 0.8,
         basal_w: float = 1.2, spread: float = 0.3, tuft: int = 0) -> Art:
    mats = {"stem": stem, "leaf": leaf, "flower": flower}
    if center:
        mats["center"] = center
    mats.update(extra or {})
    art = Art(W, H, B.ramps(**mats), seed)
    art.massed = False
    rng = np.random.default_rng(seed)
    by, cx = H - 2.0, W / 2.0
    # the leaves at the foot, fanned out; tuft = extra low leaves so a clump of
    # stems sits in a leafy cushion instead of standing on bare ground
    basal = max(basal, tuft)
    for i in range(basal):
        a = (i + 0.5) / basal * math.pi - math.pi / 2 + rng.normal() * 0.12
        ln = basal_len * rng.uniform(0.8, 1.1)
        x1, y1 = cx + math.sin(a) * ln, by - math.cos(a) * ln * 0.75 - 1
        m, info = art.polyline([(cx, by), ((cx + x1) / 2, (by + y1) / 2 - 1.2), (x1, y1)], basal_w, 0.5)
        art.put(m, "leaf", 0.3 + 0.5 * Art.diffuse(info[1], info[2]) + 0.25 * (1 - abs(a) / 1.6))
    order = sorted(range(stems), key=lambda i: abs(i - (stems - 1) / 2), reverse=True)
    tops = []
    for i in order:
        a = ((i + 0.5) / stems - 0.5) * 2 * fan + rng.normal() * 0.08
        ln = rng.uniform(*height) * (H - 5 - size)
        x0 = cx + ((i + 0.5) / stems - 0.5) * W * spread + rng.normal() * 0.8
        x1, y1 = x0 + math.sin(a) * ln, by - math.cos(a) * ln
        xm, ym = x0 + math.sin(a * 0.4) * ln * 0.5, by - ln * 0.5
        m, info = art.polyline([(x0, by), (xm, ym), (x1, y1)], 0.55, 0.45)
        art.put(m, "stem", 0.5 + 0.2 * rng.random())
        if leaves != "none":
            k = max(2, int(ln / 4.6))
            for j in range(k):
                f = leaf_from + (leaf_to - leaf_from) * (j + rng.random() * 0.5) / k
                px = x0 + (xm - x0) * min(1, f * 2) if f < 0.5 else xm + (x1 - xm) * (f - 0.5) * 2
                py = by + (ym - by) * min(1, f * 2) if f < 0.5 else ym + (y1 - ym) * (f - 0.5) * 2
                sides = (-1, 1) if leaves == "pair" else ((-1,) if j % 2 else (1,))
                for sd in sides:
                    l2 = leaf_len * (1.1 - 0.5 * f) * rng.uniform(0.8, 1.1)
                    up = 0.9 if leaves == "blade" else 0.45
                    m, info = art.capsule(px, py, px + sd * l2 * (1 - up * 0.5), py - l2 * up, 0.6, 0.35)
                    art.put(m, "leaf", 0.35 + 0.4 * (0.5 - 0.5 * sd) + 0.2 * rng.random())
        tops.append((x1, y1, a))
    if not bloom:
        return art
    for x1, y1, a in tops:
        for h in range(heads_per):
            hx, hy = x1 + (rng.normal() * size * 0.9 if h else 0), y1 + (h * size * 0.9 if h else 0)
            if hang:
                # a nodding flower: hangs from the bent tip of the stem
                m, info = art.capsule(hx, hy, hx + 1.4, hy + 0.6, 0.5, 0.45)
                art.put(m, "stem", 0.5)
                hx, hy = hx + 1.6, hy + 1.6
            if head == "spike":
                _spike(art, hx, hy - size * 0.5, size * 3.2, size * 0.75, "flower", rng, tip="center" if center else "")
            elif head == "umbel":
                for _ in range(int(size * 7)):
                    ox, oy = rng.normal() * size * 0.9, rng.normal() * size * 0.3
                    art.put(art.ellipse(hx + ox, hy + oy, 0.9, 0.7), "flower", 0.6 + 0.4 * rng.random() - 0.15 * (oy > 0))
            elif head == "daisy":
                art.put(art.ellipse(hx, hy, size, size * 0.8), "flower", 0.55 + 0.4 * rng.random())
                # the petals' gaps and the eye
                for k in range(6):
                    ang = k / 6 * 6.283 + rng.random()
                    for r in (0.55, 0.75, 0.95):
                        px = int((hx + math.cos(ang) * size * r) * S)
                        py = int((hy + math.sin(ang) * size * r * 0.8) * S)
                        if art.inside(px, py) and art.mat[py, px] == art.m("flower"):
                            art.val[py, px] -= 0.3
                if center:
                    art.put(art.ellipse(hx, hy, max(0.6, size * 0.4), max(0.6, size * 0.35)), "center", 0.7)
            elif head == "plume":
                m, _nx, _ny = art.blob(hx, hy - size * 0.6, size, 9, 0.6, int(rng.integers(1 << 30)), 1.5)
                art.put(m, "flower", 0.5 + 0.4 * rng.random((H * S, W * S)).astype(np.float32))
            else:  # ball / bell
                art.put(art.ellipse(hx, hy, size * 0.75, size * 0.8), "flower", 0.6 + 0.35 * rng.random())
                if center:
                    art.put(art.ellipse(hx, hy + size * 0.5, 0.6, 0.6), "center", 0.7)
    return art


def snow_plant(W, H, variant, season):
    """Sarcodes sanguinea: a fat, scarlet, leafless spike pushing up through
    the duff under the firs as the snow goes. It has no green in it at all."""
    if season in ("fall", "winter"):
        return None
    art = Art(W, H, B.ramps(flower="snowp"), 5111)
    rng = np.random.default_rng(5111)
    by = H - 2.0
    for dx, ht in ((-2.5, 0.55), (2.0, 0.95), (5.0, 0.4)) if W >= 14 else ((0, 0.9),):
        x = W / 2.0 + dx - 1
        top = by - (H - 4) * ht
        m, info = art.capsule(x, by, x, top + 1.5, 1.7, 1.2)
        art.put(m, "flower", 0.25 + 0.7 * Art.diffuse(info[1], np.zeros_like(info[1])))
        # the bells in their bracts: light and dark going up the spike
        yy = top + 2
        while yy < by - 1:
            art.shade(m & (np.abs(art.Y + 0.5 - yy) < 0.5), -0.25)
            yy += 2.0
    return art


def shooting_star(W, H, variant, season):
    """Primula jeffreyi: swept-back magenta petals over a dark beak, nodding
    by the dozen in wet meadows as they come out from under the snow."""
    if season in ("fall", "winter"):
        return None
    return herb(W, H, 5211, stems=7, height=(0.5, 0.95), fan=0.4, spread=0.6, tuft=6, leaves="none", basal=5, basal_len=5,
                head="ball", flower="f_pink", size=1.4, center="f_dark", hang=True)


def milkweed(W, H, variant, season):
    """Asclepias speciosa in the Valley's meadows: broad grey-green leaves in
    pairs, balls of dusty-pink stars; the monarchs' plant. Yellow, with fat
    pods splitting into silk, in fall."""
    if season in ("winter", "spring"):
        return None
    if season == "fall":
        return herb(W, H, 5311, stems=5, height=(0.6, 0.95), fan=0.3, spread=0.5, tuft=5, leaf="herb_dry", leaves="pair", leaf_len=4.5,
                    head="ball", flower="fluff", size=2.0, center="pod", stem="stem_red")
    return herb(W, H, 5311, stems=5, height=(0.6, 0.95), fan=0.3, spread=0.5, tuft=5, leaf="herb_grey", leaves="pair", leaf_len=3.6, head="umbel",
                flower="f_pink", size=2.4)


def cow_parsnip(W, H, variant, season):
    """Heracleum maximum: head-high in wet ground, leaves like a maple's the
    size of a dinner plate, flat white umbels a hand across."""
    if season == "winter":
        return None
    if season == "fall":
        return herb(W, H, 5411, stems=4, height=(0.65, 0.98), fan=0.3, spread=0.5, stem="twig", leaf="herb_dry", leaves="alt", leaf_len=5.0,
                    head="umbel", flower="herb_dry", size=3.0, basal=4, basal_len=8, basal_w=2.0)
    return herb(W, H, 5411, stems=4, height=(0.65, 0.98), fan=0.3, spread=0.5, leaves="alt", leaf_len=5.5, head="umbel", flower="f_white",
                size=3.4, basal=5, basal_len=9, basal_w=2.4, bloom=season == "summer")


def goldenrod(W, H, variant, season):
    """Solidago elongata: wands of gold in the meadows from August until
    the frost."""
    if season in ("winter", "spring"):
        return None
    return herb(W, H, 5511, stems=8, height=(0.55, 0.95), fan=0.35, spread=0.5, tuft=5, leaves="blade", leaf_len=3.0, head="plume", flower="f_yellow",
                size=2.2)


def mules_ears(W, H, variant, season):
    """Wyethia mollis: big, felted, grey-green leaves standing on end and
    yellow sunflowers among them; the dry leaves rattle all fall."""
    if season == "winter":
        return None
    if season == "fall":
        return herb(W, H, 5611, stems=2, height=(0.5, 0.7), fan=0.4, leaf="herb_dry", stem="twig", leaves="none", basal=8,
                    basal_len=11, basal_w=2.4, bloom=False)
    return herb(W, H, 5611, stems=3, height=(0.6, 0.9), fan=0.4, leaf="herb_grey", leaves="none", basal=8, basal_len=11,
                basal_w=2.4, head="daisy", flower="f_yellow", size=2.6, center="f_orange")


def monkeyflower(W, H, variant, season):
    """Erythranthe guttata: yellow, red-spotted, wherever water seeps."""
    if season in ("fall", "winter"):
        return None
    return herb(W, H, 5711, stems=6, height=(0.45, 0.9), fan=0.55, leaves="pair", leaf_len=2.6, head="ball", flower="f_yellow",
                size=1.6, center="f_red")


def leopard_lily(W, H, variant, season):
    """Lilium pardalinum by the streams: orange turk's-caps spotted maroon,
    nodding from stems taller than a child."""
    if season != "summer":
        return None
    return herb(W, H, 5811, stems=4, height=(0.7, 0.98), fan=0.2, spread=0.4, tuft=5, leaves="pair", leaf_len=3.6, head="ball", flower="f_orange",
                size=2.1, center="f_dark", hang=True, heads_per=2)


def fireweed(W, H, variant, season):
    """Chamaenerion angustifolium: tall magenta spires where fire or
    avalanche has opened the forest; red leaves and silk in fall."""
    if season in ("winter", "spring"):
        return None
    if season == "fall":
        return herb(W, H, 5911, stems=7, height=(0.55, 0.98), fan=0.25, spread=0.5, tuft=5, leaf="f_red", stem="stem_red", leaves="blade",
                    leaf_len=3.2, head="spike", flower="fluff", size=1.5)
    return herb(W, H, 5911, stems=7, height=(0.55, 0.98), fan=0.25, spread=0.5, tuft=5, stem="stem_red", leaves="blade", leaf_len=3.2, head="spike",
                flower="f_magenta", size=1.7, center="f_pink")


def elephant_heads(W, H, variant, season):
    """Pedicularis groenlandica: a spike of little pink elephants, trunks and
    all, in the wettest of the high meadows."""
    if season != "summer":
        return None
    return herb(W, H, 6011, stems=6, height=(0.5, 0.95), fan=0.3, spread=0.6, leaves="none", basal=7, basal_len=4,
                head="spike", flower="f_pink", size=1.2, center="f_magenta")


def aster(W, H, variant, season):
    """The lavender daisies of late summer: wandering daisy in the high
    meadows, asters on the Valley floor."""
    if season in ("winter", "spring"):
        return None
    return herb(W, H, 6111, stems=6, height=(0.5, 0.95), fan=0.5, leaves="blade", leaf_len=2.6, head="daisy", flower="f_purple",
                size=1.9, center="f_yellow")


def columbine(W, H, variant, season):
    """Aquilegia formosa: red and yellow lanterns nodding in the shade by
    water, worked by hummingbirds."""
    if season in ("fall", "winter"):
        return None
    return herb(W, H, 6211, stems=6, height=(0.5, 0.95), fan=0.45, spread=0.55, leaves="none", basal=8, basal_len=6, basal_w=1.8,
                head="ball", flower="f_red", size=1.6, center="f_yellow", hang=True)


def camas(W, H, variant, season):
    """Camassia quamash: for two weeks in spring it turns Wawona's meadow
    into a blue lake."""
    if season != "spring":
        return None
    return herb(W, H, 6311, stems=4, height=(0.6, 0.95), fan=0.2, leaves="none", basal=6, basal_len=8, basal_w=0.8,
                head="spike", flower="f_blue", size=1.5, center="f_purple")


def poppy(W, H, variant, season):
    """Eschscholzia californica: sheets of orange on the Merced canyon's
    slopes in March and April."""
    if season != "spring":
        return None
    return herb(W, H, 6411, stems=6, height=(0.5, 0.92), fan=0.6, leaf="herb_grey", leaves="alt", leaf_len=2.2, basal=5,
                basal_len=5, head="ball", flower="f_orange", size=1.8, center="f_yellow")


def alpine_gold(W, H, variant, season):
    """Hulsea algida: woolly yellow daisies among the rocks above timberline."""
    if season != "summer":
        return None
    return herb(W, H, 6511, stems=4, height=(0.45, 0.9), fan=0.45, leaf="herb_grey", leaves="none", basal=8, basal_len=5,
                basal_w=1.3, head="daisy", flower="f_yellow", size=2.0, center="f_orange")


def lupine_high(W, H, variant, season):
    """Brewer's lupine: a silver mat with stubby blue-and-white spikes on the
    sandy flats of the high country."""
    if season == "winter":
        return None
    art = mat(W, H, 6611, "herb_grey", height=0.5 if season == "summer" else 0.8, n=26, r=(1.2, 1.8), spikes=9, spike=0.6,
              extra={"f_blue": "f_blue", "f_white": "f_white"})
    if season == "summer":
        rng = np.random.default_rng(6612)
        for i in range(5):
            x = W * (0.2 + 0.6 * (i + 0.5) / 5)
            col = np.where(art.mat[:, int(x * S)] >= 0)[0]
            if col.size:
                _spike(art, x, col.min() / S - 3 - i % 2, 5, 0.8, "f_blue", rng, tip="f_white")
    return art


# name -> (size, painter, the season its base sprite shows, seasons with their own drawing)
PLANTS = {
    "plant_greenleaf_manzanita_a": ((76, 60), lambda w, h, s: greenleaf_manzanita(w, h, "a", s), "summer", ("spring",)),
    "plant_greenleaf_manzanita_b": ((60, 48), lambda w, h, s: greenleaf_manzanita(w, h, "b", s), "summer", ("spring",)),
    "plant_whiteleaf_manzanita": ((84, 72), lambda w, h, s: whiteleaf_manzanita(w, h, "a", s), "summer", ("spring",)),
    "plant_huckleberry_oak_a": ((88, 52), lambda w, h, s: huckleberry_oak(w, h, "a", s), "summer", ()),
    "plant_huckleberry_oak_b": ((64, 44), lambda w, h, s: huckleberry_oak(w, h, "b", s), "summer", ()),
    "plant_chinquapin": ((72, 48), lambda w, h, s: chinquapin(w, h, "a", s), "summer", ()),
    "plant_whitethorn": ((72, 44), lambda w, h, s: whitethorn(w, h, "a", s), "summer", ("spring",)),
    "plant_deerbrush": ((76, 76), lambda w, h, s: deerbrush(w, h, "a", s), "summer", ("spring", "fall", "winter")),
    "plant_azalea_a": ((72, 60), lambda w, h, s: azalea(w, h, "a", s), "summer", ("spring", "fall", "winter")),
    "plant_azalea_b": ((56, 48), lambda w, h, s: azalea(w, h, "b", s), "summer", ("spring", "fall", "winter")),
    "plant_sagebrush": ((56, 40), lambda w, h, s: sagebrush(w, h, "a", s), "summer", ()),
    "plant_bush_lupine": ((64, 60), lambda w, h, s: bush_lupine(w, h, "a", s), "summer", ("spring",)),
    "plant_pinemat_a": ((76, 28), lambda w, h, s: pinemat(w, h, "a", s), "summer", ("spring",)),
    "plant_pinemat_b": ((52, 24), lambda w, h, s: pinemat(w, h, "b", s), "summer", ("spring",)),
    "plant_mountain_misery_a": ((72, 24), lambda w, h, s: mountain_misery(w, h, "a", s), "summer", ("spring",)),
    "plant_mountain_misery_b": ((52, 20), lambda w, h, s: mountain_misery(w, h, "b", s), "summer", ("spring",)),
    "plant_red_heather": ((56, 28), lambda w, h, s: red_heather(w, h, "a", s), "summer", ("fall",)),
    "plant_bilberry": ((60, 20), lambda w, h, s: bilberry(w, h, "a", s), "summer", ("fall",)),
    "plant_cushion_a": ((48, 20), lambda w, h, s: cushion(w, h, "a", s), "summer", ("fall",)),
    "plant_cushion_b": ((40, 20), lambda w, h, s: cushion(w, h, "b", s), "summer", ("fall",)),
    "plant_mountain_pride": ((52, 32), lambda w, h, s: mountain_pride(w, h, "a", s), "summer", ("fall",)),
    "plant_sedge": ((48, 32), lambda w, h, s: sedge(w, h, "a", s), "summer", ("fall", "winter")),
    "plant_lupine_high": ((56, 32), lambda w, h, s: lupine_high(w, h, "a", s), "summer", ("fall",)),
    "plant_snow_plant": ((32, 36), lambda w, h, s: snow_plant(w, h, "a", s), "summer", ()),
    "plant_shooting_star": ((44, 44), lambda w, h, s: shooting_star(w, h, "a", s), "summer", ()),
    "plant_milkweed": ((48, 64), lambda w, h, s: milkweed(w, h, "a", s), "summer", ("fall",)),
    "plant_cow_parsnip": ((64, 76), lambda w, h, s: cow_parsnip(w, h, "a", s), "summer", ("spring", "fall")),
    "plant_goldenrod": ((48, 60), lambda w, h, s: goldenrod(w, h, "a", s), "summer", ()),
    "plant_mules_ears": ((64, 48), lambda w, h, s: mules_ears(w, h, "a", s), "summer", ("fall",)),
    "plant_monkeyflower": ((44, 36), lambda w, h, s: monkeyflower(w, h, "a", s), "summer", ()),
    "plant_leopard_lily": ((44, 76), lambda w, h, s: leopard_lily(w, h, "a", s), "summer", ()),
    "plant_fireweed": ((40, 72), lambda w, h, s: fireweed(w, h, "a", s), "summer", ("fall",)),
    "plant_elephant_heads": ((40, 52), lambda w, h, s: elephant_heads(w, h, "a", s), "summer", ()),
    "plant_aster": ((48, 40), lambda w, h, s: aster(w, h, "a", s), "summer", ()),
    "plant_columbine": ((44, 56), lambda w, h, s: columbine(w, h, "a", s), "summer", ()),
    "plant_camas": ((36, 48), lambda w, h, s: camas(w, h, "a", s), "spring", ()),
    "plant_poppy": ((44, 32), lambda w, h, s: poppy(w, h, "a", s), "spring", ()),
    "plant_alpine_gold": ((40, 32), lambda w, h, s: alpine_gold(w, h, "a", s), "summer", ()),
}

SEASONS = ("spring", "summer", "fall", "winter")


def hidden() -> dict[str, list[int]]:
    """For SeasonalDressing.HIDDEN: the seasons each plant isn't there in."""
    out = {}
    for name, (size, painter, _base, _extra) in PLANTS.items():
        gone = [i for i, s in enumerate(SEASONS) if painter(size[0] // 2, size[1] // 2, s) is None]
        if gone:
            out[name] = gone
    return out
