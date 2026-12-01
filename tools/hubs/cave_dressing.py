#!/usr/bin/env python3
"""Dresses the Guardian's cave (the guardian_cave region) natively at 32px,
in the Valley Days palette: someone lived here a long time, tidily, and left.

Writes the pictures to assets/sprites/cave/dressing/ and the cave's entry in
data/park/room_dressing.json, which RoomFixtures (scripts/world/room_fixtures.gd)
lays over the room when it is set up. The room itself (cave_room.png, from
tools/hubs/cave_art.gd) is left as it is:

    python3 tools/hubs/cave_dressing.py

Everything keeps clear of where the finale stands the cast (GuardianMirror:
columns x 120 to 360 and 600 to 840, rows y 300 to 468, the aisle down the
middle to the mirror at x 480): the pieces stand along the back wall either
side of the mirror, in the side margins and in the bottom corners, and what
lies on the floor is painted flat (the floor picture) so nobody can bump it.
Nothing here says what is in the tin box.
"""
from __future__ import annotations

import json
import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "ahwahnee32"))

from kit import C, Canvas, ROOT, hash2  # noqa: E402

OUT = os.path.join(ROOT, "assets", "sprites", "cave", "dressing")
RES = "res://assets/sprites/cave/dressing/"
DATA = os.path.join(ROOT, "data", "park", "room_dressing.json")
W, H = 960, 544


# ---------------------------------------------------------------- pieces

