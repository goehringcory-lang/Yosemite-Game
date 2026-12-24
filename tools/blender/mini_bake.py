"""Bakes the mini-game screens' pictures into assets/minigames/, and the
slackline's boughs into assets/sprites/slackline/ (README.md).

  python tools/blender/mini_bake.py [name ...]

With no name, bakes them all, a few at a time. The Python needs bpy, numpy,
scipy and Pillow.
"""

import multiprocessing
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from PIL import Image

ASSETS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets")
OUT = os.path.join(ASSETS, "minigames")


def row(pics):
    """Frames side by side in one picture."""
    pics = list(pics)
    im = Image.new("RGBA", (sum(p.width for p in pics), pics[0].height))
    x = 0
    for p in pics:
        im.paste(p, (x, 0))
        x += p.width
    return im


def bake(name):
    import mini_fishing as fish
    import mini_games as games
    import mini_mules as mules
    import mini_rescue as rescue
    import mini_ski as ski
    import mini_woods as woods
    import mini_yards as yards
    import slack_woods as slack

    kind, _, which = name.partition("_")
    if kind == "mule":
        # standing, an ear back, the tail swinging
        return row(mules.mule(int(which), e, t) for e, t in ((0, 0), (1, 0), (0, 1)))
    if kind == "boughs":
        return slack.boughs(which.removesuffix("_winter"), which.endswith("_winter"))
    return {
        "bark": slack.barks,
        "court_volleyball": yards.volleyball,
        "court_ultimate": yards.ultimate,
        "corral": yards.corral,
        "woods_0": lambda: woods.edge(960, 240, 3),
        "woods_1": lambda: woods.edge(960, 240, 8),
        "packs": lambda: row(mules.pack(x) for x in (False, True)),
        "cargo": lambda: row(mules.cargo(i) for i in range(len(mules.CARGO))),
        "ball": lambda: row(games.ball(i / 8) for i in range(8)),
        "disc": lambda: row(games.disc(t) for t in (-0.2, 0.0, 0.2)),
        "post": games.post,
        "net": games.net,
        "crate": games.crate,
        "slate": games.slate,
        "river": lambda: fish.under(False),
        "ice_hole": lambda: fish.under(True),
        "trout": lambda: row(fish.trout(i / 4) for i in range(4)),
        "reach": lambda: fish.reach(False),
        "reach_winter": lambda: fish.reach(True),
        "ski_slope": ski.slope,
        "ski_groomed": ski.groomed,
        "ski_powder": ski.powder,
        "ski_berm": lambda: row(ski.berm(x) for x in (True, False)),
        "ski_roller": ski.roller,
        "ski_chair": lambda: row(ski.chair(x) for x in (False, True)),
        "ski_legs": ski.legs,
        "ski_skis": ski.skis,
        "ski_tower": ski.tower,
        "ski_tower_above": ski.tower_above,
        "ski_flag": lambda: row(ski.flag(x) for x in (True, False)),
        "ski_sign": ski.slow_sign,
        "rescue_snags": lambda: row(rescue.snag(i, 38) for i in range(3)),
        "rescue_ledge": rescue.ledge,
        "rescue_talus": rescue.talus,
    }[name]()


NAMES = ["court_volleyball", "court_ultimate", "corral", "woods_0", "woods_1", "mule_0", "mule_1", "mule_2", "mule_3", "mule_4",
         "packs", "cargo", "ball", "disc", "post", "net", "crate", "slate", "river", "ice_hole", "trout", "reach", "reach_winter",
         "ski_slope", "ski_groomed", "ski_powder", "ski_berm", "ski_roller", "ski_chair", "ski_legs", "ski_skis", "ski_tower",
         "ski_tower_above", "ski_flag", "ski_sign", "rescue_snags", "rescue_ledge", "rescue_talus",
         "bark", "boughs_pine", "boughs_pine_winter", "boughs_fir", "boughs_fir_winter", "boughs_cedar", "boughs_cedar_winter"]


def job(name):
    # Blender talks a good deal while it renders
    keep = os.dup(1)
    os.dup2(os.open(os.devnull, os.O_WRONLY), 1)
    im = bake(name)
    os.dup2(keep, 1)
    where = os.path.join(ASSETS, "sprites/slackline") if name.startswith("boughs") else OUT
    im.save(os.path.join(where, name + ".png"), optimize=True)
    print("baked", name, im.size, flush=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    with multiprocessing.get_context("spawn").Pool(3, maxtasksperchild=1) as pool:
        pool.map(job, sys.argv[1:] or NAMES, chunksize=1)
