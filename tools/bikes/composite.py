#!/usr/bin/env python3
"""Lays a repaint over an area's ground picture without losing anything else
that was painted on it by hand or by other tools: only the pixels that differ
between the ground painted from the old tiles and from the new ones are taken.

    python3 tools/bikes/composite.py OLD_DIR NEW_DIR DUMP_DIR [--git REV] [--to DIR]

OLD_DIR and NEW_DIR hold the two paintings (paint.py --out); DUMP_DIR the
dumps they were painted from, which name each area's picture. The picture
they are laid over is the one in REV (default HEAD), so running this again
starts afresh. --to writes elsewhere, to look first. Used by
tools/bikes/repaint.sh.
"""
from __future__ import annotations

import io
import json
import os
import subprocess
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))


def main() -> None:
    args = sys.argv[1:]
    options = {"--git": "HEAD", "--to": ""}
    for key in options:
        if key in args:
            i = args.index(key)
            options[key] = args[i + 1]
            del args[i:i + 2]
    if len(args) != 3:
        sys.exit(__doc__)
    old_dir, new_dir, dump_dir = args
    for dump in sorted(os.listdir(dump_dir)):
        if not dump.endswith(".json"):
            continue
        with open(os.path.join(dump_dir, dump), encoding="utf-8") as f:
            path = json.load(f)["ground"].replace("res://", "")
        name = os.path.basename(path)
        if not os.path.exists(os.path.join(new_dir, name)):
            continue
        was = subprocess.run(["git", "-C", ROOT, "show", f"{options['--git']}:{path}"], capture_output=True, check=True)
        base = np.array(Image.open(io.BytesIO(was.stdout)).convert("RGBA"))
        old = np.array(Image.open(os.path.join(old_dir, name)).convert("RGBA"))
        new = np.array(Image.open(os.path.join(new_dir, name)).convert("RGBA"))
        if not base.shape == old.shape == new.shape:
            sys.exit(f"{name}: sizes differ: {base.shape} {old.shape} {new.shape}")
        changed = (old != new).any(axis=2)
        out = np.where(changed[..., None], new, base)
        to = os.path.join(options["--to"], name) if options["--to"] else os.path.join(ROOT, path)
        Image.fromarray(out, "RGBA").save(to)
        print(f"{name}: {int(changed.sum())} pixels ({changed.mean() * 100:.1f}%)")


if __name__ == "__main__":
    main()
