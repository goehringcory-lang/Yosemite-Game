#!/usr/bin/env python3
"""Paints the park's trees natively for the 32px game, as the real species.

SUPERSEDED: the game's trees and plants are now grown in Blender by
tools/blender/plants/bake.py, which takes its colours from here. This only
writes with --out, so it can't paint over them.

    python3 tools/art32/trees32/paint.py                 # every tree and its seasons, in place
    python3 tools/art32/trees32/paint.py NAME...         # just these (e.g. tree_ponderosa_a)
    python3 tools/art32/trees32/paint.py --out DIR [NAME...]   # write elsewhere, to look first
    python3 tools/art32/trees32/paint.py --list          # every sprite it paints

Each sprite keeps its canvas and its anchor (the trunk's foot, centred, four
pixels above the bottom edge), so the scenes, their collision and the ground's
shadows stay as they are. A tree's seasons go to assets/sprites/ahwahnee/seasons/
as <name>_<season>.png, where SeasonalDressing finds them; the homestead's
oaks are one sheet of the four seasons (tree_oak_seasons.png). Then
`godot --headless --path . --import`.
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)

import broadleaf as B  # noqa: E402
import mountain as M  # noqa: E402
import plants32 as P  # noqa: E402
import pines  # noqa: E402
import valley_plants as V  # noqa: E402
from kit import S  # noqa: E402

A = "assets/sprites/ahwahnee/"
G = "assets/sprites/glacier/"

# name -> (folder, painter(w, h, season), the season its base sprite shows, its other seasons)
SPECIES: dict[str, tuple[str, object, str, tuple[str, ...]]] = {}


def _add(name: str, folder: str, painter, base: str = "summer", extra: tuple[str, ...] = ()) -> None:
    SPECIES[name] = (folder, painter, base, extra)


for _v in "abcd":
    _add(f"tree_ponderosa_{_v}", A, lambda w, h, s, v=_v: pines.ponderosa(w, h, v, s), extra=("winter",))
for _v in "abc":
    _add(f"tree_incense_cedar_{_v}", A, lambda w, h, s, v=_v: pines.incense_cedar(w, h, v, s), extra=("winter",))
_add("tree_white_fir", A, lambda w, h, s: pines.white_fir(w, h, "a", s), extra=("winter",))
for _v in "ab":
    _add(f"tree_sugar_pine_{_v}", A, lambda w, h, s, v=_v: pines.sugar_pine(w, h, v))
for _v in "abcde":
    _add(f"tree_lodgepole_{_v}", A, lambda w, h, s, v=_v: pines.lodgepole(w, h, v))
SIZES: dict[str, tuple[int, int]] = {}
SIZES.update({"tree_ponderosa_d": (128, 256), "tree_lodgepole_e": (68, 232), "tree_incense_cedar_c": (80, 224)})
# young lodgepoles at Tuolumne's forest edges (canvas 36x96 and 32x76)
for _v in "12":
    _add(f"tree_lodgepole_sapling_{_v}", A, lambda w, h, s, v=_v: pines.lodgepole(w, h, "s" + v))
for _v in "ab":
    _add(f"tree_gray_pine_{_v}", A, lambda w, h, s, v=_v: pines.gray_pine(w, h, v))
for _v in "abc":
    _add(f"tree_sequoia_giant_{_v}", A, lambda w, h, s, v=_v: pines.sequoia(w, h, v))
_add("tree_snag", A, lambda w, h, s: pines.snag(w, h, "a"))
_add("tree_grizzly_giant", A, lambda w, h, s: pines.grizzly_giant(w, h))
_add("tree_tunnel", A, lambda w, h, s: pines.tunnel_tree(w, h))
_add("tree_fallen_monarch", A, lambda w, h, s: pines.fallen_monarch(w, h))
_add("tree_whitebark", A, lambda w, h, s: B.whitebark(w, h))
for _v in "abc":
    _add(f"tree_black_oak_{_v}", A, lambda w, h, s, v=_v: B.black_oak(w, h, v, s), extra=("spring", "fall", "winter"))
for _v in "ab":
    _add(f"tree_blue_oak_{_v}", A, lambda w, h, s, v=_v: B.blue_oak(w, h, v, s), extra=("fall", "winter"))
    _add(f"tree_live_oak_{_v}", A, lambda w, h, s, v=_v: B.live_oak(w, h, v, s))
    _add(f"tree_alder_{_v}", A, lambda w, h, s, v=_v: B.alder(w, h, v, s), extra=("fall", "winter"))
    _add(f"tree_dogwood_bloom_{_v}", A, lambda w, h, s, v=_v: B.dogwood(w, h, v, s), "spring", ("summer", "fall", "winter"))
    _add(f"tree_willow_{_v}", A, lambda w, h, s, v=_v: B.willow(w, h, v, s), extra=("fall", "winter"))
_add("tree_redbud", A, lambda w, h, s: B.redbud(w, h, "a", s), extra=("spring", "fall", "winter"))
_add("tree_buckeye", A, lambda w, h, s: B.buckeye(w, h, "a", s), "spring", ("summer", "fall", "winter"))
_add("tree_apple_old", A, lambda w, h, s: B.apple(w, h, "a", s), extra=("spring", "fall", "winter"))
for _v in "ab":
    _add(f"gp_jeffrey_{_v}", G, lambda w, h, s, v=_v: pines.jeffrey(w, h, v))
    _add(f"gp_red_fir_{_v}", G, lambda w, h, s, v=_v: pines.red_fir(w, h, v))
_add("gp_lodgepole", G, lambda w, h, s: pines.lodgepole(w, h, "gp"))
_add("gp_snag", G, lambda w, h, s: pines.snag(w, h, "b"))

# The trees of the life zones (mountain.py). A new sprite has no file to take
# its canvas from, so its size is given here.


def _new(name: str, size: tuple[int, int], painter, extra: tuple[str, ...] = ("winter",)) -> None:
    SIZES[name] = size
    _add(name, A, painter, extra=extra)


for _v, _s in (("b", (64, 184)), ("c", (84, 252))):
    _new(f"tree_white_fir_{_v}", _s, lambda w, h, s, v=_v: M.white_fir(w, h, v, s))
for _v, _s in (("a", (76, 252)), ("b", (68, 216)), ("c", (56, 156))):
    _new(f"tree_red_fir_{_v}", _s, lambda w, h, s, v=_v: M.red_fir(w, h, v, s))
for _v, _s in (("a", (128, 252)), ("b", (116, 220)), ("c", (140, 172))):
    _new(f"tree_jeffrey_{_v}", _s, lambda w, h, s, v=_v: M.jeffrey(w, h, v, s))
for _v, _s in (("a", (88, 264)), ("b", (80, 228))):
    _new(f"tree_western_white_pine_{_v}", _s, lambda w, h, s, v=_v: M.western_white_pine(w, h, v, s))
for _v, _s in (("a", (108, 264)), ("b", (96, 224))):
    _new(f"tree_douglas_fir_{_v}", _s, lambda w, h, s, v=_v: M.douglas_fir(w, h, v, s))
for _v, _s in (("a", (68, 224)), ("b", (60, 184)), ("c", (52, 132))):
    _new(f"tree_hemlock_{_v}", _s, lambda w, h, s, v=_v: M.hemlock(w, h, v, s))
for _v, _s in (("a", (132, 156)), ("b", (116, 132))):
    _new(f"tree_juniper_{_v}", _s, lambda w, h, s, v=_v: M.juniper(w, h, v, s))
for _v, _s in (("b", (96, 148)), ("c", (136, 100))):
    _new(f"tree_whitebark_{_v}", _s, lambda w, h, s, v=_v: M.whitebark(w, h, v, s), extra=())
for _v, _s in (("a", (172, 188)), ("b", (148, 164))):
    _new(f"tree_maple_{_v}", _s, lambda w, h, s, v=_v: M.maple(w, h, v, s), extra=("fall", "winter"))
for _v, _s in (("a", (124, 260)), ("b", (108, 228))):
    _new(f"tree_cottonwood_{_v}", _s, lambda w, h, s, v=_v: M.cottonwood(w, h, v, s), extra=("fall", "winter"))
for _v, _s in (("a", (72, 180)), ("b", (64, 156)), ("c", (56, 128))):
    _new(f"tree_aspen_{_v}", _s, lambda w, h, s, v=_v: M.aspen(w, h, v, s), extra=("fall", "winter"))

# May Lake's own hemlocks (tools/hubs/may_lake_art.gd draws them first, with
# dithered needles, when that area is rebuilt)
for _v in "abc":
    _add(f"tree_mountain_hemlock_{_v}", "assets/sprites/may_lake/", lambda w, h, s, v=_v: M.hemlock(w, h, v, s))

# The shrubs, ground covers and wildflowers (plants32.py).
for _name, (_size, _painter, _base, _extra) in P.PLANTS.items():
    SIZES[_name] = _size
    _add(_name, A, _painter, _base, _extra)

# The Valley's older plants: ferns, tall grass, lupine, manzanita, the
# wildflower patches and the rest (valley_plants.py).
for _name, (_size, _painter, _base, _extra) in V.PLANTS.items():
    SIZES[_name] = _size
    _add(_name, A, _painter, _base, _extra)

# The treeline's krummholz: a picture for each of two areas, and the winter
# ones SeamBackdrop looks for beside Vogelsang's.
for _v in "012":
    for _d, _x in (("vogelsang", ("winter",)), ("lyell", ())):
        _add(f"{_d}/krummholz_{_v}", "assets/sprites/", lambda w, h, s, v=_v: _krummholz(w, h, v, s), extra=_x)
# empty art pixels under a picture's lowest leaf, kept as they were
LIFT = {f"{_d}/krummholz_{_v}": 2 for _d in ("vogelsang", "lyell") for _v in "12"}


def _krummholz(w: int, h: int, v: str, s: str):
    art = P.krummholz(w, h, v, s)
    if s == "winter":
        snow_on(art, ("leaf",), 4841 + int(v), 0.8)
    return art


# How tall a plant stands on its canvas, where the painter would fill it: next
# to a person the meadow's tall plants come to the knee or the hip, not the
# shoulder (docs/LOOK_TEST.md). The foot and the canvas stay as they are.
STAND = {"plant_sedge": 0.78, "plant_goldenrod": 0.82, "plant_cow_parsnip": 0.86, "plant_milkweed": 0.82, "plant_fireweed": 0.88}

# Evergreens that had no winter drawing and so stood green on white ground
# all winter: they get their summer drawing with snow lying on the tops of
# their foliage (soft drifts where the painter recorded which way each clump
# faces, else along each clump's upper edge). name -> foliage materials.
EVERGREEN_SNOW: dict[str, tuple[str, ...]] = {
    **{f"tree_lodgepole_{v}": ("needle",) for v in ("a", "b", "c", "d", "e", "sapling_1", "sapling_2")},
    **{f"tree_sugar_pine_{v}": ("needle",) for v in "ab"},
    **{f"tree_sequoia_giant_{v}": ("needle",) for v in "abc"},
    **{f"tree_whitebark_{v}": ("whitebark_needle",) for v in "bc"},
    **{f"plant_greenleaf_manzanita_{v}": ("manz_green",) for v in "ab"},
    "plant_whiteleaf_manzanita": ("manz_white",),
    **{f"plant_huckleberry_oak_{v}": ("hucko_leaf",) for v in "ab"},
    "plant_chinquapin": ("chinq_leaf",),
    "plant_whitethorn": ("thorn_leaf",),
    "plant_sagebrush": ("sage_leaf",),
    **{f"plant_pinemat_{v}": ("leaf", "leaf2") for v in "ab"},
    **{f"plant_mountain_misery_{v}": ("leaf", "leaf2") for v in "ab"},
}
SNOW_RAMP = ["7c8ea6", "9aaec4", "bccbdb", "dbe5ee", "f2f6f8"]


def snow_on(art, mats: tuple[str, ...], seed: int, amount: float = 0.6) -> None:
    """Lays winter snow on the tops of [param art]'s foliage."""
    if "snow" not in art.names:
        art.names.append("snow")
        art.ramps.append(np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in SNOW_RAMP], dtype=np.uint8))
        art.dither["snow"] = 0.32
    ids = [art.m(m) for m in mats if m in art.names]
    fol = np.isin(art.mat, ids)
    if not fol.any():
        raise ValueError("no foliage %s in %s" % (mats, art.names))
    if (art.up[fol] < -0.18).any():
        from conifers import snow_cover
        snow_cover(art, seed, amount, mats)
        return
    from kit import value_noise
    # the pixel above is open air: a crust along each clump's upper edge,
    # a little deeper here and there
    above = np.roll(fol, S, axis=0)
    above[0] = False
    edge = fol & ~above
    noise = value_noise(art.w, art.h, 2.0, seed + 3)
    deep = fol & np.roll(edge, S, axis=0) & (noise > 0.4)
    deeper = fol & np.roll(deep, S, axis=0) & (noise > 0.65)
    patch = deeper
    art.put(edge | deep | patch, "snow", np.clip(art.val + 0.3, 0.45, 1.0))


