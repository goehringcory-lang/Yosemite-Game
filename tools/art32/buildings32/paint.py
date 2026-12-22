#!/usr/bin/env python3
"""Paints the game's buildings, straight on the art grid.

The older pictures were drawn at 16px and enlarged, which left roofs with
bald green patches, broken gables and name boards that were hard to read.
Here each building is a short spec (walls, roof, windows, door, porch, sign)
put together from the parts in kit.py and painted by fine.py at full size:
one art pixel is one game pixel.

A building keeps its picture's size, its door and its windows' places, so
scenes, collisions and lamps need no change. Each run writes, for every
building:

  <name>.png                 the building
  <name>_glow.png            what its windows add after dark, if any are lit
  seasons/<name>_snow.png    the same with snow on the roof

  python3 tools/art32/buildings32/paint.py [name ...]        paint (all by default)
  python3 tools/art32/buildings32/paint.py --out DIR [name]  write there instead

Then run tools/normals/normals.py on the pictures it lists. snow_roofs.py and
facades32.py leave these buildings alone.

The pictures' chimneys go in data/park/chimneys.json for the smoke.
"""
from __future__ import annotations

import argparse
import json
import os
import sys
import zlib

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import kit as T  # noqa: E402
import fine  # noqa: E402

fine.install()                                  # one art pixel = one game pixel
from specs import HOUSES  # noqa: E402
import yard  # noqa: E402

SPRITES = os.path.join(T.ROOT, "assets", "sprites")
# Repainted since by tools/art32/vehicles32 and outdoor32: still listed, so the
# older passes skip them, but not painted from here.
ELSEWHERE = {"wawona/bridge_back", "wawona/bridge_front", "el_portal/caboose", "curry/flagpole"}
# The Wahhoga cabin keeps its reviewed look until Native content is reviewed.
ELSEWHERE.add("buildings/wahhoga_wilson_cabin")
ELSEWHERE |= {n for n, spec in HOUSES.items() if spec.get("paint") is yard.board}


