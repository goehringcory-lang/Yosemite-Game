#!/usr/bin/env python3
"""Takes the dither and speckle out of the outdoor props that weren't redrawn.

Cars, camp gear, benches, bridges and the like were shaded with a checker of
two colours, which fizzes beside the clean people, ground and buildings. This
settles each checker into one of its two colours and drops lone odd pixels, so
every surface is a few flat planes. The outline, size and feet don't move.

  python3 tools/art32/calm_props.py              every prop in calm_props.txt
  python3 tools/art32/calm_props.py --out DIR    write there instead

Running it again changes nothing more. New props can be added to the list.
"""
from __future__ import annotations

import argparse
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "buildings32"))
import kit  # noqa: E402
from pixel32 import nearest2x  # noqa: E402

LIST = os.path.join(HERE, "calm_props.txt")


def around(a: np.ndarray) -> list[np.ndarray]:
    """The eight neighbours of every cell: four sides, then four corners."""
    p = np.pad(a, 1, constant_values=-1)
    side = [p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]]
    return side + [p[:-2, :-2], p[:-2, 2:], p[2:, :-2], p[2:, 2:]]


def window(mask: np.ndarray, r: int = 2) -> np.ndarray:
    """How many True cells lie within `r` cells of each one."""
    p = np.pad(mask.astype(int), r)
    c = np.pad(p.cumsum(0).cumsum(1), ((1, 0), (1, 0)))
    n = 2 * r + 1
    return c[n:, n:] - c[:-n, n:] - c[n:, :-n] + c[:-n, :-n]


def calm(ids: np.ndarray, lum: np.ndarray, passes: int = 10) -> np.ndarray:
    """`ids` are palette numbers (0 is clear), `lum` each one's brightness.

    A cell is loose when no side touches its own colour. Loose cells that come
    in a pattern are dither: each takes the colour that fills more of the area
    around it, the darker one if it's even. Far apart in brightness, it takes
    a fuller pattern to count, so rivets, eyes and lettering are left alone.
    """
    a = ids.copy()
    for turn in range(passes):
        before = a.copy()
        n = around(a)
        loose = (a > 0) & ~((n[0] == a) | (n[1] == a) | (n[2] == a) | (n[3] == a))
        if not loose.any():
            break
        kin = np.zeros(a.shape, int)            # loose cells of my colour nearby
        fill = {}
        for c in np.unique(a[loose]):
            m = loose & (a == c)
            kin[m] = window(m)[m]
        for c in np.unique(a[a > 0]):
            fill[c] = window(a == c)
        out = a.copy()
        for y, x in zip(*np.where(loose)):
            me = a[y, x]
            side = [n[i][y, x] for i in range(4) if n[i][y, x] > 0]
            if len(side) < 3:
                continue
            other = max(set(side), key=lambda c: (side.count(c), -abs(lum[c] - lum[me])))
            gap = abs(lum[other] - lum[me])
            if side.count(other) < 2 or (kin[y, x] < 3 and gap > 32) or (kin[y, x] < 4 and gap > 75):
                continue
            tip = 1.5 if lum[other] < lum[me] else -1.5
            if fill[other][y, x] + tip >= fill[me][y, x]:
                out[y, x] = other
        a = out
        if np.array_equal(a, before):
            break
    return a


def settle(pic: np.ndarray) -> np.ndarray:
    """The picture with its dither settled, at whatever grain it's given in."""
    flat = pic.reshape(-1, 4).copy()
    flat[flat[:, 3] == 0] = 0
    colours, ids = np.unique(np.vstack([[[0, 0, 0, 0]], flat]), axis=0, return_inverse=True)
    ids = ids.reshape(-1)[1:].reshape(pic.shape[:2])        # clear sorts first, as 0
    lum = colours[:, :3].astype(float) @ (0.299, 0.587, 0.114)
    out = calm(ids, lum)
    new = pic.copy()
    m = out != ids
    new[m] = colours[out[m]]
    return new


