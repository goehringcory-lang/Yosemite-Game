#!/usr/bin/env python3
"""Gives Curry Village's buildings their lit windows after dark.

Every other village has a <building>_glow.png over each building (night_glow.gd
fades it in at dusk); Curry's never had any. For each building in the scene
whose glow picture exists, this adds the overlay, on the same spot. Safe to
run again: a building that already has one is left alone.

  python3 tools/art32/buildings32/light_curry.py
"""
from __future__ import annotations

import os
import re

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
SCENE = os.path.join(ROOT, "scenes/regions/curry_village.tscn")
NAMES = ["registration", "store", "mountain_shop", "cabin_a", "cabin_b"]


def main() -> None:
    text = open(SCENE).read()
    script = re.search(r'\[ext_resource type="Script"[^\n]*path="res://scripts/world/([a-z_]*glow[a-z_]*)\.gd" id="([^"]+)"\]', text)
    assert script, "no glow script in the scene"
    places = {m[1]: m[2] for m in re.finditer(r'\[node name="([^"]+)" [^\n]*parent="Entities"[^\n]*\]\n(?:[^\[\n][^\n]*\n)*?position = Vector2\(([^)]*)\)', text)}
    added = ""
    resources = ""
    for name in NAMES:
        pic = f"assets/sprites/curry/{name}"
        art = re.search(rf' path="res://{pic}\.png" id="([^"]+)"', text)
        if not art or f"{pic}_glow.png" in text:
            continue
        w, h = Image.open(os.path.join(ROOT, pic + ".png")).size
        rid = f"glow_{name}"
        resources += f'[ext_resource type="Texture2D" path="res://{pic}_glow.png" id="{rid}"]\n'
        spots = re.findall(r'\[node name="[^"]+" type="Sprite2D" parent="Entities/([^"/]+)"[^\n]*\]\n((?:[^\[\n][^\n]*\n)*)', text)
        for node, body in spots:
            if f'texture = ExtResource("{art[1]}")' not in body:
                continue
            assert "centered = false" not in body and "\nposition" not in body, node
            off = re.search(r"offset = Vector2\(([^)]*)\)", body)
            ox, oy = map(float, off[1].split(",")) if off else (0.0, 0.0)
            x, y = map(float, places[node].split(","))
            at = f"{x + ox - w / 2:g}, {y + oy - h / 2:g}"
            added += (f'\n[node name="{node}WindowGlow" type="Sprite2D" parent="."]\nz_index = 4\nposition = Vector2({at})\n'
                      f'texture = ExtResource("{rid}")\ncentered = false\nscript = ExtResource("{script[2]}")\n')
            print(node, at)
    if not added:
        print("nothing to add")
        return
    last = [m.end() for m in re.finditer(r"\[ext_resource [^\n]*\]\n", text)][-1]
    text = text[:last] + resources + text[last:]
    open(SCENE, "w").write(text.rstrip("\n") + "\n" + added)


if __name__ == "__main__":
    main()
