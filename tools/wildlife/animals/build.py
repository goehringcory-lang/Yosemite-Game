#!/usr/bin/env python3
"""Paints every animal sheet: assets/sprites/wildlife.png (the birds, small
mammals and hunters: scripts/world/wildlife_sheet.gd has its rows and
frames), deer.png (MuleDeer), bears.png (Bear) pack_string.png
(MuleString) and critters.png (CritterSheet: insects, bats, fish), all drawn from code in Look Test C's style.

    python3 tools/wildlife/animals/build.py            # paint them all
    python3 tools/wildlife/animals/build.py deer bears # only these
    python3 tools/wildlife/animals/build.py --check    # do they match?
    python3 tools/wildlife/animals/build.py --preview  # docs/*_preview.png too
    python3 tools/normals/normals.py assets/sprites/{wildlife,deer,bears,pack_string}.png
    godot --headless --path . --import

Everything faces right; the game mirrors it.
"""
from __future__ import annotations

import os
import re
import sys

import numpy as np
from PIL import Image

import birds
import equines
import insects
import mammals as mm
import newcomers as nc
import small
from looks import BIRDS, HEARD_BIRDS, SQUIRRELS

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
SPRITES = os.path.join(ROOT, "assets", "sprites")
COLUMNS = 22
## Where a cycle starts on a WildlifeSheet row (WildlifeSheet.CYCLE), and
## where a hunter's gallop does (WildlifeSheet.GALLOP).
CYCLE, GALLOP, EXTRA = 7, 15, 19
REST, DRINK = 20, 21
WALK = range(mm.WALK_FRAMES)

BROWN = {"back": "7a6232", "side": "d2a850", "belly": "f4e0a0", "spots": True, "spot": "3a2a20", "fin": "d8a040",
         "red_spots": [(14, -0.4, "f0e2b4"), (20, 0.8, "f0e2b4"), (26, -0.6, "f0e2b4")]}
BROOK = {"back": "34503c", "side": "566a50", "belly": "e8742c", "fin": "e0662c", "fin_edge": "f6f2e6", "worms": "a8b068",
         "red_spots": [(13, 0.2, "7aa0e0"), (18.5, 1.0, "7aa0e0"), (24, -0.2, "7aa0e0")]}
TROUT = {"back": "6a8048", "side": "c4cab0", "stripe": "e07a8c", "belly": "f0f0e6", "spots": True, "fin": "d89a7c"}
SUCKER = {"back": "6c5c40", "side": "a08c60", "belly": "e6dcba", "sucker": True, "fin": "b8804e"}
## Sierra Nevada yellow-legged frog: mottled olive-brown, yellow under the
## legs and belly.
YELLOW_LEGGED = {"skin": "8a7c46", "belly": "f0d048", "blotch": "4a3c26", "legs": "d8b038"}
FROG = {"skin": "78bc4e", "belly": "e6e4bc", "mask": "2a2226"}
TOAD = {"skin": "94925a", "belly": "ddd4ac", "blotch": "35322c"}


def sheet(rows: list[dict[int, np.ndarray]], w: int, h: int, columns: int) -> np.ndarray:
    out = np.zeros((h * len(rows), w * columns, 4), np.uint8)
    for r, row in enumerate(rows):
        for c, cell in row.items():
            out[r * h:(r + 1) * h, c * w:(c + 1) * w] = cell
    return out


def _cycle(row, frames, at=CYCLE):
    row.update({at + i: cell for i, cell in enumerate(frames)})
    return row


def _bird(look):
    fly = [birds.bird(look, "fly", i) for i in range(4)]
    row = {0: birds.bird(look, "stand"), 1: birds.bird(look, "peck"), 2: fly[0], 3: fly[2], 6: birds.bird(look, "up")}
    if look.get("cling"):
        row.update({4: birds.cling(look, False), 5: birds.cling(look, True)})
    if look.get("bob"):
        row[4] = birds.bird(look, "bob")
    row[REST] = birds.bird(look, "rest")
    return _cycle(row, fly)


def _runner(sit, up, run):
    """Squirrels and their like: at rest, on the alert, the bound, and
    standing on all fours."""
    cycle = [run(i) for i in range(4)]
    return _cycle({0: sit, 1: up, 2: cycle[0], 3: cycle[2], 4: run(4)}, cycle)


def _hunter(walk, poses, gallop=()):
    cycle = [walk(i) for i in WALK]
    row = {0: cycle[0], 1: cycle[2], 2: cycle[4], **poses}
    return _cycle(_cycle(row, cycle), gallop, GALLOP)


