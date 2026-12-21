#!/usr/bin/env python3
"""Draws each building's roof under snow, for SeasonalDressing to show
while deep snow lies (the snow cap shader alone only frosts a roof's top
edge, so in winter the Village's and the camps' roofs stayed green and grey
under a white world).

The art is a 3/4 view: a roof is the upper part of a building down to its
eave, where the colour changes sharply across the picture. For each column
this finds the eave below the column's top, evens it out across
neighbouring columns, and paints everything above it as snow, keeping a
little of the shingles' shading. Pictures where no roof is found are left
alone (the cap shader still frosts them).

    python3 tools/art32/snow_roofs.py [--preview OUT.png] FILE...
    python3 tools/art32/snow_roofs.py --all [--preview OUT.png]

Writes <dir>/seasons/<name>_snow.png beside each picture.
"""
from __future__ import annotations

import argparse
import glob
import os
import sys
import zlib

import numpy as np
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SPRITES = "assets/sprites/"
## Must match CAP_DIRS / NO_CAP / NO_CAP_PREFIX in scripts/world/seasonal_dressing.gd.
DIRS = ["buildings", "curry", "wawona", "el_portal", "glacier", "tuolumne", "ahwahnee", "lamon",
        "badger_pass", "crane_flat", "hub_buildings", "mariposa_grove", "may_lake", "merced_lake", "tioga",
        "vogelsang", "white_wolf", "lyell", "tuolumne_canyon"]
NO_CAP = ["glow", "shadow", "light", "window", "_fall_", "_mist_", "_wall", "ground_", "water", "pool", "rink",
          "snow_patch", "lift_rope", "lift_line", "clothesline", "_drop", "_view", "vista"]
NO_CAP_PREFIX = ["tree_", "plant_", "garden_"]
SNOW = np.array([[0x8e, 0xa2, 0xb6], [0xb0, 0xc0, 0xd2], [0xd0, 0xdc, 0xe8], [0xe8, 0xef, 0xf5], [0xf8, 0xfb, 0xfd]],
                np.float32)
## Pictures that aren't buildings with roofs: signs and boards (their faces
## would be buried), peaks and domes, white water, roads and the like.
NOT_ROOFS = ["sign", "board", "peak", "dome", "mount", "crest", "point", "spire", "cascade", "fall", "rapid",
             "spray", "foam", "white", "river", "creek", "road", "ring", "rock", "boulder", "slab", "log", "gate",
             "fence", "rail", "bench", "table", "car_", "bus", "truck", "van", "trailer", "flag", "pole", "post",
             "arch", "bridge", "tree", "apple", "bush", "cave", "amphi", "stage", "entrance", "portal", "litter", "shirt", "rack", "overhang", "tarp_bigwall", "shuttle", "caboose", "model_a", "chest", "campfire", "basin", "boxes", "junction", "corral", "oak", "hotel", "stair", "step", "dock", "pier", "kiosk_panel", "map", "plaque", "marker"]
## Pictures smaller than this (in art pixels) aren't buildings.
MIN_W, MIN_H = 20, 18


def painted(path: str) -> bool:
    """True for the buildings tools/art32/buildings32 paints, which come with
    their own snowy roofs (and need none of the older passes)."""
    folder = os.path.join(os.path.dirname(os.path.abspath(__file__)), "buildings32")
    if folder not in sys.path:
        sys.path.insert(0, folder)
    from specs import HOUSES
    rel = os.path.relpath(os.path.abspath(path), os.path.join(ROOT, SPRITES)).replace(os.sep, "/")
    return rel[:-4] in HOUSES


def capped(path: str) -> bool:
    if painted(path):
        return False
    rel = os.path.relpath(path, os.path.join(ROOT, SPRITES)).replace(os.sep, "/")
    parts = rel.split("/")
    if len(parts) != 2 or parts[0] not in DIRS:
        return False
    f = parts[1]
    return not any(w in f for w in NO_CAP + NOT_ROOFS) and not any(f.startswith(p) for p in NO_CAP_PREFIX)


