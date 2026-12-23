#!/usr/bin/env python3
"""Boulders and rocks at full 32 px size: one picture pixel is one game pixel.

Each rock is painted inside the outline it already had (so it stands and
blocks where it did), with the old 2 px stair steps rounded off: flat faces
with straight ridges, lit from the upper left, a bright arris where a face
turns from the sun, cracks, lichen, grain, and a dark foot. Mossy rocks
carry moss on the faces that look up; river rocks go dark and wet low down
with foam round their feet; the Columbia Boulder keeps its chalk lightning
bolt, Lamon's mortar slab its grinding holes and pestle, and Crow's overhang
its bedroll, candle lantern and prayer flags.

The outlines are read from git at BASE, so a rerun gives the same pictures.

    python3 tools/art32/rocks32.py [--out DIR] [name ...]

Then tools/normals/normals.py on the pictures that have normals, and
godot --headless --path . --import. Needs Pillow, numpy and scipy.
"""
from __future__ import annotations

import io
import os
import subprocess
import sys
import zlib

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(HERE, "walls32"))
from calm import PINE, ROCK, hexes, tidy  # noqa: E402

BASE = "5451641b"
S = "assets/sprites/"
ROCKS = {  # name -> (file, kind)
    **{f"rock_granite_{v}": (f"ahwahnee/rock_granite_{v}.png", "granite") for v in "abcd"},
    **{f"rock_mossy_{v}": (f"ahwahnee/rock_mossy_{v}.png", "mossy") for v in "ab"},
    **{f"rock_river_{v}": (f"ahwahnee/rock_river_{v}.png", "river") for v in "abc"},
    **{f"river_boulder_{v}": (f"el_portal/river_boulder_{v}.png", "river") for v in "abc"},
    "camp4_boulder": ("buildings/camp4_boulder.png", "mossy"),
    "columbia_boulder": ("buildings/camp4_columbia_boulder.png", "columbia"),
    "overhanging_rock": ("glacier/overhanging_rock.png", "granite"),
    "indian_rock_arch": ("north_rim/indian_rock_arch.png", "granite"),
    "wild_slab_a": ("clutter/wild_slab_a.png", "slab"),
    "wild_slab_b": ("clutter/wild_slab_b.png", "slab"),
    "mortar_slab": ("lamon/mortar_slab.png", "mortar"),
    "tally_rock": ("cave/dressing/tally_rock.png", "tally"),
    "arch_rock": ("el_portal/arch_rock.png", "arch"),
    "cave_mouth": ("cave/cave_mouth.png", "cave"),
    "cave_mouth_sealed": ("cave/cave_mouth_sealed.png", "sealed"),
    "crow_cairn": ("buildings/crow_cairn.png", "cairn"),
    "crow_overhang": ("buildings/crow_overhang.png", "overhang"),
}
GRANITE = hexes(ROCK["granite"])  # 0 deepest .. 8 brightest
TAWNY = hexes(ROCK["tawny"])
MOSS = hexes(PINE + ["9cc45e"])
FOAM = hexes(["7fbfc9", "b7e3e0", "eef8f6"])
CHALK = hexes(["c9c6bd", "ebe8dc", "fbf8ee"])
LIGHT = np.array([-0.6, -0.62, 0.5])
LIGHT /= np.linalg.norm(LIGHT)


def original(rel: str) -> np.ndarray:
    data = subprocess.check_output(["git", "show", f"{BASE}:{S}{rel}"], cwd=ROOT)
    return np.array(Image.open(io.BytesIO(data)).convert("RGBA"))


def is_foam(a: np.ndarray) -> np.ndarray:
    r, g, b = (a[..., i].astype(int) for i in range(3))
    return (a[..., 3] > 0) & (g > r + 20) & (b > r + 20) & (g > 150)


def smooth(mask: np.ndarray) -> np.ndarray:
    """The outline with its 2 px stair steps rounded to 1 px ones."""
    f = ndi.gaussian_filter(np.pad(mask, 4).astype(np.float32), 0.9)[4:-4, 4:-4]
    out = f > 0.5
    out[-1] = mask[-1]
    return out


