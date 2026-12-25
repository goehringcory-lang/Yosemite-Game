#!/usr/bin/env python3
"""Paints the Valley Welcome Center's own things at the game's grain (one art
pixel to a game pixel) into assets/sprites/interiors/dressing/:

  welcome_kiosk.png   the map screen on its steel stand (PlannerKiosk)
  welcome_screen.png  the desk's screen, on the counter by the ranger
  welcome_board.png   the board of today's conditions (ConditionsBoard)

The maps on the screens are the park map's own terrain, shrunk. Colors are
snapped to the game's palette; light comes from the upper left.

    python3 tools/welcome/desk_props.py    # then godot --headless --import
"""
import os
import random

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets/sprites/interiors/dressing")
OUTLINE = (34, 26, 28)
STEEL = [(38, 42, 50), (58, 64, 74), (84, 92, 104), (128, 138, 150)]
WOOD = [(62, 38, 24), (96, 58, 34), (130, 82, 46), (170, 114, 66)]
CORK = [(150, 104, 62), (172, 124, 76), (190, 142, 92)]
PAPER = (240, 230, 206)
INK = (92, 74, 62)
GREEN = (46, 82, 58)
GREEN_LIT = (72, 116, 78)


def palette():
    out = []
    for line in open(os.path.join(ROOT, "tools/art32/valley_days.gpl")):
        p = line.split()
        if len(p) >= 3 and p[0].isdigit():
            out.append([int(v) for v in p[:3]])
    return np.array(out, float)


