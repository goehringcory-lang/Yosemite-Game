#!/usr/bin/env python3
"""The storybook finish for the plants trees32 doesn't paint.

    python3 tools/art32/trees32/finish_legacy.py            # every one, in place
    python3 tools/art32/trees32/finish_legacy.py --out DIR  # write elsewhere, to look first
    python3 tools/art32/trees32/finish_legacy.py --list

The trees and most shrubs and flowers are painted by paint.py, where the
finish (kit.FINISH) works on each shape's own shading. About twenty plants
are older drawings (ferns, tall grass, the Valley shrubs, lupine, the
wildflower patches, cattails, corn lily, willow...) and have no painter here,
so this lays the same finish over the picture itself: the shade cooler and
bluer, the light warmer and yellower, more saturated through the middle and
more contrast, the edges that face the sky lit, and the outline a step darker.

It always starts from the pictures as they were at BASE, so running it again
gives the same result.
"""
from __future__ import annotations

import colorsys
import io
import os
import subprocess
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)

import kit  # noqa: E402

# the commit whose pictures are the unfinished originals
BASE = "57db2568"
A = "assets/sprites/ahwahnee/"
NAMES = ["plant_bracken", "plant_cattails", "plant_chamise_a", "plant_chamise_b", "plant_cornlily", "plant_fern_a",
         "plant_fern_b", "plant_lupine", "plant_manzanita", "plant_mushrooms", "plant_paintbrush", "plant_shrub_a",
         "plant_shrub_b", "plant_tall_grass_a", "plant_tall_grass_b", "plant_toyon", "plant_wildflowers_a",
         "plant_wildflowers_b", "plant_wildflowers_c", "plant_willow_low_a", "plant_willow_low_b"]
SEASONS = ("spring", "summer", "fall", "winter")


def files() -> list[str]:
    out = []
    for n in NAMES:
        out.append(A + n + ".png")
        for s in SEASONS:
            p = A + f"seasons/{n}_{s}.png"
            if os.path.exists(os.path.join(ROOT, p)):
                out.append(p)
    return out


def original(path: str) -> np.ndarray:
    data = subprocess.run(["git", "show", f"{BASE}:{path}"], cwd=ROOT, capture_output=True, check=True).stdout
    return np.array(Image.open(io.BytesIO(data)).convert("RGBA"))


def finish(img: np.ndarray) -> np.ndarray:
    out = img.copy()
    a = img[..., 3] > 0
    if not a.any():
        return out
    rgb = img[..., :3].astype(np.float32) / 255.0
    lum = rgb[..., 0] * 0.299 + rgb[..., 1] * 0.587 + rgb[..., 2] * 0.114
    lo, hi = np.percentile(lum[a], 4), np.percentile(lum[a], 96)
    t = np.clip((lum - lo) / max(1e-3, hi - lo), 0, 1)
    # open sky above (two pixels: the art is doubled) and to the left: lit rim
    pad = np.pad(a, 2)
    sky_up = ~pad[:-4, 2:-2] | ~pad[1:-3, 2:-2]
    edge = a & (~pad[1:-3, 2:-2] | ~pad[3:-1, 2:-2] | ~pad[2:-2, 1:-3] | ~pad[2:-2, 3:-1])
    ys, xs = np.nonzero(a)
    cache: dict[tuple, np.ndarray] = {}
    for y, x in zip(ys, xs):
        c = img[y, x, :3]
        tt = float(t[y, x])
        rim = bool(sky_up[y, x]) and tt > 0.4 and not bool(edge[y, x] and not sky_up[y, x])
        ink = bool(edge[y, x]) and tt < 0.25
        key = (int(c[0]), int(c[1]), int(c[2]), round(tt, 2), rim, ink)
        if key not in cache:
            hh, ss, vv = colorsys.rgb_to_hsv(*(c / 255.0))
            k = 1.0 if ss > 0.12 else 0.45
            if ss > 0.08:
                if tt < 0.5:
                    hh = kit._toward(hh, kit.COOL_HUE, (0.5 - tt) * 2 * 0.14 * k)
                else:
                    hh = kit._toward(hh, kit.WARM_HUE, (tt - 0.5) * 2 * 0.13 * k)
                ss = min(1.0, ss * (1.0 + k * (0.1 + 0.2 * np.sin(np.pi * tt))))
            vv = vv * (1.0 + k * (-0.1 + 0.22 * tt ** 1.5))
            if rim:
                vv *= 1.1
                ss *= 0.92
            if ink:
                vv *= 0.72
            cache[key] = np.round(np.array(colorsys.hsv_to_rgb(hh, min(1.0, ss), min(1.0, vv))) * 255)
        out[y, x, :3] = cache[key]
    return out


def main() -> None:
    args = sys.argv[1:]
    if args[:1] == ["--list"]:
        print("\n".join(files()))
        return
    out_dir = args[1] if args[:1] == ["--out"] else None
    if out_dir:
        os.makedirs(out_dir, exist_ok=True)
    for p in files():
        img = finish(original(p))
        dest = os.path.join(out_dir, os.path.basename(p)) if out_dir else os.path.join(ROOT, p)
        Image.fromarray(img, "RGBA").save(dest, optimize=True)
    print("finished", len(files()), "pictures")


if __name__ == "__main__":
    main()
