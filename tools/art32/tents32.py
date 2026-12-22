#!/usr/bin/env python3
"""The canvas finish: tents that read as sewn canvas, not blank white boxes.

The High Sierra Camp tents, the Curry tent cabins and the dining tents are
big flat planes of one cream. This pass keeps their shapes and palette and
adds what real wall tents have:

- sewn seams: panel lines one step darker, running down the roof and the
  wall (every ~11 px, kept off the door and window by only touching canvas);
- a slight billow: panels alternate a step lighter, so the roof is not one
  slab;
- a mud splash along the skirt where rain bounces off the ground.

Only colours of the palette are used. Canvas is found as the big connected
areas of the cream/grey colours (stone, doors and glass are never touched).

    python3 tools/art32/tents32.py FILE...                  # finish these
    python3 tools/art32/tents32.py --all                    # every canvas tent
    python3 tools/art32/tents32.py --preview OUT.png FILE...    # before/after, no writes

Finished pictures' checksums go in tents32.json, so a rerun only finishes new
or redrawn art.
"""
from __future__ import annotations

import argparse
import glob
import hashlib
import json
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from snow_roofs import painted  # noqa: E402  (buildings32 draws these tents itself)

ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
DONE_FILE = os.path.join(HERE, "tents32.json")

CREAM = (245, 238, 224)
G6 = (228, 221, 204)
G5 = (189, 184, 174)
G4 = (147, 145, 143)
G3 = (106, 106, 112)
TAN3 = (176, 146, 95)
TAN2 = (134, 105, 75)
TAN1 = (94, 74, 56)
BARK2 = (71, 48, 31)
CANVAS = [CREAM, G6, G5, G4]
DARKER = {CREAM: G6, G6: G5, G5: G4, G4: G3}
LIGHTER = {G6: CREAM, G5: G6, G4: G5}

SKIP_PARTS = ("glow", "normal", "snow", "_light")
PATTERNS = [
    "assets/sprites/vogelsang/hsc_tent_*.png", "assets/sprites/vogelsang/dining_tent.png",
    "assets/sprites/merced_lake/guest_tent_*.png", "assets/sprites/merced_lake/crew_tent.png",
    "assets/sprites/merced_lake/dining_tent.png", "assets/sprites/may_lake/hsc_tent_*.png",
    "assets/sprites/may_lake/staff_tent_*.png", "assets/sprites/tuolumne/glen_aulin_tent_cabin_*.png",
    "assets/sprites/tuolumne/glen_aulin_staff_tent_*.png", "assets/sprites/tuolumne/sunrise_tent_cabin_*.png",
    "assets/sprites/white_wolf/tent_cabin_*.png", "assets/sprites/curry/tent_cabin_*.png",
]


def sha(path: str) -> str:
    with open(path, "rb") as f:
        return hashlib.sha1(f.read()).hexdigest()


def all_files() -> list[str]:
    out = []
    for pat in PATTERNS:
        for p in sorted(glob.glob(os.path.join(ROOT, pat))):
            if not any(s in os.path.basename(p) for s in SKIP_PARTS) and not painted(p):
                out.append(p)
    return out


def components(mask: np.ndarray) -> np.ndarray:
    """Mask of the connected areas of `mask` that hold at least 100 pixels."""
    h, w = mask.shape
    seen = np.zeros_like(mask)
    keep = np.zeros_like(mask)
    for y in range(h):
        for x in range(w):
            if not mask[y, x] or seen[y, x]:
                continue
            stack = [(y, x)]
            seen[y, x] = True
            cells = []
            while stack:
                cy, cx = stack.pop()
                cells.append((cy, cx))
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        stack.append((ny, nx))
            if len(cells) >= 100:
                for cy, cx in cells:
                    keep[cy, cx] = True
    return keep


def finish(img: Image.Image) -> Image.Image:
    a = np.array(img.convert("RGBA"))
    h, w = a.shape[:2]
    rgb = a[:, :, :3]
    canvas = np.zeros((h, w), bool)
    for c in CANVAS:
        canvas |= (rgb == np.array(c)).all(axis=2)
    canvas &= a[:, :, 3] > 0
    canvas = components(canvas)
    if canvas.sum() < 300:
        return img
    cols = np.where(canvas.any(axis=0))[0]
    x0, x1 = int(cols.min()), int(cols.max())
    span = x1 - x0 + 1
    period = 11 if span < 120 else 14
    out = a.copy()
    roof_line = {}
    for xx in range(w):
        ys = np.where(canvas[:, xx])[0]
        roof_line[xx] = int(ys.min() + 0.45 * (ys.max() - ys.min())) if len(ys) else 0
    seam_x = set()
    x = x0 + period // 2
    while x < x1 - 2:
        seam_x.add(x)
        x += period
    for y in range(h):
        for xx in range(w):
            if not canvas[y, xx]:
                continue
            col = tuple(int(v) for v in rgb[y, xx])
            panel = (xx - x0) // period
            new = col
            if xx in seam_x:
                new = DARKER.get(col, col)
                if y < roof_line[xx]:
                    new = DARKER.get(new, new)
            elif panel % 2 == 1 and col in LIGHTER and (y + xx) % 2 == 0:
                new = LIGHTER[col]
            out[y, xx, :3] = new
    # mud splash along the skirt: lowest canvas rows of each column
    for xx in range(w):
        ys = np.where(canvas[:, xx])[0]
        if len(ys) == 0:
            continue
        bottom = int(ys.max())
        for dy in range(2):
            yy = bottom - dy
            if yy < 0 or not canvas[yy, xx]:
                continue
            hv = (xx * 7 + yy * 13 + xx * yy) % 10
            if hv < (6 if dy == 0 else 3):
                out[yy, xx, :3] = TAN3 if dy == 0 else G5
    return Image.fromarray(out)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("files", nargs="*")
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--preview")
    args = ap.parse_args()
    files = all_files() if args.all else [os.path.abspath(f) for f in args.files]
    done = {}
    if os.path.exists(DONE_FILE):
        done = json.load(open(DONE_FILE))
    sheet = []
    changed = 0
    for path in files:
        rel = os.path.relpath(path, ROOT)
        if not args.preview and done.get(rel) == sha(path):
            continue
        before = Image.open(path).convert("RGBA")
        after = finish(before)
        sheet.append((before, after))
        if args.preview:
            continue
        after.save(path)
        done[rel] = sha(path)
        changed += 1
    if args.preview and sheet:
        z = 3
        wd = sum(b.width * z + 12 for b, _ in sheet)
        ht = max(b.height for b, _ in sheet) * z * 2 + 12
        c = Image.new("RGBA", (wd, ht), (120, 140, 90, 255))
        x = 0
        for b, a_ in sheet:
            for row, im in enumerate((b, a_)):
                j = im.resize((im.width * z, im.height * z), Image.NEAREST)
                c.paste(j, (x, row * (ht // 2)), j)
            x += b.width * z + 12
        c.save(args.preview)
    if not args.preview:
        with open(DONE_FILE, "w") as f:
            json.dump(done, f, indent=1, sort_keys=True)
        print("finished", changed, "pictures")


if __name__ == "__main__":
    main()
