"""Small things people hold or set down while they go about their day
(ActivityProps): a tin mug, a book, a clipboard, a plate, a field notebook,
a tray of loaves, a lantern, a guitar, a roasting stick, a rope coiled on a
tarp, a rack laid out on a tarp, a camera on its tripod, an easel, a camp
pot on the coals, a chopping block, and a DJ's decks on a draped table.

    python3 tools/art32/activity_props.py

Writes assets/sprites/people/activity_props.png: one 32x32 cell per prop in
the order of PROPS (ActivityProps.Prop follows it). Things held sit in the
middle of their cell; things set on the ground stand on its bottom row.
Every color is from the Valley Days palette, with a dark bark outline like
the people's own.
"""
from __future__ import annotations

import os

from PIL import Image

CELL = 32
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sprites", "people", "activity_props.png")

INK = {
    "o": "2a1b14",  # outline (bark, darkest)
    "d": "47301f",  # dark wood
    "b": "6b4829",  # wood
    "B": "92693d",  # light wood, crust
    "a": "d8a63b",  # amber: guitar top, loaves, brass
    "y": "f1cf6a",  # lantern flame
    "w": "f5eee0",  # paper, enamel, marshmallow
    "l": "bdb8ae",  # pale granite: print lines, steel
    "g": "93918f",  # granite
    "n": "2d3050",  # night blue: dark cloth
    "m": "47464d",  # dark steel
    "M": "3a86a8",  # Merced blue: enamel mug, tarp, sky
    "r": "b3362b",  # red: rope, book cloth
    "p": "6f5aa6",  # lupine: a cam's sling
    "G": "437f45",  # pine green: notebook, meadow
    "k": "2b2a30",  # darkest granite: vinyl
    "N": "15141c",  # night: cloth folds
    "c": "63b3c6",  # glacier blue: a DJ's lights
    "C": "9fd8d9",  # pale glacier blue
    "P": "d47a9b",  # shooting star pink: a record label
}


def dj_decks() -> list[str]:
    """Two turntables and a mixer on a folding table draped in dark cloth
    (Zach Jones's, outside Vogelsang): records with a red and a pink label,
    the tone arms, the mixer's blue lights, "ZJ" on the cloth."""
    w, h = 30, 24
    g = [["." for _ in range(w)] for _ in range(h)]

    def put(x: int, y: int, ch: str) -> None:
        if 0 <= x < w and 0 <= y < h:
            g[y][x] = ch

    # the table top, seen from a little above: deck bodies on it
    for y in range(0, 8):
        for x in range(1, 29):
            put(x, y, "g" if y < 6 else "m")
    for x in range(2, 28):
        put(x, 0, "o")
    for y in range(1, 8):
        put(0 if y > 0 else 1, y, "o")
        put(29, y, "o")
    put(1, 0, "o")
    put(28, 0, "o")
    # two platters, a record on each
    for cx, label in ((7, "r"), (22, "P")):
        for y in range(1, 7):
            for x in range(cx - 5, cx + 6):
                dx = (x - cx) / 5.4
                dy = (y - 3.5) / 2.9
                if dx * dx + dy * dy <= 1.0:
                    put(x, y, "k")
        put(cx - 3, 2, "m")
        put(cx - 2, 2, "m")
        put(cx, 3, label)
        put(cx + 1, 3, label)
        put(cx, 4, label)
        put(cx + 1, 4, label)
        # the tone arm, resting on the record
        put(cx + 5, 1, "l")
        put(cx + 5, 2, "l")
        put(cx + 4, 3, "l")
        put(cx + 3, 4, "w")
    # the mixer between them: lights and two faders
    for y in range(1, 7):
        for x in range(13, 17):
            put(x, y, "n")
    put(13, 1, "c")
    put(14, 1, "C")
    put(15, 1, "c")
    put(16, 1, "P")
    put(14, 3, "w")
    put(16, 4, "w")
    put(13, 5, "c")
    put(16, 5, "C")
    # the front lip of the table catches the light
    for x in range(1, 29):
        put(x, 7, "l")
    # the cloth hanging to the ground, with folds
    for y in range(8, 22):
        put(1, y, "o")
        put(28, y, "o")
        for x in range(2, 28):
            put(x, y, "N" if x in (5, 24) and y > 9 else "n")
    for x in range(1, 29):
        put(x, 21, "o")
    # "ZJ" on the cloth
    z = ["www", "..w", ".w.", "w..", "www"]
    j = ["www", "..w", "..w", "w.w", ".w."]
    for i, row in enumerate(z):
        for k, ch in enumerate(row):
            if ch == "w":
                put(10 + k, 12 + i, "C")
    for i, row in enumerate(j):
        for k, ch in enumerate(row):
            if ch == "w":
                put(16 + k, 12 + i, "C")
    # the table's legs under the cloth
    for y in (22, 23):
        for x in (3, 26):
            put(x, y, "o")
    return ["".join(r) for r in g]

