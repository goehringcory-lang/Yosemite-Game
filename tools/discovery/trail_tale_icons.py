#!/usr/bin/env python3
"""Paints the icons of the keepsakes the trail tales end with (TrailTales,
data/park/trail_tales.json): Frank's tin cup, Lena's repeat photograph of
the Lyell Glacier, Teo's trail crew patch, Evie's letter and her biscuit
recipe card, and Sparrow's trail tag. 32x32, outlined like the other story
item icons.

    python3 tools/discovery/trail_tale_icons.py
"""
from pathlib import Path
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "sprites" / "gear"
INK = (42, 32, 26, 255)
CLEAR = (0, 0, 0, 0)


def canvas():
    return Image.new("RGBA", (32, 32), CLEAR)


def rect(im, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            im.putpixel((x, y), c)


def outline(im):
    src = im.copy()
    for y in range(32):
        for x in range(32):
            if src.getpixel((x, y))[3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < 32 and 0 <= ny < 32 and src.getpixel((nx, ny))[3]:
                    im.putpixel((x, y), INK)
                    break
    return im


def tin_cup():
    # A blue-speckled enamel camp cup with a loop handle, chipped at the rim.
    im = canvas()
    blue, light, dark, fleck, rim = (54, 92, 150, 255), (96, 136, 196, 255), (34, 58, 102, 255), (226, 232, 240, 255), (40, 40, 44, 255)
    rect(im, 7, 10, 21, 25, blue)
    rect(im, 7, 10, 9, 25, light)
    rect(im, 19, 10, 21, 25, dark)
    rect(im, 6, 8, 22, 9, rim)
    rect(im, 8, 26, 20, 26, dark)
    for x, y in ((11, 13), (15, 17), (12, 21), (17, 12), (14, 24), (18, 20)):
        im.putpixel((x, y), fleck)
    im.putpixel((16, 8), (150, 150, 150, 255))  # the chip
    for y in range(12, 22):  # handle
        im.putpixel((25, y), rim)
    rect(im, 22, 11, 24, 11, rim)
    rect(im, 22, 22, 24, 22, rim)
    return outline(im)


def repeat_photo():
    # Two photographs side by side: then (sepia, a full glacier) and now (gray, bare rock).
    im = canvas()
    card = (236, 228, 208, 255)
    rect(im, 1, 8, 15, 24, card)
    rect(im, 16, 8, 30, 24, card)
    # then
    rect(im, 3, 10, 13, 20, (150, 116, 80, 255))
    for x in range(3, 14):
        top = 12 + abs(x - 8) // 2
        rect(im, x, top, x, 15, (104, 78, 52, 255))
        rect(im, x, 15, x, 18, (232, 214, 182, 255))
    # now
    rect(im, 18, 10, 28, 20, (150, 160, 170, 255))
    for x in range(18, 29):
        top = 12 + abs(x - 23) // 2
        rect(im, x, top, x, 18, (96, 100, 108, 255))
    rect(im, 22, 13, 24, 14, (240, 244, 248, 255))
    for x in (1, 16):
        rect(im, x + 2, 22, x + 8, 22, (120, 110, 96, 255))
    return outline(im)


def crew_patch():
    # A round green-and-tan trail crew patch with a crossed rock bar and shovel.
    im = canvas()
    edge, green, tan, iron = (180, 140, 60, 255), (60, 104, 64, 255), (214, 192, 140, 255), (70, 66, 64, 255)
    for y in range(32):
        for x in range(32):
            d = ((x - 15.5) ** 2 + (y - 15.5) ** 2) ** 0.5
            if d <= 12.5:
                im.putpixel((x, y), edge if d > 10.8 else (green if y < 16 else tan))
    for i in range(14):  # rock bar, top-left to bottom-right
        im.putpixel((9 + i, 9 + i), iron)
        im.putpixel((10 + i, 9 + i), iron)
    for i in range(12):  # shovel handle, the other way
        im.putpixel((22 - i, 9 + i), (140, 96, 52, 255))
    rect(im, 8, 20, 11, 23, iron)  # the blade
    rect(im, 14, 4, 17, 5, (238, 228, 196, 255))  # a peak at the top
    return outline(im)


def faded_letter():
    # An old envelope gone yellow, a 1960s stamp and a hand-written address.
    im = canvas()
    paper, shade, ink = (228, 214, 172, 255), (196, 178, 132, 255), (70, 64, 92, 255)
    rect(im, 3, 9, 28, 24, paper)
    for i in range(10):
        im.putpixel((3 + i, 9 + i // 2 + 1), shade)
        im.putpixel((28 - i, 9 + i // 2 + 1), shade)
    rect(im, 22, 11, 26, 15, (176, 64, 54, 255))
    rect(im, 23, 12, 25, 14, (210, 110, 90, 255))
    for x in range(8, 21, 2):
        im.putpixel((x, 18), ink)
    for x in range(10, 19, 2):
        im.putpixel((x, 21), ink)
    rect(im, 3, 24, 28, 24, shade)
    return outline(im)


def recipe_card():
    # A lined index card, a little grease-spotted, with a biscuit drawn on it.
    im = canvas()
    card, line, ink, spot = (244, 238, 222, 255), (160, 186, 214, 255), (64, 60, 84, 255), (222, 206, 170, 255)
    rect(im, 3, 7, 28, 25, card)
    rect(im, 3, 10, 28, 10, (214, 96, 96, 255))
    for y in (13, 16, 19, 22):
        rect(im, 4, y, 27, y, line)
    for x in range(5, 16, 2):
        im.putpixel((x, 12), ink)
        im.putpixel((x + 1, 15), ink)
    rect(im, 19, 13, 25, 18, (206, 152, 82, 255))  # a biscuit
    rect(im, 20, 13, 24, 14, (232, 190, 118, 255))
    im.putpixel((8, 20), spot)
    im.putpixel((9, 21), spot)
    return outline(im)


def trail_tag():
    # A laminated luggage tag on a loop of orange cord, a sparrow on it.
    im = canvas()
    tag, rim, cord, bird, belly = (238, 232, 214, 255), (120, 140, 96, 255), (226, 120, 40, 255), (122, 88, 60, 255), (214, 190, 150, 255)
    rect(im, 8, 10, 25, 27, rim)
    rect(im, 9, 11, 24, 26, tag)
    rect(im, 15, 12, 18, 13, (0, 0, 0, 0))
    for i, y in enumerate(range(3, 12)):  # cord loop
        im.putpixel((13 - (i % 3 == 0), y), cord)
        im.putpixel((20 + (i % 3 == 0), y), cord)
    rect(im, 13, 3, 20, 3, cord)
    rect(im, 12, 17, 19, 21, bird)  # the sparrow
    rect(im, 13, 20, 18, 22, belly)
    rect(im, 19, 16, 21, 18, bird)
    im.putpixel((20, 16), INK)
    im.putpixel((22, 17), (200, 160, 60, 255))
    rect(im, 9, 18, 11, 19, bird)  # tail
    return outline(im)


ICONS = {
    "franks_tin_cup": tin_cup,
    "repeat_photograph": repeat_photo,
    "trail_crew_patch": crew_patch,
    "faded_letter": faded_letter,
    "evies_recipe_card": recipe_card,
    "sparrows_trail_tag": trail_tag,
}

if __name__ == "__main__":
    for name, paint in ICONS.items():
        paint().save(OUT / f"{name}.png")
        print("wrote", OUT / f"{name}.png")
