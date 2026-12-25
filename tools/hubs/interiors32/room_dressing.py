#!/usr/bin/env python3
"""Dresses the park's thinner rooms: the things that say whose place it is
(the smith's quench tub and the wheel waiting for its tire, the ranger's
snowshoes, Thomas Hill's canvases turned to the wall), lamps and lanterns so
the room has pools of light after dark, and braided rugs on bare floors.

Paints the new pieces natively at 32px in the Valley Days palette, seen in
3/4 from the front and lit from the upper left like the rest of the room
furniture (furniture.py, goods.py), into assets/sprites/interiors/dressing/,
and writes each room's entry in data/park/room_dressing.json, which
RoomFixtures (scripts/world/room_fixtures.gd) lays over the room when it is
set up. The rooms themselves are not rebuilt, and other rooms' entries (the
Guardian's cave, from tools/hubs/cave_dressing.py) are left as they are:

    python3 tools/hubs/interiors32/room_dressing.py

Pieces stand against walls and in corners, clear of the way from the door,
the windows you look out of, and the spots where the room's people stand
(tests/room_polish_test.gd checks). A lantern "on" a table is a piece whose
picture has empty space under it, so its feet sort just in front of the
table while the lantern shows on the table top.
"""
from __future__ import annotations

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "ahwahnee32"))
sys.path.insert(0, HERE)

import numpy as np  # noqa: E402
from PIL import Image  # noqa: E402

from kit import C, ROOT, Canvas, hash2, math  # noqa: E402
import telling as T  # noqa: E402

OUT = os.path.join(ROOT, "assets", "sprites", "interiors", "dressing")
RES = "res://assets/sprites/interiors/dressing/"
PROPS = "res://assets/sprites/interiors/props/"
DATA = os.path.join(ROOT, "data", "park", "room_dressing.json")

OAK = ["B1", "B2", "B3", "T1"]
HONEY = ["B2", "B3", "T1", "T2"]
IRON = ["K0", "G0", "G1", "G2"]
BRASS = ["O0", "O1", "O2", "O3"]

LANTERN_LIGHT = {"head": 8, "radius": 78.0, "strength": 0.85, "flicker": 0.25, "color": "ffc070"}
CANDLE_LIGHT = {"head": 3, "radius": 54.0, "strength": 0.7, "flicker": 0.3, "color": "ffc27a"}


def finish(cv: Canvas, rim: str = "B0", light: bool = True) -> Canvas:
    if light:
        cv.rim(0.6, -0.6)
    cv.outline(rim)
    return cv


def shadow(cv: Canvas, cx: float, cy: float, rx: float, ry: float) -> None:
    cv.ellipse(cx, cy, rx, ry, "B0")
    cv.ellipse(cx, cy, rx * 0.7, ry * 0.6, "K0")


def strip(frames: list[Canvas]) -> Image.Image:
    """Frames side by side, as one sheet (RoomFixtures cycles hframes)."""
    w, h = frames[0].w, frames[0].h
    out = Canvas(w * len(frames), h)
    for i, f in enumerate(frames):
        out.blit(f, i * w, 0)
    return out


# ---------------------------------------------------------------- lights

