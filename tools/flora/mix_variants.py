#!/usr/bin/env python3
"""Stands the later tree shapes among the older ones, so a wood repeats less.

    python3 tools/flora/mix_variants.py            # every region scene

About one tree in four of a species takes its newest shape. Only the picture
changes, between drawings of one canvas, so no node, offset or collision
moves; which trees change comes from each tree's node name, so running it
again changes nothing.
"""
from __future__ import annotations

import glob
import hashlib
import os
import re

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
A = "res://assets/sprites/ahwahnee/"
# newest shape -> the older ones it stands among (same canvas)
LATE = {
    "tree_ponderosa_d": ("tree_ponderosa_a", "tree_ponderosa_b", "tree_ponderosa_c"),
    "tree_incense_cedar_c": ("tree_incense_cedar_a", "tree_incense_cedar_b"),
    "tree_lodgepole_e": ("tree_lodgepole_a",),
}
SHARE = 4


def mix(path: str) -> int:
    with open(path, encoding="utf-8") as f:
        text = f.read()
    ids = {i: os.path.basename(p)[:-4] for p, i in re.findall(r'\[ext_resource type="Texture2D"[^\n]*?path="([^"]+\.png)" id="([^"]+)"\]', text)
           if p.startswith(A)}
    new_ids: dict[str, str] = {}
    region = os.path.basename(path)[:-5]
    count = 0

    def swap(m: re.Match) -> str:
        nonlocal count
        head, parent, mid, rid = m.group(1), m.group(2), m.group(3), m.group(4)
        for late, older in LATE.items():
            if ids.get(rid) in older:
                h = hashlib.sha1(("%s/%s" % (region, parent)).encode()).digest()[0]
                if h % SHARE == 0:
                    have = [i for i, n in ids.items() if n == late]
                    new_ids[late] = have[0] if have else "mix_" + late
                    count += 1
                    return head + mid + 'ExtResource("%s")' % new_ids[late]
        return m.group(0)

    text = re.sub(r'(\[node name="[^"]+" type="Sprite2D" parent="([^"]+)"[^\n]*\]\n)((?:(?!\[node)[^\n]*\n)*?texture = )ExtResource\("([^"]+)"\)',
                  swap, text)
    if not count:
        return 0
    lines = ['[ext_resource type="Texture2D" path="%s%s.png" id="%s"]\n' % (A, late, rid)
             for late, rid in new_ids.items() if rid not in ids]
    last = list(re.finditer(r"^\[ext_resource [^\n]*\n", text, re.M))[-1].end()
    text = text[:last] + "".join(lines) + text[last:]
    # an old drawing no tree uses any more leaves the list
    for rid in ids:
        if 'ExtResource("%s")' % rid not in text:
            text = re.sub(r'^\[ext_resource [^\n]*id="%s"\]\n' % re.escape(rid), "", text, flags=re.M)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    return count


def main() -> None:
    total = 0
    for path in sorted(glob.glob(os.path.join(ROOT, "scenes", "regions", "**", "*.tscn"), recursive=True)):
        n = mix(path)
        total += n
        if n:
            print("%-44s %d" % (os.path.relpath(path, ROOT), n))
    print("trees given a later shape:", total)


if __name__ == "__main__":
    main()
