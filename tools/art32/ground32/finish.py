#!/usr/bin/env python3
"""The ground's finish (Look Test C Stages 1 & 2): quiet broad tonal pools,
deliberate tuft/wildflower/pebble clusters with plain ground between them,
and crisp one-art-pixel edges where turf meets bare ground.

paint.py runs `finish` on every ground it paints. Grounds painted with the
previous ramps (OLD_RAMPS below) are brought up to date with

    python3 tools/art32/ground32/finish.py [--out DIR] [PNG ...]

which maps old ramp/motif colours to the new OKLCh-shifted ramps (keeping
water, lake, asphalt, concrete, wood, trail and road paint verbatim so
shaders and RoadClear stay invariant) and then runs `finish`. Tuolumne
Meadows and Tenaya Lake keep their own ground (tools/hubs/tuolumne_ground.gd):
only their non-kept colours are shifted when named.

Then `normals.py` on the changed grounds, and `godot --headless --import`.
"""
from __future__ import annotations

import glob
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(ROOT, "tools", "art32"))

from pixel32 import scale2x  # noqa: E402
from ramps import COLORS, RAMPS  # noqa: E402

# Previous ground ramps (before Look Test C Stage 1 OKLCh shift).
OLD_RAMPS: dict[str, list[str]] = {
    "grass": ["153127", "1a4131", "275338", "38653c", "4a763d", "638841", "7a9a4f", "90ac5f", "a9c279", "c1d998"],
    "alpine": ["1b3023", "1b3f2b", "274c2d", "355b2e", "47682e", "5d762f", "748334", "8e8f42", "9ea161", "b1b374"],
    "dryturf": ["253021", "313d26", "42492c", "4d582d", "5e6430", "707138", "7e8045", "8f8e56", "b09864", "c4a87c"],
    "sedge": ["163226", "1a4332", "22543b", "33663d", "48773f", "618845", "789851", "90a963"],
    "duff": ["261d1b", "382c26", "4c3b31", "604c3b", "735e46", "857054", "988566", "ac9979"],
    "needles": ["29211e", "3a2f28", "4c3f33", "5f4f3f", "70624c", "83745c", "97866e", "ab9a81"],
    "litter": ["39251b", "553723", "704a28", "8a6030", "a1783c", "b78f54", "caa56c"],
    "straw": ["5b4030", "765339", "92693e", "aa8247", "bf9b5c", "d9af6c", "ebc488", "f9d9a7"],
    "soil": ["3b271d", "553728", "714930", "8a5e3a", "a07649", "b4915f", "c7a97c"],
    "firduff": ["1d1714", "2b201a", "3b2c22", "4b3a29", "5c4a32", "6f5c3e", "847051", "9b8768"],
    "granite": ["2a323c", "3e454e", "555a61", "6b6e73", "818386", "9c9892", "b3aea4", "cbc3b7", "e2d8c9", "eae5d7"],
    "hornfels": ["271f1f", "382c2a", "4c3936", "624941", "76594a", "8c6c56", "9f8064", "b19578", "c1ac8f", "d2c2a8"],
    "asphalt": ["1d1e23", "25272c", "2e3035", "373a3f", "42454a", "4e5155", "5c5e61", "6b6c6d"],
    "concrete": ["57544f", "68655e", "7a766e", "8c887e", "9e998d", "b0aa9c", "c1bbac", "d1cbbc"],
    "trail": ["5b3f2f", "76543c", "8f6c47", "a68656", "bd9d69", "d2b280", "e4c699", "f1d7b1"],
    "sand": ["6c5748", "806852", "9a8062", "b29b77", "c9b38c", "dec8a6", "efdcc1", "fcedd7"],
    "camp": ["41342e", "56463b", "6a5848", "7f6d58", "93836a", "a89880", "bbad96"],
    "water": ["14394a", "184654", "1d535d", "236166", "2b706f", "377f78", "478e81", "5a9c8a", "70aa93", "88b89d", "a3c8aa"],
    "lake": ["16363e", "1b434a", "215155", "285f5f", "316d68", "3d7b70", "4c8a78", "5e9881", "73a68b"],
    "wood": ["2a1b14", "47301f", "5f4129", "785434", "8f6a44", "a68156", "b99868"],
    "dryslope": ["305234", "426234", "5b7333", "7a8641", "98993b", "acae52", "c2c46b"],
    "bed": ["2e1e16", "3c281b", "4e3522", "5f4226", "6e5230", "7d653f"],
}
OLD_COLORS: dict[str, str] = {
    "foam": "e3f1ec", "foam_hi": "f7fcfa", "foam_lo": "b9d6d0",
    "yellow": "d8a63b", "yellow_dk": "ad7a22", "white": "e4ddcc", "white_dk": "bdb8ae",
    "seed": "cbb46f", "seed_dk": "9c8550", "lupine": "6f5aa6", "lupine_hi": "9a86cf",
    "yarrow": "f5eee0", "poppy": "f7a64a", "shooting": "d47a9b", "buttercup": "f1cf6a",
    "clover": "e8f0d6", "cone": "6b4829", "cone_hi": "92693d", "cone_dk": "3b2a1d",
    "twig": "4a3420", "twig_hi": "7a5a3a", "leaf_oak": "ad7a22", "leaf_oak2": "7e531c",
    "leaf_dk": "4f3a22", "lichen": "b8c08a", "lichen_o": "d9772a", "lichen_dk": "7f8a66",
    "peb_a": "c3bdb0", "peb_b": "93918f", "peb_c": "6a5e50", "peb_d": "e4ddcc",
    "peb_sh": "4a4038", "oil": "1a1b1f", "curb_hi": "c9c3b4", "curb": "9d988c",
    "curb_dk": "5f5b55", "mud": "3a2c20", "manz_leaf": "6b7a3e", "manz_leaf2": "4c5a2c",
    "bark_chip": "8a5a3a", "wolf": "b9c545", "wolf_dk": "8a9a2f",
    "cush": "7c8c5a", "cush_hi": "a0ad74", "cush_dk": "4f5f3c",
}
KEEP_HEXES = {"d8a63b", "ad7a22", "e4ddcc", "bdb8ae"}