def bough_bed() -> Canvas:
    """A bed of fir boughs on the sand with a gray wool blanket folded back
    and a rolled coat for a pillow."""
    cv = Canvas(104, 44)
    # the boughs, laid in rows, tips out
    for row in range(4):
        y = 14 + row * 7
        for k in range(15):
            x = 4 + k * 6 + (row % 2) * 3
            if x > 98:
                continue
            ramp = ["P0", "P1", "P2", "P1"][(k + row) % 4]
            cv.line(x, y, x + 5, y - 3, ramp)
            cv.line(x + 1, y + 1, x + 6, y - 1, "P1")
            cv.px(x + 6, y - 3, "P3" if hash2(k, row, 3) > 0.6 else "P2")
    cv.rect(6, 36, 92, 4, "P0")
    # the blanket, gray wool with a dark stripe, folded back at the head
    cv.rect(34, 15, 54, 18, "G2")
    cv.rect(34, 15, 54, 2, "G3")
    cv.rect(34, 31, 54, 2, "G1")
    for x in range(38, 86, 4):
        cv.px(x, 22 + (x // 4) % 2, "G3")
    cv.rect(34, 26, 54, 2, "B1")
    cv.rect(34, 15, 10, 18, "G3")       # the fold
    cv.vline(43, 15, 18, "G1")
    # the rolled coat at the head
    cv.ellipse(16, 22, 10, 7, "T0")
    cv.ellipse(15, 20, 8, 4, "T1")
    cv.hline(10, 22, 12, "B2")
    cv.outline("B0")
    return cv


def fire_ring() -> Canvas:
    """A ring of stones gone black inside, cold a long time, with a dented
    pot on it and a few charred ends."""
    cv = Canvas(76, 44)
    cv.ellipse(38, 30, 30, 11, "K0")      # ash and char
    cv.ellipse(38, 30, 26, 9, "G0")
    for k in range(10):
        x = 22 + int(hash2(k, 1, 7) * 32)
        y = 26 + int(hash2(k, 2, 7) * 8)
        cv.hline(x, y, 3 + int(hash2(k, 3, 7) * 4), "B0" if k % 2 else "G1")
    for k in range(9):
        a = k / 9 * math.tau
        x = 38 + math.cos(a) * 30
        y = 30 + math.sin(a) * 11
        tone = "G3" if math.sin(a) < 0 else "G2"
        cv.ellipse(x, y, 6, 4, "G1")
        cv.ellipse(x - 1, y - 1, 5, 3, tone)
        cv.px(int(x) - 2, int(y) - 2, "G4")
    # the pot, black iron, a dent in its side and its bail up
    cv.ellipse(38, 22, 12, 4, "K0")
    cv.rect(27, 10, 23, 13, "G0")
    cv.rect(27, 10, 4, 13, "G1")
    cv.ellipse(38, 10, 11, 3, "G1")
    cv.ellipse(38, 10, 9, 2, "K0")
    cv.px(44, 15, "K0")
    cv.px(45, 16, "K0")
    cv.px(44, 17, "G1")
    cv.line(27, 10, 38, 1, "G2")
    cv.line(38, 1, 50, 10, "G2")
    cv.outline("K0")
    return cv


def ledge() -> Canvas:
    """A flat slab propped on two stones against the back wall, with things
    set by on it: a jar of dried apple, a tin cup, two apple cores and a flour
    sack folded small."""
    cv = Canvas(84, 48)
    for x in (10, 66):
        cv.ellipse(x + 4, 40, 9, 7, "G1")
        cv.ellipse(x + 3, 38, 7, 5, "G2")
    cv.rect(2, 26, 80, 8, "G2")
    cv.hline(2, 26, 80, "G4")
    cv.hline(2, 27, 80, "G3")
    cv.hline(2, 33, 80, "G1")
    # the jar: glass, a cloth tied over its mouth, dried apple inside
    cv.rect(8, 8, 14, 18, "W4")
    cv.rect(9, 12, 12, 13, "O2")
    for k in range(6):
        cv.px(10 + k * 2, 14 + (k % 3) * 3, "O1")
    cv.rect(7, 5, 16, 4, "T3")
    cv.hline(7, 8, 16, "T1")
    cv.vline(9, 9, 15, "W5")
    # the tin cup
    cv.rect(30, 16, 10, 10, "G3")
    cv.vline(30, 16, 10, "G4")
    cv.hline(30, 16, 10, "G5")
    cv.rect(40, 18, 3, 5, "G2")
    # two apple cores, browned
    for x in (48, 54):
        cv.rect(x, 20, 3, 6, "T2")
        cv.px(x + 1, 19, "B1")
        cv.px(x, 24, "A0")
    # the flour sack, folded square, a faded print on it
    cv.rect(60, 18, 18, 8, "T3")
    cv.hline(60, 18, 18, "N")
    cv.hline(60, 22, 18, "T2")
    cv.px(66, 20, "A0")
    cv.px(68, 20, "A0")
    cv.px(70, 20, "W1")
    cv.outline("B0")
    return cv


def candle() -> Canvas:
    """A candle stub on a stone by the mirror, two frames of flame."""
    out = Canvas(48, 34)
    for f in range(2):
        cv = Canvas(24, 34)
        cv.ellipse(12, 28, 11, 6, "G1")
        cv.ellipse(11, 26, 9, 4, "G2")
        cv.px(8, 24, "G4")
        # wax run down the stone
        cv.rect(9, 20, 6, 6, "N")
        cv.vline(9, 20, 6, "G5")
        cv.px(15, 25, "N")
        cv.px(8, 26, "G5")
        cv.vline(12, 17, 3, "K0")   # the wick
        if f == 0:
            cv.rect(11, 11, 3, 6, "A2")
            cv.rect(12, 9, 1, 3, "A3")
            cv.px(12, 15, "N")
        else:
            cv.rect(11, 12, 3, 5, "A2")
            cv.rect(11, 10, 2, 3, "A3")
            cv.px(12, 15, "N")
        cv.outline("B0")
        out.blit(cv, f * 24, 0)
    return out


def stick() -> Canvas:
    """A walking stick, oak, worn pale at the grip, leaning on the wall."""
    cv = Canvas(20, 74)
    cv.line(4, 72, 15, 2, "B2")
    cv.line(5, 72, 16, 2, "B3")
    cv.line(13, 14, 15, 4, "T2")      # the worn grip
    cv.line(14, 14, 16, 4, "T3")
    cv.px(9, 40, "B1")
    cv.px(7, 56, "B1")
    cv.rect(3, 70, 3, 3, "G1")         # the iron ferrule
    cv.outline("B0")
    return cv


def tally_rock() -> Canvas:
    """A boulder fallen out of the wall with rows of scratches on its face,
    in fives."""
    cv = Canvas(64, 48)
    cv.ellipse(32, 30, 30, 17, "G1")
    cv.ellipse(30, 27, 27, 15, "G2")
    cv.ellipse(26, 21, 17, 9, "G3")
    cv.ellipse(22, 17, 8, 4, "G4")
    for row in range(3):
        y = 22 + row * 7
        n = [5, 5, 3][row]
        for g in range(n):
            x = 12 + g * 8
            for k in range(4):
                cv.vline(x + k, y, 4, "G1")
            cv.line(x - 1, y + 4, x + 4, y, "G0")
    cv.outline("K0")
    return cv


def kindling() -> Canvas:
    """Split wood stacked against the wall, and a bundle of kindling."""
    cv = Canvas(60, 38)
    for row in range(3):
        for k in range(4 - row):
            x = 6 + k * 12 + row * 6
            y = 30 - row * 9
            cv.ellipse(x + 5, y, 6, 5, "B1")
            cv.ellipse(x + 5, y, 4, 3, "T2")
            cv.px(x + 5, y, "T1")
            cv.px(x + 4, y - 1, "T3")
    cv.line(46, 34, 58, 18, "B2")
    cv.line(48, 35, 59, 21, "B3")
    cv.line(50, 35, 57, 24, "B2")
    cv.hline(49, 28, 6, "T1")
    cv.outline("B0")
    return cv


def ferns() -> Canvas:
    """Two clumps of maidenhair fern where water drips out of the rock."""
    cv = Canvas(48, 30)
    for cx, s in ((14, 0), (34, 1)):
        for k in range(6):
            a = math.pi * (1.1 + k * 0.16)
            for t in range(1, 11):
                x = cx + math.cos(a) * t
                y = 26 + math.sin(a) * t * 1.6
                cv.px(int(x), int(y), "M0" if t % 3 else "M1")
                if t % 3 == 0:
                    cv.px(int(x) + 1, int(y) + 1, "P3")
        cv.vline(cx, 22, 6, "B1")
    cv.outline("P0")
    return cv


# ---------------------------------------------------------------- the floor

def floor_overlay(pieces: list[dict]) -> Image.Image:
    """The flat things: a path worn from the gap to the mirror, damp sand by
    the dripping rock, a pool, soot up the wall over the fire ring, and a soft
    shadow under every piece."""
    a = np.zeros((H, W, 4), np.float32)
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)

    def blend(mask, rgb, alpha):
        m = np.clip(mask, 0, 1) * alpha
        for i in range(3):
            a[..., i] = a[..., i] * (1 - m) + rgb[i] * m
        a[..., 3] = a[..., 3] + m * (1 - a[..., 3])

    def ell(cx, cy, rx, ry):
        d = ((xs - cx) / rx) ** 2 + ((ys - cy) / ry) ** 2
        return np.clip(1.0 - d, 0, 1)

    sand_hi = np.array(C["T2"], np.float32)
    dark = np.array(C["K0"], np.float32)
    # the path, a little paler and smoother, wandering a few pixels
    wander = 480 + 6 * np.sin(ys / 37.0) + 3 * np.sin(ys / 13.0)
    path = np.clip(1.0 - np.abs(xs - wander) / 22.0, 0, 1) * ((ys > 214) & (ys < 516))
    path *= np.clip((ys - 214) / 40.0, 0, 1)
    blend(path ** 1.5, sand_hi, 0.16)
    # damp sand and the pool under the drip, bottom right
    blend(ell(898, 486, 54, 26) ** 0.7, np.array(C["B1"], np.float32), 0.45)
    blend(ell(898, 490, 30, 11) ** 0.4, np.array(C["W0"], np.float32), 0.85)
    blend(ell(894, 487, 18, 5) ** 0.6, np.array(C["W1"], np.float32), 0.6)
    blend(ell(888, 486, 5, 1.5), np.array(C["W3"], np.float32), 0.8)
    # soot up the back wall over the fire ring
    soot = ell(700, 150, 40, 70) * (ys < 196)
    blend(soot ** 0.8, dark, 0.5)
    # oak leaves blown in at the gap, and flat stones by the walls
    for k in range(40):
        x = 400 + hash2(k, 5, 92) * 160
        y = 470 + hash2(k, 6, 92) * 40
        blend(ell(x, y, 3, 1.6), np.array(C["O1" if k % 3 else "A0"], np.float32), 0.9)
    for k, (x, y) in enumerate([(70, 220), (110, 400), (860, 220), (930, 420), (180, 500), (780, 505)]):
        blend(ell(x + 2, y + 3, 16, 6), dark, 0.3)
        blend(ell(x, y, 14, 6), np.array(C["G2"], np.float32), 0.95)
        blend(ell(x - 3, y - 2, 8, 3), np.array(C["G3"], np.float32), 0.9)
    # shadows under the pieces
    for p in pieces:
        w = p.get("shadow", 0)
        if w:
            blend(ell(p["x"] + 4, p["y"] - 2, w, max(5, w * 0.22)), dark, 0.38)
    # scattered granite chips and a dry pine needle or two
    for k in range(140):
        x = int(hash2(k, 1, 91) * (W - 120)) + 60
        y = int(hash2(k, 2, 91) * (H - 260)) + 200
        tone = C["G4"] if k % 3 else C["T1"]
        a[y, x, :3] = tone
        a[y, x, 3] = 0.9
        if k % 7 == 0 and x + 3 < W:
            a[y, x + 1:x + 4, :3] = C["O0"]
            a[y, x + 1:x + 4, 3] = 0.8
    out = np.clip(a, 0, 255)
    out[..., 3] = np.clip(a[..., 3] * 255, 0, 255)
    return Image.fromarray(out.astype(np.uint8), "RGBA")


# ---------------------------------------------------------------- placing

PIECES = [
    {"name": "BoughBed", "art": bough_bed, "x": 268, "y": 252, "foot": [96, 22], "shadow": 54,
     "look": {"thing": "bed", "text": "A bed of fir boughs with a gray wool blanket folded back and a rolled coat for a pillow. The boughs are brown and dry. Nobody has slept here in a long time."}},
    {"name": "FireRing", "art": fire_ring, "x": 700, "y": 256, "foot": [64, 18], "shadow": 0,
     "look": {"thing": "fire ring", "text": "A ring of stones, black inside and cold for years. The pot on it has been dented and hammered back out more than once."}},
    {"name": "Ledge", "art": ledge, "x": 600, "y": 214, "foot": [76, 12], "shadow": 40,
     "look": {"thing": "ledge", "text": "Things set by on a slab: a jar of dried apple, a tin cup, two apple cores and a flour sack folded small. Whoever lived here wasted nothing."}},
    {"name": "Candle", "art": candle, "x": 392, "y": 212, "foot": [18, 8], "shadow": 12, "frames": 2,
     "light": {"head": 12, "radius": 120.0, "strength": 0.95, "flicker": 0.3, "color": "ffbc70"}},
    {"name": "WalkingStick", "art": stick, "x": 52, "y": 318, "foot": [8, 6], "shadow": 8,
     "look": {"thing": "walking stick", "text": "An oak walking stick, worn pale where a hand held it, leaning where its owner left it."}},
    {"name": "TallyRock", "art": tally_rock, "x": 904, "y": 330, "foot": [52, 16], "shadow": 30,
     "look": {"thing": "scratches", "text": "Scratches on the face of the rock, in fives. A great many fives."}},
    {"name": "Kindling", "art": kindling, "x": 72, "y": 486, "foot": [52, 14], "shadow": 30},
    {"name": "Ferns", "art": ferns, "x": 902, "y": 470, "shadow": 0},
]


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    entries = []
    for p in PIECES:
        name = p["name"]
        file = "".join("_" + c.lower() if c.isupper() else c for c in name).lstrip("_") + ".png"
        p["art"]().save(os.path.join(OUT, file))
        e = {"name": name, "tex": RES + file, "x": p["x"], "y": p["y"]}
        for k in ("foot", "frames", "light", "look"):
            if k in p:
                e[k] = p[k]
        entries.append(e)
    floor_overlay(PIECES).save(os.path.join(OUT, "cave_floor.png"), optimize=True)
    data = json.load(open(DATA)) if os.path.exists(DATA) else {}
    data["guardian_cave"] = {
        "decals": [{"name": "CaveFloor", "tex": RES + "cave_floor.png", "x": 0, "y": 0, "z": -7}],
        "pieces": entries,
    }
    with open(DATA, "w") as f:
        json.dump(data, f, indent=1, sort_keys=True)
        f.write("\n")
    print("dressed the cave:", len(entries), "pieces")


if __name__ == "__main__":
    main()
