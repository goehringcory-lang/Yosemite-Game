#!/usr/bin/env python3
"""Repaints the outdoor props, camp gear and signs at one cell per pixel.

    python3 tools/art32/outdoor32/paint.py                 every prop
    python3 tools/art32/outdoor32/paint.py chair rail ...  names containing these
    python3 tools/art32/outdoor32/paint.py --out DIR       write there instead

Each painter is handed the box the old picture filled (read from git at
SOURCE_REV, so reruns are stable) and draws inside it: nothing moves, and
collisions, doors and lamps need no change. Then run
tools/normals/normals.py on the pictures that have normals, and import.

Most of these pictures are now modelled in Blender (tools/blender/props/), so
don't run this over the game's files; use --out.
"""
from __future__ import annotations

import io
import os
import subprocess
import sys
import zlib

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import variants  # noqa: E402
from draw import Canvas  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
SPRITES = "assets/sprites/"
SOURCE_REV = "5451641b"

PROPS: dict[str, tuple] = {}


def prop(*names: str, frames: int = 1, whole: bool = False, **kw):
    """Register a painter f(cv, x0, y0, w, h, **kw) for these pictures."""
    def add(f):
        for n in names:
            PROPS[n] = (f, frames, whole, kw)
        return f
    return add


def old(name: str) -> np.ndarray:
    data = subprocess.run(["git", "show", f"{SOURCE_REV}:{SPRITES}{name}.png"], cwd=ROOT,
                          capture_output=True, check=True).stdout
    return np.array(Image.open(io.BytesIO(data)).convert("RGBA"))


def paint(name: str) -> Image.Image:
    f, frames, whole, kw = PROPS[name]
    a = old(name)
    H, W = a.shape[:2]
    size = kw.get("size")                       # a prop given a new picture size
    if size:
        W, H = size
    fw = W // frames
    out = Image.new("RGBA", (W, H))
    for i in range(frames):
        cv = Canvas(fw, H, zlib.crc32(name.encode()) % 9973)
        al = a[:, i * fw:(i + 1) * fw, 3] > 128
        if size or whole or not al.any():
            x0, y0, w, h = 0, 0, fw, H
        else:
            ys, xs = np.where(al)
            x0, y0 = int(xs.min()), int(ys.min())
            w, h = int(xs.max()) - x0 + 1, int(ys.max()) - y0 + 1
        extra = {k: v for k, v in kw.items() if k != "size"}
        if frames > 1:
            extra["frame"] = i
        f(cv, x0, y0, w, h, **extra)
        out.paste(cv.image(), (i * fw, 0))
    return out


def main() -> None:
    args = sys.argv[1:]
    out = None
    if "--out" in args:
        i = args.index("--out")
        out = args[i + 1]
        del args[i:i + 2]
    import camp  # noqa: F401,PLC0415
    import extra  # noqa: F401,PLC0415
    import furniture  # noqa: F401,PLC0415
    import garden  # noqa: F401,PLC0415
    import posts  # noqa: F401,PLC0415
    import signs  # noqa: F401,PLC0415
    import park  # noqa: F401,PLC0415
    for name in PROPS:
        if args and not any(a in name for a in args):
            continue
        rel = SPRITES + name + ".png"
        path = os.path.join(out, name.replace("/", "__") + ".png") if out else os.path.join(ROOT, rel)
        img = paint(name)
        img.save(path)
        print(rel)
        if not out:
            for extra_rel in variants.make(ROOT, SPRITES, name, img):
                print(extra_rel)


if __name__ == "__main__":
    sys.modules["paint"] = sys.modules[__name__]
    main()
