#!/usr/bin/env python3
"""Bakes the rooms' furniture from its Blender models into the game's sprites.

    python bake.py                    every piece, into assets/sprites
    python bake.py sofa hearth ...    just these
    python bake.py --rooms            every room's floor and walls
    python bake.py --rooms degnans    just these
    python bake.py --cabin            the inside of your cabin
    python bake.py --out DIR ...      into DIR instead, to look at first

Needs a Python with `pip install bpy numpy pillow scipy numba`. Takes about half
a second a piece on each core, and half a minute a room. Each piece is painted at the size its sprite has already,
so scenes, collision and offsets stay as they are. See ../README.md.
"""
from __future__ import annotations

import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
FOLDERS = ["interiors/props", "interiors/dressing", "cave/dressing", "cave", "curry/interiors"]


def sprite(name: str) -> str:
    if name.startswith("curry/"):
        return os.path.join(ROOT, "assets/sprites/curry/interiors", name[6:] + ".png")
    for d in FOLDERS:
        p = os.path.join(ROOT, "assets/sprites", d, name + ".png")
        if os.path.exists(p):
            return p
    raise SystemExit("no sprite called " + name)


def work(names: list[str], out: str) -> None:
    import numpy as np
    from PIL import Image

    import solid
    from pieces import FRAMES, PIECES
    for name in names:
        path = sprite(name)
        w, h = Image.open(path).size
        n = FRAMES.get(name, 1)
        shots = []
        for k in range(n):
            model = PIECES[name](w // n, h, k) if n > 1 else PIECES[name](w, h)
            shots.append(solid.picture(model, w // n, h))
        im = Image.fromarray(np.concatenate(shots, 1), "RGBA")
        im.save(os.path.join(out, os.path.basename(path)) if out else path, optimize=True)


def work_rooms(names: list[str], out: str) -> None:
    import shell
    shell.install()
    for name in names:
        path = os.path.join(ROOT, shell.out_path(name))
        shell.paint(name).save(os.path.join(out, name + ".png") if out else path)


def work_cabin(names: list[str], out: str) -> None:
    from PIL import Image

    import cabin
    folder = out or os.path.join(ROOT, "assets/sprites/cabin")
    os.makedirs(folder, exist_ok=True)
    for name in names:
        path = os.path.join(folder, name + ".png")
        if name in cabin.SHELLS:
            cabin.shell_picture(*cabin.SHELLS[name]).save(path)
        else:
            Image.fromarray(cabin.picture(name), "RGBA").save(path, optimize=True)


def parallel(script: str, names: list[str], *more: str) -> None:
    """Shares the names out among as many Blenders as there are cores."""
    n = os.cpu_count() or 1
    runs = []
    for k in range(min(n, len(names))):
        log = open("/tmp/room_bake_%d.log" % k, "w")
        runs.append((log.name, subprocess.Popen([sys.executable, script, "--work", *more, *names[k::n]], stdout=log, stderr=log)))
    bad = [log for log, p in runs if p.wait() != 0]
    for log in bad:
        print("failed, see", log, *[l for l in open(log).read().splitlines() if "render  |" not in l][-12:], sep="\n")
    if bad:
        raise SystemExit(1)


if __name__ == "__main__":
    args = sys.argv[1:]
    working = "--work" in args
    if working:
        args.remove("--work")
    out = ""
    if "--out" in args:
        i = args.index("--out")
        out = args[i + 1]
        del args[i:i + 2]
        os.makedirs(out, exist_ok=True)
    kind = next((k for k in ("--rooms", "--cabin") if k in args), "")
    if kind:
        args.remove(kind)
    if working:
        {"": work, "--rooms": work_rooms, "--cabin": work_cabin}[kind](args, out)
    else:
        if not args:
            every = {"": "import pieces;n=list(pieces.PIECES)", "--rooms": "import shell;n=shell.room_ids()", "--cabin": "import cabin;n=cabin.NAMES"}[kind]
            args = subprocess.run([sys.executable, "-c", every + ";print('@'.join(n))"], cwd=HERE, capture_output=True, text=True, check=True).stdout.split("\n")[-2].split("@")
        parallel(os.path.abspath(__file__), args, *([kind] if kind else []), *(["--out", out] if out else []))
        print("baked", len(args), {"": "pieces", "--rooms": "rooms", "--cabin": "cabin pictures"}[kind])
