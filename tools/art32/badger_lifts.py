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

Painted at the 16px art scale, then brought onto the 32px grid by the same
pass as the rest of badger_pass/ (palette, Scale2x, outline):

    python3 tools/art32/badger_lifts.py
    python3 tools/art32/upgrade.py --fresh assets/sprites/badger_pass/lift_*.png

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

ROPE_W, ROPE_H = 40, 290      # half-scale; 80 x 580 world px
RISE = 34                     # how high the rope hangs over the ground, half px
                              # (68 world px: chairs clear a 48 px person's head)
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
    """Left at 16px: upgrade.py --fresh doubles it (see the docstring)."""
    return im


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
    # a tapered steel tube, lit on its left, with a painted safety band, a
    # collar of bolts under the crossarm and a concrete footing
    for y in range(3, foot + 1):
        sp = (y - 3) * 2 // (foot - 3)
        lx, rx = cx - 1 - sp, cx + 1 + sp
        for x in range(lx, rx + 1):
            put(im, x, y, STEEL[2])
        put(im, lx, y, STEEL[3])
        put(im, lx + 1, y, STEEL[3])
        put(im, rx, y, STEEL[1])
    for y in (9, 10):
        sp = (y - 3) * 2 // (foot - 3)
        for x in range(cx - 1 - sp, cx + 2 + sp):
            put(im, x, y, "d9772a" if y == 9 else "a8481c")
    for x in range(cx - 3, cx + 4):
        put(im, x, 4, STEEL[4] if x % 2 == 0 else STEEL[1])
    rect(im, cx - 4, foot - 1, 9, 2, STEEL[4])
    rect(im, cx - 4, foot, 9, 1, STEEL[3])
    put(im, cx + 4, foot, STEEL[1])
    # the crossarm and the sheave trains
    rect(im, cx - GAP - 3, 2, 2 * GAP + 7, 2, STEEL[2])
    for x in range(cx - GAP - 3, cx + GAP + 4):
        put(im, x, 2, STEEL[4])
    for s in (-GAP, GAP):
        rect(im, cx + s - 2, 4, 5, 2, STEEL[1])
        put(im, cx + s - 2, 4, STEEL[3])
    return double(im)


def terminal():
    """The bottom terminal at the lodge end: the bullwheel on its steel
    frame at rope height, the lift operator's shack beside the line (green
    roof, as the lodge's, a window onto the ramp and a door a person fits),
    and the loading ramp of planks under the line's uphill side."""
    w, h = 52, RISE + 16
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    cx = w // 2 + 6
    foot = h - 2
    wheel = foot - RISE
    ellipse(im, cx - 4, foot, 22, 2.6, SHADOW)
    # the loading ramp, planks across the line in front of the frame
    rect(im, cx - 9, foot - 5, 19, 5, TIMBER[3])
    for y in range(foot - 5, foot):
        if y % 2 == 0:
            for x in range(cx - 9, cx + 10):
                put(im, x, y, TIMBER[2])
    rect(im, cx - 9, foot - 1, 19, 1, TIMBER[1])
    # the steel frame: two legs and a beam carrying the bullwheel
    for lx in (cx - GAP - 2, cx + GAP + 1):
        rect(im, lx, wheel + 1, 2, foot - 5 - wheel, STEEL[2])
        for y in range(wheel + 1, foot - 4):
            put(im, lx, y, STEEL[3])
    rect(im, cx - GAP - 3, wheel + 2, 2 * GAP + 7, 2, STEEL[1])
    for x in range(cx - GAP - 3, cx + GAP + 4):
        put(im, x, wheel + 2, STEEL[3])
    # the bullwheel, seen nearly edge on, and its drive housing
    ellipse(im, cx, wheel, GAP + 1, 1.5, STEEL[2])
    for x in range(cx - GAP - 1, cx + GAP + 2):
        put(im, x, wheel - 1, STEEL[3])
        put(im, x, wheel + 1, STEEL[0])
    rect(im, cx - 2, wheel - 4, 5, 3, STEEL[1])
    rect(im, cx - 2, wheel - 4, 5, 1, STEEL[3])
    # the operator's shack, left of the line
    hx, hw, top = 2, 16, foot - 24
    rect(im, hx, top + 4, hw, foot - 2 - top - 4, TIMBER[2])
    for y in range(top + 4, foot - 2):
        put(im, hx, y, TIMBER[3])
        put(im, hx + hw - 1, y, TIMBER[1])
        if y % 3 == 0:
            for x in range(hx + 1, hx + hw - 1):
                put(im, x, y, TIMBER[1])
    rect(im, hx + 2, top + 8, 6, 4, "9fc4d0")
    rect(im, hx + 2, top + 8, 6, 1, "d6eef2")
    put(im, hx + 2, top + 9, "d6eef2")
    rect(im, hx + 10, foot - 14, 4, 12, TIMBER[0])
    put(im, hx + 12, foot - 8, "c8a050")
    rect(im, hx - 1, top, hw + 2, 5, ROOF[2])
    rect(im, hx - 1, top, hw + 2, 1, ROOF[4])
    rect(im, hx - 1, top + 4, hw + 2, 1, ROOF[0])
    rect(im, hx + 11, top - 3, 2, 3, STEEL[1])
    return double(im)


def main():
    for name, im in (("lift_rope", rope()), ("lift_tower", tower()), ("lift_terminal", terminal())):
        path = os.path.join(OUT, name + ".png")
        im.save(path)
        print("wrote", os.path.relpath(path, ROOT), im.size)


if __name__ == "__main__":
    main()
