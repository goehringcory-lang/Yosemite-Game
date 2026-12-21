#!/usr/bin/env python3
"""Find the stovepipes and chimneys painted on the buildings the maps use.

Writes data/park/chimneys.json: texture path -> [x, y], the mouth of the
building's chimney in texture pixels (y is the topmost painted pixel of the
pipe). Hearths (scripts/world/hearths.gd) send smoke up from there.

A chimney is a narrow column (2-6 px) of plain grey near the top of a
building's art, five or more pixels tall: the stovepipes on the tent cabins
and the stone stacks on the lodges. Where a building has several, the
highest is used. SKIP lists art the search gets wrong.

Run from the repo root: python3 tools/fx/find_chimneys.py
"""
import glob
import json
import re
import sys

from PIL import Image

NAMES = re.compile(r"(tent_cabin|cabin|lodge|store|hall|cookhouse|kitchen|"
                   r"house|dining|staff_tent|hsc_tent|hut|shop|pavilion|"
                   r"station|tent_canvas)")
# Grey that isn't a chimney: posts, signs, an icehouse's stones, the
# cookhouse's window bars, houses whose grey is siding.
SKIP = ("npcs/", "interiors/", "gate_post", "shuttle_stop", "icehouse",
        "sunrise_cookhouse", "el_portal/house_", "el_portal/lodge",
        "grove_cabin", "sunrise_bath_house", "campus_cabin")
# A chimney's top must be in this top share of the art.
TOP_SHARE = 0.25


def grey(c):
    r, g, b, a = c
    return a > 128 and max(r, g, b) - min(r, g, b) <= 14 and 0x30 <= (r + g + b) / 3 <= 0x80


def mouth(path):
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    px = im.load()
    tops = {}
    for x in range(w):
        y = 0
        while y < h * 0.5:
            if grey(px[x, y]):
                start = y
                while y < h and grey(px[x, y]):
                    y += 1
                if y - start >= 5:
                    tops[x] = start
                    break
            y += 1
    groups = []
    for x in sorted(tops):
        if groups and x == groups[-1][-1] + 1:
            groups[-1].append(x)
        else:
            groups.append([x])
    best = None
    for g in groups:
        if not 2 <= len(g) <= 6:
            continue
        top = min(tops[x] for x in g)
        mid = (g[0] + g[-1]) // 2
        # climb to the pipe's cap (a few dark pixels over the grey)
        for _ in range(4):
            if top == 0:
                break
            c = px[mid, top - 1]
            if c[3] <= 128 or sum(c[:3]) / 3 > 0x80:
                break
            top -= 1
        if top > h * TOP_SHARE:
            continue
        if best is None or top < best[1]:
            best = [(g[0] + g[-1] + 1) // 2, top]
    return best


def main():
    used = set()
    for f in glob.glob("scenes/**/*.tscn", recursive=True):
        used |= set(re.findall(r'res://(assets/sprites/[^"]*\.png)', open(f).read()))
    # tools/art32/buildings32 writes the mouths of the chimneys it paints
    sys.path.insert(0, "tools/art32/buildings32")
    from specs import HOUSES
    painted = {"res://assets/sprites/%s.png" % n for n in HOUSES}
    out = {p: at for p, at in json.load(open("data/park/chimneys.json")).items() if p in painted}
    for path in sorted(used):
        if "res://" + path in painted:
            continue
        name = path.split("/")[-1]
        if "glow" in name or "dome" in name or any(s in path for s in SKIP):
            continue
        if not NAMES.search(name):
            continue
        at = mouth(path)
        if at:
            out["res://" + path] = at
    with open("data/park/chimneys.json", "w") as f:
        json.dump(out, f, indent=1, sort_keys=True)
        f.write("\n")
    print(len(out), "chimneys")


if __name__ == "__main__":
    main()
