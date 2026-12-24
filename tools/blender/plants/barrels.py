"""The flower barrels at Curry Village and the Village doors, out of bloom.

  python tools/blender/plants/barrels.py [--out DIR]

The barrel in flower is a prop (tools/blender/props, curry/planter_0 to 3).
This stands the same barrel on the same foot and plants it for fall and
winter: curry/seasons/planter_N_fall.png and planter_N_winter.png, which
SeasonalDressing puts out in their time. The snow cap shader
lays more on them as it deepens.
"""
from __future__ import annotations

import argparse
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../props"))

import camp  # noqa: E402,F401  (first: kit brings in a folder with another camp.py)
import kit  # noqa: E402
from goods import cask  # noqa: E402
from grounds import bloom, bush  # noqa: E402
from studio import Mat, ball, lathe, rnd, rod  # noqa: E402

COLOURS = ("purple", "red", "blue", "white")


def tub(w: float, h: float, top: str = "soil") -> float:
    """The barrel, as grounds.planter() has it, filled with [top]."""
    b = h * 0.5
    cask(w / 2, w * 0.3, w / 2 - 3, b, hoops=(0.2, 0.72))
    lathe(w / 2, w * 0.3, [(w / 2 - 6, b + 0.4), (w / 2 - 8, b + 1.4), (0.1, b + 1.8)], top, 24)
    return b


def fall(w, h, ramp, seed):
    """Leaves gone rusty, and the last few flowers."""
    b = tub(w, h)
    for i in range(7):
        a = i / 7 * math.tau
        bush((w / 2 + (w / 2 - 7) * math.cos(a), w * 0.3 + 6 * math.sin(a), b + 1.8), (5.2, 5, 3.8), i + seed, 18, "leaf" if (i + seed) % 3 == 0 else "orange")
    for i in range(4):
        a = i * 2.4 + seed
        bloom(w / 2 + (w / 2 - 9) * 0.7 * math.cos(a), w * 0.3 - 2 + 4 * math.sin(a), b + 6 + 2.5 * rnd(i, seed), 2.3, "white" if i == 0 else ramp)


def winter(w, h, ramp, seed):
    """Cut back to the stalks, with snow in the barrel."""
    b = tub(w, h, "snow")
    for i in range(6):
        x, y = w / 2 + (i - 2.5) * (w - 18) / 6, w * 0.3 + (3 if i % 2 else -3)
        top = b + 5.5 + 3.5 * rnd(i, seed, 1)
        lean = 2.4 * (rnd(i, seed, 2) - 0.5)
        rod((x, y, b + 1), (x + lean, y, top), 0.75, Mat("darkwood", "matte", thin=1.2, gain=1.25), sides=5)
    for i in range(3):
        a = i * 2.1 + seed
        ball((w / 2 + (w / 2 - 10) * math.cos(a), w * 0.3 - 2 + 2 * math.sin(a), b + 1.6), (4.5, 3, 1.8), Mat("snow", "paint", gain=1.2), 12)


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--out", default="")
    out = p.parse_args().out or os.path.join(kit.ROOT, kit.SPRITES, "curry/seasons")
    os.makedirs(out, exist_ok=True)
    for i, ramp in enumerate(COLOURS):
        for f in (fall, winter):
            name = "curry/seasons/planter_%d_%s" % (i, f.__name__)
            # the room of the one in flower; cut back, it doesn't fill it
            kit.NEW_SEASONS[name] = "curry/planter_%d" % i
            kit.prop(name, ramp=ramp, seed=i, fit=f is fall)(f)
            kit.paint(name).save(os.path.join(out, os.path.basename(name) + ".png"))


if __name__ == "__main__":
    main()
