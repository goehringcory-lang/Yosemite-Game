#!/usr/bin/env python3
"""Paints the falls of the Grand Canyon of the Tuolumne from above, natively at 32px.

Below Glen Aulin the Tuolumne runs north-west down a staircase of polished
granite, and each step is a fall of its own kind:

- California Falls: stepped cascades, short white drops over a run of
  ledges with green troughs between them.
- LeConte Falls: a wide sheet fanning over a broad, tilted granite apron.
- Waterwheel Falls: a long, straight, steep slide, the biggest of the three.

And the waterwheels themselves (waterwheel_plume_N.png): where the slide
hits a groove at high water it throws a curl of white water up and back
upstream, 15 to 40 feet high, turning like a wheel. The builder stands them
along Waterwheel and LeConte Falls; scripts/world/waterwheel_plume.gd shows
them only while the snowmelt runs high (late spring into July).

The slides use the same painter as Glen Aulin's cascades
(tools/hubs/glen_aulin_cascades.py). Written to
assets/sprites/tuolumne_canyon/water/ (kept out of the 16px upgrade);
tools/hubs/build_grand_canyon_tuolumne.gd lays them over the river, each
centred on the middle of its axis. Run by
tools/hubs/rebuild_grand_canyon_tuolumne.sh before the builder.

    python3 tools/hubs/tuolumne_canyon_water.py
"""
import importlib.util
import math
import os

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
OUT = os.path.join(ROOT, "assets", "sprites", "tuolumne_canyon", "water")

_spec = importlib.util.spec_from_file_location("glen_aulin_cascades", os.path.join(HERE, "glen_aulin_cascades.py"))
GA = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(GA)

FRAMES = GA.FRAMES

# Each axis runs from lower right (upstream) to upper left; the middle of the
# axis is the middle of the picture, so the builder can centre it.
FALLS = {
    "california_falls": dict(size=(384, 256), p_in=(352, 220), p_out=(32, 36), half=(20, 34),
                             ledges=[0.1, 0.2, 0.31, 0.42, 0.53, 0.64, 0.75, 0.86], seed=1871),
    "leconte_falls": dict(size=(448, 288), p_in=(416, 236), p_out=(32, 52), half=(18, 92),
                          ledges=[0.62, 0.86], seed=1872),
    "waterwheel_falls": dict(size=(832, 432), p_in=(800, 400), p_out=(32, 32), half=(18, 30),
                             ledges=[0.18, 0.3, 0.42, 0.53, 0.64, 0.74, 0.84], seed=1873),
}

PLUME_SIZE = (88, 96)
FOAM = [GA.hexrgb(c) for c in ("6fb3ad", "b8dcd8", "dcefec", "f6fbfa")]


def plume(k):
    """One frame of a waterwheel: a curl of white water thrown up off a
    groove and back over itself, upstream (to the right, the river running
    up-left), seen from above and a little south. The bright crest runs
    round the curl from frame to frame."""
    w, h = PLUME_SIZE
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    # the curl's centre, above where it leaves the water at the lower left
    cx, cy, r = 46.0, 50.0, 30.0
    dx = xs + 0.5 - cx
    dy = ys + 0.5 - cy
    dist = np.sqrt(dx * dx + dy * dy)
    ang = np.arctan2(-dy, dx)  # 0 right, pi/2 up
    # the arc: from the lower left (where it leaves the slide), up over the
    # top and down the right side, thinning as it falls back
    start, end = math.radians(215), math.radians(-35)
    a = np.where(ang < math.radians(-90), ang + 2 * math.pi, ang)
    along = np.clip((start - a) / (start - end), 0, 1)
    on_arc = (a <= start) & (a >= end)
    thick = 9.5 * (1.0 - along * 0.55)
    band = np.abs(dist - r) < thick
    rough = GA.noise1(along * 40.0 + 3.0, 1874) * 2.0
    band = band & (np.abs(dist - r - rough) < thick)
    t = np.full((h, w), 0.6, np.float32)
    # the crest of the wheel, travelling round it
    crest = (along * FRAMES - k) % FRAMES
    t += np.where(crest < 1.2, 0.4, 0.0)
    # lit on the outside and the top, shaded underneath
    t += (dist - r) / thick * 0.15 + np.clip(-dy / r, 0, 1) * 0.15
    idx = np.clip(np.round(t * (len(FOAM) - 1)), 0, len(FOAM) - 1).astype(int)
    pal = np.stack(FOAM)
    rgb = pal[idx]
    edge = np.clip((thick - np.abs(dist - r)) / 3.0, 0, 1)
    thresh = GA.BAYER[(ys.astype(int) % 4), (xs.astype(int) % 4)]
    alpha = (band & on_arc & (edge * (1.0 - along * 0.35) > thresh * 0.9)).astype(np.float32)
    # spray flung off the outside of the curl, and falling on the right
    near = on_arc & (dist >= r + thick * 0.6) & (dist < r + thick + 8)
    speck = near & (GA.hash2(xs, ys, 1875 + k * 31) > 0.9)
    fall = (xs > cx + r * 0.5) & (ys > cy) & (ys < h - 6) & (np.abs(xs - (cx + r * 0.9)) < 9)
    speck = speck | (fall & (GA.hash2(xs, ys + k * 7, 1876) > 0.88))
    # the boil where it leaves the water
    boil = ((xs - 20) ** 2 / 256 + (ys - (h - 12)) ** 2 / 49) < 1.0
    rgb[speck | boil] = FOAM[3]
    alpha = np.maximum(alpha, (speck * 0.85))
    alpha = np.maximum(alpha, boil & (GA.hash2(xs // 2, ys // 2, 1877 + k) > 0.35))
    out = np.dstack([rgb, alpha * 255]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, spec in FALLS.items():
        for k in range(FRAMES):
            path = os.path.join(OUT, "%s_%d.png" % (name, k))
            GA.frame(spec, k).save(path)
            print("wrote", os.path.relpath(path, ROOT))
    for k in range(FRAMES):
        path = os.path.join(OUT, "waterwheel_plume_%d.png" % k)
        plume(k).save(path)
        print("wrote", os.path.relpath(path, ROOT))


if __name__ == "__main__":
    main()