def snap(im):
    a = np.array(im).astype(float)
    pal = palette()
    d = ((a[:, :, None, :3] - pal[None, None]) ** 2 * [0.3, 0.59, 0.11]).sum(-1)
    a[:, :, :3] = pal[d.argmin(-1)]
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def terrain(w, h):
    """The whole park, or its middle, at w x h."""
    im = Image.open(os.path.join(ROOT, "assets/map/park/terrain_1x.png")).convert("RGB")
    tall = round(im.width * h / w)
    top = max(0, 250 - tall // 2)
    return im.crop((0, top, im.width, min(im.height, top + tall))).resize((w, h), Image.BOX)


def screen(im, x, y, w, h):
    """A lit screen in a dark case at x, y: the map, a route and its flag."""
    d = ImageDraw.Draw(im)
    d.rectangle((x - 3, y - 3, x + w + 2, y + h + 2), OUTLINE)
    d.rectangle((x - 2, y - 2, x + w + 1, y + h + 1), STEEL[1])
    d.line((x - 2, y - 2, x + w + 1, y - 2), STEEL[3])
    d.line((x - 2, y - 2, x - 2, y + h + 1), STEEL[2])
    im.paste(terrain(w, h), (x, y))
    route = [(0.38, 0.72), (0.45, 0.66), (0.5, 0.6), (0.6, 0.58), (0.66, 0.48), (0.7, 0.4)]
    pts = [(x + round(a * w), y + round(b * h)) for a, b in route]
    d.line(pts, (250, 220, 90))
    d.rectangle((pts[-1][0], pts[-1][1] - 3, pts[-1][0] + 1, pts[-1][1] - 2), (226, 74, 52))
    # glass: a lighter corner where the window catches it
    for i in range(min(w, h) // 3):
        for j in range(min(w, h) // 3 - i):
            r, g, b, _ = im.getpixel((x + i, y + j))
            im.putpixel((x + i, y + j), (min(255, r + 34), min(255, g + 38), min(255, b + 40), 255))


def kiosk():
    im = Image.new("RGBA", (56, 72), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # foot and post
    d.ellipse((15, 63, 40, 71), OUTLINE)
    d.ellipse((16, 63, 39, 69), STEEL[1])
    d.arc((16, 63, 39, 69), 180, 300, STEEL[3])
    d.rectangle((23, 44, 32, 66), OUTLINE)
    d.rectangle((24, 44, 31, 65), STEEL[1])
    d.line((25, 44, 25, 65), STEEL[3])
    d.line((30, 44, 31, 65), STEEL[0])
    # a green header with the arrowhead's shape
    d.rectangle((8, 0, 47, 9), OUTLINE)
    d.rectangle((9, 1, 46, 8), GREEN)
    d.line((9, 1, 46, 1), GREEN_LIT)
    for i in range(6):
        d.line((17 + i * 4, 4, 18 + i * 4, 4), PAPER)
    d.line((17, 6, 34, 6), (190, 180, 150))
    screen(im, 5, 12, 46, 32)
    d.rectangle((26, 46, 28, 47), (98, 212, 92))
    return im


def desk_screen():
    im = Image.new("RGBA", (40, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((15, 28, 24, 33), OUTLINE)
    d.rectangle((16, 28, 23, 32), STEEL[1])
    d.rectangle((10, 32, 29, 35), OUTLINE)
    d.rectangle((11, 33, 28, 34), STEEL[2])
    d.line((11, 33, 24, 33), STEEL[3])
    screen(im, 4, 4, 32, 23)
    return im


def sheet(d, rng, x, y, w, h, head):
    d.rectangle((x + 1, y + 1, x + w, y + h), (96, 64, 42))
    d.rectangle((x, y, x + w - 1, y + h - 1), PAPER)
    d.line((x, y + h - 1, x + w - 1, y + h - 1), (206, 190, 158))
    d.rectangle((x + 1, y + 1, x + w - 2, y + 3), head)
    d.point((x + w // 2, y), (200, 60, 44))
    for ly in range(y + 6, y + h - 2, 3):
        d.line((x + 2, ly, x + 2 + rng.randint(w // 2, w - 5), ly), INK)


def board():
    rng = random.Random(7)
    im = Image.new("RGBA", (88, 80), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for x in (10, 72):
        d.rectangle((x, 56, x + 5, 79), OUTLINE)
        d.rectangle((x + 1, 56, x + 4, 78), WOOD[1])
        d.line((x + 1, 56, x + 1, 78), WOOD[3])
    d.rectangle((0, 0, 87, 61), OUTLINE)
    d.rectangle((1, 1, 86, 60), WOOD[1])
    d.line((1, 1, 86, 1), WOOD[3])
    d.line((1, 1, 1, 60), WOOD[2])
    d.line((1, 60, 86, 60), WOOD[0])
    # grain along the frame
    for _ in range(26):
        x, y = rng.randint(3, 78), rng.choice([2, 3, 58, 59])
        d.line((x, y, x + rng.randint(2, 6), y), WOOD[rng.choice([0, 2])])
    d.rectangle((4, 4, 83, 14), OUTLINE)
    d.rectangle((5, 5, 82, 13), GREEN)
    d.line((5, 5, 82, 5), GREEN_LIT)
    # T O D A Y in the board's own capitals
    letters = {"T": ("###", ".#.", ".#.", ".#.", ".#."), "O": ("###", "#.#", "#.#", "#.#", "###"),
               "D": ("##.", "#.#", "#.#", "#.#", "##."), "A": (".#.", "#.#", "###", "#.#", "#.#"),
               "Y": ("#.#", "#.#", ".#.", ".#.", ".#.")}
    for i, c in enumerate("TODAY"):
        for ry, bits in enumerate(letters[c]):
            for rx, bit in enumerate(bits):
                if bit == "#":
                    im.putpixel((30 + i * 6 + rx, 7 + ry), PAPER + (255,))
    d.rectangle((4, 16, 83, 57), OUTLINE)
    for y in range(17, 57):
        for x in range(5, 83):
            im.putpixel((x, y), CORK[1 if rng.random() < 0.72 else rng.choice([0, 2])] + (255,))
    d.line((5, 17, 82, 17), CORK[0])
    sheet(d, rng, 8, 20, 22, 17, (74, 132, 176))
    # the sun on the weather sheet
    d.rectangle((23, 26, 26, 29), (240, 178, 60))
    sheet(d, rng, 8, 40, 22, 14, (190, 92, 46))
    sheet(d, rng, 58, 20, 21, 14, (128, 84, 140))
    sheet(d, rng, 58, 37, 21, 17, GREEN_LIT)
    # a little park map in the middle
    d.rectangle((33, 20, 55, 54), (96, 64, 42))
    d.rectangle((32, 19, 54, 53), PAPER)
    im.paste(terrain(20, 26), (34, 21))
    d.line((35, 49, 50, 49), INK)
    d.line((35, 51, 45, 51), INK)
    return im


def main():
    for name, im in [("welcome_kiosk", kiosk()), ("welcome_screen", desk_screen()), ("welcome_board", board())]:
        snap(im).save(os.path.join(OUT, name + ".png"))
        print(name, im.size)


if __name__ == "__main__":
    main()
