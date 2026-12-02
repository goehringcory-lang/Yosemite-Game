#!/usr/bin/env python3
"""Paints the icons of the hidden finds that aren't trade goods (Finds,
data/park/finds.json): the keepsakes that go on the curio shelf at camp (a
book cover, a prayer flag, a lift ticket, a lens cap...) and the notes that
point to another find. 32x32, outlined like the story item icons, one PNG
per find at assets/sprites/finds/<find id>.png.

    python3 tools/discovery/keepsake_icons.py
"""
import json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "sprites" / "finds"
INK = (42, 32, 26, 255)
CLEAR = (0, 0, 0, 0)
PAPER = (232, 222, 192, 255)
PAPER_DK = (196, 182, 148, 255)
PAPER_HI = (250, 244, 224, 255)
PENCIL = (92, 84, 78, 255)


def canvas():
    return Image.new("RGBA", (32, 32), CLEAR)


def rect(im, x0, y0, x1, y1, c):
    for y in range(max(0, y0), min(31, y1) + 1):
        for x in range(max(0, x0), min(31, x1) + 1):
            im.putpixel((x, y), c)


def disc(im, cx, cy, rx, ry, c):
    for y in range(32):
        for x in range(32):
            dx, dy = (x - cx) / rx, (y - cy) / ry
            if dx * dx + dy * dy <= 1.0:
                im.putpixel((x, y), c)


def line(im, x0, y0, x1, y1, c):
    n = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(n + 1):
        im.putpixel((round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)), c)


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


def sheet(im, x0, y0, x1, y1, base=PAPER, shade=PAPER_DK, hi=PAPER_HI):
    """A sheet of paper or card, lit from the upper left."""
    rect(im, x0, y0, x1, y1, base)
    rect(im, x0, y0, x1, y0, hi)
    rect(im, x0, y0, x0, y1, hi)
    rect(im, x1, y0 + 1, x1, y1, shade)
    rect(im, x0 + 1, y1, x1, y1, shade)


def writing(im, x0, y0, x1, rows, c=PENCIL, gap=3):
    for i in range(rows):
        y = y0 + i * gap
        line(im, x0, y, x1 - (i * 3) % 6, y, c)


def book():
    im = canvas()
    teal, teal_dk, teal_hi = (98, 150, 150, 255), (66, 108, 110, 255), (150, 196, 190, 255)
    sheet(im, 8, 4, 23, 27, teal, teal_dk, teal_hi)
    rect(im, 8, 4, 9, 27, teal_dk)  # spine fold
    rect(im, 12, 8, 20, 9, (226, 218, 190, 255))  # the bleached title
    rect(im, 12, 11, 18, 11, (200, 206, 196, 255))
    disc(im, 16, 19, 4, 3, (224, 170, 92, 255))  # a sun going down over mesas
    rect(im, 10, 21, 22, 23, (150, 90, 60, 255))
    return outline(im)


def flag():
    im = canvas()
    line(im, 3, 6, 28, 9, (120, 96, 70, 255))  # the string
    sheet(im, 9, 8, 22, 23, (128, 170, 204, 255), (96, 136, 172, 255), (176, 206, 228, 255))
    rect(im, 12, 12, 19, 13, (90, 120, 160, 255))
    rect(im, 12, 15, 19, 15, (90, 120, 160, 255))
    rect(im, 12, 17, 17, 17, (90, 120, 160, 255))
    disc(im, 15, 20, 2, 1.5, (210, 226, 236, 255))
    return outline(im)


def postcard(sky=(118, 170, 210, 255)):
    im = canvas()
    sheet(im, 3, 7, 28, 24, PAPER, PAPER_DK, PAPER_HI)
    rect(im, 5, 9, 20, 22, sky)  # the picture
    rect(im, 5, 17, 20, 22, (96, 120, 84, 255))
    rect(im, 8, 11, 12, 19, (150, 146, 140, 255))  # a cliff
    rect(im, 8, 11, 8, 19, (196, 192, 184, 255))
    rect(im, 22, 9, 26, 13, (176, 60, 52, 255))  # the stamp
    writing(im, 22, 16, 27, 3)
    return outline(im)


def firefall_card():
    im = postcard(sky=(34, 40, 70, 255))
    rect(im, 5, 17, 20, 22, (40, 52, 46, 255))
    rect(im, 8, 11, 12, 19, (70, 70, 80, 255))
    line(im, 13, 10, 13, 20, (250, 150, 60, 255))  # the fire falling
    line(im, 14, 12, 14, 18, (255, 210, 120, 255))
    return outline(im)