def _with_snow(painter, mats: tuple[str, ...], seed: int):
    def paint(w: int, h: int, s: str):
        if s != "winter":
            return painter(w, h, s)
        art = painter(w, h, "summer")
        snow_on(art, mats, seed)
        return art
    return paint


for _name, _mats in EVERGREEN_SNOW.items():
    _folder, _painter, _base, _extra = SPECIES[_name]
    if "winter" not in _extra:
        SPECIES[_name] = (_folder, _with_snow(_painter, _mats, sum(map(ord, _name))), _base, _extra + ("winter",))

# the homestead's acorn oaks: one sheet, spring | summer | fall | winter
OAK_SHEET = A + "tree_oak_seasons.png"
OAK_SHEET_TREE = "c"


def files() -> list[tuple[str, str, str]]:
    """Every (sprite name, season, path) this paints."""
    out = []
    for name, (folder, _p, base, extra) in SPECIES.items():
        out.append((name, base, folder + name + ".png"))
        for s in extra:
            if "/" in name:
                out.append((name, s, folder + os.path.dirname(name) + "/seasons/" + f"{os.path.basename(name)}_{s}.png"))
            else:
                out.append((name, s, A + "seasons/" + f"{name}_{s}.png"))
    return out


def target(name: str) -> str:
    folder = SPECIES[name][0]
    return os.path.join(ROOT, folder + name + ".png")


