#!/usr/bin/env python3
"""Badger Pass chairlift art, as three pieces instead of one upright strip.

The first lift_line.png (tools/hubs/badger_art.gd) was one tall y-sorted
sprite: rope, towers and chairs stood up off the snow like a ladder, with
the bottom terminal at the far (uphill) end. Here a lift is drawn the way
the curry_village string lights are: the haul rope and its chairs are an
overhead sprite (z 6, over walkers), and each tower and the bottom
terminal are their own y-sorted sprites standing on the ground, so you walk
under the rope and round the towers. The bottom terminal sits at the lodge
end; the line runs uphill (south) off the map.

Painted at the 16px art scale and doubled, like the rest of badger_pass/.

    python3 tools/art32/badger_lifts.py

Writes assets/sprites/badger_pass/lift_rope.png, lift_tower.png and
lift_terminal.png. The rope's length (ROPE_H) and the tower spacing match
the nodes in scenes/regions/badger_pass.tscn (see the EagleLift/BruinLift
nodes there).
"""
import os

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "sprites", "badger_pass")

STEEL = ["24262a", "3a3e44", "565c64", "7a828c", "a4acb4"]
CHAIR = ["1a2c4a", "24406a", "34588c", "4a74aa"]
TIMBER = ["2c1e16", "4a3424", "6a4c34", "8a6646", "a8845c"]
ROOF = ["1c2a22", "2a4030", "3a5640", "4d6e50", "658a64"]
SHADOW = (20, 24, 30, 90)

ROPE_W, ROPE_H = 40, 270      # half-scale; 80 x 540 world px
RISE = 14                     # how high the rope hangs over the ground, half px
GAP = 6                       # each rope's distance from the line's center


def rgb(c, a=255):
    return (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16), a)


def put(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c if isinstance(c, tuple) else rgb(c))


def rect(im, x, y, w, h, c):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            put(im, xx, yy, c)


def ellipse(im, cx, cy, rx, ry, c):
    for yy in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for xx in range(int(cx - rx) - 1, int(cx + rx) + 2):
            if ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1.0:
                put(im, xx, yy, c)


def double(im):
    return im.resize((im.width * 2, im.height * 2), Image.NEAREST)


def rope():
    """The haul rope, up one side and down the other, with its chairs:
    empty triples, the seat under a hanger and a back rest, every 20 px,
    staggered between the sides. Row 0 is the bottom terminal's bullwheel."""
    im = Image.new("RGBA", (ROPE_W, ROPE_H), (0, 0, 0, 0))
    cx = ROPE_W // 2
    top = 8
    for y in range(top, ROPE_H):
        put(im, cx - GAP, y, STEEL[1])
        put(im, cx + GAP, y, STEEL[1])
    # the rope wraps the bullwheel at the bottom terminal
    for x in range(cx - GAP, cx + GAP + 1):
        put(im, x, top - 1, STEEL[1])
    put(im, cx - GAP + 1, top - 1 + 0, STEEL[2])
    for i, y in enumerate(range(top + 14, ROPE_H - 4, 10)):
        side = -GAP if i % 2 == 0 else GAP
        x = cx + side
        # the grip and hanger
        put(im, x, y, STEEL[0])
        put(im, x, y + 1, STEEL[2])
        put(im, x, y + 2, STEEL[2])
        # the back rest and the seat, three places wide
        rect(im, x - 3, y + 3, 7, 1, CHAIR[3])
        rect(im, x - 3, y + 4, 7, 2, CHAIR[1])
        put(im, x - 3, y + 4, CHAIR[2])
        rect(im, x - 3, y + 6, 7, 1, CHAIR[0])
        # the foot bar
        put(im, x - 2, y + 7, STEEL[1])
        put(im, x + 2, y + 7, STEEL[1])
    return double(im)


def tower():
    """A lift tower seen from above and in front: its shadow on the
    ground, the steel post, and at its head the crossarm with a sheave
    train under each rope."""
    w, h = 22, RISE + 6
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    cx = w // 2
    foot = h - 3
    ellipse(im, cx + 1, foot + 1, 5, 1.6, SHADOW)
    # the post, lit on its left
    rect(im, cx - 1, 3, 3, foot - 2, STEEL[2])
    for y in range(3, foot + 1):
        put(im, cx - 1, y, STEEL[3])
        put(im, cx + 1, y, STEEL[1])
    rect(im, cx - 2, foot - 1, 5, 2, STEEL[1])
    # the crossarm and the sheave trains
    rect(im, cx - GAP - 3, 2, 2 * GAP + 7, 2, STEEL[2])
    for x in range(cx - GAP - 3, cx + GAP + 4):
        put(im, x, 2, STEEL[4])
    for s in (-GAP, GAP):
        rect(im, cx + s - 2, 4, 5, 2, STEEL[1])
        put(im, cx + s - 2, 4, STEEL[3])
    return double(im)


def terminal():
    """The bottom terminal at the lodge end: the bullwheel over its drive
    house (green roof, as the lodge's), the operator's window, and the
    loading ramp of planks under the line's uphill side."""
    w, h = 34, 30
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    cx = w // 2
    foot = h - 2
    ellipse(im, cx + 1, foot, 14, 2.4, SHADOW)
    # the loading ramp, planks across the line in front of the house
    rect(im, cx - 9, foot - 5, 19, 5, TIMBER[3])
    for y in range(foot - 5, foot):
        if y % 2 == 0:
            for x in range(cx - 9, cx + 10):
                put(im, x, y, TIMBER[2])
    rect(im, cx - 9, foot - 1, 19, 1, TIMBER[1])
    # the drive house
    rect(im, cx - 7, 9, 14, 11, TIMBER[2])
    for y in range(9, 20):
        put(im, cx - 7, y, TIMBER[3])
        put(im, cx + 6, y, TIMBER[1])
    rect(im, cx - 4, 12, 5, 3, "9fc4d0")
    put(im, cx - 4, 12, "d6eef2")
    rect(im, cx + 2, 13, 3, 7, TIMBER[0])
    # its roof
    rect(im, cx - 9, 6, 18, 4, ROOF[2])
    rect(im, cx - 9, 6, 18, 1, ROOF[4])
    rect(im, cx - 9, 9, 18, 1, ROOF[0])
    # the bullwheel on its frame, over the roof
    rect(im, cx - 1, 2, 3, 5, STEEL[1])
    ellipse(im, cx, 2, GAP + 1, 1.5, STEEL[2])
    for x in range(cx - GAP - 1, cx + GAP + 2):
        put(im, x, 1, STEEL[3])
        put(im, x, 3, STEEL[0])
    return double(im)


def main():
    for name, im in (("lift_rope", rope()), ("lift_tower", tower()), ("lift_terminal", terminal())):
        path = os.path.join(OUT, name + ".png")
        im.save(path)
        print("wrote", os.path.relpath(path, ROOT), im.size)


if __name__ == "__main__":
    main()
