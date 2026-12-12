#!/usr/bin/env python3
"""Lays the glitch sweep's pictures (tools/shots/glitch_sweep.tscn) out as one
contact sheet per area: a row per spot and season, a column per time of day,
labelled, each picture shrunk.

    python3 tools/shots/contact_sheet.py SWEEP_DIR OUT_DIR [--scale 0.5] [areas...]

A second sweep folder can be given with --low DIR to put the Low (Compatibility)
picture beside each High one.
"""
from __future__ import annotations

import argparse
import collections
import os
import re

from PIL import Image, ImageDraw

NAME = re.compile(r"^(?P<area>.+?)_(?P<spot>[a-z0-9_]+)_s(?P<season>\d)_(?P<time>morning|dusk|night|[\d.]+)\.png$")
TIMES = ["morning", "dusk", "night"]
SEASONS = ["spring", "summer", "fall", "winter"]


def index(folder: str, areas: set[str]) -> dict:
    """area -> {(spot, season): {time: path}}; the area is the longest
    known prefix, since spot names have underscores too."""
    out: dict = collections.defaultdict(lambda: collections.defaultdict(dict))
    for name in sorted(os.listdir(folder)):
        if not name.endswith(".png"):
            continue
        area = max((a for a in areas if name.startswith(a + "_")), key=len, default=None)
        if area is None:
            continue
        rest = name[len(area) + 1:]
        m = re.match(r"^(?P<spot>.+)_s(?P<season>\d)_(?P<time>[a-z0-9.]+)\.png$", rest)
        if not m:
            continue
        out[area][(m["spot"], int(m["season"]))][m["time"]] = os.path.join(folder, name)
    return out


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("sweep")
    ap.add_argument("out")
    ap.add_argument("--scale", type=float, default=0.5)
    ap.add_argument("--low")
    ap.add_argument("--areas", default="", help="file listing area ids, one per line")
    ap.add_argument("only", nargs="*")
    a = ap.parse_args()
    areas = set(open(a.areas).read().split()) if a.areas else set()
    if not areas:
        root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "scenes", "regions")
        areas = {f[:-5] for f in os.listdir(root) if f.endswith(".tscn")}
    high = index(a.sweep, areas)
    low = index(a.low, areas) if a.low else {}
    os.makedirs(a.out, exist_ok=True)
    for area, rows in sorted(high.items()):
        if a.only and area not in a.only:
            continue
        keys = sorted(rows, key=lambda k: (k[0] != "arrival", k[0], k[1]))
        found = {t for k in keys for t in rows[k]}
        # named times first, then hours (SHOT_TIMES=12) in clock order
        cols = [t for t in TIMES if t in found] + sorted(found - set(TIMES), key=float)
        w = h = 0
        for k in keys:
            for t in cols:
                if t in rows[k]:
                    w, h = Image.open(rows[k][t]).size
                    break
        cw, ch = int(w * a.scale), int(h * a.scale)
        per = 2 if low else 1
        label = 18
        sheet = Image.new("RGB", (cw * len(cols) * per, (ch + label) * len(keys)), (20, 20, 24))
        draw = ImageDraw.Draw(sheet)
        for r, k in enumerate(keys):
            for c, t in enumerate(cols):
                for j, src in enumerate([rows[k]] + ([low.get(area, {}).get(k, {})] if low else [])):
                    if t not in src:
                        continue
                    im = Image.open(src[t]).convert("RGB").resize((cw, ch), Image.BILINEAR)
                    x = (c * per + j) * cw
                    y = r * (ch + label) + label
                    sheet.paste(im, (x, y))
                    tag = "%s  %s %s%s" % (k[0], SEASONS[k[1]], t, "  LOW" if j else "")
                    draw.text((x + 4, y - label + 3), tag, fill=(235, 235, 235))
        sheet.save(os.path.join(a.out, area + ".jpg"), quality=88)
        print(area, sheet.size)


if __name__ == "__main__":
    main()
