#!/usr/bin/env python3
"""Art for the Sign Raid (SignRaid, scripts/story/sign_raid.gd): the Vogelsang
camp sign taken apart from its posts.

  assets/sprites/sign_raid/vogelsang_posts.png  the two bare posts left behind
  assets/sprites/sign_raid/vogelsang_board.png  the board alone, as it hangs
                                                over the Glen Aulin dining tent
  assets/sprites/gear/hsc_vogelsang_sign.png    its 32x32 backpack icon

All cut from assets/sprites/vogelsang/camp_sign.png, so they match it
(tools/hubs/rebuild_vogelsang.sh runs this after redrawing that sign). They
live outside assets/sprites/vogelsang/ so the 32px upgrade leaves them be.
Run from the repository root: python3 tools/high_sierra/sign_raid_art.py
"""
from PIL import Image

SRC = "assets/sprites/vogelsang/camp_sign.png"
POSTS = "assets/sprites/sign_raid/vogelsang_posts.png"
BOARD = "assets/sprites/sign_raid/vogelsang_board.png"
ICON = "assets/sprites/gear/hsc_vogelsang_sign.png"
OUTLINE = (42, 31, 26, 255)


def main() -> None:
    sign = Image.open(SRC).convert("RGBA")
    w, h = sign.size
    opaque = lambda x, y: sign.getpixel((x, y))[3] > 0
    widths = [sum(opaque(x, y) for x in range(w)) for y in range(h)]
    board_rows = [y for y in range(h) if widths[y] > w // 2]
    top, bottom = board_rows[0], board_rows[-1]
    # the posts are the columns still standing under the board
    leg_row = bottom + 4
    post_cols = [x for x in range(w) if opaque(x, leg_row)]

    posts = Image.new("RGBA", (w, h))
    for y in range(h):
        for x in post_cols:
            if y < top:
                src = (x, y)  # the post caps above the board
            elif y <= bottom:
                src = (x, leg_row + (y - top) % 6)  # wood where the board hid it
            else:
                src = (x, y)
            if opaque(*src):
                posts.putpixel((x, y), sign.getpixel(src))
    # where the board was bolted on: a darker scar on each post
    for x in post_cols:
        for y in (top + 6, bottom - 6):
            if posts.getpixel((x, y))[3]:
                r, g, b, a = posts.getpixel((x, y))
                posts.putpixel((x, y), (r * 2 // 3, g * 2 // 3, b * 2 // 3, a))
    posts.save(POSTS)

    board = sign.crop((0, 0, w, bottom + 1))
    # the post stubs above the board were sawn off with it: keep only the board
    for y in range(top):
        for x in range(w):
            board.putpixel((x, y), (0, 0, 0, 0))
    board.save(BOARD)

    # the icon: a little plank in the board's own browns, two lines of
    # cream lettering, and the bolt holes at the ends
    face = sign.getpixel((w // 2 - 30, (top + bottom) // 2 - 6))
    light = tuple(min(255, c + 28) for c in face[:3]) + (255,)
    dark = tuple(c * 3 // 4 for c in face[:3]) + (255,)
    cream = (232, 214, 160, 255)
    icon = Image.new("RGBA", (32, 32))
    x0, y0, pw, ph = 1, 9, 30, 14
    for y in range(y0, y0 + ph):
        for x in range(x0, x0 + pw):
            edge = x in (x0, x0 + pw - 1) or y in (y0, y0 + ph - 1)
            icon.putpixel((x, y), OUTLINE if edge else face)
    for x in range(x0 + 1, x0 + pw - 1):
        icon.putpixel((x, y0 + 1), light)
        icon.putpixel((x, y0 + ph - 2), dark)
    # "VOGELSANG" over "HIGH SIERRA CAMP": blocky letter marks
    for x in range(x0 + 7, x0 + pw - 7):
        if (x - x0) % 3 != 0:
            icon.putpixel((x, y0 + 4), cream)
            icon.putpixel((x, y0 + 5), cream)
    for x in range(x0 + 3, x0 + pw - 3):
        if (x - x0) % 4 != 2:
            icon.putpixel((x, y0 + 8), cream)
            icon.putpixel((x, y0 + 9), cream)
    for x in (x0 + 2, x0 + pw - 3):
        icon.putpixel((x, y0 + 3), OUTLINE)
    # a post stub still bolted on the back, sawn off below
    for y in range(y0 + ph, y0 + ph + 4):
        for x in (x0 + 4, x0 + 5, x0 + pw - 6, x0 + pw - 5):
            icon.putpixel((x, y), OUTLINE if y == y0 + ph + 3 or x in (x0 + 4, x0 + pw - 6) else dark)
    icon.save(ICON)
    print("board rows %d-%d, posts at %s..%s" % (top, bottom, post_cols[:1], post_cols[-1:]))


if __name__ == "__main__":
    main()