def wildlife_rows() -> dict[str, dict[int, np.ndarray]]:
    rows = {}
    for id_, look in SQUIRRELS.items():
        rows[id_] = _runner(small.squirrel(look, "nibble"), small.squirrel(look, "alert"), lambda i: small.squirrel(look, "bound", i))
    for id_, look in BIRDS.items():
        rows[id_] = _bird(look)
    for id_, look in HEARD_BIRDS.items():
        rows[id_] = {0: birds.bird(look, "fly" if look.get("frame") else "stand")}
    rows["american_pika"] = _runner(small.pika("sit"), small.pika("call"), lambda i: small.pika("run", i))
    rows["yellow_bellied_marmot"] = _runner(small.marmot("sprawl"), small.marmot("whistle"), lambda i: small.marmot("run", i))
    rows["western_fence_lizard"] = _runner(small.lizard("bask"), small.lizard("pushup"), lambda i: small.lizard("run", i))
    rows["peregrine_falcon"] = dict(enumerate(birds.falcon(p) for p in ("glide", "up", "stoop", "down", "perch")))
    fly = [birds.great_gray("fly", i) for i in range(4)]
    rows["great_gray_owl"] = _cycle({0: birds.great_gray("sit"), 1: birds.great_gray("listen"), 2: fly[0], 3: fly[2],
                                     4: birds.great_gray("plunge"), 5: birds.great_gray("blink")}, fly)
    rows["great_horned_owl"] = {0: birds.horned_owl()}
    rows["mountain_chickadee"] = {0: birds.chickadee()}
    rows["rainbow_trout"] = {0: small.fish(TROUT)}
    rows["brown_trout"] = {0: small.fish(BROWN)}
    rows["brook_trout"] = {0: small.fish(BROOK)}
    rows["sacramento_sucker"] = {0: small.fish(SUCKER)}
    rows["sierran_treefrog"] = {0: small.frog(FROG)}
    rows["yosemite_toad"] = {0: small.frog(TOAD)}
    cat = mm.bobcat
    rows["bobcat"] = _hunter(lambda i: cat("walk", i), {3: cat("stalk", 0), 4: cat("look"), 5: cat("pounce"), 6: cat("sit"), EXTRA: cat("stalk", 1), REST: cat("rest"), DRINK: cat("drink")},
                             [cat("gallop", i) for i in range(4)])
    dog = lambda s: lambda pose, n=0: mm.canid(s, pose, n)
    yote, fox = dog(mm.COYOTE), dog(mm.FOX)
    rows["coyote"] = _hunter(lambda i: yote("trot", i), {3: yote("listen"), 4: yote("pounce"), 5: yote("look"), 6: yote("sit"), REST: yote("rest"), DRINK: yote("drink")},
                             [yote("gallop", i) for i in range(4)])
    rows["gray_fox"] = _hunter(lambda i: fox("trot", i), {3: fox("nose"), 4: fox("look"), 5: fox("sit"), REST: fox("rest"), DRINK: fox("drink")}, [fox("gallop", i) for i in range(4)])
    ram, porky = mm.bighorn, mm.porcupine
    rows["bighorn_sheep"] = _hunter(lambda i: ram("walk", i), {3: ram("graze"), 4: ram("look"), 5: ram("spring", 0), REST: ram("rest"), DRINK: ram("drink")}, [ram("spring", i) for i in range(3)])
    rows["porcupine"] = _hunter(lambda i: porky("walk", i), {3: porky("nibble", 0), 4: porky("stand"), 5: porky("quills", 0), 6: porky("nibble", 1), EXTRA: porky("quills", 1), REST: porky("rest"), DRINK: porky("drink")})
    for id_, look in nc.DUCKS.items():
        afloat = lambda pose, n=0: nc.duck(look, pose, n)
        fly = [birds.bird(nc.duck_fly_look(look), "fly", i) for i in range(4)]
        rows[id_] = _cycle({0: afloat("float"), 1: afloat("dab"), 2: fly[0], 3: fly[2], 6: afloat("float", 1),
                            REST: afloat("doze")}, fly)
    fly = [nc.heron("fly", i) for i in range(4)]
    rows["great_blue_heron"] = _cycle({0: nc.heron("stand"), 1: nc.heron("strike"), 2: fly[0], 3: fly[2], 4: nc.heron("step"),
                                       6: nc.heron("look"), REST: nc.heron("rest")}, fly)
    hover = [nc.hummingbird("hover", i) for i in range(4)]
    rows["calliope_hummingbird"] = _cycle({0: nc.hummingbird("perch"), 2: hover[0], 3: hover[2], 6: nc.hummingbird("perch"), REST: nc.hummingbird("rest")}, hover)
    coon = nc.raccoon
    rows["raccoon"] = _hunter(lambda i: coon("walk", i), {3: coon("nose"), 4: coon("look"), 5: coon("sit"), 6: coon("nose", 1),
                                                          REST: coon("rest"), DRINK: coon("drink"), EXTRA: coon("drink", 1)},
                              [coon("lope", i) for i in range(4)])
    frog = YELLOW_LEGGED
    rows["yellow_legged_frog"] = _runner(small.frog(frog), small.frog(frog, "alert"), lambda i: small.frog(frog, "hop", i))
    return rows