NAMES = list(RAMPS.keys())
TURF = {"grass", "alpine", "dryturf", "sedge", "dryslope"}
BARE = {"duff", "needles", "litter", "straw", "soil", "firduff", "trail", "sand", "camp", "bed"}
CALM_ONLY = {"asphalt", "concrete", "granite", "hornfels"}
LEAVE = {"water", "lake", "wood"}
SMOOTH = 5
FLOWER_SETS = [
    ("lupine", "lupine_hi"),
    ("yarrow", "white_dk"),
    ("poppy", "yellow"),
    ("shooting", "yarrow"),
    ("buttercup", "yellow_dk"),
]
OWN_GROUND = {"ground_tuolumne_meadows.png", "ground_tenaya_lake.png"}


def _hexi(h: str) -> int:
    return int(h, 16)


def _pack(rgb: np.ndarray) -> np.ndarray:
    rgb = rgb.astype(np.int64)
    return (rgb[..., 0] << 16) | (rgb[..., 1] << 8) | rgb[..., 2]


def _tables() -> tuple[dict[int, tuple[int, int]], int]:
    color_kind: dict[int, tuple[int, int]] = {}
    for k, name in enumerate(NAMES):
        for s, h in enumerate(RAMPS[name]):
            color_kind.setdefault(_hexi(h), (k, s))
    dot = len(NAMES)
    for h in COLORS.values():
        color_kind.setdefault(_hexi(h), (dot, 0))
    return color_kind, dot


COLOR_KIND, DOT = _tables()


def _box(a: np.ndarray, r: int) -> np.ndarray:
    p = np.pad(a, ((r + 1, r), (r + 1, r)), mode="constant")
    c = p.cumsum(0).cumsum(1)
    return c[2 * r + 1:, 2 * r + 1:] - c[:-2 * r - 1, 2 * r + 1:] - c[2 * r + 1:, :-2 * r - 1] + c[:-2 * r - 1, :-2 * r - 1]


