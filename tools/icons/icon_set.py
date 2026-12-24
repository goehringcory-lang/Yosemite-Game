#!/usr/bin/env python3
"""Draws every backpack, shop and journal icon, natively: one art pixel is one
game pixel (the 2026-12-21 art standard).

Each icon is a list of shapes (tools/icons/native/specs/*.py) that
native/painter.py paints three times, never scaling a picture. Menus are
CanvasLayers at 2x (UiScale), so art shown at N menu pixels is painted 2N:

- 64x64 for the 32 px slot (assets/sprites/items_menu.png);
- 32x32 for the 16 px rows on cards and toasts, written over the game's own
  PNGs (targets.json);
- 24x24 for the same thing lying in the world, which is 1:1
  (assets/sprites/items_world.png).

data/art/items.json says which cell is which (scripts/story/item_art.gd).

Rules (checked here and by tests/icon_set_test): only the 46 palette
colours, one closed 2c1b1a rim, light from the upper left, no part-clear
pixels, the 32 px drawing inside the middle 28x28.

    python3 tools/icons/icon_set.py                    # write every icon
    python3 tools/icons/icon_set.py --only cam,rope    # just these keys
    python3 tools/icons/icon_set.py --preview out.png  # sheet on menu paper
    python3 tools/icons/icon_set.py --check            # rules check, writes nothing
"""
from __future__ import annotations

import json
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(HERE, "native"))
import painter  # noqa: E402
import render  # noqa: E402

TARGETS = os.path.join(HERE, "targets.json")
ATLASES = {"menu": ("assets/sprites/items_menu.png", 64), "world": ("assets/sprites/items_world.png", 24)}
CELLS_JSON = os.path.join(ROOT, "data", "art", "items.json")
COLS = 16
PALETTE_SET = {tuple(int(v) for v in c) for c in painter.N.values()}


def check(a: np.ndarray) -> list[str]:
    """What breaks the rules on a finished 32 px icon."""
    bad = []
    solid = a[..., 3] > 0
    if not solid.any():
        return ["empty"]
    ys, xs = np.nonzero(solid)
    if ys.min() < 2 or xs.min() < 2 or ys.max() > 29 or xs.max() > 29:
        bad.append("outside the 28 px box")
    if any(tuple(int(v) for v in p[:3]) not in PALETTE_SET for p in a[solid]):
        bad.append("off palette")
    pad = np.pad(solid, 1)
    edge = solid & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
    if not (a[edge][:, :3] == painter.RIM).all():
        bad.append("rim not closed")
    return bad


def main() -> int:
    args = sys.argv[1:]
    specs = render.load()
    every = [t for t in json.load(open(TARGETS)) if t["src"]]
    missing = [t["key"] for t in every if t["key"] not in specs]
    if missing:
        raise SystemExit("no drawing for: %s" % ", ".join(missing))
    targets = every
    if "--only" in args:
        keys = set(args[args.index("--only") + 1].split(","))
        targets = [t for t in every if t["key"] in keys]
    built = {t["key"]: painter.paint(specs[t["key"]](), 32, t["key"]) for t in targets}
    problems = {k: check(a) for k, a in built.items()}
    for k, p in problems.items():
        if p:
            print("%-28s %s" % (k, ", ".join(p)))
    if "--preview" in args:
        render.sheet([t["key"] for t in targets], specs, args[args.index("--preview") + 1])
        return 0
    if "--check" in args:
        return 1 if any(problems.values()) else 0

    sheets: dict[str, np.ndarray] = {}
    for t in targets:
        path = os.path.join(ROOT, t["src"])
        if t["region"]:
            if t["src"] not in sheets:
                sheets[t["src"]] = np.array(Image.open(path).convert("RGBA"))
            x, y, w, h = t["region"]
            assert (w, h) == (32, 32), t
            sheets[t["src"]][y:y + h, x:x + w] = built[t["key"]]
        else:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            Image.fromarray(built[t["key"]], "RGBA").save(path)
    for src, a in sheets.items():
        Image.fromarray(a, "RGBA").save(os.path.join(ROOT, src))

    # the atlases are always written whole: cells move as keys are added
    cells = {}
    for i, t in enumerate(every):
        rx, ry = t["region"][:2] if t["region"] else (0, 0)
        cells["res://%s|%d,%d" % (t["src"], rx, ry)] = [i % COLS, i // COLS]
    rows = (len(every) + COLS - 1) // COLS
    for src, size in ATLASES.values():
        atlas = np.zeros((rows * size, COLS * size, 4), np.uint8)
        for i, t in enumerate(every):
            x, y = (i % COLS) * size, (i // COLS) * size
            atlas[y:y + size, x:x + size] = painter.paint(specs[t["key"]](), size, t["key"])
        Image.fromarray(atlas, "RGBA").save(os.path.join(ROOT, src))
    os.makedirs(os.path.dirname(CELLS_JSON), exist_ok=True)
    with open(CELLS_JSON, "w") as f:
        json.dump(cells, f, indent="\t", sort_keys=True)
        f.write("\n")
    print("wrote %d icons" % len(built))
    return 0


if __name__ == "__main__":
    sys.exit(main())
