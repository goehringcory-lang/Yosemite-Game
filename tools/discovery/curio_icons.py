#!/usr/bin/env python3
"""Paints the icons of the curios you can come across as hidden finds
(Finds, data/park/finds.json): an old piton, a railroad spike, a tin of ski
wax, a glass insulator, a lost headlamp, a thrown mule shoe, an enamel
camp cup and somebody's sunglasses. 32x32, outlined like the other
story item icons.

    python3 tools/discovery/curio_icons.py
"""
from pathlib import Path
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "sprites" / "gear"
INK = (42, 32, 26, 255)


def canvas():
    return Image.new("RGBA", (32, 32), (0, 0, 0, 0))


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


def piton():
    # A soft-iron horizontal piton: an eye, and a blade going rusty.
    im = canvas()
    rust, iron, light, dark = (150, 78, 40, 255), (118, 112, 106, 255), (170, 164, 156, 255), (82, 70, 62, 255)
    for i in range(18):  # blade, on a diagonal
        x, y = 8 + i, 20 - i // 2
        rect(im, x, y, x, y + 2, iron if i % 5 else rust)
        im.putpixel((x, y), light)
        if i > 10 and i % 3 == 0:
            im.putpixel((x, y + 2), rust)
    rect(im, 4, 18, 9, 25, dark)  # eye
    rect(im, 6, 20, 7, 23, (0, 0, 0, 0))
    im.putpixel((5, 19), light)
    im.putpixel((8, 24), rust)
    return outline(im)


def spike():
    # A railroad spike, its hooked head to the left.
    im = canvas()
    steel, light, rust = (96, 86, 80, 255), (146, 134, 124, 255), (138, 70, 36, 255)
    rect(im, 5, 11, 9, 19, steel)  # head
    rect(im, 5, 11, 9, 11, light)
    rect(im, 10, 13, 25, 17, steel)  # shank
    rect(im, 10, 13, 25, 13, light)
    rect(im, 26, 14, 27, 16, steel)  # chisel point
    im.putpixel((28, 15), steel)
    for x, y in ((13, 16), (17, 15), (21, 17), (24, 14), (7, 18)):
        im.putpixel((x, y), rust)
    return outline(im)


def wax():
    # A round tin of ski wax, lid off to one side, green wax inside.
    im = canvas()
    tin, light, wax_c, wax_l, red = (150, 150, 158, 255), (204, 206, 212, 255), (64, 120, 72, 255), (104, 158, 104, 255), (178, 52, 44, 255)
    for y in range(32):
        for x in range(32):
            dx, dy = (x - 13) / 9.0, (y - 18) / 6.0
            if dx * dx + dy * dy <= 1.0:
                im.putpixel((x, y), tin)
            if dx * dx + dy * dy <= 0.55:
                im.putpixel((x, y), wax_c)
    rect(im, 9, 15, 13, 16, wax_l)
    rect(im, 4, 19, 22, 21, tin)
    rect(im, 4, 22, 22, 24, (118, 118, 126, 255))
    rect(im, 7, 22, 19, 23, red)  # the label band
    for y in range(32):  # the lid, leaning on it
        for x in range(32):
            dx, dy = (x - 24) / 5.0, (y - 11) / 6.0
            if dx * dx + dy * dy <= 1.0:
                im.putpixel((x, y), light if dx < 0 else tin)
    rect(im, 23, 9, 25, 12, red)
    return outline(im)