def lettering(art: np.ndarray, mask: np.ndarray) -> np.ndarray:
    """Name boards painted on a roof (TUOLUMNE LODGE, STORE GRILL): rows of
    pale letters on a dark board, found by how often light and dark
    alternate along a row, and kept as a whole rectangle so the name stays
    readable under the snow."""
    rgb = art[..., :3].astype(np.float32) / 255.0
    lum = rgb @ np.array([0.3, 0.59, 0.11], np.float32)
    light = lum > 0.62
    dark = lum < 0.35
    level = np.where(light, 1, np.where(dark, -1, 0))
    h, w = level.shape
    switches = np.zeros((h, w), np.int32)
    last = np.zeros(h, np.int32)
    flips = np.zeros((h, w), bool)
    for x in range(w):
        v = level[:, x]
        flips[:, x] = (v != 0) & (last != 0) & (v != last)
        last = np.where(v != 0, v, last)
    c = np.cumsum(flips, axis=1)
    for x in range(w):
        a, b = max(0, x - 6), min(w - 1, x + 6)
        switches[:, x] = c[:, b] - (c[:, a - 1] if a > 0 else 0)
    text = (switches >= 5) & mask
    keep = np.zeros_like(mask)
    rows = np.where(text.sum(axis=1) >= 3)[0]
    if len(rows) == 0:
        return keep
    # group neighbouring rows into boards
    groups, start = [], rows[0]
    for a, b in zip(rows, rows[1:]):
        if b - a > 2:
            groups.append((start, a))
            start = b
    groups.append((start, rows[-1]))
    for y0, y1 in groups:
        if y1 - y0 < 2:
            continue
        xs = np.where(text[y0:y1 + 1].any(axis=0))[0]
        keep[max(0, y0 - 2):y1 + 3, max(0, xs.min() - 2):xs.max() + 3] = True
    return keep & mask


def roof_mask(art: np.ndarray) -> np.ndarray | None:
    """The roof's pixels on the 2x art grid, or None."""
    solid = art[..., 3] > 127
    h, w = solid.shape
    cols = np.where(solid.any(axis=0))[0]
    if len(cols) < MIN_W or solid.any(axis=1).sum() < MIN_H:
        return None
    rgb = art[..., :3].astype(np.float32)
    top = np.where(solid.any(axis=0), solid.argmax(axis=0), h)
    bottom = h - np.where(solid.any(axis=0), solid[::-1].argmax(axis=0), h)
    eave = np.full(w, -1)
    for x in cols:
        t, b = top[x], bottom[x]
        if b - t < 8:
            continue
        col = rgb[t:b, x]
        # a sharp, lasting change: the mean of the two rows above against the two below
        best, at = 0.0, -1
        for y in range(3, int((b - t) * 0.8)):
            if not solid[t + y, x] or not solid[t + y - 1, x]:
                break
            up = col[max(0, y - 3):y].mean(axis=0)
            dn = col[y:y + 2].mean(axis=0)
            d = float(np.abs(up - dn).sum())
            if d > best:
                best, at = d, y
        if best > 90:
            eave[x] = t + at
    found = eave >= 0
    if found.sum() < len(cols) * 0.6:
        return None
    # even it out: the median of the neighbourhood, so one odd column (a
    # chimney, a sign) doesn't notch the roof; then no stretch of a few
    # columns (a window, a door) may hang a drip down the wall below the
    # line of the wider roof around it
    smooth = eave.copy()
    for x in cols:
        nb = eave[max(0, x - 4):x + 5]
        nb = nb[nb >= 0]
        if len(nb):
            smooth[x] = int(np.median(nb))
    wide = smooth.copy()
    for x in cols:
        nb = smooth[max(0, x - 14):x + 15]
        nb = nb[nb > 0]
        if len(nb):
            wide[x] = min(smooth[x], int(np.median(nb)) + 2)
    smooth = wide
    # and no column far deeper (as a share of its height) than the roof as
    # a whole: an awning or a porch's posts aren't roof
    good = [x for x in cols if smooth[x] > 0 and bottom[x] - top[x] >= 8]
    if good:
        frac = np.array([(smooth[x] - top[x]) / (bottom[x] - top[x]) for x in good])
        limit = float(np.median(frac)) + 0.08
        for x in good:
            smooth[x] = min(smooth[x], top[x] + int(round(limit * (bottom[x] - top[x]))))
    rows = np.arange(h)[:, None]
    mask = solid & (rows < smooth[None, :]) & (smooth[None, :] > 0)
    share = mask.sum() / max(1, solid.sum())
    if share < 0.12 or share > 0.85:
        return None
    return mask