def size_of(name: str) -> tuple[int, int]:
    if name in SIZES:
        return SIZES[name]
    return Image.open(target(name)).size


def render(name: str, season: str | None = None) -> np.ndarray:
    folder, painter, base, _extra = SPECIES[name]
    w, h = size_of(name)
    lift = LIFT.get(name, 0)
    tall = int(round(h // 2 * STAND.get(name, 1.0))) - lift
    img = painter(w // 2, tall, season or base).render()
    return np.pad(img, (((h // 2 - tall - lift) * S, lift * S), (0, 0), (0, 0)))


def oak_sheet() -> np.ndarray:
    w, h = size_of("tree_black_oak_" + OAK_SHEET_TREE)
    frames = [B.black_oak(w // 2, h // 2, OAK_SHEET_TREE, s).render() for s in B.SEASONS]
    return np.concatenate(frames, axis=1)


def main() -> None:
    args = sys.argv[1:]
    if args[:1] == ["--list"]:
        for name, season, path in files():
            print(f"{name:26s} {season:7s} {path}")
        print("tree_oak_seasons          (sheet)  " + OAK_SHEET)
        return
    out_dir = None
    if args[:1] == ["--out"]:
        out_dir = args[1]
        args = args[2:]
        os.makedirs(out_dir, exist_ok=True)
    if out_dir is None:
        sys.exit("The game's trees now come from tools/blender/plants/bake.py. Use --out DIR to paint these elsewhere.")
    names = set(args)
    n = 0
    for name, season, path in files():
        if names and name not in names:
            continue
        img = render(name, season)
        dest = os.path.join(out_dir, os.path.basename(path)) if out_dir else os.path.join(ROOT, path)
        Image.fromarray(img, "RGBA").save(dest, optimize=True)
        n += 1
    if not names or "tree_oak_seasons" in names:
        dest = os.path.join(out_dir, "tree_oak_seasons.png") if out_dir else os.path.join(ROOT, OAK_SHEET)
        Image.fromarray(oak_sheet(), "RGBA").save(dest, optimize=True)
        n += 1
    print("painted", n, "sprites")


if __name__ == "__main__":
    main()