def _mode_kind(kind: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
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


def _tuft(out: np.ndarray, y: int, x: int, s: int, ramp: list[int], m: np.ndarray, rng: np.random.Generator) -> None:
    n = len(ramp)
    lo, mid_, hi = int(ramp[max(0, s - 2)]), int(ramp[min(n - 1, s + 1)]), int(ramp[min(n - 1, s + 2)])
    for dx in (-1, 0, 1):
        _put(out, y, x + dx, lo, m)
    _put(out, y - 1, x - 1, mid_, m)
    _put(out, y - 1, x + 1, mid_, m)
    _put(out, y - 1, x, hi, m)
    _put(out, y - 2, x + (1 if rng.random() < 0.5 else -1), hi, m)


def _stamp(out: np.ndarray, m: np.ndarray, tone: np.ndarray, ramp: list[int], turf: bool, rng: np.random.Generator, spacing: int) -> None:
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
                ca, cb = _hexi(COLORS[a]), _hexi(COLORS[b])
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
                    pa, pb, sh = _hexi(COLORS["peb_a"]), _hexi(COLORS["peb_b"]), int(ramp[max(0, s - 2)])
                    _put(out, y + 1, x + 1, sh, m)
                    _put(out, y, x + 1, pb, m)
                    _put(out, y, x, pa, m)


def _edge_tufts(out: np.ndarray, m: np.ndarray, tone: np.ndarray, ramp: list[int], rng: np.random.Generator) -> None:
    edge = m & ((np.roll(tone, 1, 0) != tone) | (np.roll(tone, 1, 1) != tone))
    ys, xs = np.nonzero(edge)
    pick = rng.random(len(ys)) < 0.07
    for y, x in zip(ys[pick], xs[pick]):
        _tuft(out, int(y), int(x), int(tone[y, x]), ramp, m, rng)


def _to_art(arr: np.ndarray) -> np.ndarray:
    a = arr[0::2, 0::2]
    b, c, d = arr[0::2, 1::2], arr[1::2, 0::2], arr[1::2, 1::2]
    agree = np.all(b == c, -1) & np.all(c == d, -1) & ~np.all(a == b, -1)
    out = a.copy()
    out[agree] = b[agree]
    return out


def quiet(art: np.ndarray, seed: int = 3) -> np.ndarray:
    h, w = art.shape[:2]
    keys = _pack(art[..., :3])
    uniq, inv = np.unique(keys, return_inverse=True)
    kinds = np.array([COLOR_KIND.get(int(k), (-1, 0))[0] for k in uniq], dtype=np.int32)
    steps = np.array([COLOR_KIND.get(int(k), (-1, 0))[1] for k in uniq], dtype=np.int32)
    kind = kinds[inv].reshape(h, w)
    step = steps[inv].reshape(h, w)
    known = kind >= 0
    ramp_kind = np.where((kind == DOT) | ~known, -1, kind)
    base, base_n = _mode_kind(np.where(ramp_kind < 0, 999, ramp_kind))
    base = np.where(base == 999, -1, base)

    same = np.zeros((h, w), dtype=np.int32)
    for k in np.unique(ramp_kind[ramp_kind >= 0]):
        m = ramp_kind == k
        same[m] = _box(m.astype(np.int32), 1)[m]
    lone = (ramp_kind >= 0) & (same <= 2) & (base >= 0) & (base != ramp_kind) & (base_n >= 5)
    region = np.where(lone, base, ramp_kind)
    region = np.where(region < 0, base, region)

    out = art.copy()
    border = np.zeros((h, w), dtype=bool)
    for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
        border |= np.roll(region, (dy, dx), axis=(0, 1)) != region
    near_border = _box(border.astype(np.int32), 1) > 0

    rng = np.random.default_rng(seed)
    for k in np.unique(region[region >= 0]):
        name = NAMES[k] if k < len(NAMES) else None
        if name is None or name in LEAVE:
            continue
        m = region == k
        ramp = [_hexi(x) for x in RAMPS[name]]
        own = m & (kind == k)
        if not own.any():
            continue
        st = np.where(own, step, 0).astype(np.float64)
        wgt = own.astype(np.float64)
        mean = _box(st, SMOOTH) / np.maximum(_box(wgt, SMOOTH), 1e-6)
        mean2 = _box(st, SMOOTH * 3) / np.maximum(_box(wgt, SMOOTH * 3), 1e-6)
        mid = int(np.round(np.median(step[own])))
        sm = mean * 0.3 + mean2 * 0.7
        cut = np.quantile(sm[own], 0.55)
        tone = np.where(sm > cut, mid + 1, mid)
        low = np.quantile(sm[own], 0.06)
        tone = np.where(sm < low, mid - 1, tone)
        tone = np.clip(tone, 0, len(ramp) - 1).astype(np.int32)
        fill = np.array(ramp, dtype=np.int64)[tone]
        keep = m & near_border
        dots = m & ((kind == DOT) | (kind < 0))
        if dots.any():
            if name in CALM_ONLY:
                keep |= dots
            else:
                keep |= dots & (_box(dots.astype(np.int32), 2) >= 9)
        if name in CALM_ONLY:
            dark = own & (step <= mid - 2)
            keep |= dark & (_box(dark.astype(np.int32), 1) >= 3)
        repl = m & ~keep
        fr = (fill >> 16) & 255, (fill >> 8) & 255, fill & 255
        for c in range(3):
            out[..., c] = np.where(repl, fr[c], out[..., c])
        if name in TURF:
            _stamp(out, m & ~near_border, tone, ramp, True, rng, 26)
            _edge_tufts(out, m & ~near_border, tone, ramp, rng)
        elif name in BARE:
            _stamp(out, m & ~near_border, tone, ramp, False, rng, 34)

    turf = np.isin(region, [NAMES.index(n) for n in TURF if n in NAMES])
    bare = np.isin(region, [NAMES.index(n) for n in BARE if n in NAMES])
    below_bare = np.roll(bare, -1, axis=0)
    lip = turf & below_bare & ~np.roll(turf, -1, axis=0)
    under = bare & np.roll(lip, 1, axis=0)
    for mask, delta in ((lip, +2), (under, -2)):
        ys, xs = np.nonzero(mask)
        for y, x in zip(ys, xs):
            k = region[y, x]
            ramp = RAMPS[NAMES[k]]
            key = (int(out[y, x, 0]) << 16) | (int(out[y, x, 1]) << 8) | int(out[y, x, 2])
            ck = COLOR_KIND.get(key)
            s = ck[1] if ck and ck[0] == k else len(ramp) // 2
            v = _hexi(ramp[max(0, min(len(ramp) - 1, s + delta))])
            out[y, x, 0], out[y, x, 1], out[y, x, 2] = (v >> 16) & 255, (v >> 8) & 255, v & 255
    return out


def finish(rgb: np.ndarray) -> np.ndarray:
    """Applies the quiet-ground finish to a ground picture (H x W x 3 or 4, uint8)."""
    if rgb.shape[0] % 2 or rgb.shape[1] % 2:
        return rgb.copy()
    has_alpha = rgb.shape[2] == 4
    arr = rgb if has_alpha else np.dstack([rgb, np.full(rgb.shape[:2], 255, np.uint8)])
    art = _to_art(arr)
    q = quiet(art, seed=3)
    changed = np.any(q != art, axis=-1)
    up = scale2x(q)
    ch2 = np.repeat(np.repeat(changed, 2, 0), 2, 1)
    res = np.where(ch2[..., None], up, arr).astype(np.uint8)
    return res if has_alpha else res[..., :3]


def _old_to_new() -> dict[int, int]:
    lut: dict[int, int] = {}
    for k, old_list in OLD_RAMPS.items():
        new_list = RAMPS[k]
        for j, c in enumerate(old_list):
            if c in KEEP_HEXES:
                continue
            lut.setdefault(_hexi(c), _hexi(new_list[min(j, len(new_list) - 1)]))
    for k, c in OLD_COLORS.items():
        if c in KEEP_HEXES or k not in COLORS:
            continue
        lut.setdefault(_hexi(c), _hexi(COLORS[k]))
    return lut


OLD_TO_NEW = _old_to_new()
NEW_COLORS = {_hexi(c) for v in RAMPS.values() for c in v} | {_hexi(c) for c in COLORS.values()}
CHANGED_OLD = {o for o, n in OLD_TO_NEW.items() if o != n and o not in NEW_COLORS}


def migrate(rgb: np.ndarray, quiet_pass: bool = True) -> np.ndarray | None:
    packed = _pack(rgb[..., :3])
    u, inv = np.unique(packed.ravel(), return_inverse=True)
    old = np.array([int(c) in CHANGED_OLD for c in u])
    if not old.any() and not quiet_pass:
        return None
    nu = np.array([OLD_TO_NEW.get(int(c), int(c)) for c in u], np.int64)
    out = rgb.copy()
    q = nu[inv].reshape(packed.shape)
    out[..., 0] = (q >> 16) & 255
    out[..., 1] = (q >> 8) & 255
    out[..., 2] = q & 255
    if quiet_pass:
        return finish(out)
    return out if old.any() else None


def main() -> None:
    args = sys.argv[1:]
    out_dir = None
    no_quiet = False
    if "--no-quiet" in args:
        no_quiet = True
        args.remove("--no-quiet")
    if "--out" in args:
        i = args.index("--out")
        out_dir = args[i + 1]
        del args[i:i + 2]
        os.makedirs(out_dir, exist_ok=True)
    paths = args or sorted(glob.glob(os.path.join(ROOT, "assets/sprites/ahwahnee/ground_*.png")))
    for p in paths:
        im = np.array(Image.open(p).convert("RGBA"))
        is_own = os.path.basename(p) in OWN_GROUND
        if is_own and not args:
            res = migrate(im, quiet_pass=False)
        else:
            res = migrate(im, quiet_pass=not no_quiet)
        if res is None:
            print("skip", os.path.basename(p))
            continue
        dst = os.path.join(out_dir, os.path.basename(p)) if out_dir else p
        Image.fromarray(res, "RGBA").save(dst)
        print("wrote", os.path.basename(dst))


if __name__ == "__main__":
    main()
