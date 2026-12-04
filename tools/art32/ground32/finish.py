#!/usr/bin/env python3
"""The ground's finish: the crisp, chunky edges that make a painted ground
read like hand-placed pixel art (one art pixel of dark lip where turf meets
bare ground, a lit top edge, a shadow cast onto the dirt below, slabs of
granite rimmed light above and dark below, and a worn lip along trails).

paint.py runs `finish` on every ground it paints. Grounds painted before the
pass, with the old ramps (OLD_RAMPS below), are brought up to date with

    python3 tools/art32/ground32/finish.py [--out DIR] [PNG ...]   # default: every ground

which turns each old ramp colour into the same step of the new ramp
(ramps.py) and then runs `finish`. A ground with no old colours left is
skipped, so running it twice changes nothing. Tuolumne Meadows and Tenaya
Lake keep their own ground (tools/hubs/tuolumne_ground.gd, in the game
palette): only the ramp colours other tools painted onto them are changed.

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

import field as F  # noqa: E402
from ramps import COLORS, RAMPS  # noqa: E402

# The ground ramps as they were before the finish pass (ramps.py before
# 2026-12): finish.py turns grounds painted with these into the new ones.
OLD_RAMPS: dict[str, list[str]] = {
    "grass": ["1c3a26", "26492b", "325a30", "3f6b33", "4d7c36", "5e8d3b", "729e43", "88ae4f", "a2c160", "bdd477"],
    "alpine": ["1f3326", "283f29", "334b2d", "3f5831", "4c6536", "5b723c", "6c7f44", "808c4f", "969a5d", "aca96f"],
    "dryturf": ["2c3122", "373d27", "434a2d", "505632", "5e6238", "6d6e40", "7d7a4a", "8e8756", "a09565", "b2a477"],
    "sedge": ["173528", "1f4430", "2a5436", "36643b", "437440", "538548", "659552", "7aa55f"],
    "duff": ["2b211b", "3c2e23", "4f3c2c", "624b35", "755a3f", "88694a", "9b7a56", "ad8c65"],
    "needles": ["2b2520", "3a322a", "4a4035", "5b4f41", "6c5f4e", "7e6f5c", "90806b", "a2927b"],
    "litter": ["3a2a1c", "523b25", "6a4d2e", "82603a", "9a7447", "b08857", "c29c6a"],
    "straw": ["5a4630", "72583a", "8b6c43", "a3824f", "b9985e", "cbad70", "dbc186", "e8d4a0"],
    "soil": ["3e2a20", "553a29", "6c4b33", "835e40", "9a724f", "b08862", "c39e78"],
    "firduff": ["1f1a16", "2b231c", "392e24", "483a2c", "584835", "6a5840", "7d6a50", "927f63"],
    "granite": ["34343b", "46464d", "5a5a60", "6e6d6f", "838180", "999590", "aea99f", "c3bdb0", "d7d1c2", "e9e4d6"],
    "hornfels": ["2a2224", "3a2e2e", "4c3b38", "5f4a42", "72594c", "866a58", "997c66", "ab8f78", "bca38c", "ccb7a2"],
    "asphalt": ["1d1e23", "25272c", "2e3035", "373a3f", "42454a", "4e5155", "5c5e61", "6b6c6d"],
    "concrete": ["57544f", "68655e", "7a766e", "8c887e", "9e998d", "b0aa9c", "c1bbac", "d1cbbc"],
    "trail": ["5c4632", "725a40", "88704f", "9e8660", "b29b71", "c4ae84", "d4c098", "e0cfaa"],
    "sand": ["6b5c4a", "7d6c55", "958267", "ac9a7c", "c1b090", "d3c4a6", "e3d7bd", "efe6d0"],
    "camp": ["4a3828", "5d4732", "70573d", "846a4a", "987d59", "aa906a", "baa27d"],
    "water": ["14394a", "184654", "1d535d", "236166", "2b706f", "377f78", "478e81", "5a9c8a", "70aa93", "88b89d", "a3c8aa"],
    "lake": ["16363e", "1b434a", "215155", "285f5f", "316d68", "3d7b70", "4c8a78", "5e9881", "73a68b"],
    "wood": ["2a1b14", "47301f", "5f4129", "785434", "8f6a44", "a68156", "b99868"],
    "dryslope": ["3e5230", "4e6034", "61703a", "788443", "8f964c", "a6a759", "bfba68"],
    "bed": ["2e2016", "3a2a1c", "4a3524", "5a402a", "6a4d33", "7c5c3e"],
}

TURF = ("grass", "alpine", "dryturf", "sedge", "straw", "dryslope")
BARE = ("duff", "needles", "litter", "soil", "firduff", "trail", "sand", "camp", "bed")
ROCK = ("granite", "hornfels")
OTHER, G_TURF, G_BARE, G_ROCK = 0, 1, 2, 3
PEBBLES = ("peb_a", "peb_b", "peb_c", "peb_d", "peb_sh")


def _pack(rgb: np.ndarray) -> np.ndarray:
    rgb = rgb.astype(np.int32)
    return (rgb[..., 0] << 16) | (rgb[..., 1] << 8) | rgb[..., 2]


def _hexi(h: str) -> int:
    return int(h, 16)


NAMES = list(RAMPS)
RAMP_RGB = {k: np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in v], np.uint8) for k, v in RAMPS.items()}
GROUP = {k: (G_TURF if k in TURF else G_BARE if k in BARE else G_ROCK if k in ROCK else OTHER) for k in NAMES}


def _lookup(ramps: dict[str, list[str]]) -> dict[int, tuple[int, int]]:
    """colour -> (ramp number, step). Where two ramps share a colour, the
    first one in TURF, BARE, ROCK order wins (turf edges matter most)."""
    table: dict[int, tuple[int, int]] = {}
    order = [k for k in TURF + BARE + ROCK if k in ramps] + [k for k in ramps if k not in TURF + BARE + ROCK]
    for k in order:
        for j, c in enumerate(ramps[k]):
            table.setdefault(_hexi(c), (NAMES.index(k), j))
    return table


NEW_LOOKUP = _lookup(RAMPS)


def classify(rgb: np.ndarray, table: dict[int, tuple[int, int]] = NEW_LOOKUP):
    """Per pixel: ramp number (-1 for colours on no ramp: flowers, pebbles,
    foam, lines) and step."""
    packed = _pack(rgb)
    u, inv = np.unique(packed.ravel(), return_inverse=True)
    mu = np.array([table.get(int(c), (-1, 0))[0] for c in u], np.int16)
    iu = np.array([table.get(int(c), (-1, 0))[1] for c in u], np.int16)
    return mu[inv].reshape(packed.shape), iu[inv].reshape(packed.shape)


def _shift(a: np.ndarray, dy: int, dx: int) -> np.ndarray:
    """b[y, x] = a[y + dy, x + dx], edges clamped."""
    h, w = a.shape
    ys = np.clip(np.arange(h) + dy, 0, h - 1)
    xs = np.clip(np.arange(w) + dx, 0, w - 1)
    return a[ys][:, xs]


def finish(rgb: np.ndarray) -> np.ndarray:
    """Draws the edges onto a ground picture (H x W x 3 or 4, uint8, at the
    game's 32px scale: an art pixel is 2x2) painted in the current ramps."""
    out = rgb.copy()
    mat, step = classify(rgb[..., :3])
    known = mat >= 0
    grp = np.zeros(mat.shape, np.int8)
    for k, g in GROUP.items():
        if g:
            grp[mat == NAMES.index(k)] = g
    # Smoothed groups: lone blades and pebbles don't make an edge, the
    # border between turf and dirt does. Colours on no ramp don't vote.
    votes = []
    for g in (OTHER, G_TURF, G_BARE, G_ROCK):
        votes.append(F.box_blur(((grp == g) & known).astype(np.float32), 3))
    S = np.argmax(np.stack(votes), axis=0).astype(np.int8)
    raised = (S == G_TURF) | (S == G_ROCK)
    trail = NAMES.index("trail")
    T = F.box_blur((mat == trail).astype(np.float32), 2) > 0.5

    def at(a, dy, dx):
        return _shift(a, dy, dx)

    new = step.astype(np.int16).copy()
    n_of = np.array([len(RAMPS[k]) for k in NAMES], np.int16)

    # ---- calm: within one kind of turf or bare ground, the small one-step
    # wobbles of tone are flattened into broad patches of one tone (worked
    # on whole art pixels), so the motifs (tufts, needles, pebbles, cones,
    # two or more steps off) stand out on a quiet ground instead of noise.
    h, w = mat.shape
    # Pebbles and grit scattered over bare ground: about half are swept off,
    # in patches, so the dirt has clear stretches and gravelly ones.
    peb = np.isin(_pack(rgb[..., :3]), [_hexi(COLORS[k]) for k in PEBBLES]) & (S == G_BARE)
    peb &= np.repeat(np.repeat(F.value_noise((h + 1) // 2, (w + 1) // 2, 5.0, 8123), 2, axis=0), 2, axis=1)[:h, :w] < 0.5
    under = np.full(mat.shape, -1, np.int16)
    filled = np.zeros(mat.shape, bool)
    if peb.any():
        best = np.zeros(mat.shape, np.float32)
        for k in BARE:
            i = NAMES.index(k)
            v = F.box_blur((mat == i).astype(np.float32), 4)
            take = peb & (v > best)
            under[take] = i
            best[take] = v[take]
    soft = np.isin(grp, (G_TURF, G_BARE))
    clump = np.repeat(np.repeat(F.value_noise((h + 1) // 2, (w + 1) // 2, 7.0, 4471), 2, axis=0), 2, axis=1)[:h, :w]
    for i, k in enumerate(NAMES):
        if GROUP[k] not in (G_TURF, G_BARE):
            continue
        sel = (mat == i) & soft
        if sel.sum() < 64:
            continue
        a = np.zeros((h + h % 2, w + w % 2), np.float32)
        c = np.zeros_like(a)
        a[:h, :w][sel] = step[sel]
        c[:h, :w][sel] = 1.0
        a2 = a.reshape(a.shape[0] // 2, 2, a.shape[1] // 2, 2).sum(axis=(1, 3))
        c2 = c.reshape(c.shape[0] // 2, 2, c.shape[1] // 2, 2).sum(axis=(1, 3))
        sa = F.box_blur(a2, 2)
        sc = F.box_blur(c2, 2)
        mean = np.where(sc > 0.05, sa / np.maximum(sc, 1e-6), 0.0)
        mean = np.repeat(np.repeat(mean, 2, axis=0), 2, axis=1)[:h, :w]
        flat = np.floor(mean + 0.5).astype(np.int16)
        m = sel & (np.abs(step - mean) < 1.25)
        fill = under == i
        if fill.any():
            mat[fill] = i
            step[fill] = flat[fill]
            new[fill] = flat[fill]
            known |= fill
            filled |= fill
        if GROUP[k] == G_TURF:
            # turf: the tufts gather in clumps with plain sward between
            # (as a meadow grows), not spread evenly as a fine noise
            m |= sel & (clump < 0.42) & (np.abs(step - mean) < 2.25)
        new[m] = flat[m]

    # ---- turf over bare ground
    tf = (grp == G_TURF) & (S == G_TURF)
    bare_below1 = at(S, 2, 0) == G_BARE
    bare_below2 = (at(S, 4, 0) == G_BARE) & ~bare_below1
    bare_above = at(S, -2, 0) == G_BARE
    bare_side = (at(S, 0, 2) == G_BARE) | (at(S, 0, -2) == G_BARE)
    lip = tf & bare_below1
    new[lip] = np.minimum(new[lip], 1)
    m = tf & bare_below2
    new[m] -= 1
    m = tf & bare_above & ~bare_below1 & ~bare_below2
    new[m] += 1
    m = tf & bare_side & ~bare_below1 & ~bare_above
    new[m] -= 1

    # ---- bare ground round turf and rock: the cast shadow below (the light
    # is from the upper left), a soft outline on the other sides
    bf = (grp == G_BARE) & (S == G_BARE)
    up1 = np.isin(at(S, -2, 0), (G_TURF, G_ROCK))
    up2 = np.isin(at(S, -4, 0), (G_TURF, G_ROCK)) & ~up1
    left1 = np.isin(at(S, 0, -2), (G_TURF, G_ROCK))
    near = np.isin(at(S, 2, 0), (G_TURF, G_ROCK)) | np.isin(at(S, 0, 2), (G_TURF, G_ROCK))
    m = bf & up1
    new[m] -= 3
    m = bf & up2
    new[m] -= 2
    m = bf & ~up1 & ~up2 & (left1 | near)
    new[m] -= 1

    # ---- granite and hornfels slabs: a lit rim above, a dark one below
    rf = (grp == G_ROCK) & (S == G_ROCK)
    soft_below = np.isin(at(S, 2, 0), (G_TURF, G_BARE))
    soft_above = np.isin(at(S, -2, 0), (G_TURF, G_BARE))
    m = rf & soft_below
    new[m] = np.minimum(new[m], 1)
    m = rf & soft_above & ~soft_below
    new[m] += 2

    # ---- a worn lip just inside a trail where it runs through bare ground
    tr = (mat == trail) & T & (S == G_BARE)
    edge = ~at(T, 2, 0) | ~at(T, -2, 0) | ~at(T, 0, 2) | ~at(T, 0, -2)
    m = tr & edge & ~up1 & ~up2
    new[m] -= 1

    changed = known & ((new != step) | filled)
    if changed.any():
        mm = mat[changed]
        nn = np.clip(new[changed], 0, n_of[mm] - 1)
        cols = np.zeros((len(mm), 3), np.uint8)
        for i, k in enumerate(NAMES):
            sel = mm == i
            if sel.any():
                cols[sel] = RAMP_RGB[k][nn[sel]]
        out[..., :3][changed] = cols
    return out


# ------------------------------------------------------------ migration

def _old_to_new() -> dict[int, int]:
    """Each old ramp colour -> the same step of the new ramp."""
    lut: dict[int, int] = {}
    for k in TURF + BARE + ROCK + tuple(n for n in OLD_RAMPS if n not in TURF + BARE + ROCK):
        for j, c in enumerate(OLD_RAMPS[k]):
            nc = RAMPS[k][min(j, len(RAMPS[k]) - 1)]
            lut.setdefault(_hexi(c), _hexi(nc))
    return lut


OLD_TO_NEW = _old_to_new()
# Painted by their own painter (tools/hubs/tuolumne_ground.gd) in the game
# palette; left as they are unless named.
OWN_GROUND = {"ground_tuolumne_meadows.png", "ground_tenaya_lake.png"}
NEW_COLORS = {_hexi(c) for v in RAMPS.values() for c in v}
CHANGED_OLD = {o for o, n in OLD_TO_NEW.items() if o != n and o not in NEW_COLORS}


def migrate(rgb: np.ndarray) -> np.ndarray | None:
    """The ground in new colours with its edges finished, or None if it was
    already done (no old colours on it)."""
    packed = _pack(rgb[..., :3])
    u, inv = np.unique(packed.ravel(), return_inverse=True)
    counts = np.bincount(inv)
    old = np.array([int(c) in CHANGED_OLD for c in u])
    if not old.any():
        return None
    nu = np.array([OLD_TO_NEW.get(int(c), int(c)) for c in u], np.int64)
    out = rgb.copy()
    q = nu[inv].reshape(packed.shape)
    out[..., 0] = (q >> 16) & 255
    out[..., 1] = (q >> 8) & 255
    out[..., 2] = q & 255
    # The edges go on once: a ground painted wholly in the old colours gets
    # them, a few old pixels touched up later (a tool still using the old
    # colours) are only recoloured.
    if counts[old].sum() < 0.05 * packed.size:
        return out
    return finish(out)


def main() -> None:
    args = sys.argv[1:]
    out_dir = None
    if "--out" in args:
        i = args.index("--out")
        out_dir = args[i + 1]
        del args[i:i + 2]
        os.makedirs(out_dir, exist_ok=True)
    paths = args or sorted(glob.glob(os.path.join(ROOT, "assets/sprites/ahwahnee/ground_*.png")))
    for p in paths:
        im = np.array(Image.open(p).convert("RGBA"))
        res = migrate(im)
        if res is None or (os.path.basename(p) in OWN_GROUND and not args):
            print("skip", os.path.basename(p))
            continue
        dst = os.path.join(out_dir, os.path.basename(p)) if out_dir else p
        Image.fromarray(res, "RGBA").save(dst)
        print("wrote", dst)


if __name__ == "__main__":
    main()
