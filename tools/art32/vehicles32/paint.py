#!/usr/bin/env python3
"""Paints the park's vehicles, boats and bridges at full size (one art pixel
is one game pixel), over the pictures the scenes already use.

    python3 tools/art32/vehicles32/paint.py [group ...] [--out DIR]

Groups: cars, rides, bridges, lift, boats. Then run tools/normals/normals.py on
the files that have normals, and Godot --import.

Most of these pictures are now modelled in Blender (tools/blender/props/), so
don't run this over the game's files; use --out.
"""
from __future__ import annotations

import argparse
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
SPRITES = os.path.join(ROOT, "assets", "sprites")


def cars_group():
    import cars
    for folder in cars.FLEET:
        for i in range(12):
            yield f"{folder}/car_{i}", cars.paint(folder, i)


def table(module):
    def made():
        m = __import__(module)
        for name, fn in m.PICTURES.items():
            yield name, fn()
    return made


GROUPS = {"cars": cars_group, "rides": table("rides"), "bridges": table("bridges"),
          "lift": table("lift"), "boats": table("boats")}


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("groups", nargs="*")
    ap.add_argument("--out")
    args = ap.parse_args()
    for g in args.groups or GROUPS:
        for name, art in GROUPS[g]():
            path = os.path.join(args.out or SPRITES, name + ".png")
            os.makedirs(os.path.dirname(path), exist_ok=True)
            art.save(path)


if __name__ == "__main__":
    main()
