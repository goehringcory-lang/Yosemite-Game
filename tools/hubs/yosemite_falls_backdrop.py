#!/usr/bin/env python3
"""Paints the water of Upper Yosemite Fall, as the Village sees it, in the
Lower Fall's colours: animation frames that SeasonalFalls dries up with the
others. The cliff it comes over, from the Lost Arrow to Eagle Peak, is
tools/blender/bake_backdrops.py's upper_falls, which has the notch it pours
through at column FALL_X, row LIP. (The frames in the game went through a
later pass that matched them to its palette.)

Writes assets/sprites/buildings/upper_yosemite_fall_N.png (FRAMES frames).

    python3 tools/hubs/yosemite_falls_backdrop.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
FALL = ROOT / "assets/sprites/buildings/upper_yosemite_fall_%d.png"

# How many rows of the cliff stand over the map (its bottom is y = 0), and
# where the water leaves the rim: a little west of the Lower Fall, as from the
# Village.
HEIGHT = 204
FALL_X, LIP = 1404, 55
FRAMES = 6
# The frames are this wide, centred on FALL_X.
FALL_W = 56

# The Lower Fall's water, light to deep.
FOAM = (245, 238, 224)
WHITE = (214, 241, 238)
PALE = (159, 216, 217)
BLUE = (99, 179, 198)


def _wobble(y: float, seed: float, scale: float) -> float:
    return np.sin(y / scale + seed) * 0.6 + np.sin(y / (scale * 0.37) + seed * 2.3) * 0.4


def fall_frames(top: int, bottom: int) -> list[Image.Image]:
    """The water from the lip to the bench: a ribbon that leaves the notch
    narrow, spreads and sways as it drops, with streaks running down it frame
    to frame and spray at the foot."""
    w = FALL_W
    h = bottom - top + 14
    frames = []
    rng = np.random.default_rng(2425)
    # streaks: long vertical runs of light and shade
    streak = rng.random((h + 96, w))
    for x in range(w):
        for y in range(1, h + 96):
            streak[y, x] = streak[y - 1, x] * 0.8 + streak[y, x] * 0.2
    for f in range(FRAMES):
        im = np.zeros((h, w, 4), dtype=np.uint8)
        frng = np.random.default_rng(f + 11)
        for y in range(h):
            t = min(y / max(h - 14, 1), 1.0)
            cx = w / 2 + 3.0 * t * _wobble(y, 0.6, 19.0)
            left = cx - (4.5 + t * 9.0 + 1.8 * _wobble(y, 1.9, 6.0) * t)
            right = cx + (4.5 + t * 9.5 + 1.8 * _wobble(y, 4.1, 7.0) * t)
            for x in range(w):
                if x + 0.5 < left or x + 0.5 > right:
                    # loose water peeling off the edges
                    d = min(abs(x + 0.5 - left), abs(x + 0.5 - right))
                    if d < 2.5 and t > 0.2 and frng.random() < 0.18:
                        im[y, x] = (*PALE, 255)
                    continue
                n = streak[(y - f * 4) % (h + 96), x]
                d = min(x + 0.5 - left, right - x - 0.5)
                if d < 1.0:
                    c = BLUE if n < 0.45 else PALE
                elif n > 0.62:
                    c = FOAM
                elif n > 0.47:
                    c = WHITE
                elif n > 0.38:
                    c = PALE
                else:
                    c = BLUE
                im[y, x] = (*c, 255)
        # spray where it lands on the bench
        for i in range(90):
            x = int(frng.normal(w / 2, 8))
            y = h - 1 - int(abs(frng.normal(0, 7)))
            if 0 <= x < w and 0 <= y < h:
                im[y, x] = (*(FOAM if frng.random() < 0.5 else WHITE), 255)
        frames.append(Image.fromarray(im, "RGBA"))
    return frames


def main() -> None:
    for i, im in enumerate(fall_frames(LIP, HEIGHT - 4)):
        im.save(str(FALL) % i, optimize=True)
    print("painted", FRAMES, "frames; they hang at x", FALL_X - FALL_W // 2, "y", LIP - HEIGHT)


if __name__ == "__main__":
    main()
