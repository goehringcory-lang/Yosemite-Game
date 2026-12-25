#!/usr/bin/env python3
"""Prints the Yosemite Museum's exhibit panels as they stand in the room: each
panel's own picture (data/park/museum.json) small, over its lines of text, in
a frame of its gallery's color. The Blender model (tools/blender/rooms,
things.py's museum_panel) wears them.

    python3 tools/museum/panels.py       # writes tools/blender/rooms/art/panel_*.png

A panel that is "held" for tribal review hangs under a cloth: panel_covered.
"""
from __future__ import annotations

import json
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "hubs", "ahwahnee32"))
import pictures  # noqa: E402

ART = os.path.join(ROOT, "tools", "blender", "rooms", "art")
X, Y, W, H = 7, 12, 46, 16  # the picture's place on the panel
# each gallery's frame: dark, middle, lit edge
FRAMES = {"story": None, "land": ("14283a", "1f4260", "4a86ae"), "people": ("3a1a12", "6a2e1c", "b8683a")}
PAPER, INK = (232, 220, 192), (134, 82, 46)
# where a view has no "at" in the data, the part of it that reads this small
SHOTS = {
    "word_gets_out": ("story_village", 1330, 330, 520), "national_park": ("glacier_point", 2280, 330, 620),
    "hetch_hetchy": ("hetch_hetchy", 700, 330, 900), "wild": ("vista_lembert_dome", 900, 210, 800),
}


def rgb(h: str) -> np.ndarray:
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)])


def view(look: dict, name: str) -> np.ndarray:
    at = SHOTS.get(name) or (look["view"], look["at"][0], look["at"][1], look["width"])
    shot = (*at, float(look.get("hour", 12)), int(look.get("season", 1)), 0.15)
    return (pictures.silver if look.get("old") else pictures.oil)(shot, W, H)


def small(im: Image.Image, w: int, h: int, colors: int = 14) -> np.ndarray:
    im = im.convert("RGB").resize((w, h), Image.LANCZOS)
    return np.asarray(im.quantize(colors, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE).convert("RGB"))


def portrait(name: str) -> np.ndarray:
    """A face in an oval mat, on the gallery's green, print to either side."""
    out = np.empty((H, W, 3), np.uint8)
    out[:] = rgb("33513f")
    face = Image.open(os.path.join(ROOT, "assets", "sprites", "portraits", name + ".png")).convert("RGBA")
    face = face.crop((0, 0, face.height, face.height)) if face.width > face.height else face
    back = Image.new("RGBA", face.size, (201, 178, 140, 255))
    back.alpha_composite(face)
    w = back.width
    a = small(back.crop((int(w * 0.18), int(w * 0.12), int(w * 0.82), int(w * 0.76))), H, H)
    x0 = 4
    out[:, x0 - 1:x0 + H + 1] = rgb("d8a63b")
    out[:, x0:x0 + H] = a
    for i, n in enumerate((17, 14, 18, 12)):
        out[2 + i * 4, x0 + H + 5:x0 + H + 5 + n] = rgb("d9c9a6")
    return out


def picture(e: dict) -> np.ndarray:
    look = e.get("picture") or {}
    if look.get("kind") == "vista":
        return view(look, e["id"])
    if look.get("kind") == "portrait":
        return portrait(look["id"])
    im = Image.open(os.path.join(ROOT, "assets", "sprites", "museum", look["art"] + ".png")).convert("RGBA")
    back = Image.new("RGBA", im.size, (20, 24, 31, 255))
    back.alpha_composite(im)
    h = round(im.width * H / W)
    top = round(im.height * (0.66 if look["art"] == "bears" else 0.5) - h / 2)
    return small(back.crop((0, top, im.width, top + h)), W, H)


def framed(base: np.ndarray, gallery: str) -> np.ndarray:
    """The stock green panel with its frame in the gallery's color."""
    a = base.copy()
    tones = FRAMES[gallery]
    if tones is None:
        return a
    c = a[..., :3].astype(int)
    green = (a[..., 3] > 0) & (c[..., 1] > c[..., 0] + 14) & (c[..., 1] >= c[..., 2] - 2)
    green[Y - 1:Y + H + 1, X - 1:X + W + 1] = False
    lum = c.sum(-1)
    for lo, hi, t in ((0, 95, tones[0]), (95, 200, tones[1]), (200, 800, tones[2])):
        m = green & (lum >= lo) & (lum < hi)
        a[m, :3] = rgb(t)
    return a


def covered(base: np.ndarray) -> np.ndarray:
    """A panel under a linen cloth, its folds hanging from the top edge."""
    a = framed(base, "people")
    folds = np.array([0, 1, 1, 2, 1, 0, -1, -1, 0, 1])
    linen = [rgb(h) for h in ("a48c66", "c2ab82", "d9c6a0", "e8dabb", "f3ead2")]
    for x in range(2, 58):
        foot = 44 + int(round(1.6 * np.sin(x * 0.55) + 0.8 * np.sin(x * 1.3 + 1)))
        for y in range(0, foot):
            f = folds[(x + (y // 14)) % 10]
            t = 2 + f - (1 if y > foot - 3 else 0) + (1 if y < 2 else 0)
            a[y, x, :3] = linen[int(np.clip(t, 0, 4))]
            a[y, x, 3] = 255
        a[foot - 1, x, :3] = rgb("7a6446")
    # a card pinned to it
    a[15:27, 19:41, :3] = rgb("8a7048")
    a[15:26, 19:40, :3] = PAPER
    for i, n in enumerate((15, 12, 14)):
        a[18 + i * 3, 22:22 + n, :3] = INK
    a[14:16, 29:31, :3] = rgb("962a12")
    return a


def main() -> None:
    base = np.asarray(Image.open(os.path.join(ART, "panel.png")).convert("RGBA"))
    data = json.load(open(os.path.join(ROOT, "data", "park", "museum.json")))
    Image.fromarray(covered(base)).save(os.path.join(ART, "panel_covered.png"))
    Image.fromarray(framed(base, "people")).save(os.path.join(ART, "panel_weavers.png"))
    for e in data["exhibits"]:
        if e.get("held") or e.get("kind", "panel") != "panel":
            continue
        a = framed(base, e["gallery"])
        a[Y:Y + H, X:X + W, :3] = picture(e)
        Image.fromarray(a).save(os.path.join(ART, "panel_%s.png" % e["id"]))


if __name__ == "__main__":
    main()
