#!/usr/bin/env python3
"""python3 tools/icons/native/render.py sheet.png [key...]  (preview on paper)"""
import importlib, pkgutil, sys, os
import numpy as np
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import painter  # noqa: E402


def load():
    out = {}
    for mod in pkgutil.iter_modules([os.path.join(HERE, "specs")]):
        m = importlib.import_module("specs." + mod.name)
        for k, v in getattr(m, "ICONS", {}).items():
            if k in out:
                raise SystemExit("drawn twice: " + k)
            out[k] = v
    for new, old in ALIAS.items():
        out[new] = out.pop(old) if old in out else out[new]
    return out


# targets.json keys that differ from the names the specs use
ALIAS = {"blue_elderberries": "blue_elderberry", "yerba_buena": "wild_mint", "toyon_berries": "toyon_berry",
         "california_blackberry": "blackberry", "wood_rose_hips": "wood_rose_hip", "whitebark_pine_nuts": "pine_nut",
         "yerba_buena_tea": "wild_mint_tea", "bread_pudding": "apple_bread_pudding", "curry_cobbler": "camp_curry_berry_cobbler",
         "autumn_hand_pie": "chanterelle_hand_pie", "degnan_loaf": "degnan_bread", "blue_lace_ups": "blue_edgers",
         "purple_velcros": "purple_downturns", "alpine_harness": "harness_alpine", "sport_harness": "harness_sport",
         "big_wall_harness": "harness_bigwall", "high_trip_hat": "felt_hat", "skis": "telemark_skis", "camera": "box_brownie",
         "camera_lenses": "ansel_lenses", "happy_isles_ranger_badge": "junior_ranger_badge", "dewey_snowshoe_patch": "snowshoe_patch",
         "red_lens": "red_filter"}


def sheet(keys, icons, path, zoom=4, cols=10, size=32):
    rows = (len(keys) + cols - 1) // cols
    cw, ch = size * zoom + 8, size * zoom + 18
    im = Image.new("RGB", (cols * cw, rows * ch), (231, 217, 180))
    d = ImageDraw.Draw(im)
    for i, k in enumerate(keys):
        x, y = (i % cols) * cw, (i // cols) * ch
        a = Image.fromarray(painter.paint(icons[k](), size, k), "RGBA")
        big = a.resize((size * zoom, size * zoom), Image.NEAREST)
        im.paste(big, (x + 4, y + 2), big)
        d.text((x + 3, y + size * zoom + 4), k[:22], fill=(60, 40, 25))
    im.save(path)


if __name__ == "__main__":
    icons = load()
    keys = sys.argv[2:] or list(icons)
    sheet(keys, icons, sys.argv[1])
    print(len(keys))