def insulator():
    # A blue-green glass telephone insulator: a dome with a ridge and skirt.
    im = canvas()
    glass, light, dark = (88, 168, 170, 255), (172, 226, 222, 255), (52, 118, 126, 255)
    for y in range(5, 27):
        if y < 14:
            half = round(9 * (1 - ((14 - y) / 9.5) ** 2) ** 0.5)
        elif y < 21:
            half = 9 if y not in (15, 16) else 8
        else:
            half = 11
        half = max(2, min(half, 11))
        rect(im, 16 - half, y, 15 + half, y, glass)
    rect(im, 7, 15, 24, 16, dark)  # the wire groove
    rect(im, 5, 25, 26, 26, dark)  # the drip skirt
    for y in range(7, 24):
        im.putpixel((12 - max(0, (12 - y) // 2), y), light)
    rect(im, 14, 6, 16, 6, light)
    return outline(im)


def headlamp():
    # A headlamp on its elastic strap, the lens lit.
    im = canvas()
    strap, strap_l, body, lens, glow = (60, 84, 150, 255), (98, 126, 192, 255), (52, 52, 58, 255), (250, 236, 150, 255), (255, 252, 214, 255)
    for x in range(3, 29):  # the strap, a loose loop
        y = 20 + int(round(((x - 16) / 13.0) ** 2 * -6))
        rect(im, x, y, x, y + 2, strap)
        im.putpixel((x, y), strap_l)
    rect(im, 11, 15, 20, 23, body)
    rect(im, 13, 17, 18, 21, lens)
    rect(im, 14, 18, 16, 19, glow)
    im.putpixel((19, 15), (200, 60, 50, 255))  # the switch
    return outline(im)


def mule_shoe():
    # A thrown mule shoe: narrower than a horse's, nail holes, gone dull.
    im = canvas()
    iron, light, dark = (112, 106, 100, 255), (168, 160, 150, 255), (74, 66, 60, 255)
    for y in range(32):
        for x in range(32):
            dx, dy = (x - 16) / 8.0, (y - 15) / 11.0
            r = dx * dx + dy * dy
            if 0.45 <= r <= 1.0 and y <= 25:
                im.putpixel((x, y), iron)
    for x, y in ((10, 10), (9, 15), (10, 20), (22, 10), (23, 15), (22, 20)):
        im.putpixel((x, y), dark)
    for y in range(6, 14):
        im.putpixel((11 - (y - 6) // 3, y), light)
    rect(im, 13, 4, 19, 4, light)
    return outline(im)


def enamel_cup():
    # A blue speckled enamel camp cup with a chipped rim and a loop handle.
    im = canvas()
    blue, light, white, dark = (54, 92, 150, 255), (98, 138, 196, 255), (230, 232, 236, 255), (34, 58, 100, 255)
    rect(im, 8, 11, 20, 25, blue)
    rect(im, 8, 11, 20, 12, white)  # the rolled rim
    rect(im, 9, 13, 10, 24, light)
    rect(im, 8, 24, 20, 25, dark)
    for x, y in ((12, 15), (16, 18), (13, 21), (18, 14), (15, 23), (11, 19)):
        im.putpixel((x, y), white)
    rect(im, 16, 11, 17, 12, dark)  # a chip in the rim
    rect(im, 21, 14, 25, 15, blue)  # the handle
    rect(im, 24, 16, 25, 20, blue)
    rect(im, 21, 21, 25, 22, blue)
    return outline(im)


def sunglasses():
    # Lost sunglasses, folded, one lens catching the light.
    im = canvas()
    frame, lens, glint = (36, 36, 40, 255), (70, 88, 96, 255), (190, 220, 230, 255)
    for cx in (10, 22):
        for y in range(32):
            for x in range(32):
                dx, dy = (x - cx) / 5.5, (y - 17) / 4.5
                if dx * dx + dy * dy <= 1.0:
                    im.putpixel((x, y), frame)
                if dx * dx + dy * dy <= 0.6:
                    im.putpixel((x, y), lens)
    rect(im, 15, 15, 17, 16, frame)  # the bridge
    rect(im, 3, 14, 5, 14, frame)
    rect(im, 27, 14, 29, 14, frame)
    rect(im, 8, 15, 10, 15, glint)
    im.putpixel((9, 16), glint)
    return outline(im)


ICONS = {
    "rusty_piton": piton,
    "railroad_spike": spike,
    "ski_wax_tin": wax,
    "glass_insulator": insulator,
    "lost_headlamp": headlamp,
    "mule_shoe": mule_shoe,
    "enamel_cup": enamel_cup,
    "lost_sunglasses": sunglasses,
}

if __name__ == "__main__":
    for name, paint in ICONS.items():
        paint().save(OUT / f"{name}.png")
        print("wrote", OUT / f"{name}.png")
