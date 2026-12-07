#!/usr/bin/env python3
"""Re-lays the angular talus (rubble at cliff feet) into the grounds on top of
whatever else has been painted on them since, keeping every pixel any other
tool changed. Use it after merging main when ground pictures conflict.

It paints every ground twice: with paint.py as it was before the talus change
(OLD_PAINT_REF, default dc52b397) and with the current paint.py, and where
only the second differs from the first, and the ground in the tree still
equals the first, the new pixel goes in.

    godot --headless --path . res://tools/art32/ground32/dump.tscn -- /tmp/dump
    python3 tools/art32/ground32/talus_repaint.py /tmp/dump        # about 15 min
    godot --headless --path . --import

Resolve ground PNG merge conflicts first by taking main's pictures
(git checkout --theirs on them), then run this.
"""
import glob
import json
import os
import shutil
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
REF = os.environ.get("OLD_PAINT_REF", "dc52b397")


def paint(ground_dir: str, dump: str, out: str) -> None:
    os.makedirs(out, exist_ok=True)
    subprocess.run([sys.executable, os.path.join(ground_dir, "paint.py"), "--out", out, dump], check=True,
                   stdout=subprocess.DEVNULL, cwd=ROOT)


def main() -> None:
    dump = sys.argv[1]
    tmp = tempfile.mkdtemp()
    old_dir = os.path.join(tmp, "ground32")
    shutil.copytree(HERE, old_dir)
    old = subprocess.check_output(["git", "show", f"{REF}:tools/art32/ground32/paint.py"], cwd=ROOT)
    open(os.path.join(old_dir, "paint.py"), "wb").write(old)
    base, new = os.path.join(tmp, "base"), os.path.join(tmp, "new")
    paint(old_dir, dump, base)
    paint(HERE, dump, new)
    n = 0
    for f in sorted(glob.glob(os.path.join(dump, "*.json"))):
        g = json.load(open(f))["ground"].replace("res://", "")
        bn = os.path.basename(g)
        if not (os.path.exists(os.path.join(base, bn)) and os.path.exists(os.path.join(new, bn))):
            continue
        cur = np.array(Image.open(os.path.join(ROOT, g)).convert("RGBA"))
        b = np.array(Image.open(os.path.join(base, bn)).convert("RGBA"))
        nw = np.array(Image.open(os.path.join(new, bn)).convert("RGBA"))
        if cur.shape != b.shape:
            print("shape differs, skipped:", bn)
            continue
        ch = (nw != b).any(-1) & ~(cur != b).any(-1)
        if not ch.any():
            continue
        out = np.where(ch[..., None], nw, cur)
        Image.fromarray(out, "RGBA").save(os.path.join(ROOT, g))
        n += 1
        print(bn, int(ch.sum()), "px")
    print(n, "grounds written")


if __name__ == "__main__":
    main()
