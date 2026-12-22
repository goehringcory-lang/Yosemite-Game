#!/usr/bin/env python3
"""Reports how pixel perfect the shipped art is, folder by folder. Changes
nothing.

For every PNG under assets/ (normal maps left out) it counts:
- off-palette: the share of solid pixels whose colour is not one of the 46 in
  palette.py. Some sets keep their own colours on purpose (trees32's ramps,
  the vehicles32 paints, the people's sheets and the finish passes' extra shades),
  so read this as "where to look", not "what to snap";
- soft: pixels neither clear nor solid. Baked ground shadows use one fixed
  alpha on purpose; anything with many different alphas is a resize leftover;
- stray: solid pixels with nothing around them. Waterfall spray is meant to
  be; on a person or an animal it's a stray to rub out;
and, from unscale_sprites.py, any sprite a region scene draws stretched.

    python3 tools/art32/pixel_audit.py                 # per-folder summary
    python3 tools/art32/pixel_audit.py sprites/finds   # one folder, file by file
"""
from __future__ import annotations

import collections
import glob
import os
import subprocess
import sys

import numpy as np
from PIL import Image

import palette as P

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PALETTE = {(r << 16) | (g << 8) | b for r, g, b in P.COLORS}


def measure(path: str) -> dict | None:
    a = np.asarray(Image.open(path).convert("RGBA"))
    alpha = a[..., 3]
    solid = alpha == 255
    seen = alpha > 0
    if not seen.any():
        return None
    rgb = a[..., :3][solid].astype(np.int64)
    packed = (rgb[:, 0] << 16) | (rgb[:, 1] << 8) | rgb[:, 2]
    colours, counts = np.unique(packed, return_counts=True)
    off = sum(int(n) for c, n in zip(colours, counts) if int(c) not in PALETTE)
    soft = (alpha > 0) & (alpha < 255)
    pad = np.pad(seen, 1)
    around = sum(pad[1 + dy:pad.shape[0] - 1 + dy, 1 + dx:pad.shape[1] - 1 + dx]
                 for dy in (-1, 0, 1) for dx in (-1, 0, 1) if (dy, dx) != (0, 0))
    return {
        "off": off / max(1, len(packed)),
        "soft": int(soft.sum()),
        "soft_levels": len(np.unique(alpha[soft])),
        "stray": int((seen & (around == 0)).sum()),
    }


def main() -> int:
    only = sys.argv[1] if len(sys.argv) > 1 else ""
    rows = []
    for path in sorted(glob.glob(os.path.join(ROOT, "assets", "**", "*.png"), recursive=True)):
        rel = os.path.relpath(path, os.path.join(ROOT, "assets"))
        if rel.startswith("normals/") or (only and not rel.startswith(only)):
            continue
        m = measure(path)
        if m:
            rows.append((rel, m))
    if only:
        for rel, m in rows:
            print(f"{m['off']:5.0%} off  {m['soft']:6d} soft ({m['soft_levels']} levels)  {m['stray']:4d} stray  {rel}")
    else:
        folders = collections.defaultdict(list)
        for rel, m in rows:
            folders[os.path.dirname(rel)].append(m)
        print(" off-palette  soft-files  stray-files  files  folder")
        for folder, ms in sorted(folders.items(), key=lambda kv: -sum(m["off"] for m in kv[1]) / len(kv[1])):
            print(f"{sum(m['off'] for m in ms) / len(ms):11.0%}  {sum(1 for m in ms if m['soft_levels'] > 1):10d}"
                  f"  {sum(1 for m in ms if m['stray']):11d}  {len(ms):5d}  {folder}")
    subprocess.call([sys.executable, os.path.join(os.path.dirname(__file__), "unscale_sprites.py"), "--check"])
    return 0


if __name__ == "__main__":
    sys.exit(main())