def bird_list():
    im = canvas()
    sheet(im, 8, 3, 23, 28)
    line(im, 15, 3, 15, 28, PAPER_DK)  # folded in four
    line(im, 8, 15, 23, 15, PAPER_DK)
    for i in range(6):
        y = 6 + i * 4
        rect(im, 10, y, 11, y + 1, PENCIL)
        line(im, 13, y, 21, y, (140, 130, 120, 255))
    disc(im, 20, 22, 2, 1.6, (200, 70, 80, 255))  # the little heart
    return outline(im)


def badge():
    im = canvas()
    line(im, 10, 2, 16, 9, (150, 60, 50, 255))  # the cord
    line(im, 22, 2, 16, 9, (150, 60, 50, 255))
    wood, wood_dk, wood_hi = (178, 128, 76, 255), (130, 88, 50, 255), (214, 170, 112, 255)
    disc(im, 16, 19, 9, 9, wood)
    disc(im, 15, 18, 7, 7, wood_hi)
    disc(im, 16, 19, 6, 6, wood)
    disc(im, 16, 19, 3, 3, (92, 120, 70, 255))  # a little pine
    rect(im, 16, 21, 16, 23, wood_dk)
    return outline(im)


def napkin():
    im = canvas()
    sheet(im, 6, 6, 25, 25, (244, 242, 236, 255), (206, 204, 198, 255), (255, 255, 255, 255))
    for y in range(8, 24, 4):
        line(im, 8, y, 23, y, (226, 224, 218, 255))  # the napkin's ribs
    writing(im, 9, 9, 22, 3, (60, 90, 150, 255))
    rect(im, 13, 19, 14, 22, (60, 90, 150, 255))  # the shivering stick figure
    line(im, 11, 20, 16, 20, (60, 90, 150, 255))
    return outline(im)


def ribbon():
    im = canvas()
    cream, shade, hi = (240, 230, 204, 255), (204, 190, 160, 255), (255, 250, 236, 255)
    disc(im, 10, 12, 6, 4, cream)  # two loops
    disc(im, 22, 12, 6, 4, cream)
    disc(im, 10, 12, 3, 1.6, shade)
    disc(im, 22, 12, 3, 1.6, shade)
    rect(im, 14, 10, 18, 15, hi)  # the knot
    line(im, 15, 15, 9, 27, cream)  # the tails
    line(im, 16, 15, 10, 27, shade)
    line(im, 17, 15, 23, 27, cream)
    line(im, 18, 15, 24, 27, shade)
    return outline(im)


