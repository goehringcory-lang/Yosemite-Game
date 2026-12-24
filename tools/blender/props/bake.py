#!/usr/bin/env python3
"""Models props in Blender and bakes them into the game's pictures.

    python tools/blender/props/bake.py [name ...] [--out DIR] [--jobs N]
    python tools/blender/props/bake.py --sheet OUT.png [name ...]   before and after

Needs a Python with `pip install bpy numpy pillow scipy OpenEXR`. Then run
tools/normals/normals.py on the pictures that have normals, and import.
"""
from __future__ import annotations

import argparse
import contextlib
import os
import sys
import time
from multiprocessing import get_context

HERE = os.path.dirname(os.path.abspath(__file__))
# bpy adds folders of its own to the path, which would hide it from the workers
sys.path[:] = [HERE] + [p for p in sys.path if "/bpy/" not in p.replace(os.sep, "/")]
MODULES = [m for m in ("camp", "goods", "poles", "boards", "grounds", "rides", "cars", "spans")
           if os.path.exists(os.path.join(HERE, m + ".py"))]


def load():
    import importlib  # noqa: PLC0415
    for m in MODULES:
        importlib.import_module(m)
    import kit  # noqa: PLC0415
    return kit


@contextlib.contextmanager
def hush():
    """Blender talks on the C side; send that away."""
    sys.stdout.flush()
    keep, null = os.dup(1), os.open(os.devnull, os.O_WRONLY)
    os.dup2(null, 1)
    said = sys.stdout
    sys.stdout = os.fdopen(os.dup(keep), "w")
    try:
        yield
    finally:
        sys.stdout.close()
        sys.stdout = said
        os.dup2(keep, 1)
        os.close(keep)
        os.close(null)


def one(job):
    name, out = job
    kit = load()
    t = time.time()
    try:
        with hush():
            img = kit.paint(name)
    except Exception:  # noqa: BLE001
        import traceback  # noqa: PLC0415
        return name, None, traceback.format_exc()
    path = os.path.join(out, name.replace("/", "__") + ".png") if out else os.path.join(kit.ROOT, kit.SPRITES, name + ".png")
    img.save(path)
    extra = []
    if not out:
        import variants  # noqa: PLC0415
        folder, leaf = os.path.split(name)
        if not any(n.startswith(folder + "/seasons/" + leaf + "_") for n in kit.PROPS):     # it has a model of its own
            extra = variants.make(kit.ROOT, kit.SPRITES, name, img)
    return name, extra, "%.1fs" % (time.time() - t)


def sheet(kit, names, folder, path, zoom=3, width=1800):
    import io  # noqa: PLC0415,F401
    from PIL import Image, ImageDraw  # noqa: PLC0415
    x = y = 4
    row, put = 0, []
    for n in names:
        new = os.path.join(folder, n.replace("/", "__") + ".png")
        if not os.path.exists(new):
            continue
        pair = [Image.fromarray(kit.old(n)), Image.open(new)]
        pair = [p.resize((p.width * zoom, p.height * zoom), Image.NEAREST) for p in pair]
        w = pair[0].width * 2 + 12
        if x + w > width and x > 4:
            x, y, row = 4, y + row + 14, 0
        put.append((n, pair, x, y))
        x += w + 6
        row = max(row, pair[0].height)
    im = Image.new("RGB", (width, y + row + 16), (104, 132, 84))
    d = ImageDraw.Draw(im)
    for n, (a, b), x, y in put:
        im.paste(a, (x, y), a)
        im.paste(b, (x + a.width + 4, y), b)
        d.text((x, y + a.height), n.split("/")[-1], fill="white")
    im.save(path)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("names", nargs="*")
    ap.add_argument("--out")
    ap.add_argument("--sheet")
    ap.add_argument("--jobs", type=int, default=os.cpu_count())
    args = ap.parse_args()
    kit = load()
    names = [n for n in kit.PROPS if not args.names or any(a in n for a in args.names)]
    out = args.out
    if args.sheet and not out:
        out = os.path.splitext(args.sheet)[0] + "_new"
    if out:
        os.makedirs(out, exist_ok=True)
    bad = 0
    with get_context("spawn").Pool(args.jobs, maxtasksperchild=40) as pool:
        for name, extra, said in pool.imap_unordered(one, [(n, out) for n in names]):
            print(name, said, *(extra or []), flush=True)
            bad += extra is None
    if args.sheet:
        sheet(kit, names, out, args.sheet)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