def house(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    """One building from its spec (see specs.py for the keys)."""
    cv = T.Canvas(w, h)
    k = w / s.get("unit", w)
    trim, wall = s.get("trim", "wood"), s["wall"]
    eave, found = s["eave"], s.get("found", 4)
    ground = h - 2 - s.get("drop", 0)           # the last painted row
    base = ground - found + 1                   # the foundation's top row
    x0, x1 = 1, w - 2
    wx, ww = x0 + 2, w - 6
    stack = s.get("chimney")
    ridge = 1 + (4 if stack is not None else 3 if s.get("pipe") is not None else 0)
    top = eave + 1
    wall_h = base - top
    # walls
    kind = s.get("siding", "boards")
    low = s.get("stone_to", 0)
    if kind == "boards":
        T.boards(cv, wx, top, ww, wall_h, wall, seed)
    elif kind == "logs":
        T.logs(cv, wx, top, ww, wall_h, wall, seed)
    elif kind == "stone":
        T.stones(cv, wx, top, ww, wall_h, seed)
    elif kind == "clapboard":
        T.clapboard(cv, wx, top, ww, wall_h, wall)
    elif kind == "plaster":
        T.plaster(cv, wx, top, ww, wall_h, seed)
    if low:
        T.stones(cv, wx, base - low, ww, low, seed + 3)
        cv.h_(wx, base - low - 1, ww, (trim, 3))
        cv.h_(wx, base - low - 2, ww, T.INK)
    if kind != "logs" and not s.get("porch"):
        T.corner_posts(cv, wx, top, ww, wall_h - (low + 1 if low else 0), trim)
    cv.shade(wx, top, ww, s.get("eave_shade", 4), -1)
    cv.shade(wx + ww - 3, top, 3, wall_h, -1)
    T.foundation(cv, x0 + 1, base, w - 4, found, seed)
    # openings
    dx = round(s.get("door_x", s.get("unit", w) / 2) * k)
    has_door = s.get("door", "crimson") is not None
    win_y = top + s.get("win_drop", 5)
    win_h = s.get("win_h", max(7, min(11, base - win_y - 7)))
    for i, u in enumerate(s.get("windows", [])):
        cx = round(u * k)
        lit = T.h2(i, 21, seed) < s.get("lit", 0.7)
        T.window(cv, cx, win_y, win_h, trim, lit, seed + i, w=s.get("win_w", 9), curtain=s.get("curtain"),
                 box=s.get("boxes", False) and not s.get("porch"), shutter=s.get("shutter"))
    if has_door:
        dh = s.get("door_h", max(12, min(17, wall_h - 5)))
        T.door(cv, dx, base - 1, dh, s.get("door", "crimson"), trim, w=s.get("door_w", 9), double=s.get("double", False),
               glass=s.get("door_glass", True), lit=s.get("lit", 0.7) > 0)
        lx = dx + (12 if s.get("double") else 10)
        if s.get("lantern", True) and not s.get("porch"):
            for x in (lx, 2 * dx - lx):         # by the door, clear of the windows
                if wx + 5 < x < wx + ww - 5 and all(abs(round(u * k) - x) > 9 for u in s.get("windows", [])):
                    T.lantern(cv, x, base - dh + 1)
                    break
    # porch
    if s.get("porch"):
        T.deck(cv, x0 + 1, base - 1, w - 4, trim)
        gap = 11 if s.get("double") else 9
        ry = base - 8
        T.rail(cv, wx + 2, dx - gap, ry, 7, trim)
        T.rail(cv, dx + gap, wx + ww - 3, ry, 7, trim)
        xs = [wx + 2, dx - gap - 1, dx + gap + 1, wx + ww - 3]
        # and one between each pair of windows, so none stands before a pane
        mids = [round(u * k) for u in s.get("windows", [])]
        for a, b in zip(mids, mids[1:]):
            m = (a + b) // 2
            if b - a >= 16 and abs(m - dx) > gap + 8:
                xs.append(m)
        for px in xs:
            T.post(cv, px, top, base - 1 - top, trim)
    # roof
    T.eave_trim(cv, x0, x1, eave + 1, trim, rafters=s.get("rafters", not s.get("sign") or w > 70))
    T.roof(cv, x0, x1, ridge, eave, s["roof"], seed, slope=s.get("slope", 3), plain=s["roof"] == "tin")
    if s.get("moss"):
        T.moss(cv, s["moss"], 8, w - 14, ridge + 6, eave - 5, seed)
    for u in s.get("dormers", []):
        T.gable(cv, round(u * k), eave, 14, s["roof"], wall if wall != "stone" else "wood", trim, seed, lit=True)
    if s.get("gable") is not None:
        gh = s.get("gable_h", 15)
        T.gable(cv, round(s["gable"] * k), eave, gh, s["roof"], s.get("gable_wall", wall), trim, seed,
                run=s.get("gable_run", 1), window=s.get("gable_window", not s.get("sign")), lit=True)
    if stack is not None:
        T.chimney(cv, round(stack * k), 1, ridge + s.get("stack_h", 9), seed=seed)
    if s.get("pipe") is not None:
        T.stovepipe(cv, round(s["pipe"] * k), 1, ridge + 6)
    # fronts
    if s.get("awning"):
        T.awning(cv, dx - s["awning_w"] // 2, eave + 4, s["awning_w"], 7, s["awning"])
    if s.get("goods"):                          # wares, clear of the windows
        mids = [round(u * k) for u in s.get("windows", [])]
        for draw, at in ((T.barrel, [x for x in range(dx - 24, 6, -1)]), (T.crate, [x for x in range(dx + 15, w - 16)])):
            free = [x for x in at if all(x + 9 < m - 5 or x > m + 5 for m in mids)]
            if free:
                draw(cv, free[0], base - 2)
    if has_door:
        T.steps(cv, dx, base - (1 if s.get("porch") else 0), ground, w=17 if s.get("double") else 13)
    if s.get("sign"):
        T.sign(cv, round(s.get("sign_x", s.get("unit", w) / 2) * k), eave + s.get("sign_drop", 3), s["sign"],
               ramp=s.get("sign_ramp", "bark"), room=w - 6)
    if s.get("extra"):
        s["extra"](cv, {"eave": eave, "base": base, "dx": dx, "top": top, "wx": wx, "ww": ww, "ground": ground})
    cv.outline()
    return cv


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("names", nargs="*")
    ap.add_argument("--out")
    a = ap.parse_args()
    smoke_file = os.path.join(T.ROOT, "data", "park", "chimneys.json")
    smoke = json.load(open(smoke_file))
    for name, spec in HOUSES.items():
        if name in ELSEWHERE or (a.names and name not in a.names and name.split("/")[-1] not in a.names):
            continue
        path = os.path.join(SPRITES, name + ".png")
        w, h = Image.open(path).size
        seed = zlib.crc32(name.encode()) % 9973
        cv = spec["paint"](w // 2, h // 2, spec, seed) if "paint" in spec else house(w // 2, h // 2, spec, seed)
        root = a.out or SPRITES
        folder, leaf = os.path.split(name)
        for rel, made in ((f"{folder}/{leaf}.png", cv.picture), (f"{folder}/{leaf}_glow.png", cv.glow_picture),
                          (f"{folder}/seasons/{leaf}_snow.png", cv.snow_picture)):
            if rel.endswith("_glow.png") and not os.path.exists(os.path.join(SPRITES, rel)):
                continue                        # the scene has no night glow for it
            if rel.endswith("_snow.png") and (folder == "valley" or not cv.roof.any()):
                continue                        # not capped by SeasonalDressing, or no roof
            out = os.path.join(root, rel)
            os.makedirs(os.path.dirname(out), exist_ok=True)
            Image.fromarray(made(), "RGBA").save(out)
        res = f"res://assets/sprites/{name}.png"
        smoke.pop(res, None)
        if cv.smoke:
            smoke[res] = [cv.smoke[0] * 2 + 1, cv.smoke[1] * 2]
        print(os.path.relpath(path, T.ROOT))
    if not a.out:
        with open(smoke_file, "w") as f:
            json.dump(smoke, f, indent=1, sort_keys=True)
            f.write("\n")


if __name__ == "__main__":
    main()