def map_scrap():
    im = canvas()
    paper, shade = (226, 220, 186, 255), (190, 180, 140, 255)
    for y in range(5, 27):
        torn = 26 - (y * 7 % 5)
        rect(im, 5, y, torn, y, paper)
    rect(im, 5, 26, 24, 26, shade)
    line(im, 7, 9, 20, 9, (130, 170, 200, 255))  # the creek
    line(im, 20, 9, 24, 13, (130, 170, 200, 255))
    for x in range(8, 22, 3):  # the penciled dotted line
        im.putpixel((x, 15 + (x // 3) % 2), PENCIL)
    rect(im, 21, 18, 23, 20, (180, 60, 50, 255))  # X marks it
    writing(im, 8, 21, 18, 2)
    return outline(im)


def wristband():
    im = canvas()
    band, shade = (250, 140, 50, 255), (210, 100, 30, 255)
    for y in range(32):
        for x in range(32):
            dx, dy = (x - 16) / 11.0, (y - 16) / 8.0
            d = dx * dx + dy * dy
            if 0.62 <= d <= 1.0:
                im.putpixel((x, y), shade if y > 16 else band)
    rect(im, 24, 12, 28, 15, (255, 196, 120, 255))  # the tab
    return outline(im)


def painting():
    im = canvas()
    sheet(im, 5, 4, 26, 27, (246, 240, 226, 255), (210, 200, 182, 255), (255, 252, 244, 255))
    rect(im, 7, 6, 24, 24, (170, 196, 212, 255))  # wash of sky
    rect(im, 7, 6, 12, 24, (156, 150, 146, 255))  # the cliffs either side
    rect(im, 19, 6, 24, 24, (146, 140, 136, 255))
    for y in range(9, 22):
        im.putpixel((15 + (y % 3 == 0), y), (250, 252, 255, 255))  # the fall's lace
        im.putpixel((16, y), (220, 234, 244, 255))
    rect(im, 7, 21, 24, 24, (104, 132, 92, 255))
    im.putpixel((22, 9), (120, 150, 190, 255))  # a raindrop spot
    im.putpixel((10, 19), (120, 150, 190, 255))
    return outline(im)


def data_card(stripe=(232, 196, 60, 255)):
    im = canvas()
    sheet(im, 4, 7, 27, 24, (238, 238, 228, 255), (200, 200, 190, 255), (252, 252, 246, 255))
    rect(im, 4, 7, 27, 9, stripe)
    for i in range(4):
        y = 12 + i * 3
        line(im, 6, y, 25, y, (176, 196, 210, 255))
        line(im, 7, y - 1, 7 + (i * 5) % 13 + 4, y - 1, PENCIL)
    return outline(im)


def lift_ticket():
    im = canvas()
    line(im, 16, 2, 16, 8, (170, 170, 176, 255))  # the wire wicket
    line(im, 13, 3, 19, 3, (170, 170, 176, 255))
    sheet(im, 7, 8, 25, 27, (246, 246, 250, 255), (206, 206, 214, 255), (255, 255, 255, 255))
    rect(im, 7, 8, 25, 13, (40, 90, 160, 255))
    rect(im, 10, 10, 13, 11, (255, 255, 255, 255))
    line(im, 11, 23, 16, 16, (60, 60, 70, 255))  # a little peak
    line(im, 16, 16, 21, 23, (60, 60, 70, 255))
    rect(im, 9, 24, 23, 25, (200, 60, 60, 255))
    return outline(im)


def patch():
    im = canvas()
    disc(im, 16, 16, 12, 10, (60, 100, 70, 255))
    disc(im, 16, 16, 10, 8, (230, 222, 196, 255))
    disc(im, 16, 17, 4, 6, (140, 96, 60, 255))  # the snowshoe frame
    disc(im, 16, 17, 2.5, 4.5, (230, 222, 196, 255))
    line(im, 14, 15, 18, 15, (140, 96, 60, 255))
    line(im, 14, 19, 18, 19, (140, 96, 60, 255))
    line(im, 9, 22, 23, 11, (52, 110, 66, 255))  # a pine bough across
    line(im, 9, 21, 23, 10, (84, 140, 86, 255))
    return outline(im)


def basket():
    im = canvas()
    leather, dark, hi = (142, 92, 52, 255), (98, 60, 34, 255), (188, 134, 84, 255)
    disc(im, 16, 18, 11, 8, leather)
    disc(im, 16, 18, 8, 5.5, (0, 0, 0, 0))
    disc(im, 15, 17, 11, 8, hi)
    disc(im, 16, 18, 10, 7, leather)
    disc(im, 16, 18, 8, 5.5, CLEAR)
    for a, b in ((16, 12.5), (16, 23.5), (8, 18), (24, 18)):
        line(im, 16, 18, int(a), int(b), dark)  # the thongs to the hub
    disc(im, 16, 18, 2, 2, (210, 190, 130, 255))  # the bamboo end
    return outline(im)


def lens_cap():
    im = canvas()
    disc(im, 16, 16, 11, 11, (34, 34, 38, 255))
    disc(im, 15, 15, 9, 9, (64, 64, 70, 255))
    disc(im, 16, 16, 8, 8, (46, 46, 52, 255))
    rect(im, 12, 15, 20, 16, (150, 150, 156, 255))  # the maker's name
    rect(im, 6, 13, 7, 19, (90, 90, 96, 255))  # the pinch tabs
    rect(im, 25, 13, 26, 19, (90, 90, 96, 255))
    return outline(im)


def nut_tool():
    im = canvas()
    steel, hi, tape = (176, 180, 186, 255), (226, 230, 234, 255), (60, 110, 170, 255)
    line(im, 6, 26, 21, 11, steel)
    line(im, 7, 26, 22, 11, steel)
    line(im, 6, 25, 21, 10, hi)
    line(im, 22, 11, 25, 7, steel)  # the hooked tip, bent
    line(im, 25, 7, 27, 9, steel)
    line(im, 23, 11, 26, 7, hi)
    for i in range(6):  # the taped handle
        rect(im, 5 + i, 24 - i, 7 + i, 26 - i, tape)
    rect(im, 8, 22, 9, 23, (240, 240, 240, 255))  # a K, more or less
    return outline(im)


def bandana():
    im = canvas()
    red, dark, hi = (190, 50, 44, 255), (140, 30, 30, 255), (226, 92, 80, 255)
    for y in range(6, 24):
        half = (24 - y) * 13 // 18 + 1
        rect(im, 16 - half, y, 16 + half, y, red)
    rect(im, 4, 6, 28, 7, hi)
    for x, y in ((9, 9), (16, 10), (23, 9), (12, 14), (20, 14), (16, 18)):
        disc(im, x, y, 1.4, 1.2, (240, 230, 220, 255))  # paisley dots
    line(im, 4, 7, 1, 12, dark)  # the knotted corners
    line(im, 28, 7, 31, 12, dark)
    return outline(im)


def hitch_sign():
    im = canvas()
    card, shade, hi = (196, 156, 100, 255), (160, 120, 72, 255), (220, 184, 128, 255)
    sheet(im, 3, 6, 28, 25, card, shade, hi)
    for i, (x0, x1) in enumerate(((6, 24), (6, 20), (8, 25))):
        y = 10 + i * 5
        rect(im, x0, y, x1, y + 1, (30, 28, 30, 255))  # big marker letters
    disc(im, 22, 9, 1.5, 1.5, (110, 140, 170, 255))  # a rain stain
    return outline(im)


def crayon_drawing():
    im = canvas()
    bag = (220, 236, 240, 150)
    rect(im, 3, 4, 28, 27, bag)
    sheet(im, 5, 6, 26, 25, (250, 250, 246, 255), (214, 214, 206, 255), (255, 255, 255, 255))
    disc(im, 13, 17, 5, 4, (40, 36, 34, 255))  # the bear
    disc(im, 10, 12, 2, 2, (40, 36, 34, 255))
    disc(im, 16, 12, 2, 2, (40, 36, 34, 255))
    disc(im, 13, 14, 3.5, 3, (40, 36, 34, 255))
    line(im, 11, 15, 15, 15, (230, 80, 70, 255))  # the very big smile
    line(im, 19, 22, 23, 15, (230, 170, 40, 255))  # the tent
    line(im, 23, 15, 25, 22, (230, 170, 40, 255))
    rect(im, 6, 23, 25, 24, (90, 170, 80, 255))
    return outline(im)


def film_can():
    im = canvas()
    disc(im, 16, 8, 7, 3, (60, 60, 64, 255))  # the cap
    rect(im, 9, 8, 23, 25, (40, 40, 44, 255))
    rect(im, 10, 9, 12, 24, (90, 90, 96, 255))
    disc(im, 16, 25, 7, 3, (40, 40, 44, 255))
    rect(im, 18, 2, 26, 9, PAPER)  # the note sticking out
    writing(im, 19, 4, 25, 2)
    return outline(im)


PAINT = {
    "crows_book_cover": book,
    "crows_prayer_flag": flag,
    "old_village_postcard": postcard,
    "southside_bird_list": bird_list,
    "happy_isles_ranger_badge": badge,
    "housekeeping_iou": napkin,
    "ahwahnee_wedding_ribbon": ribbon,
    "tenaya_map_scrap": map_scrap,
    "stoneman_raft_band": wristband,
    "el_portal_timetable": lambda: data_card((60, 60, 64, 255)),
    "union_firefall_postcard": firefall_card,
    "illilouette_watercolor": painting,
    "mcgurk_owl_card": data_card,
    "badger_lift_ticket": lift_ticket,
    "dewey_snowshoe_patch": patch,
    "ostrander_ski_basket": basket,
    "sunrise_cook_card": lambda: data_card((200, 80, 60, 255)),
    "north_dome_lens_cap": lens_cap,
    "yosemite_point_note": film_can,
    "eagle_peak_nut_tool": nut_tool,
    "gaylor_pika_card": lambda: data_card((120, 170, 90, 255)),
    "mono_trail_bandana": bandana,
    "tioga_hitch_sign": hitch_sign,
    "yosemite_creek_drawing": crayon_drawing,
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    finds = json.loads((ROOT / "data" / "park" / "finds.json").read_text())["finds"]
    wanted = [f["id"] for f in finds if f.get("keepsake") or f.get("points")]
    missing = [i for i in wanted if i not in PAINT]
    if missing:
        raise SystemExit("no painter for: " + ", ".join(missing))
    for find_id in wanted:
        PAINT[find_id]().save(OUT / f"{find_id}.png")
    print(f"{len(wanted)} icons in {OUT}")


if __name__ == "__main__":
    main()