def faces(mask: np.ndarray, rng: np.random.Generator, size: float):
    """Splits the rock into flat faces; (face of each pixel, tone of each face)."""
    h, w = mask.shape
    ys, xs = np.nonzero(mask)
    n = max(4, int(mask.sum() / (size * size)))
    # spread the face centres out
    pts = [(ys[0], xs[0])]
    cand = np.stack([ys, xs], axis=1)
    cand = cand[rng.choice(len(cand), min(len(cand), 1200), replace=False)]
    d = np.full(len(cand), 1e18)
    while len(pts) < n:
        p = np.array(pts[-1])
        d = np.minimum(d, (((cand - p) * (1.25, 1.0)) ** 2).sum(axis=1))
        pts.append(tuple(cand[int(np.argmax(d * rng.uniform(0.6, 1.0, len(d))))]))
    pts = np.array(pts, np.float32)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    weight = rng.uniform(-0.3, 0.3, len(pts)) * size * size
    dist = ((yy[..., None] - pts[:, 0]) * 1.25) ** 2 + (xx[..., None] - pts[:, 1]) ** 2 + weight
    face = np.argmin(dist, axis=-1)
    # the whole rock's bulge gives each face its lean
    cy, cx = ys.mean(), xs.mean()
    ry, rx = max(np.ptp(ys) / 2.0, 1.0), max(np.ptp(xs) / 2.0, 1.0)
    tone = np.zeros(len(pts))
    for i, (py, px) in enumerate(pts):
        nrm = np.array([(px - cx) / rx * 1.1, (py - cy) / ry * 1.1, 0.7])
        nrm[:2] += rng.normal(0, 0.16, 2)
        lam = float(nrm @ LIGHT / np.linalg.norm(nrm))
        tone[i] = np.clip(np.round(4.2 + lam * 3.6), 2, 7)
    return face, tone