def sheet_rows() -> list[str]:
    """The rows in WildlifeSheet.ROWS order (the game's list is the one)."""
    code = open(os.path.join(ROOT, "scripts", "world", "wildlife_sheet.gd")).read()
    block = code[code.index("const ROWS := ["):]
    return re.findall(r'^\t"(\w+)"', block[:block.index("\n]")], re.M)


def wildlife():
    rows = wildlife_rows()
    order = sheet_rows()
    missing = set(order) ^ set(rows)
    assert not missing, f"painted and listed rows differ: {missing}"
    return sheet([rows[id_] for id_ in order], mm.SMALL_W, mm.SMALL_H, COLUMNS)


def deer():
    """MuleDeer: the grown deer's frames, then the fawn's, a row per look."""
    fawns = [mm.fawn("walk", i) for i in WALK] + [mm.fawn("nose")] + [mm.fawn("stot", i) for i in range(4)]
    rows = []
    for look in mm.DEER_LOOKS:
        d = lambda pose, count: [mm.deer(look, pose, i) for i in range(count)]
        rows.append(dict(enumerate(d("walk", mm.WALK_FRAMES) + d("graze", 3) + d("look", 3) + d("stot", 4) + d("stand", 1) + fawns
                                   + d("bed", 1) + d("drink", 2) + [mm.fawn("bed")])))
    return sheet(rows, mm.DEER_W, mm.DEER_H, len(rows[0]))


def bears():
    """Bear: the grown bear's frames, then the cub's, a row per coat."""
    rows = []
    for look in mm.BEAR_LOOKS:
        b = lambda pose, count: [mm.bear(look, pose, i) for i in range(count)]
        c = lambda pose, count: [mm.cub(look, pose, i) for i in range(count)]
        rows.append(dict(enumerate(b("walk", mm.WALK_FRAMES) + b("root", 4) + b("look", 1) + b("sniff", 2) + b("lope", 4)
                                   + c("walk", mm.WALK_FRAMES) + c("nose", 1) + c("lope", 4)
                                   + b("rest", 1) + b("drink", 2) + c("rest", 1))))
    return sheet(rows, mm.BEAR_W, mm.BEAR_H, len(rows[0]))


def pack_string():
    """MuleString: walk, stand (and an ear back), rest (and a tail swish).
    Five loaded mules, then the five bare at rest and swishing, the horse."""
    poses = [("walk", i) for i in WALK] + [("stand", 0), ("stand", 1), ("rest", 0), ("rest", 1)]
    rows = [dict(enumerate(equines.mule(look, *p) for p in poses)) for look in equines.MULES]
    rows.append(dict(enumerate(equines.mule(look, "rest", n, False) for n in (0, 1) for look in equines.MULES)))
    top = sheet(rows, equines.W, equines.MULE_H, len(poses))
    low = sheet([dict(enumerate(equines.horse(*p) for p in poses))], equines.W, equines.HORSE_H, len(poses))
    return np.concatenate([top, low])


SHEETS = {"wildlife": wildlife, "deer": deer, "bears": bears, "pack_string": pack_string, "critters": insects.critters}


def preview(name: str, art: np.ndarray) -> None:
    """The sheet on meadow green at twice its size, to look at in docs/."""
    ground = Image.new("RGBA", (art.shape[1], art.shape[0]), (112, 150, 72, 255))
    ground.alpha_composite(Image.fromarray(art))
    big = ground.convert("RGB").resize((ground.width * 2, ground.height * 2), Image.NEAREST)
    big.quantize(256).save(os.path.join(ROOT, "docs", f"{name}_preview.png"))


def main() -> int:
    names = [a for a in sys.argv[1:] if not a.startswith("-")] or list(SHEETS)
    stale = 0
    for name in names:
        path = os.path.join(SPRITES, name + ".png")
        art = SHEETS[name]()
        if "--check" in sys.argv:
            same = os.path.exists(path) and np.array_equal(np.asarray(Image.open(path).convert("RGBA")), art)
            print(f"{name}: {'matches' if same else 'STALE, rerun build.py'}")
            stale += not same
        else:
            Image.fromarray(art).save(path)
            if "--preview" in sys.argv:
                preview(name, art)
            print(f"{name}: {art.shape[1]}x{art.shape[0]}")
    return 1 if stale else 0


if __name__ == "__main__":
    sys.exit(main())