def _lantern_at(cv: Canvas, x: int, y: int, flame: int) -> None:
    """A brass kerosene lantern, its bottom at y: a wire bail, a vented cap,
    a glass globe with the flame in it, a fount below."""
    # bail
    for k in range(-4, 5):
        cv.px(x + k, y - 22 + abs(k) // 2, "G1")
    cv.rect(x - 4, y - 18, 9, 3, BRASS[1])
    cv.hline(x - 4, y - 18, 9, BRASS[3])
    # the globe: warm glass, brighter at the flame
    cv.rect(x - 4, y - 15, 9, 9, "O3")
    cv.vline(x - 4, y - 15, 9, "A3")
    cv.vline(x + 4, y - 15, 9, "O1")
    cv.rect(x - 1, y - 13 + flame, 3, 5 - flame, "A3")
    cv.px(x, y - 13 + flame, "N")
    cv.px(x, y - 12 + flame, "N")
    # guard wires
    cv.vline(x - 2, y - 15, 9, BRASS[0])
    cv.vline(x + 2, y - 15, 9, BRASS[0])
    # fount
    cv.rect(x - 5, y - 6, 11, 6, BRASS[1])
    cv.hline(x - 5, y - 6, 11, BRASS[3])
    cv.hline(x - 4, y - 5, 4, BRASS[2])
    cv.hline(x - 5, y - 1, 11, BRASS[0])


def table_lantern(pad: int) -> Image.Image:
    """A lantern to stand on a table or counter top: empty below, so its
    feet sort in front of the table."""
    frames = []
    for flame in (0, 1):
        cv = Canvas(16, 26 + pad)
        _lantern_at(cv, 7, 25, flame)
        frames.append(finish(cv, light=False))
    return strip(frames)


def table_candles(pad: int) -> Image.Image:
    """A pair of tall candles in a brass holder, for a dining table."""
    frames = []
    for flame in (0, 1):
        cv = Canvas(18, 24 + pad)
        cv.ellipse(8, 22, 6, 2, BRASS[1])
        cv.hline(3, 21, 11, BRASS[3])
        for cx, top in ((5, 8), (11, 10)):
            cv.rect(cx - 1, top, 3, 21 - top, "N")
            cv.vline(cx + 1, top, 21 - top, "G5")
            cv.px(cx, top - 1, "B0")
            cv.px(cx, top - 2 - flame, "A3")
            cv.px(cx, top - 3 - flame, "N")
            cv.px(cx - 1 + flame, top - 2, "O3")
        frames.append(finish(cv, light=False))
    return strip(frames)


def lantern_crate() -> Image.Image:
    """An apple crate turned on end by the wall, a lantern on it."""
    frames = []
    for flame in (0, 1):
        cv = Canvas(34, 52)
        shadow(cv, 17, 49, 15, 3)
        # crate
        cv.rect(3, 26, 28, 23, OAK[1])
        cv.rect(3, 26, 28, 3, OAK[3])
        for yy in (33, 41):
            cv.hline(4, yy, 26, OAK[0])
        for xx in range(5, 30, 6):
            for yy in range(29, 48):
                if hash2(xx, yy // 4, 7) > 0.8:
                    cv.px(xx, yy, OAK[2])
        cv.vline(3, 26, 23, OAK[2])
        cv.vline(30, 26, 23, OAK[0])
        # a stencil on its side, faded
        cv.hline(10, 37, 12, "B3")
        cv.hline(12, 39, 8, "B3")
        _lantern_at(cv, 17, 27, flame)
        frames.append(finish(cv))
    return strip(frames)


def candle_stand() -> Image.Image:
    """A tall wrought-iron candle stand, a thick beeswax candle on its spike."""
    frames = []
    for flame in (0, 1):
        cv = Canvas(20, 66)
        shadow(cv, 10, 63, 8, 2)
        # three feet and the stem
        cv.line(3, 63, 9, 56, IRON[1])
        cv.line(16, 63, 10, 56, IRON[1])
        cv.rect(9, 18, 2, 40, IRON[1])
        cv.vline(9, 18, 40, IRON[3])
        # a twist in the stem
        for yy in range(26, 50, 4):
            cv.px(10, yy, IRON[0])
        # the drip pan
        cv.ellipse(10, 18, 7, 2, IRON[1])
        cv.hline(4, 17, 12, IRON[3])
        # the candle
        cv.rect(8, 6, 5, 11, "T3")
        cv.vline(8, 6, 11, "N")
        cv.vline(12, 6, 11, "T2")
        cv.px(10, 5, "B0")
        cv.px(10, 4 - flame, "A3")
        cv.px(10, 3 - flame, "N")
        cv.px(9 + flame, 4, "O3")
        frames.append(finish(cv, "K0"))
    return strip(frames)


# ---------------------------------------------------------------- the smith

def quench_tub() -> Canvas:
    """Half a whiskey barrel full of dark water, a pair of tongs in it."""
    cv = Canvas(46, 34)
    shadow(cv, 23, 31, 21, 3)
    cv.rect(3, 10, 40, 20, OAK[1])
    for xx in range(5, 42, 5):
        cv.vline(xx, 11, 19, OAK[0])
        cv.vline(xx + 1, 11, 19, OAK[2])
    for yy in (13, 25):
        cv.rect(2, yy, 42, 2, IRON[1])
        cv.hline(2, yy, 42, IRON[3])
    cv.ellipse(23, 10, 20, 5, OAK[2])
    cv.ellipse(23, 10, 18, 4, "W0")
    cv.ellipse(20, 9, 9, 1.5, "W1")
    cv.hline(14, 9, 4, "W2")
    # tongs standing in the water
    cv.line(28, 10, 33, 0, IRON[2])
    cv.line(30, 10, 36, 1, IRON[1])
    return finish(cv)


def horseshoe_keg() -> Canvas:
    """A nail keg, and a heap of new shoes and old ones beside it."""
    cv = Canvas(48, 40)
    shadow(cv, 24, 37, 22, 3)
    cv.rect(4, 8, 22, 28, OAK[2])
    for xx in range(6, 25, 4):
        cv.vline(xx, 9, 26, OAK[1])
    for yy in (11, 31):
        cv.hline(3, yy, 24, IRON[1])
        cv.hline(3, yy + 1, 24, IRON[2])
    cv.ellipse(15, 8, 11, 3, OAK[3])
    cv.ellipse(15, 8, 9, 2, "B0")
    for k in range(7):
        cv.px(9 + k * 2, 7 + (k % 2), IRON[3])
    # the shoes, in a heap
    for i, (sx, sy, c) in enumerate(((32, 34, IRON[1]), (40, 33, "B1"), (35, 29, IRON[2]), (42, 28, IRON[1]), (30, 27, "B1"))):
        for a in range(0, 200, 12):
            t = math.radians(a - 10)
            cv.px(sx + round(4 * math.cos(t)), sy - round(3 * math.sin(t)), c)
            cv.px(sx + round(3 * math.cos(t)), sy - round(2 * math.sin(t)), IRON[0] if c != "B1" else "B0")
    return finish(cv)


def wagon_wheel() -> Canvas:
    """A stage wheel leaning on the wall, its new iron tire half on."""
    cv = Canvas(58, 60)
    shadow(cv, 29, 57, 22, 3)
    cx, cy, r = 29, 30, 26
    for a in range(0, 360, 2):
        t = math.radians(a)
        for rr in (r, r - 1, r - 2):
            c = OAK[2] if rr == r - 1 else OAK[1]
            cv.px(cx + round(rr * math.cos(t)), cy + round(rr * math.sin(t) * 0.98), c)
        # the tire, on the upper half only
        if 190 <= a <= 350:
            cv.px(cx + round((r + 1) * math.cos(t)), cy + round((r + 1) * math.sin(t)), IRON[2])
            cv.px(cx + round((r + 2) * math.cos(t)), cy + round((r + 2) * math.sin(t)), IRON[1])
    for k in range(12):
        t = math.radians(k * 30 + 8)
        cv.line(cx + 5 * math.cos(t), cy + 5 * math.sin(t), cx + (r - 2) * math.cos(t), cy + (r - 2) * math.sin(t), OAK[1])
        cv.line(cx + 5 * math.cos(t) - 1, cy + 5 * math.sin(t), cx + (r - 2) * math.cos(t) - 1, cy + (r - 2) * math.sin(t), OAK[2])
    cv.ellipse(cx, cy, 6, 6, OAK[0])
    cv.ellipse(cx, cy, 4, 4, IRON[1])
    cv.px(cx - 1, cy - 1, IRON[3])
    return finish(cv)


# ---------------------------------------------------------------- stores and camps

def checker_barrel() -> Canvas:
    """A cracker barrel with a checkerboard on its lid and a game left half
    played."""
    cv = Canvas(40, 44)
    shadow(cv, 20, 41, 18, 3)
    cv.rect(5, 14, 30, 26, OAK[1])
    for xx in range(7, 34, 4):
        cv.vline(xx, 15, 24, OAK[2] if xx % 8 == 7 else OAK[0])
    for yy in (18, 33):
        cv.hline(4, yy, 32, IRON[1])
        cv.hline(4, yy + 1, 32, IRON[2])
    # the lid and the board on it, seen at an angle
    cv.ellipse(20, 13, 17, 6, OAK[2])
    cv.hline(6, 8, 28, OAK[3])
    for row in range(4):
        for k in range(8):
            c = "R" if (row + k) % 2 else "T3"
            cv.rect(8 + k * 3, 9 + row * 2, 3, 2, c)
    cv.frame(7, 8, 26, 10, "B0")
    for (px, py, c) in ((10, 10, "K0"), (16, 12, "K0"), (25, 10, "A1"), (28, 14, "A1"), (19, 14, "A1")):
        cv.px(px, py, c)
        cv.px(px + 1, py, c)
    return finish(cv)


def coffee_urn() -> Image.Image:
    """A wheeled serving cart with a big nickel coffee urn and cups."""
    cv = Canvas(52, 60)
    shadow(cv, 26, 57, 24, 3)
    for lx in (5, 44):
        cv.rect(lx, 30, 3, 24, OAK[1])
        cv.vline(lx, 30, 24, OAK[2])
    cv.rect(3, 26, 46, 5, OAK[2])
    cv.hline(3, 26, 46, OAK[3])
    cv.rect(4, 44, 44, 3, OAK[1])
    for wx in (6, 45):
        cv.ellipse(wx, 55, 3, 3, IRON[1])
        cv.px(wx, 55, IRON[3])
    # cups stacked on the shelf below
    for k in range(4):
        cv.rect(10 + k * 8, 39, 6, 5, "N")
        cv.hline(10 + k * 8, 39, 6, "G5")
    # the urn
    cv.rect(16, 6, 18, 20, "G3")
    cv.vline(17, 7, 18, "N")
    cv.vline(18, 7, 18, "G5")
    cv.vline(32, 7, 18, "G2")
    cv.ellipse(25, 6, 9, 2, "G4")
    cv.rect(23, 1, 4, 4, "B0")
    cv.rect(20, 20, 4, 3, "B0")  # the tap
    cv.px(21, 23, "B1")
    cv.hline(16, 14, 18, "G2")
    # a lamp on the cart's corner, unlit by day
    return finish(cv)


def specimen_table() -> Canvas:
    """A low table of rocks to handle: a slab of glacier-polished granite
    that shines, a chunk of diorite, a block of basalt, a hand lens."""
    cv = Canvas(84, 44)
    shadow(cv, 42, 41, 38, 3)
    for lx in (6, 75):
        cv.rect(lx, 22, 4, 18, OAK[1])
        cv.vline(lx, 22, 18, OAK[2])
    cv.rect(2, 16, 80, 8, OAK[1])
    cv.rect(2, 14, 80, 3, OAK[3])
    cv.hline(2, 23, 80, OAK[0])
    # the polished slab: pale granite with a mirror sheen
    cv.poly([(8, 16), (34, 12), (40, 15), (14, 19)], "G4")
    cv.line(13, 15, 33, 13, "N")
    cv.line(15, 16, 30, 14, "G5")
    for k in range(12):
        cv.px(10 + int(hash2(k, 1, 4) * 26), 14 + int(hash2(k, 2, 4) * 4), "G2")
    # diorite, salt and pepper
    cv.ellipse(52, 12, 7, 5, "G3")
    for k in range(10):
        cv.px(47 + int(hash2(k, 3, 4) * 10), 9 + int(hash2(k, 4, 4) * 6), "K0" if k % 2 else "N")
    # basalt, dark and blocky
    cv.rect(64, 6, 10, 9, "G0")
    cv.hline(64, 6, 10, "G2")
    cv.vline(64, 6, 9, "G1")
    # a hand lens on a cord
    cv.ellipse(43, 18, 3, 2, BRASS[2])
    cv.px(43, 18, "W4")
    return finish(cv)


def canvas_stack() -> Canvas:
    """Big stretched canvases leaning on the wall, turned face in, a rolled
    canvas and a tin of brushes in front."""
    cv = Canvas(64, 66)
    shadow(cv, 32, 63, 30, 3)
    for i, (x, w, h, lean) in enumerate(((4, 50, 58, 4), (10, 46, 52, 3), (16, 40, 44, 2))):
        top = 62 - h
        cv.poly([(x + lean, top), (x + w + lean, top), (x + w, 62), (x, 62)], "T2" if i % 2 == 0 else "T3")
        cv.line(x + lean, top, x + w + lean, top, HONEY[1])
        cv.line(x, 62, x + lean, top, HONEY[1])
        cv.line(x + w, 62, x + w + lean, top, HONEY[0])
        # the stretcher bars across the back
        cv.line(x + 1, top + h // 2, x + w + lean - 1, top + h // 2, HONEY[2])
        cv.line(x + w // 2 + lean // 2, top + 1, x + w // 2, 61, HONEY[2])
    # brushes in a tin
    cv.rect(50, 52, 8, 10, "G3")
    cv.vline(50, 52, 10, "G4")
    for k, c in enumerate(("R", "W3", "O2")):
        cv.line(52 + k * 2, 52, 50 + k * 3, 44, "B2")
        cv.px(50 + k * 3, 43, c)
    return finish(cv)


def snowshoes() -> Canvas:
    """Two ash-framed snowshoes and a wooden pack frame on the wall."""
    cv = Canvas(52, 70)
    shadow(cv, 26, 67, 22, 3)
    # pack frame behind
    cv.rect(30, 8, 3, 58, HONEY[1])
    cv.rect(44, 8, 3, 58, HONEY[1])
    for yy in (12, 30, 50):
        cv.rect(30, yy, 17, 3, HONEY[2])
    cv.rect(31, 20, 15, 22, "P1")  # a canvas bundle lashed on
    cv.hline(31, 20, 15, "P2")
    cv.hline(31, 31, 15, "T1")
    for sx in (4, 15):
        cx = sx + 7
        for a in range(0, 360, 3):
            t = math.radians(a)
            ry = 26 if a < 180 else 22
            cv.px(cx + round(7 * math.cos(t)), 30 + round(ry * math.sin(t)) - (6 if a >= 180 else 0), HONEY[2])
        # the tail
        cv.line(cx, 52, cx, 64, HONEY[2])
        # the lacing
        for yy in range(8, 50, 3):
            cv.hline(cx - 5, yy, 11, "T2" if yy % 2 else "T1")
        cv.rect(cx - 3, 26, 7, 4, "B1")  # the binding
    return finish(cv)


def hymn_board() -> Canvas:
    """A hymn board on a stand: oak, with the day's hymn numbers slotted in."""
    cv = Canvas(30, 58)
    shadow(cv, 15, 55, 12, 2)
    cv.rect(13, 34, 4, 20, OAK[1])
    cv.line(7, 55, 13, 50, OAK[1])
    cv.line(22, 55, 16, 50, OAK[1])
    cv.rect(3, 3, 24, 32, OAK[1])
    cv.poly([(3, 3), (15, 0), (27, 3)], OAK[2])
    cv.frame(3, 3, 24, 32, OAK[0])
    digits = ["10", "247", "86"]
    for i in range(3):
        y = 7 + i * 9
        cv.rect(6, y, 18, 7, "N")
        cv.hline(6, y + 6, 18, "G4")
        d = digits[i]
        for k, ch in enumerate(d):
            x = 15 - len(d) * 2 + k * 4
            cv.vline(x, y + 1, 5, "K0")
            if ch in "02368":
                cv.vline(x + 2, y + 1, 5, "K0")
            if ch in "023578":
                cv.hline(x, y + 1, 3, "K0")
    return finish(cv)


def pail() -> Canvas:
    """A tin pail and a folded gray blanket on a stool."""
    cv = Canvas(26, 26)
    shadow(cv, 13, 23, 11, 2)
    cv.poly([(5, 8), (21, 8), (19, 22), (7, 22)], "G3")
    cv.vline(6, 9, 13, "G5")
    cv.vline(19, 9, 13, "G1")
    cv.ellipse(13, 8, 8, 2, "G4")
    cv.ellipse(13, 8, 6, 1, "G0")
    for k in range(-7, 8):
        cv.px(13 + k, 3 + abs(k) // 2, "G2")
    return finish(cv)


# ---------------------------------------------------------------- floors

RUGS = {
    "rag": ["A0", "T1", "P1", "B3", "B0"],
    "wool": ["P1", "B3", "T1", "B2", "B0"],
    "rose": ["A1", "T3", "R", "P1", "T2"],
}


def braided_rug(w: int, h: int, colours: str, seed: int) -> Image.Image:
    """An oval braided rag rug: rings of braid in turn, flat on the floor."""
    cv = Canvas(w, h)
    ramp = RUGS[colours]
    cx, cy = (w - 1) / 2, (h - 1) / 2
    rx, ry = w / 2 - 1, h / 2 - 1
    yy, xx = np.mgrid[0:h, 0:w]
    # an oval stretched along the middle: distance to a line segment, not a point
    half = max(0.0, rx - ry)
    dx = np.maximum(np.abs(xx - cx) - half, 0)
    d = np.sqrt(dx ** 2 + (yy - cy) ** 2) / ry
    ring = (d * ry / 3).astype(int)
    for y in range(h):
        for x in range(w):
            if d[y, x] > 1.0:
                continue
            k = ring[y, x]
            c = ramp[(k + seed) % (len(ramp) - 1)]
            # the braid: every other pixel a shade darker, slanted
            if (x + y * 2 + k) % 4 == 0:
                c = ramp[-1]
            cv.px(x, y, c)
    # the outermost braid darker
    for y in range(h):
        for x in range(w):
            if 0.93 < d[y, x] <= 1.0:
                cv.px(x, y, ramp[-1])
    return cv


def runner(w: int, h: int, body: str, border: str) -> Canvas:
    """A plain wool runner with a border stripe and fringe at the ends."""
    cv = Canvas(w, h)
    cv.rect(3, 0, w - 6, h, border)
    cv.rect(5, 2, w - 10, h - 4, body)
    for x in range(7, w - 7, 6):
        for y in range(4, h - 4):
            if (x + y) % 12 == 0:
                cv.px(x, y, border)
    for y in range(0, h, 2):
        cv.px(0, y, "T3")
        cv.px(1, y, "T3")
        cv.px(w - 1, y, "T3")
        cv.px(w - 2, y, "T3")
    return cv


# ---------------------------------------------------------------- placing

def lantern_on(name: str, x: int, y: int, pad: int, look: dict | None = None) -> dict:
    """A lantern standing on the table or counter whose feet are at (x, y)."""
    p = {"name": name, "art": f"lantern_on_{pad}", "x": x, "y": y + 1, "frames": 2,
         "light": dict(LANTERN_LIGHT, head=8)}
    if look:
        p["look"] = look
    return p


def candles_on(name: str, x: int, y: int, pad: int) -> dict:
    return {"name": name, "art": f"candles_on_{pad}", "x": x, "y": y + 1, "frames": 2,
            "light": dict(CANDLE_LIGHT, head=6)}


def prop(name: str, file: str, x: int, y: int, foot: list[int], **kw) -> dict:
    p = {"name": name, "tex": PROPS + file + ".png", "x": x, "y": y, "foot": foot}
    p.update(kw)
    return p


def lantern_crate_at(name: str, x: int, y: int, look: dict | None = None) -> dict:
    p = {"name": name, "art": "lantern_crate", "x": x, "y": y, "foot": [28, 12], "frames": 2,
         "light": dict(LANTERN_LIGHT, head=8)}
    if look:
        p["look"] = look
    return p


ART = {
    "lantern_crate": lantern_crate,
    "candle_stand": candle_stand,
    "quench_tub": quench_tub,
    "horseshoe_keg": horseshoe_keg,
    "wagon_wheel": wagon_wheel,
    "checker_barrel": checker_barrel,
    "coffee_urn": coffee_urn,
    "specimen_table": specimen_table,
    "canvas_stack": canvas_stack,
    "snowshoes": snowshoes,
    "hymn_board": hymn_board,
    "pail": pail,
    **T.ART,
}
# How far above its feet a table's top shows, by the table, for things set on it.
for _pad in (26, 34, 42):
    ART[f"lantern_on_{_pad}"] = (lambda p=_pad: table_lantern(p))
    ART[f"candles_on_{_pad}"] = (lambda p=_pad: table_candles(p))

DECALS = {
    "rug_rag_oval": lambda: braided_rug(132, 64, "rag", 0),
    "rug_wool_oval": lambda: braided_rug(120, 58, "wool", 1),
    "rug_rose_oval": lambda: braided_rug(96, 48, "rose", 2),
}

ROOMS: dict[str, dict] = {
    "blacksmith_shop": {
        "pieces": [
            {"name": "QuenchTub", "art": "quench_tub", "x": 300, "y": 312, "foot": [42, 12],
             "look": {"thing": "quench tub", "text": "Half a whiskey barrel of black water with a skin of scale on it. A pair of tongs stands in it, still warm to the touch."}},
            {"name": "WagonWheel", "art": "wagon_wheel", "x": 572, "y": 196, "foot": [44, 10],
             "look": {"thing": "wheel", "text": "A stage wheel with a new iron tire half on. The mountain roads wore tires thin, and keeping the stages rolling kept a smith busy."}},
            {"name": "HorseshoeKeg", "art": "horseshoe_keg", "x": 150, "y": 392, "foot": [40, 12]},
            lantern_crate_at("Lantern", 708, 318),
        ],
    },
    "wawona_jail": {
        "pieces": [
            lantern_on("DeskLantern", 140, 240, 34,
                       {"thing": "lantern", "text": "The jailer's lantern, its wick trimmed low. Somebody had to sit up with whoever was behind the bars."}),
            prop("Stool", "stool", 364, 284, [20, 10]),
            {"name": "Pail", "art": "pail", "x": 500, "y": 300, "foot": [20, 8]},
        ],
    },
    "curry_pavilion": {
        "pieces": [
            {"name": "CoffeeUrn", "art": "coffee_urn", "x": 790, "y": 228, "foot": [48, 12],
             "look": {"thing": "coffee urn", "text": "A big nickel urn on a cart, and cups by the dozen. Camp Curry fed its guests at long tables in the pavilion, three meals a day."}},
            prop("Piano", "piano", 1072, 340, [64, 14]),
            prop("PianoStool", "stool", 1072, 370, [20, 10]),
            lantern_crate_at("LanternWest", 64, 420),
            lantern_on("LanternTable1", 300, 320, 26),
            lantern_on("LanternTable2", 852, 320, 26),
            lantern_on("LanternTable3", 300, 452, 26),
            lantern_on("LanternTable4", 852, 452, 26),
            prop("CoatRack", "coat_rack", 690, 524, [20, 10]),
        ],
    },
    "wawona_hotel_dining": {
        "pieces": [candles_on("Candles%d" % (i + 1), x, y, 26) for i, (x, y) in enumerate(
            ((240, 320), (512, 320), (784, 320), (240, 452), (512, 452), (784, 452)))] + [
            prop("Sideboard", "dresser_mirror", 220, 214, [80, 14],
                 look={"thing": "sideboard", "text": "A walnut sideboard with the water pitchers and the good glasses, a stack of folded napkins, and the evening's menu card propped against the mirror."}),
            prop("HatStand", "hat_stand", 944, 500, [24, 10]),
        ],
    },
    "ahwahnee_dining_room": {
        "pieces": [candles_on("Candles%d" % (i + 1), x, y, 26) for i, (x, y) in enumerate(
            ((330, 348), (390, 348), (738, 348), (798, 348), (1146, 348), (1206, 348),
             (330, 476), (390, 476), (1146, 476), (1206, 476)))],
    },
    "geology_hut": {
        "pieces": [
            {"name": "Specimens", "art": "specimen_table", "x": 616, "y": 336, "foot": [80, 12],
             "look": {"thing": "rock table", "text": "Rocks to pick up: a slab of granite the glaciers polished to a shine, salt-and-pepper diorite, a dark block of basalt. Run a thumb over the polish; it's ice-smooth."}},
            lantern_crate_at("Lantern", 64, 336),
        ],
    },
    "hill_studio": {
        "decals": [{"name": "Rug", "art": "rug_rose_oval", "x": 92, "y": 300, "z": -6}],
        "pieces": [
            {"name": "Canvases", "art": "canvas_stack", "x": 748, "y": 340, "foot": [60, 12],
             "look": {"thing": "canvases", "text": "Big canvases turned face to the wall, waiting for paint or for buyers. Hill painted the Valley and the Big Trees for visitors who wanted to take the view home."}},
            prop("Armchair", "armchair", 120, 340, [36, 12]),
            prop("TableLamp", "table_lamp", 170, 336, [28, 10]),
        ],
    },
    "mccauley_cabin": {
        "decals": [{"name": "Rug", "art": "rug_wool_oval", "x": 216, "y": 300, "z": -6}],
        "pieces": [
            prop("Desk", "desk_lamp", 624, 244, [88, 14]),
            {"name": "Snowshoes", "art": "snowshoes", "x": 230, "y": 180, "foot": [44, 10],
             "look": {"thing": "snowshoes", "text": "Ash-framed snowshoes and a pack frame, hung where they'll be first out the door when the snow comes to the high country."}},
        ],
    },
    "yosemite_chapel": {
        "pieces": [
            {"name": "CandleWest", "art": "candle_stand", "x": 428, "y": 228, "foot": [14, 8], "frames": 2,
             "light": dict(CANDLE_LIGHT, head=4, radius=72.0, strength=0.85)},
            {"name": "CandleEast", "art": "candle_stand", "x": 532, "y": 228, "foot": [14, 8], "frames": 2,
             "light": dict(CANDLE_LIGHT, head=4, radius=72.0, strength=0.85)},
            {"name": "HymnBoard", "art": "hymn_board", "x": 620, "y": 222, "foot": [22, 8],
             "look": {"thing": "hymn board", "text": "Next Sunday's hymns, slotted in by hand. The chapel was built in 1879 and moved up the Valley to where it stands in 1901, and it still holds services."}},
            prop("CoatRack", "coat_rack", 124, 530, [20, 10]),
        ],
    },
    "el_portal_market": {
        "pieces": [
            {"name": "Checkers", "art": "checker_barrel", "x": 690, "y": 404, "foot": [32, 12],
             "look": {"thing": "checkers", "text": "A cracker barrel with a checkerboard on the lid and a game left half played. Red to move."}},
            prop("StoolWest", "stool", 650, 410, [20, 10]),
            prop("StoolEast", "stool", 732, 410, [20, 10]),
            prop("Stove", "stove", 372, 216, [40, 14], frames=2),
            prop("TableLamp", "table_lamp", 596, 216, [28, 10]),
        ],
    },
    "wawona_store": {
        "decals": [{"name": "Rug", "art": "rug_rag_oval", "x": 210, "y": 336, "z": -6}],
        "pieces": [
            {"name": "Checkers", "art": "checker_barrel", "x": 290, "y": 424, "foot": [32, 12],
             "look": {"thing": "checkers", "text": "A checkerboard on a cracker barrel by the stove. The pieces are bottle caps, and one side is short a king."}},
            prop("StoolWest", "stool", 250, 430, [20, 10]),
            prop("StoolEast", "stool", 330, 430, [20, 10]),
            prop("Rocker", "rocker", 182, 330, [28, 10]),
            lantern_crate_at("Lantern", 680, 328),
            lantern_on("CounterLantern", 560, 208, 42),
        ],
    },
    "tuolumne_lodge": {
        "pieces": [lantern_on("Lantern%d" % (i + 1), x, y, 26) for i, (x, y) in enumerate(
            ((300, 300), (660, 300), (300, 428), (660, 428)))],
    },
    "yosemite_museum": {
        "pieces": [
            prop("LampWest", "lamp", 56, 330, [16, 8]),
            prop("LampEast", "lamp", 1484, 440, [16, 8]),
        ],
    },
    "wells_fargo": {
        "pieces": [lantern_on("CounterLantern", 420, 200, 42,
                              {"thing": "lantern", "text": "The agent's lantern on the counter, by the scale where the gold and the mail sacks were weighed."})],
    },
    "grove_museum": {
        "pieces": [lantern_crate_at("Lantern", 660, 230)],
    },
    "tuolumne_visitor_center": {
        "pieces": [prop("Lamp", "lamp", 880, 300, [16, 8]), lantern_on("CounterLantern", 560, 208, 42)],
    },
    "wilderness_center": {
        "pieces": [lantern_on("CounterLantern", 400, 204, 42)],
    },
}


# What each room is for, on the floor where you can see it (telling.py).
TELLING = {
    'grove_museum': [
        {"name": 'Sequoia', "art": 'sequoia_round', "x": 200, "y": 200, "foot": [78, 14],
         "look": {"thing": 'tree slice', "text": 'A slice of a fallen giant sequoia, its rings marked with little paper flags. The oldest sequoias in the grove have been standing for more than two thousand years.'}},
    ],
    'wells_fargo': [
        {"name": 'Strongbox', "art": 'strongbox', "x": 150, "y": 184, "foot": [40, 12],
         "look": {"thing": 'strongbox', "text": 'A green express strongbox with iron straps and a heavy lock. Wells Fargo carried gold, coin and letters by stage, with a guard riding beside the driver.'}},
        {"name": 'MailSacks', "art": 'mail_sacks', "x": 86, "y": 184, "foot": [52, 14]},
        {"name": 'Scale', "art": 'parcel_scale', "x": 500, "y": 204, "foot": [36, 12],
         "look": {"thing": 'scale', "text": 'A beam scale with a parcel tied up in string. Freight was charged by the pound.'}},
    ],
    'el_portal_post_office': [
        {"name": 'MailSacks', "art": 'mail_sacks', "x": 90, "y": 188, "foot": [52, 14],
         "look": {"thing": 'mail sacks', "text": 'Canvas sacks of outgoing mail, one slumped open with letters sliding out.'}},
        {"name": 'Scale', "art": 'parcel_scale', "x": 600, "y": 200, "foot": [36, 12]},
    ],
    'valley_post_office': [
        {"name": 'MailSacks', "art": 'mail_sacks', "x": 300, "y": 192, "foot": [52, 14],
         "look": {"thing": 'mail sacks', "text": 'Sacks of mail waiting for the truck down the canyon.'}},
        {"name": 'Scale', "art": 'parcel_scale', "x": 640, "y": 202, "foot": [36, 12]},
    ],
    'degnans': [
        {"name": 'BreadRack', "art": 'bread_rack', "x": 490, "y": 190, "foot": [66, 14],
         "look": {"thing": 'bread rack', "text": "The morning's baking: round loaves, long loaves and a tray of rolls, still smelling of the oven."}},
        {"name": 'Flour', "art": 'flour_sacks', "x": 150, "y": 192, "foot": [52, 14]},
    ],
    'artist_studio': [
        {"name": 'PaintTable', "art": 'paint_table', "x": 150, "y": 216, "foot": [54, 12],
         "look": {"thing": 'paint table', "text": 'A palette crusted with old color, brushes standing in a jar of cloudy water, and tubes squeezed flat from the end.'}},
    ],
    'hill_studio': [
        {"name": 'PaintTable', "art": 'paint_table', "x": 150, "y": 200, "foot": [54, 12],
         "look": {"thing": 'paint table', "text": 'Brushes, tubes and a loaded palette, left where the painter can reach them.'}},
    ],
    'blacksmith_shop': [
        {"name": 'CoalBin', "art": 'coal_bin', "x": 238, "y": 188, "foot": [52, 14],
         "look": {"thing": 'coal bin', "text": "Blacksmith's coal, with the shovel stuck in it."}},
        {"name": 'Bellows', "art": 'bellows', "x": 306, "y": 192, "foot": [46, 10],
         "look": {"thing": 'bellows', "text": 'Leather and oak. A few long pulls and the coals go from red to yellow, hot enough to work iron.'}},
    ],
    'wilderness_center': [
        {"name": 'PackRack', "art": 'pack_rack', "x": 150, "y": 200, "foot": [88, 14],
         "look": {"thing": 'loaner packs', "text": 'Packs hung in a row with sleeping pads rolled on the shelf above. Check the straps before you take one up the hill.'}},
    ],
    'tuolumne_lodge': [
        {"name": 'SoupTable', "art": 'soup_table', "x": 620, "y": 198, "foot": [84, 14],
         "look": {"thing": 'soup pot', "text": 'A big pot of soup, bowls stacked beside it and a round loaf. Help yourself.'}},
    ],
    'wawona_hotel_dining': [
        {"name": 'PieCart', "art": 'pie_cart', "x": 312, "y": 216, "foot": [58, 12],
         "look": {"thing": 'dessert cart', "text": 'Two pies and a layer cake, parked where nobody can walk past without noticing.'}},
    ],
    'hodgdon_cabin': [
        {"name": 'SpinningWheel', "art": 'spinning_wheel', "x": 226, "y": 204, "foot": [56, 12],
         "look": {"thing": 'spinning wheel', "text": 'A spinning wheel with a hank of wool still on the distaff. Far from any store, a household made a lot of what it wore.'}},
        {"name": 'Churn', "art": 'butter_churn', "x": 560, "y": 210, "foot": [42, 12],
         "look": {"thing": 'butter churn', "text": 'A stave churn and a crock. Butter was a matter of a cow and a strong arm.'}},
        {"name": 'Washtub', "art": 'washtub', "x": 90, "y": 350, "foot": [46, 14],
         "look": {"thing": 'washtub', "text": 'A tub, a washboard and a blue shirt half done.'}},
    ],
    'wawona_jail': [
        {"name": 'BallChain', "art": 'ball_chain', "x": 446, "y": 292, "foot": [36, 10],
         "look": {"thing": 'ball and chain', "text": 'An iron ball on a leg chain. It is heavier than it looks.'}},
    ],
    'tuolumne_store': [
        {"name": 'GearStand', "art": 'gear_stand', "x": 376, "y": 196, "foot": [34, 12],
         "look": {"thing": 'walking sticks', "text": 'A barrel of walking sticks and ice axes with coils of rope hung off the side.'}},
    ],
    'mccauley_cabin': [
        {"name": 'GearStand', "art": 'gear_stand', "x": 110, "y": 200, "foot": [34, 12]},
    ],
    'ahwahnee_solarium': [
        {"name": 'PalmWest', "art": 'palm_stand', "x": 236, "y": 262, "foot": [30, 10]},
        {"name": 'PalmEast', "art": 'palm_stand', "x": 724, "y": 262, "foot": [30, 10]},
    ],
    'curry_registration': [
        {"name": 'Trunks', "art": 'trunk_stack', "x": 640, "y": 208, "foot": [54, 14],
         "look": {"thing": 'trunks', "text": "Trunks and a valise waiting to be wheeled out to someone's tent cabin."}},
    ],
    'clark_cottage': [
        {"name": 'SpinningWheel', "art": 'spinning_wheel', "x": 76, "y": 206, "foot": [56, 12]},
    ],
}
for _rid, _extra in TELLING.items():
    ROOMS.setdefault(_rid, {}).setdefault("pieces", []).extend(_extra)


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    made = {}
    for rid, room in ROOMS.items():
        for p in room.get("pieces", []):
            if "art" in p and p["art"] not in made:
                art = ART[p["art"]]()
                img = art if isinstance(art, Image.Image) else None
                path = os.path.join(OUT, p["art"] + ".png")
                if img is None:
                    art.save(path)
                else:
                    _save_canvas(img, path)
                made[p["art"]] = True
        for d in room.get("decals", []):
            if d["art"] not in made:
                _save_canvas(DECALS[d["art"]](), os.path.join(OUT, d["art"] + ".png"))
                made[d["art"]] = True
    data = json.load(open(DATA)) if os.path.exists(DATA) else {}
    for rid, room in ROOMS.items():
        entry: dict = {}
        if room.get("decals"):
            entry["decals"] = [{"name": d["name"], "tex": RES + d["art"] + ".png", "x": d["x"], "y": d["y"], "z": d.get("z", -6)}
                               for d in room["decals"]]
        pieces = []
        for p in room.get("pieces", []):
            e = {k: v for k, v in p.items() if k != "art"}
            if "art" in p:
                e["tex"] = RES + p["art"] + ".png"
            pieces.append(e)
        entry["pieces"] = pieces
        data[rid] = entry
    with open(DATA, "w") as f:
        json.dump(data, f, indent=1, sort_keys=True)
        f.write("\n")
    print("dressed %d rooms with %d new pictures" % (len(ROOMS), len(made)))


def _save_canvas(cv, path: str) -> None:
    if isinstance(cv, Canvas):
        cv.save(path)
    else:
        cv.save(path)


if __name__ == "__main__":
    main()
