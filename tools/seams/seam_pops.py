#!/usr/bin/env python3
"""Measures how much the picture changes as the player crosses each seam,
from the frames tools/seams/seam_audit.tscn saves (<seam>_0/_a/_b.png: two
frames before the crossing and one just after, all from the same still
camera). The frames before give the noise (water, birds, flicker); what the
crossing adds on top of it is the pop. Writes <seam>_pop.png heat maps.

  python3 tools/seams/seam_pops.py /tmp/audit [--maps]
"""
import glob
import os
import sys

import numpy as np
from PIL import Image


def load(path):
    return np.asarray(Image.open(path).convert("RGB"), dtype=np.float32)


def main():
    folder = sys.argv[1]
    maps = "--maps" in sys.argv
    rows = []
    for a_path in sorted(glob.glob(os.path.join(folder, "*_a.png"))):
        name = os.path.basename(a_path)[:-6]
        b_path = a_path[:-6] + "_b.png"
        z_path = a_path[:-6] + "_0.png"
        if not os.path.exists(b_path):
            continue
        a, b = load(a_path), load(b_path)
        noise = np.abs(load(z_path) - a).mean() if os.path.exists(z_path) else 0.0
        d = np.abs(b - a).mean(axis=2)
        signed = (b - a).reshape(-1, 3).mean(axis=0)
        changed = (d > 24).mean() * 100.0
        rows.append((d.mean() - noise, name, d.mean(), noise, changed, signed))
        if maps:
            heat = np.clip(d * 4, 0, 255).astype(np.uint8)
            Image.fromarray(heat).save(os.path.join(folder, name + "_pop.png"))
    rows.sort(reverse=True)
    print("%-48s %6s %6s %6s %8s  %s" % ("seam", "pop", "diff", "noise", "changed%", "mean rgb shift"))
    for pop, name, diff, noise, changed, signed in rows:
        print("%-48s %6.2f %6.2f %6.2f %8.2f  (%+.1f %+.1f %+.1f)" % (name, pop, diff, noise, changed, *signed))


if __name__ == "__main__":
    main()