# name, "held" or "ground", rows
PROPS = [
    ("mug", "held", [
        ".oooo..",
        ".owMMoo",
        ".oMMMo.o",
        ".oMwMoo",
        "..ooo..",
    ]),
    ("book", "held", [
        "ooooooooo",
        "owwwowwwo",
        "owllowllo",
        "owwwowwwo",
        "orrrrrrro",
        ".ooooooo.",
    ]),
    ("clipboard", "held", [
        "..oo..",
        "obaabo",
        "owwwwo",
        "owllwo",
        "owwwwo",
        "owllwo",
        "oooooo",
    ]),
    ("plate", "held", [
        ".oooooo.",
        "owBBarwo",
        "owwwwwwo",
        ".oooooo.",
    ]),
    ("notebook", "held", [
        "ooooo",
        "oGGGo",
        "oGwGo",
        "oGGGo",
        "oGGGo",
        "ooooo",
    ]),
    ("bread_tray", "held", [
        "..ooo.ooo..",
        ".oBaaoBaao.",
        "odddddddddo",
        ".ooooooooo.",
    ]),
    ("lantern", "held", [
        "..o..",
        ".ooo.",
        "odddo",
        "oyyyo",
        "oyayo",
        "oyyyo",
        "odddo",
        ".ooo.",
    ]),
    ("guitar", "held", [
        "..ooo........",
        ".oaaao.......",
        "oaaaaaooooooo",
        "oaadaabbbbbbo",
        "oaaaaaooooooo",
        ".oaaao.......",
        "..ooo........",
    ]),
    ("stick", "held", [
        ".........ww",
        "........dww",
        "......dd...",
        "....dd.....",
        "..dd.......",
        "dd.........",
    ]),
    ("rope_tarp", "ground", [
        "..oooooooooooooooooo..",
        ".oMMMMMMMMMMMMMMMMMMo.",
        "oMMMMMoooooooooMMMMMMo",
        "oMMMoorrrrrrrrroMMMMMo",
        "oMMorrrooooooorroMMMMo",
        "oMorrooMMMMMMMorroMMMo",
        "oMorroMMMMMMMMMorroooo",
        "oMorrooMMMMMMMorrorrro",
        "oMMorrrooooooorroMMoMo",
        "oMMMoorrrrrrrrroMMMMMo",
        "oMMMMMoooooooooMMMMMMo",
        ".oooooooooooooooooooo.",
    ]),
    ("rack_tarp", "ground", [
        ".oooooooooooooooooooo.",
        "oMMMMMMMMMMMMMMMMMMMMo",
        "oMoooooooooooooooooMMo",
        "oMollllllllllllllloMMo",
        "oMoooooooooooooooooMMo",
        "oMMlMMlMMlMMlMMlMMlMMo",
        "oMlolMlolMlolMlolMlolo",
        "oMoroMopoMoyoMoGoMoaoo",
        "oMoroMopoMoyoMoGoMoaoo",
        "oMMoMMMoMMMoMMMoMMMoMo",
        "oMMMMMMMMMMMMMMMMMMMMo",
        ".oooooooooooooooooooo.",
    ]),
    ("camera_tripod", "ground", [
        "....oooooooo....",
        "...onnnnnnnnoo..",
        "...onnnnnnnnoMo.",
        "...onnnnnnnnoMo.",
        "...onnnnnnnnoMo.",
        "...onnnnnnnnoo..",
        "....oonnnnoo....",
        "......oddo......",
        "......obbo......",
        ".....obobbo.....",
        ".....obo.bo.....",
        "....obo..obo....",
        "....obo...bo....",
        "....obo...obo...",
        "...obo.....bo...",
        "...obo.....obo..",
        "..obo.......bo..",
        "..obo.......obo.",
        ".obo.........bo.",
        ".obo.........obo",
        ".oo...........oo",
    ]),
    ("easel", "ground", [
        ".......oo.......",
        ".oooooooooooooo.",
        ".oMMMMMMMMMMMMo.",
        ".oMMMMMMlgMMMMo.",
        ".oMMMMMlggglMMo.",
        ".oMMMMlggggglMo.",
        ".oMMMlgggggggMo.",
        ".oGGGGGGGGGGGGo.",
        ".oGGGGGGGGGGGGo.",
        ".oGGGGGGGGGGGGo.",
        ".oooooooooooooo.",
        "..obbbbbbbbbbo..",
        "..oooooooooooo..",
        "...ob..ob..bo...",
        "...ob..ob..bo...",
        "...ob..ob...bo..",
        "..ob...ob...bo..",
        "..ob...ob...bo..",
        "..ob...ob....bo.",
        ".ob....ob....bo.",
        ".ob....ob....bo.",
        ".oo....oo.....oo",
    ]),
    ("camp_pot", "ground", [
        "...oooooooooo...",
        "...owlllllllo...",
        "..oommmmmmmmoo..",
        "...olmmmmmmmo...",
        "...olmmmmmmmo...",
        "....oommmmoo....",
        ".oo..oyaayo..oo.",
        "oggoayyaayyaoggo",
        "oggggoaaaaogggo.",
        ".oooooooooooooo.",
    ]),
    ("chop_block", "ground", [
        ".....oooo.......",
        ".....oBBo.......",
        ".....oBbo.......",
        ".....oBbo.......",
        "...oooooooooo...",
        "..oBBBBBBBBBBo..",
        "..obBBdBBBBBbo..",
        "..oobbbbbbbbbo..",
        "...obdbbbdbbo...",
        "...obdbbbdbbo...",
        ".B.obdbbbdbbo.B.",
        "...oooooooooo...",
    ]),
    ("dj_decks", "ground", dj_decks()),
]


def rgba(hex_color: str) -> tuple[int, int, int, int]:
    return (int(hex_color[0:2], 16), int(hex_color[2:4], 16), int(hex_color[4:6], 16), 255)


def main() -> None:
    sheet = Image.new("RGBA", (CELL * len(PROPS), CELL), (0, 0, 0, 0))
    for index, (_name, kind, rows) in enumerate(PROPS):
        width = max(len(row) for row in rows)
        height = len(rows)
        left = index * CELL + (CELL - width) // 2
        top = (CELL - height) // 2 if kind == "held" else CELL - height
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch != ".":
                    sheet.putpixel((left + x, top + y), rgba(INK[ch]))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    sheet.save(OUT)
    print("wrote", os.path.normpath(OUT), sheet.size)


if __name__ == "__main__":
    main()
