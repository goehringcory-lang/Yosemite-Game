"""Small things people hold or set down while they go about their day
(ActivityProps): a tin mug, a book, a clipboard, a plate, a field notebook,
a tray of loaves, a lantern, a guitar, a roasting stick, a rope coiled on a
tarp, a rack laid out on a tarp, a camera on its tripod and an easel.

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
}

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