def finish(pic: np.ndarray) -> np.ndarray:
    """Settles the fine dither some pictures carry, then the art grid's own."""
    pic = settle(pic)
    h, w = pic.shape[:2]
    if h % 2 or w % 2:
        return pic
    q = pic.reshape(h // 2, 2, w // 2, 2, 4).transpose(0, 2, 1, 3, 4).reshape(h // 2, w // 2, 4, 4)
    art = q[:, :, 0].copy()
    mixed = ~(q == q[:, :, :1]).all(axis=(2, 3))
    for y, x in zip(*np.where(mixed)):          # a rounded step goes by its main colour
        cell = [tuple(c) for c in q[y, x]]
        art[y, x] = max(cell, key=lambda c: (cell.count(c), c[3]))
    new = settle(art)
    # only what changed is repainted: everything else stays pixel for pixel
    m = np.repeat(np.repeat((new != art).any(axis=2), 2, 0), 2, 1)
    big = nearest2x(new)
    pic[m] = big[m]
    return pic


# Places where the old shading had slid into another colour altogether: what
# to swap, and where (x0, y0, x1, y1 in pixels).
RED, DEEP, BROWN = (198, 79, 67), (168, 68, 56), (76, 50, 34)
CREAM, GREY = (248, 238, 218), (197, 190, 176)
SWAPS = {
    "wawona/stagecoach.png": [((36, 26, 124, 50), BROWN, RED), ((36, 50, 124, 62), BROWN, DEEP), ((36, 50, 124, 62), RED, DEEP),
                              ((36, 26, 60, 50), CREAM, RED)],
    "curry/pool.png": [((110, 60, 152, 80), RED, GREY)],
}


def swap(rel: str, pic: np.ndarray) -> np.ndarray:
    for (x0, y0, x1, y1), a, b in SWAPS.get(rel, []):
        part = pic[y0:y1, x0:x1]
        part[(part[..., :3] == a).all(axis=2) & (part[..., 3] > 0), :3] = b
    if rel == "wawona/stagecoach.png":          # its lettering ran under the wheel
        part = pic[50:60, 36:114]
        gold = (part[..., :3] == (241, 207, 106)).all(axis=2) | (part[..., :3] == (44, 27, 26)).all(axis=2)
        gold[:, 36:39] = False                  # not the door's edge
        part[gold, :3] = DEEP
        cv = kit.Canvas(pic.shape[1] // 2, pic.shape[0] // 2)
        kit.letters(cv, 19, 25, "U.S. MAIL", ("gold", 3), narrow=True)
        big = nearest2x(cv.picture()[::2, ::2])
        m = big[..., 3] > 0
        pic[m] = big[m]
    return pic


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out")
    a = ap.parse_args()
    n = 0
    props = [r for r in (line.split("#")[0].strip() for line in open(LIST)) if r]
    for rel in list(props):                     # and the same prop under snow
        folder, leaf = os.path.split(rel)
        snowy = f"{folder}/seasons/{leaf[:-4]}_snow.png"
        if os.path.exists(os.path.join(ROOT, "assets", "sprites", snowy)):
            props.append(snowy)
    for rel in props:
        path = os.path.join(ROOT, "assets", "sprites", rel)
        old = np.array(Image.open(path).convert("RGBA"))
        new = finish(old)
        while True:                             # until there is nothing left to settle
            again = finish(new.copy())
            if np.array_equal(again, new):
                break
            new = again
        new = swap(rel, new)
        if np.array_equal(new, old):
            continue
        out = os.path.join(a.out or os.path.join(ROOT, "assets", "sprites"), rel)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        Image.fromarray(new, "RGBA").save(out)
        print(os.path.relpath(path, ROOT))
        n += 1
    print(n, "props calmed", file=sys.stderr)


if __name__ == "__main__":
    main()
