#!/usr/bin/env python3
"""Models the raft, its rental and what stands in the river in Blender, and
bakes them into the game's pictures.

    python tools/blender/raft/bake.py                  # everything, about 2 minutes on 4 cores
    python tools/blender/raft/bake.py raft stand_front # by name, or a snag's id
    python tools/blender/raft/bake.py --out DIR        # somewhere else, to look at first

Needs a Python with `pip install bpy numpy pillow scipy OpenEXR`. Then run
tools/normals/normals.py on the pictures that have normals, and import.
"""
from __future__ import annotations

import argparse
import json
import os
import sys
import time
from multiprocessing import get_context

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
# bpy adds folders of its own to the path, which would hide it from the workers
sys.path[:] = [HERE] + [p for p in sys.path if "/bpy/" not in p.replace(os.sep, "/")]
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(ROOT, "assets", "sprites", "raft")
RAFTS = ("parked", "stack")
STAND = ("stand_back", "stand_front", "paddles", "slate", "landing", "towel")


def hush(f):
    """Blender talks on the C side; send that away."""
    sys.stdout.flush()
    keep, null = os.dup(1), os.open(os.devnull, os.O_WRONLY)
    os.dup2(null, 1)
    try:
        return f()
    finally:
        os.dup2(keep, 1)
        os.close(keep)
        os.close(null)


def one(job):
    kind, name = job
    t = time.time()

    def make():
        if kind == "heading":
            import rafts  # noqa: PLC0415
            return rafts.at_heading(name)
        if kind == "snag":
            import river  # noqa: PLC0415
            return river.pictures(name)
        import importlib  # noqa: PLC0415
        return getattr(importlib.import_module("rafts" if name in RAFTS else "stand"), name)()
    return job, hush(make), time.time() - t


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("names", nargs="*")
    ap.add_argument("--out", default=OUT)
    ap.add_argument("--jobs", type=int, default=os.cpu_count())
    args = ap.parse_args()
    with open(os.path.join(ROOT, "data", "raft", "river.json")) as f:
        snags = [s["id"] for s in json.load(f)["snags"] if s["kind"] != "rock"]
    want = lambda n: not args.names or n in args.names  # noqa: E731
    jobs = [("snag", n) for n in snags if want(n)] + [("thing", n) for n in STAND + RAFTS if want(n)]
    if want("raft"):
        jobs += [("heading", i) for i in range(32)]
    os.makedirs(os.path.join(args.out, "river"), exist_ok=True)
    feet_file = os.path.join(args.out, "river", "river_art.json")
    feet = json.load(open(feet_file)) if os.path.exists(feet_file) else {}
    sheets = None
    with get_context("spawn").Pool(args.jobs, maxtasksperchild=12) as pool:
        for (kind, name), made, took in pool.imap_unordered(one, jobs):
            print("%s %s %.1f s" % (kind, name, took), flush=True)
            if kind == "heading":
                if sheets is None:
                    h, w = made[0].shape[:2]
                    sheets = [np.zeros((h * 4, w * 8, 4), np.uint8) for _ in range(2)]
                h, w = made[0].shape[:2]
                for sheet, a in zip(sheets, made):
                    sheet[name // 8 * h:name // 8 * h + h, name % 8 * w:name % 8 * w + w] = a
            elif kind == "snag":
                for part, (a, foot) in made.items():
                    Image.fromarray(a).save(os.path.join(args.out, "river", part + ".png"))
                    feet[part] = foot
            else:
                Image.fromarray(made).save(os.path.join(args.out, name + ".png"))
    if sheets:
        for sheet, name in zip(sheets, ("raft_back", "raft_front")):
            Image.fromarray(sheet).save(os.path.join(args.out, name + ".png"))
    with open(feet_file, "w") as f:
        json.dump({n: feet[n] for s in snags for n in (s, s + "_tail") if n in feet}, f, indent="\t")
        f.write("\n")


if __name__ == "__main__":
    main()