def snowed(src: np.ndarray, seed: int) -> np.ndarray | None:
    art = src[::2, ::2]
    mask = roof_mask(art)
    if mask is None:
        return None
    mask = mask & ~lettering(art, mask)
    rgb = art[..., :3].astype(np.float32)
    lum = (rgb @ np.array([0.3, 0.59, 0.11], np.float32)) / 255.0
    rng = np.random.default_rng(seed)
    # the eave's lowest row is ragged: snow hangs over in places
    below = mask & ~np.roll(mask, -1, axis=0)
    mask = mask & ~(below & (rng.random(mask.shape) < 0.35))
    # light the snow by the shingles' own shading, squeezed into the bright end
    t = np.clip((lum - lum[mask].min()) / max(1e-3, np.ptp(lum[mask])), 0, 1) if mask.any() else lum
    idx = np.clip(np.round(1.2 + t * 2.8), 0, 4).astype(int)
    out = art.copy()
    out[mask, :3] = SNOW[idx[mask]].astype(np.uint8)
    # the roof's edge against the sky stays its brightest
    edge = mask & ~np.roll(mask, 1, axis=0)
    out[edge, :3] = SNOW[4].astype(np.uint8)
    big = np.repeat(np.repeat(out, 2, axis=0), 2, axis=1)[: src.shape[0], : src.shape[1]]
    return big


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--preview")
    ap.add_argument("--dry", action="store_true", help="don't write the pictures")
    ap.add_argument("files", nargs="*")
    a = ap.parse_args()
    files = [os.path.abspath(f) for f in a.files]
    if a.all:
        for d in DIRS:
            files += sorted(glob.glob(os.path.join(ROOT, SPRITES, d, "*.png")))
    pairs = []
    for f in files:
        if not capped(f):
            continue
        src = np.array(Image.open(f).convert("RGBA"))
        # odd sizes aren't on the 2x grid; huge ones are backdrops and sheets
        if src.shape[0] % 2 or src.shape[1] % 2 or max(src.shape[:2]) > 640:
            continue
        out = snowed(src, zlib.crc32(f.encode()))
        dest = os.path.join(os.path.dirname(f), "seasons", os.path.basename(f)[:-4] + "_snow.png")
        if out is None:
            if os.path.exists(dest) and not a.dry:
                os.remove(dest)
            continue
        if a.preview:
            pairs.append((src, out))
        if not a.dry:
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            Image.fromarray(out, "RGBA").save(dest, optimize=True)
        print(len(pairs) - 1 if a.preview else "", os.path.relpath(dest, ROOT))
    if a.preview:
        # pages of 24, so a big run doesn't build one huge picture
        for page in range(0, len(pairs), 24):
            chunk = pairs[page:page + 24]
            cell_w = max(s.shape[1] for s, _ in chunk) * 2 + 12
            cell_h = max(s.shape[0] for s, _ in chunk) + 8
            per = max(1, 2400 // cell_w)
            rows = (len(chunk) + per - 1) // per
            sheet = Image.new("RGBA", (cell_w * per, cell_h * rows), (70, 80, 70, 255))
            for i, (s, o) in enumerate(chunk):
                x, y = (i % per) * cell_w, (i // per) * cell_h
                sheet.alpha_composite(Image.fromarray(s, "RGBA"), (x, y))
                sheet.alpha_composite(Image.fromarray(o, "RGBA"), (x + s.shape[1] + 4, y))
            sheet.save(a.preview.replace(".png", "_%02d.png" % (page // 24)))

if __name__ == "__main__":
    main()
