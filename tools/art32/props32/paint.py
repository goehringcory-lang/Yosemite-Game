#!/usr/bin/env python3
"""Paints the world's props natively for the 32px game: fences, signs,
benches, bear boxes, lamps, fire rings, picnic tables, crates, logs, rocks
and boulders.

    python3 tools/art32/props32/paint.py            # every prop
    python3 tools/art32/props32/paint.py rocks ...  # just these groups
    python3 tools/art32/props32/paint.py --out DIR  # write to DIR to look first

Every picture keeps its size, so every prop stands, blocks and glows where it
did; only the painting changes. The look (see docs/ART32.md, "Props"): a dark
warm outline, three or four steps of each material with a lit top edge and a
shaded underside, few chunky shapes instead of speckle, and the palette's
warmer oak golds in the wood so it reads rich in daylight.

Rocks are repainted inside their silhouettes and the Camp 4 cook and rack
tables keep their stoves and gear, both read from the pictures as they were
at canvas.SOURCE_REV, so the painter can be run again and again.
"""
from __future__ import annotations

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import canvas  # noqa: E402
import metal  # noqa: E402
import rocks  # noqa: E402
import wood  # noqa: E402

ROCKS = {
    "assets/sprites/ahwahnee/rock_granite_a.png": "granite",
    "assets/sprites/ahwahnee/rock_granite_b.png": "granite",
    "assets/sprites/ahwahnee/rock_granite_c.png": "granite",
    "assets/sprites/ahwahnee/rock_granite_d.png": "granite",
    "assets/sprites/ahwahnee/rock_mossy_a.png": "mossy",
    "assets/sprites/ahwahnee/rock_mossy_b.png": "mossy",
    "assets/sprites/ahwahnee/rock_river_a.png": "river",
    "assets/sprites/ahwahnee/rock_river_b.png": "river",
    "assets/sprites/ahwahnee/rock_river_c.png": "river",
    "assets/sprites/el_portal/river_boulder_a.png": "river",
    "assets/sprites/el_portal/river_boulder_b.png": "river",
    "assets/sprites/el_portal/river_boulder_c.png": "river",
}


S = "assets/sprites/"


def group_rocks(out: str | None) -> list[str]:
    done = []
    for rel, kind in ROCKS.items():
        size = canvas.size_of(rel)
        art = rocks.repaint(rel, kind)
        art.save(os.path.join(out, rel.replace(S, "").replace("/", "__")) if out else rel, size)
        done.append(rel)
    return done


S = "assets/sprites/"


def _art(rel: str) -> tuple[int, int]:
    w, h = canvas.size_of(rel)
    return w // 2, h // 2


# each prop: picture -> a function of its art-grid size that paints it
PROPS = {
    "fences": {
        S + "curry/fence_h.png": lambda W, H: wood.fence_h(W, H, [0], 3, 1, H - 1, [(4, 3), (9, 3)], wood.WARM, "curry_fence"),
        S + "curry/fence_v.png": lambda W, H: wood.fence_v(W, H, wood.WARM),
        S + "wawona/fence_h.png": lambda W, H: wood.fence_h(W, H, [0, 16], 4, 2, 16, [(5, 3), (10, 3)], wood.GREY, "wawona_fence"),
        S + "wawona/fence_v.png": lambda W, H: wood.fence_v(W, H, wood.GREY, pw=6),
    },
    "tables": {
        S + "buildings/camp4_table.png": lambda W, H: wood.picnic(W, H, wood.WARM, "camp4_table", 0.36, 2, 2),
    },
    "benches": {
        S + "tuolumne/glen_aulin_log_bench.png": lambda W, H: wood.log_bench(W, H, "glen_log_bench"),
    },
    "signs": {
        S + "info_sign.png": lambda W, H: wood.notice_board(W, H, "info_sign"),
    },
    "camp": {
        S + "buildings/bear_box.png": lambda W, H: metal.bear_box(W, H, "bear_box"),
        S + "vogelsang/bear_box.png": lambda W, H: metal.bear_box(W, H, "vogelsang_bear_box", 3, 2),
        S + "tuolumne/glen_aulin_bear_box.png": lambda W, H: metal.bear_box(W, H, "glen_bear_box", 1),
        S + "buildings/camp4_fire_ring_cold.png": lambda W, H: metal.fire_ring_cold(W, H, 15, "camp4_ring"),
    },
    "goods": {
        S + "clutter/barrel.png": lambda W, H: wood.barrel(W, H),
    },
    "logs": {
        S + "ahwahnee/log_fallen_a.png": lambda W, H: wood.log(W, H, "log_a"),
        S + "ahwahnee/log_fallen_b.png": lambda W, H: wood.log(W, H, "log_b"),
        S + "ahwahnee/log_stump.png": lambda W, H: wood.stump(W, H, "log_stump"),
        S + "curry/stump.png": lambda W, H: wood.stump(W, H, "curry_stump"),
    },
}


def _crates(W: int, H: int) -> canvas.Art:
    art = canvas.Art(W, H)
    wood.crate(art, 0, 0, W, H, wood.WARM, canvas.rng("crate"))
    art.outline("B0")
    return art


def _crate_stack(W: int, H: int) -> canvas.Art:
    art = canvas.Art(W, H)
    g = canvas.rng("crate_stack")
    wood.crate(art, 0, H // 2 - 1, W * 3 // 5, H // 2 + 1, wood.WARM, g)
    wood.crate(art, W * 2 // 5 - 1, H * 2 // 5, W * 3 // 5 + 1, H * 3 // 5, wood.WARM, g)
    wood.crate(art, 2, 0, W * 3 // 5 - 1, H // 2, wood.WARM, g)
    art.outline("B0")
    return art


def _table_with(variant: str):
    """Camp 4's table with what sat on the old one (a stove, a rack of gear)
    set on the new top."""
    def paint(W: int, H: int) -> canvas.Art:
        art = wood.picnic(W, H, wood.WARM, "camp4_table", 0.36, 2, 2)
        old = canvas.art_of(S + "buildings/camp4_table.png")
        var = canvas.art_of(S + "buildings/" + variant)
        on_top = (var != old).any(axis=-1) & (var[..., 3] > 0)
        art.a[on_top] = var[on_top]
        return art
    return paint


PROPS["tables"][S + "buildings/camp4_table_cook.png"] = _table_with("camp4_table_cook.png")
PROPS["tables"][S + "buildings/camp4_table_rack.png"] = _table_with("camp4_table_rack.png")
PROPS["goods"][S + "clutter/crate.png"] = _crates
PROPS["goods"][S + "clutter/crate_stack.png"] = _crate_stack


def _painter(group: str):
    def run(out: str | None) -> list[str]:
        done = []
        for rel, fn in PROPS[group].items():
            size = canvas.size_of(rel)
            art = fn(*_art(rel))
            art.save(os.path.join(out, rel.replace(S, "").replace("/", "__")) if out else rel, size)
            done.append(rel)
        return done
    return run


GROUPS = {"rocks": group_rocks, **{g: _painter(g) for g in PROPS}}


def main() -> None:
    args = sys.argv[1:]
    out = None
    if "--out" in args:
        i = args.index("--out")
        out = os.path.abspath(args[i + 1])
        os.makedirs(out, exist_ok=True)
        del args[i:i + 2]
    names = args or list(GROUPS)
    n = 0
    for name in names:
        n += len(GROUPS[name](out))
    print("painted", n, "props")


if __name__ == "__main__":
    main()