def shifted(a: np.ndarray, dy: int, dx: int, fill) -> np.ndarray:
    out = np.full_like(a, fill)
    h, w = a.shape
    out[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return out


def line(mask_shape, pts) -> np.ndarray:
    im = Image.new("1", (mask_shape[1], mask_shape[0]), 0)
    ImageDraw.Draw(im).line([(int(x), int(y)) for x, y in pts], fill=1)
    return np.array(im)


def stone(mask: np.ndarray, rng: np.random.Generator, size: float, cracks: int = -1) -> np.ndarray:
    """Tone (0..8) of every pixel of a faceted granite mass."""
    h, w = mask.shape
    face, ftone = faces(mask, rng, size)
    lv = ftone[face].astype(int)
    lv[~mask] = -1
    # ridges between faces: the lit face keeps a bright arris, the shaded a seam
    for dy, dx in ((1, 0), (0, 1)):
        other = shifted(face, dy, dx, -1)  # the face above / to the left
        ol = shifted(lv, dy, dx, -1)
        edge = mask & (ol >= 0) & (other != face)
        lit = edge & (lv > ol)
        lv[lit] = np.minimum(lv[lit] + 1, 8)
        dark = edge & (lv < ol - 1)
        lv[dark] = np.maximum(lv[dark] - 1, 1)
    # low on the rock the light falls away
    ys, xs = np.nonzero(mask)
    top, bot = ys.min(), ys.max()
    rows = np.arange(h)[:, None]
    wob = ndi.gaussian_filter(rng.random((h, w)), 3.0)
    wob = (wob - wob.mean()) / (wob.std() + 1e-6)
    low = mask & (rows + wob * 3.0 > bot - (bot - top) * 0.22)
    lv[low] -= 1
    # weathering: broad soft patches a step up or down
    lv[mask & (wob > 1.25)] += 1
    lv[mask & (wob < -1.35)] -= 1
    # grain: short flecks, a step off their ground
    grain = rng.random((h, w))
    for lo, d in ((0.012, -1), (0.022, 1)):
        g = mask & (grain > lo - 0.012) & (grain < lo)
        g |= shifted(g, 0, 1, False) & mask
        lv[g] += d
    # cracks run down and away from the light, lit on their lower lip
    n = int(mask.sum() / 2200) + 1 if cracks < 0 else cracks
    pts = np.argwhere(mask)
    for _ in range(n):
        y, x = pts[rng.integers(len(pts))].astype(float)
        ang = rng.uniform(0.7, 2.1)
        path = [(x, y)]
        for _ in range(int(rng.integers(3, 7))):
            ang += rng.normal(0, 0.45)
            step = rng.uniform(3, max(4.0, (bot - top) / 8.0))
            x, y = x + np.cos(ang) * step, y + np.sin(ang) * step
            path.append((x, y))
        c = line(mask.shape, path) & mask
        lip = shifted(c, 0, 1, False) & mask & ~c
        lv[lip] += 1
        lv[c] -= 3
    lv = np.where(mask, np.clip(lv, 1, 8), -1)
    # outline: soft on the sunny side, deep below and to the right
    up, down = shifted(mask, 1, 0, False), shifted(mask, -1, 0, False)
    left, right = shifted(mask, 0, 1, False), shifted(mask, 0, -1, False)
    near = mask & (~up | ~left)
    inner = mask & ~near & (~shifted(mask, 2, 0, False) | ~shifted(mask, 0, 2, False))
    lv[inner] = np.minimum(lv[inner] + 1, 8)
    lv[near] = 2
    lv[mask & (~down | ~right)] = 0
    return lv


def paint_moss(rgb, mask, rng, deep: float) -> None:
    h, w = mask.shape
    cols = np.where(mask.any(axis=0))[0]
    top = np.full(w, h)
    top[cols] = mask[:, cols].argmax(axis=0)
    tall = max(np.ptp(np.nonzero(mask)[0]), 1)
    noise = ndi.gaussian_filter(rng.random((h, w)), 2.5)
    noise = (noise - noise.mean()) / (noise.std() + 1e-6)
    fine = ndi.gaussian_filter(rng.random((h, w)), 1.0)
    fine = (fine - fine.mean()) / (fine.std() + 1e-6)
    depth = np.arange(h)[:, None] - top[None, :]
    moss = mask & (depth + noise * tall * 0.10 + fine * 2.0 < tall * deep)
    rock_rows = np.nonzero(mask)[0]
    moss &= np.arange(h)[:, None] + noise * 3 + fine * 2 < rock_rows.min() + tall * 0.52
    moss = tidy(moss, 10) & mask
    xx = np.arange(w)[None, :] / max(w, 1)
    t = 3.6 - xx * 2.2 - depth / (tall * deep + 1) * 0.8 + noise * 0.55 + (fine > 0.9) - (fine < -1.0)
    lv = np.clip(np.round(t), 1, 5).astype(int)
    lv[moss & ~shifted(moss, 1, 0, False)] += 1
    rim = moss & ~shifted(moss, -1, 0, False)
    lv[rim] = 1
    rgb[moss] = MOSS[np.clip(lv, 0, len(MOSS) - 1)][moss]
    # the shadow the moss's lip throws on the rock
    shade = mask & ~moss & shifted(moss, 1, 0, False)
    rgb[shade] = GRANITE[2]
    edge = moss & (~shifted(mask, 1, 0, False) | ~shifted(mask, 0, 1, False) | ~shifted(mask, 0, -1, False))
    rgb[edge] = MOSS[0]


def lichen(rgb, mask, lv, rng, n: int) -> None:
    pts = np.argwhere(mask & (lv >= 4))
    h, w = mask.shape
    for _ in range(n):
        if not len(pts):
            return
        y, x = pts[rng.integers(len(pts))]
        col = TAWNY[5 + int(rng.integers(3))] if rng.random() < 0.7 else MOSS[5]
        for _ in range(int(rng.integers(4, 11))):
            yy, xx = y + int(rng.normal(0, 1.4)), x + int(rng.normal(0, 2.2))
            if 0 <= yy < h and 0 <= xx < w and mask[yy, xx] and lv[yy, xx] >= 3:
                rgb[yy, xx] = col


def foam(rgb, alpha, mask, src, rng) -> None:
    """A wet dark foot and broken white water, where the old foam lay."""
    h, w = mask.shape
    old = is_foam(src)
    if not old.any():
        return
    ys, xs = np.nonzero(old)
    wet = mask & (np.arange(h)[:, None] > ys.min() - 7)
    for i in range(1, 9):
        src_c = (rgb == GRANITE[i]).all(axis=-1) & wet
        rgb[src_c] = GRANITE[max(i - 2, 1)]
    across = np.where(mask.any(axis=0))[0]
    for x in range(max(across.min() - 3, 0), min(across.max() + 4, w)):
        col = np.where(mask[:, x])[0]
        base = min(col.max() + 1 if len(col) else int(ys.max()), h - 1)
        base = max(base, int(ys.min()))
        wave = int(round(np.sin(x * 0.33 + w) * 1.0 + np.sin(x * 0.11)))
        for dy, c, share in ((0, 2, 0.95), (1, 1, 0.9), (2, 0, 0.65), (4, 0, 0.35)):
            y = base + wave + dy - 1
            if 0 <= y < h and (np.sin(x * (0.9 + dy * 0.13) + dy * 2.0) * 0.5 + 0.5) < share:
                rgb[y, x] = FOAM[c]
                alpha[y, x] = 255


def bolt(rgb, mask, rng) -> None:
    """Midnight Lightning: the chalk bolt, rubbed on by hand."""
    h, w = mask.shape
    im = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(im)
    pts = [(100, 74), (116, 76), (101, 104), (113, 106), (79, 148), (91, 115), (80, 112)]
    d.polygon(pts, fill=2)
    d.line(pts + [pts[0]], fill=1)
    a = np.array(im)
    body = (a > 0) & mask
    rgb[body] = CHALK[1]
    rgb[body & ~shifted(body, 1, 1, False)] = CHALK[2]
    rgb[body & ~shifted(body, -1, -1, False)] = CHALK[0]
    dust = mask & ndi.binary_dilation(body, iterations=4) & ~body & (rng.random((h, w)) < 0.07)
    rgb[dust] = CHALK[0]


def poly(shape, pts) -> np.ndarray:
    im = Image.new("1", (shape[1], shape[0]), 0)
    ImageDraw.Draw(im).polygon(pts, fill=1)
    return np.array(im)


def block(rgb, alpha, mask, rng, size: float, cracks: int = -1, tint: int = 0) -> None:
    lv = stone(mask, rng, size, cracks)
    rgb[mask] = GRANITE[np.clip(lv + tint, 0, 8)][mask]
    alpha[mask] = 255


def arch(src, rng) -> np.ndarray:
    """Arch Rock: two fallen boulders leaning together over the road."""
    h, w = src.shape[:2]
    mask = smooth(src[..., 3] > 127)
    gap = poly(mask.shape, [(168, 101), (178, 99), (190, 122), (200, 158), (214, 205), (218, h), (126, h), (132, 196), (146, 144), (158, 116)])
    rgb = np.zeros((h, w, 3), np.uint8)
    alpha = np.zeros((h, w), np.uint8)
    seam = poly(mask.shape, [(0, 0), (188, 0), (176, 46), (184, 72), (172, 100), (172, h), (0, h)])
    left, right = mask & seam & ~gap, mask & ~seam & ~gap
    block(rgb, alpha, left, rng, 34.0, 5)
    block(rgb, alpha, right, rng, 30.0, 4, -1)
    lichen(rgb, left | right, np.where((rgb == GRANITE[5]).all(-1) | (rgb == GRANITE[6]).all(-1) | (rgb == GRANITE[7]).all(-1), 5, 0), rng, 16)
    # through the gap: the shaded underside, then the canyon and road beyond
    gap &= mask
    yy, xx = np.mgrid[0:h, 0:w]
    ridge = 150 + ndi.gaussian_filter1d(rng.normal(0, 40, w), 4)
    road = 206
    rgb[gap] = GRANITE[5]
    rgb[gap & (xx > 176)] = GRANITE[3]
    woods = gap & (yy > ridge[None, :])
    rgb[woods] = MOSS[1]
    for _ in range(110):
        x, y = int(rng.integers(128, 218)), int(rng.integers(150, road))
        crown = poly(mask.shape, [(x, y - 12), (x - 4, y), (x + 4, y)])
        rgb[crown & woods] = MOSS[2 + int(rng.integers(2))]
        rgb[crown & (xx < x) & woods] = MOSS[3]
    tarmac = gap & (yy >= road)
    rgb[tarmac] = GRANITE[3]
    rgb[tarmac & (yy < road + 3)] = TAWNY[4]
    for dx in (-3, 2):
        rgb[tarmac & (yy >= road + 3) & (np.abs(xx - 172 - dx) < 1)] = (226, 178, 66)
    shade = gap & ~shifted(gap, 9, 0, False)
    rgb[shade] = GRANITE[1]
    rgb[gap & ~(shifted(gap, 0, 3, False) & shifted(gap, 3, 0, False))] = GRANITE[0]
    alpha[gap] = 255
    return np.dstack([rgb, alpha])


def cave(src, rng, sealed: bool) -> np.ndarray:
    """The rock face behind the Ahwahnee: a lintel slab over a black cleft."""
    h, w = src.shape[:2]
    mask = smooth(src[..., 3] > 127)
    rgb = np.zeros((h, w, 3), np.uint8)
    alpha = np.zeros((h, w), np.uint8)
    block(rgb, alpha, mask, rng, 19.0, 3, -2)
    cleft = poly(mask.shape, [(35, 20), (45, 20), (49, 34), (55, 50), (62, h), (20, h), (26, 52), (31, 34)]) & mask
    rgb[cleft] = (20, 20, 33)
    rgb[cleft & ~shifted(cleft, 0, 2, False)] = GRANITE[0]
    rgb[mask & ~cleft & shifted(cleft, 0, -1, False)] = GRANITE[5]
    lintel = poly(mask.shape, [(14, 9), (62, 7), (68, 12), (66, 20), (16, 21), (12, 15)]) & mask
    block(rgb, alpha, lintel, rng, 22.0, 1)
    rgb[mask & ~lintel & shifted(lintel, 2, 0, False)] = GRANITE[0]
    if sealed:
        for y, x, r in ((64, 27, 8), (64, 42, 9), (64, 56, 7), (55, 33, 8), (55, 48, 8), (46, 40, 8), (45, 29, 6),
                        (45, 51, 5), (37, 36, 6), (37, 46, 6), (29, 40, 6)):
            yy, xx = np.mgrid[0:h, 0:w]
            rock = (((xx - x) / r) ** 2 + ((yy - y) / (r * 0.75)) ** 2 <= 1) & mask
            block(rgb, alpha, rock, rng, r, 0, -1)
    # ferns at the sill and moss along the top
    for bx, by in ((9, 66), (13, 67), (68, 66), (64, 67)):
        for dx, dy in ((-7, -6), (-3, -10), (2, -9), (6, -5)):
            fr = line(mask.shape, [(bx, by), (bx + dx // 2, by + dy), (bx + dx, by + dy + 2)]) & mask
            rgb[fr] = MOSS[3 + (dx < 0)]
    top = mask & ~shifted(mask, 4, 0, False) & (ndi.gaussian_filter(rng.random((h, w)), 2.0) > 0.51)
    rgb[top] = MOSS[2]
    rgb[top & ~shifted(top, 1, 0, False)] = MOSS[4]
    return np.dstack([rgb, alpha])


DARK = hexes(["12121c", "1a1a28", "242536", "31334a"])  # inside, back to front
WARM = hexes(["3a2a2c", "5c3f34", "8a5f3f"])  # and where the lantern reaches
FLAGS = hexes(["3f7fb0", "ece6d6", "c4492f", "4c9455", "e8b946"])


def overhang(src, rng) -> np.ndarray:
    """Crow's camp: a house-sized block leaning off the wall, undercut into a
    dry shelter with a bed, a rope, a candle lantern and a line of flags."""
    h, w = src.shape[:2]
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    yy, xx = np.mgrid[0:h, 0:w]
    rough = ndi.gaussian_filter(rng.normal(0, 1, (h, w)), 5.0) * 26
    body = poly((h, w), [(5, h), (3, 190), (16, 142), (34, 112), (48, 66), (86, 34), (110, 14), (168, 5), (226, 9),
                         (262, 26), (290, 52), (312, 60), (328, 104), (341, 150), (349, 196), (348, h)])
    near = ndi.distance_transform_edt(body) - ndi.distance_transform_edt(~body)
    body = smooth(near + rough > 1.5)
    body[h - 3:] = body[h - 4]
    rgb = np.zeros((h, w, 3), np.uint8)
    alpha = np.zeros((h, w), np.uint8)
    # two great blocks, split by the seam the shelter opened along
    seam = body & (xx > 236 + (yy - 20) * 0.16 + ndi.gaussian_filter1d(rng.normal(0, 14, h), 5)[:, None])
    block(rgb, alpha, body & ~seam, rng, 40.0, 5)
    block(rgb, alpha, seam, rng, 32.0, 3, -1)
    lv = np.full((h, w), 0)
    for i, c in enumerate(GRANITE):
        lv[(rgb == c).all(-1) & body] = i
    lichen(rgb, body, lv, rng, 26)
    paint_moss(rgb, body, rng, 0.11)
    # the undercut, its floor and the underside of the roof
    hole = poly((h, w), [(56, h), (60, 202), (72, 180), (98, 163), (140, 153), (176, 149), (214, 152), (252, 163),
                         (280, 181), (291, 203), (294, h)])
    deep = ndi.distance_transform_edt(hole) - ndi.distance_transform_edt(~hole) + rough * 0.45
    hole = body & smooth(deep > 1.0) | body & (deep > 1.0) & (yy > h - 6)
    roof = hole.argmax(axis=0) * hole.any(axis=0)
    under = yy - roof[None, :]
    tone = np.clip((under - 10 + rough * 0.8) / 14.0, 0, 1)
    rgb[hole] = DARK[np.clip(np.round(2.2 - tone * 2.4), 0, 2).astype(int)][hole]
    rgb[hole & (under < 9 + rough * 0.4)] = GRANITE[1]
    rgb[hole & (under < 2)] = GRANITE[0]
    rgb[hole & (under > 5 + rough * 0.4) & (under < 8 + rough * 0.4)] = GRANITE[0]
    floor = hole & (yy > 205 + rough * 0.18)
    rgb[floor] = DARK[2]
    rgb[floor & (yy > 212 + rough * 0.18)] = DARK[3]
    # the lantern's light on the rock and the floor, in three flat rings
    lamp = (236, 180)
    far = np.hypot(xx - lamp[0], (yy - lamp[1] - 6) * np.where(yy > lamp[1], 1.5, 1.1)) + rough * 1.5
    far[floor] *= 0.8
    for r, i in ((27, 0), (17, 1), (9, 2)):
        rgb[hole & (far < r)] = WARM[i]
    # the lip catches the sun
    lip = body & ~hole & shifted(hole, -2, 0, False)
    rgb[lip] = GRANITE[7]
    rgb[lip & ~shifted(hole, -1, 0, False)] = GRANITE[6]
    rgb[body & ~hole & (shifted(hole, 0, -1, False) | shifted(hole, 0, 1, False)) & (yy > 186)] = GRANITE[2]
    im = Image.fromarray(np.dstack([rgb, alpha]), "RGBA")
    d = ImageDraw.Draw(im)
    bed(d)
    lantern(d, *lamp)
    flags(d)
    # stones and tufts against its foot
    for x in (10, 22, 41, 53, 300, 317, 331, 343):
        r = int(rng.integers(3, 6))
        d.ellipse([x - r, h - 5 - r // 2, x + r, h - 2 + r // 3], fill=tuple(GRANITE[2]), outline=tuple(GRANITE[0]))
        d.line([(x - r + 2, h - 4 - r // 2), (x + r - 3, h - 4 - r // 2)], fill=tuple(GRANITE[6]))
    for x in (4, 16, 30, 47, 62, 288, 308, 324, 338, 348):
        for k in range(-3, 4):
            lean = k + int(rng.integers(-1, 2))
            d.line([(x + k, h - 1), (x + k + lean // 2, h - 4), (x + k + lean, h - 5 - int(rng.integers(2, 7)))],
                   fill=tuple(MOSS[int(rng.integers(2, 6))]))
    out = np.array(im)
    out[..., 3] = np.where(out[..., 3] > 0, 255, 0)
    return out


def bed(d) -> None:
    """A foam pad and a red bag on it, a stuff sack, a book, a coiled rope."""
    c = lambda t: tuple(int(t[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
    d.polygon([(100, 205), (190, 205), (197, 214), (92, 214)], fill=c("4f6440"), outline=c("22302a"))
    d.line([(101, 206), (189, 206)], fill=c("7c9159"))
    for x in range(106, 194, 6):
        d.line([(x, 208), (x - 2, 213)], fill=c("3c4f36"))
    d.rounded_rectangle([104, 193, 178, 210], 8, fill=c("a5322b"), outline=c("4a1620"))
    d.rounded_rectangle([107, 195, 174, 201], 4, fill=c("cc4a35"))
    d.line([(112, 195), (168, 195)], fill=c("e5744f"))
    for x in range(114, 172, 9):
        d.line([(x, 194), (x - 2, 201), (x - 1, 209)], fill=c("7c2227"))
    d.ellipse([166, 191, 188, 210], fill=c("8a2828"), outline=c("4a1620"))
    d.ellipse([170, 194, 186, 207], fill=c("3b1722"))
    d.rounded_rectangle([172, 196, 185, 206], 4, fill=c("8fa3b5"), outline=c("4d6076"))
    d.line([(174, 197), (182, 197)], fill=c("c3d0d8"))
    d.ellipse([199, 199, 217, 214], fill=c("37678f"), outline=c("1c3450"))
    d.ellipse([202, 200, 210, 206], fill=c("5b93b8"))
    d.line([(206, 199), (204, 194), (209, 195), (208, 199)], fill=c("c9b58a"))
    d.rectangle([222, 209, 235, 213], fill=c("e9e0c6"), outline=c("6d5a45"))
    d.rectangle([222, 207, 235, 209], fill=c("a5322b"))
    # sixty metres of rope, flaked into a coil
    for i, t in enumerate(("1f4f58", "2f7a80", "4fa6a0", "2f7a80")):
        d.ellipse([66 + i * 2, 199 + i, 90 - i * 2, 213 - i], outline=c(t))
    d.line([(72, 200), (70, 206), (72, 212)], fill=c("e2a33c"))
    d.line([(84, 200), (86, 206), (84, 212)], fill=c("e2a33c"))


def lantern(d, x: int, y: int) -> None:
    """Hung from a cam in the roof, its candle lit."""
    d.line([(x, y - 22), (x, y - 5)], fill=(52, 58, 78, 255))
    d.rectangle([x - 2, y - 25, x + 2, y - 21], fill=(150, 156, 168, 255))
    d.rectangle([x - 4, y - 5, x + 4, y - 4], fill=(96, 104, 122, 255))
    d.rectangle([x - 3, y - 3, x + 3, y + 5], fill=(255, 196, 104, 255))
    d.rectangle([x - 1, y - 1, x + 1, y + 4], fill=(255, 240, 190, 255))
    d.rectangle([x - 4, y + 6, x + 4, y + 7], fill=(70, 78, 96, 255))
    for side in (-4, 4):
        d.line([(x + side, y - 3), (x + side, y + 5)], fill=(70, 78, 96, 255))


def flags(d) -> None:
    """Prayer flags sagging along the lip, faded by the sun."""
    n, a, b, sag = 14, (72, 176), (276, 174), 15.0
    line = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t + sag * 4 * t * (1 - t)) for t in np.linspace(0, 1, 60)]
    d.line(line, fill=(196, 172, 128, 255))
    for i in range(n):
        x, y = line[int((i + 0.5) / n * 59)]
        x, y = int(round(x)), int(round(y))
        col = FLAGS[i % 5].astype(int)
        lean = (i * 7) % 3 - 1
        d.polygon([(x - 4, y + 1), (x + 4, y + 1), (x + 4 + lean, y + 10), (x - 4 + lean, y + 10)], fill=tuple(col))
        d.line([(x - 4, y + 1), (x + 4, y + 1)], fill=tuple(np.minimum(col + 26, 255)))
        d.line([(x + 4, y + 2), (x + 4 + lean, y + 10)], fill=tuple((col * 0.72).astype(int)))
        d.line([(x + lean - 4, y + 10), (x + 4 + lean, y + 10)], fill=tuple((col * 0.72).astype(int)))
        d.line([(x - 2, y + 4), (x + 1, y + 4)], fill=tuple((col * 0.82).astype(int)))
        d.line([(x - 1, y + 6), (x + 2, y + 6)], fill=tuple((col * 0.82).astype(int)))


def cairn(src, rng) -> np.ndarray:
    """Flat stones stacked to mark the way."""
    h, w = src.shape[:2]
    rgb = np.zeros((h, w, 3), np.uint8)
    alpha = np.zeros((h, w), np.uint8)
    yy, xx = np.mgrid[0:h, 0:w]
    for cy, cx, rx, ry in ((48, 22, 18, 7), (37, 23, 15, 7), (27, 21, 12, 6), (18, 23, 10, 5), (10, 21, 7, 5)):
        ang = np.arctan2((yy - cy) / ry, (xx - cx) / rx)
        r = np.hypot((xx - cx) / rx, (yy - cy) / ry) * (1 + 0.1 * np.cos(ang * 5 + cy))
        block(rgb, alpha, r <= 1.05, rng, 8.0, 0)
    return np.dstack([rgb, alpha])


def paint(name: str) -> np.ndarray:
    rel, kind = ROCKS[name]
    src = original(rel)
    h, w = src.shape[:2]
    rng = np.random.default_rng(zlib.crc32(name.encode()))
    if kind == "arch":
        return arch(src, rng)
    if kind in ("cave", "sealed"):
        return cave(src, rng, kind == "sealed")
    if kind == "cairn":
        return cairn(src, rng)
    if kind == "overhang":
        return overhang(src, rng)
    solid = src[..., 3] > 127
    if kind == "river":
        rows = np.arange(h)[:, None]
        water = is_foam(src)
        if water.any():
            solid &= rows < np.nonzero(water)[0].min() + 1
    mask = smooth(solid)
    size = float(np.clip(np.sqrt(mask.sum()) / 4.2, 8.0, 34.0))
    if kind in ("slab", "mortar"):
        lv = stone(mask, rng, size * 1.6, cracks=1)
        # a slab lies nearly flat: pale all over, a low lit lip
        flat = mask & (lv >= 2)
        lv[flat] = np.clip(np.round(6.0 + (lv[flat] - 4.5) * 0.4), 4, 8)
        lv[mask & ~shifted(mask, -1, 0, False)] = 2
        lv[mask & ~shifted(mask, -2, 0, False) & shifted(mask, -1, 0, False)] = 3
        lv[mask & ~shifted(mask, 1, 0, False)] = 7
    else:
        lv = stone(mask, rng, size)
    rgb = np.zeros((h, w, 3), np.uint8)
    alpha = np.where(mask, 255, 0).astype(np.uint8)
    rgb[mask] = GRANITE[np.clip(lv, 0, 8)][mask]
    lichen(rgb, mask, lv, rng, int(mask.sum() / 1100) + 1)
    if kind == "mossy":
        paint_moss(rgb, mask, rng, 0.28)
    elif kind == "river":
        foam(rgb, alpha, mask, src, rng)
    elif kind == "columbia":
        bolt(rgb, mask, rng)
        # duff and small stones round its foot
        pts = np.argwhere(mask & ~shifted(mask, -5, 0, False))
        for y, x in pts[rng.choice(len(pts), min(50, len(pts)), replace=False)]:
            y = min(y + 1, h - 2)
            col = TAWNY[int(rng.integers(1, 6))]
            rgb[y:y + 2, x:x + 3] = col
            alpha[y:y + 2, x:x + 3] = 255
    elif kind == "mortar":
        im = Image.fromarray(np.dstack([rgb, alpha]), "RGBA")
        d = ImageDraw.Draw(im)
        c = lambda i: tuple(int(v) for v in GRANITE[i]) + (255,)
        for x, y, rx, ry in ((27, 19, 7, 4), (103, 22, 6, 4), (75, 33, 4, 3)):
            d.ellipse([x - rx, y - ry, x + rx, y + ry], fill=c(7))
            d.ellipse([x - rx, y - ry - 1, x + rx, y + ry - 1], fill=c(3))
            d.ellipse([x - rx + 2, y - ry, x + rx - 2, y + ry - 3], fill=c(2))
        # acorn meal left in one, and the stone pestle leaning out of another
        tan = tuple(int(v) for v in TAWNY[6]) + (255,)
        d.ellipse([46, 21, 58, 27], fill=c(3))
        d.ellipse([48, 22, 56, 25], fill=tan)
        d.line([(77, 33), (92, 4)], fill=c(1), width=9)
        d.line([(77, 32), (91, 5)], fill=c(5), width=7)
        d.line([(76, 30), (89, 5)], fill=c(7), width=2)
        return np.array(im)
    elif kind == "tally":
        dents = Image.new("L", (w, h), 0)
        d = ImageDraw.Draw(dents)
        for row, x0, gate in ((11, 17, True), (19, 34, True), (29, 22, False)):
            for i in range(4 if gate else 2):
                x = x0 + i * 4 + (i % 2)
                d.line([(x + 1, row + i % 2), (x, row + 8)], fill=1, width=1)
            if gate:
                d.line([(x0 - 2, row + 6), (x0 + 15, row + 1)], fill=1, width=1)
        a = (np.array(dents) > 0) & mask
        rgb[a] = GRANITE[1]
        rgb[shifted(a, 0, 1, False) & mask & ~a] = GRANITE[7]
    return np.dstack([rgb, alpha])


def main() -> None:
    args = sys.argv[1:]
    out = None
    if args[:1] == ["--out"]:
        out, args = args[1], args[2:]
        os.makedirs(out, exist_ok=True)
    for name in args or ROCKS:
        im = Image.fromarray(paint(name), "RGBA")
        im.save(os.path.join(out, name + ".png") if out else os.path.join(ROOT, S, ROCKS[name][0]))
        print("painted", name)


if __name__ == "__main__":
    main()
