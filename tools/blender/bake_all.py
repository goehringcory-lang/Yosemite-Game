"""Bakes the climbing walls: Blender models and lights each pitch, and the
renders become tone pictures in assets/climb/blender/ (see README.md).

  python tools/blender/bake_all.py walls.json [route[:pitch] ...] [--keep DIR]

walls.json comes from climb_wall_list.tscn. With no route, bakes them all.
--keep saves the raw renders and .blend files. The Python needs bpy, numpy
and Pillow.
"""

import argparse
import json
import os
import sys
import tempfile
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy
import numpy as np

import climb_wall_model as model
import climb_wall_pixels as pixels

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/climb/blender")


def bake(pitch, folder, keep):
    name = "%s_%d" % (pitch["route"], pitch["pitch"])
    seed = zlib.crc32(name.encode())
    model.build(pitch, np.random.default_rng(seed))
    if keep:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(folder, name + ".blend"))
    size, rng = (pitch["h"], pitch["w"]), np.random.default_rng(seed + 1)
    stain = model.noise(size, 70, 260, rng) + model.noise(size, 16, 60, rng) * 0.3
    for from_right in (False, True):
        side = name + ("_r" if from_right else "")
        raw = os.path.join(folder, side + ".png")
        model.render(raw, from_right)
        pixels.tones(raw, pitch, from_right, stain).save(os.path.join(OUT, side + ".png"), optimize=True)
    print("baked", name, flush=True)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("walls")
    p.add_argument("only", nargs="*")
    p.add_argument("--keep", default="")
    a = p.parse_args()
    os.makedirs(OUT, exist_ok=True)
    pitches = [r for r in json.load(open(a.walls)) if not a.only
               or r["route"] in a.only or "%s:%d" % (r["route"], r["pitch"]) in a.only]
    with tempfile.TemporaryDirectory() as tmp:
        for pitch in pitches:
            bake(pitch, a.keep or tmp, bool(a.keep))


main()
