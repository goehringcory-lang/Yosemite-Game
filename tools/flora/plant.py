#!/usr/bin/env python3
"""Plants each area's understory: the shrubs, ground covers and wildflowers
that grow at its height and on its ground, the broadleaves along its water,
and the lone trees of its granite. Writes scenes/regions/dressing/flora/
<area>.tscn, which Region lays over the area's scene (so a rebuild of the
scene never loses it, and this never touches the scene).

    godot --headless --path . res://tools/art32/ground32/dump.tscn -- /tmp/dump
    python3 tools/flora/plant.py /tmp/dump            # every area
    python3 tools/flora/plant.py /tmp/dump may_lake   # just these
    python3 tools/flora/plant.py /tmp/dump --report   # only count

Where a thing may stand is in RECIPES below: the feet it grows between, the
ground it grows on (the area's terrain grid), and what it wants near it
(water, rock, shade, open sky). Plants stand in drifts, as they seed.
Nothing is planted on a trail, road, building or water, on anything
already standing, or by a marker or a story's props; the added trees (they
have trunks to walk round) keep further off the trails still. Everything is
picked by hashing the place, so the same run gives the same file.
"""
from __future__ import annotations

import json
import math
import os
import re
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from retree import (ALPINE, BRIDGE, BUILT, CAMP, CLIFF, CREEK, FALLS, FIR, FOOTHILL, FOREST, GRANITE, LAKE, LAWN,  # noqa: E402
                    MEADOW, PARKING, PAVED, RIVER, ROAD, ROOT, SAND, SCREE, SCRUB, SNOW, SUBALPINE, TALUS, TILE, TRAIL,
                    WET_MEADOW, Ground, h01)

A = "res://assets/sprites/ahwahnee/"
OUT_DIR = "scenes/regions/dressing/flora"
WATER = (RIVER, LAKE, CREEK)
WOODS = (FOREST, FIR, SUBALPINE)
NO_GO = (ROAD, PARKING, BRIDGE, TRAIL, PAVED, BUILT, RIVER, LAKE, CREEK, FALLS, CLIFF, LAWN, CAMP)
WAYS = (ROAD, PARKING, BRIDGE, TRAIL, PAVED, BUILT, CAMP, LAWN)
VALLEY_FT = 4000
# the most of one recipe in one area: plants, and trees
PLANT_CAP = 48
TREE_CAP = 22

# A recipe: what (the drawings), ft (lowest, highest), on (ground kinds), per
# (drifts per 100 tiles of ground that suits it), n (plants in a drift), r
# (the drift's radius, pixels), cap (the most of it in one area), and what it wants: water / rock / wet (meadow)
# / shade (trees) each as (least, most) nearness 0..1; only (these areas);
# no_valley (not on the Valley floor); tree (it has a trunk: collision, and
# kept off the trails); gap (pixels kept clear of its own kind).
RECIPES = [
    # ---- trees
    dict(what=["tree_alder_a", "tree_alder_b", "tree_cottonwood_a", "tree_cottonwood_b", "tree_willow_a", "tree_willow_b", "tree_alder_a"],
         ft=(0, 5500), on=(FOREST, MEADOW, WET_MEADOW, SAND, FOOTHILL), per=9, n=(1, 2), r=40, water=(0.6, 1), tree=True, gap=70),
    dict(what=["tree_maple_a", "tree_maple_b", "tree_live_oak_a", "tree_live_oak_b"], ft=(3500, 5500), on=(FOREST, TALUS), per=1.6,
         n=(1, 1), r=0, rock=(0.7, 1), tree=True, gap=110),
    dict(what=["tree_aspen_a", "tree_aspen_b", "tree_aspen_c"], ft=(6000, 9000), on=(FIR, SUBALPINE, MEADOW), per=1.2, n=(5, 8), r=70,
         wetwater=(0.6, 1), tree=True, gap=30,
         only=("bridalveil_creek", "white_wolf", "yosemite_creek", "merced_lake", "glen_aulin", "crane_flat", "ostrander_lake")),
    dict(what=["tree_juniper_a", "tree_juniper_b", "tree_jeffrey_c", "tree_juniper_a"], ft=(6500, 9500), on=(FIR, SUBALPINE, SCRUB, SAND, GRANITE),
         per=0.9, n=(1, 1), r=0, rock=(0.75, 1), shade=(0, 0.3), tree=True, gap=150),
    dict(what=["tree_whitebark_c", "tree_whitebark"], ft=(9600, 12000), on=(ALPINE, SUBALPINE, SCREE), per=0.8, n=(1, 2), r=50, rock=(0.5, 1),
         shade=(0, 0.3), tree=True, gap=90),
    # ---- shrubs of the lower slopes
    dict(what=["plant_whiteleaf_manzanita", "plant_bush_lupine", "plant_whiteleaf_manzanita"], ft=(0, 4000), on=(SCRUB, FOOTHILL), per=5, n=(1, 3), r=60, gap=50),
    dict(what=["plant_whiteleaf_manzanita"], ft=(3500, 5500), on=(FOREST, TALUS), per=1.2, n=(1, 2), r=50, rock=(0.5, 1), gap=60),
    dict(what=["plant_poppy"], ft=(0, 4000), on=(FOOTHILL, SCRUB), per=5, n=(4, 8), r=60, shade=(0, 0.5), gap=18),
    dict(what=["plant_deerbrush"], ft=(3000, 6500), on=(FOREST, SCRUB), per=1.6, n=(1, 3), r=70, water=(0, 0.3), gap=60),
    dict(what=["plant_azalea_a", "plant_azalea_b"], ft=(3500, 7000), on=(FOREST, MEADOW, SAND), per=5, n=(2, 4), r=56, wetwater=(0.6, 1), gap=44),
    dict(what=["plant_mountain_misery_a", "plant_mountain_misery_b"], ft=(3000, 6500), on=(FOREST,), per=6, n=(3, 6), r=64, water=(0, 0.4),
         gap=40, cap=120,
         only=("wawona", "crane_flat", "big_oak_flat_junction", "mariposa_grove", "merced_grove", "tuolumne_grove", "hetch_hetchy")),
    dict(what=["plant_fern_a", "plant_fern_b", "plant_bracken"], ft=(3500, 7500), on=(FOREST, FIR), per=2.4, n=(2, 4), r=56, shade=(0.3, 1), gap=44),
    # ---- shrubs of the fir belt and the granite
    dict(what=["plant_greenleaf_manzanita_a", "plant_greenleaf_manzanita_b"], ft=(5000, 9000), on=(SCRUB, FIR, SUBALPINE, SAND), per=2.6, n=(1, 3),
         r=60, rock=(0.3, 1), gap=52),
    dict(what=["plant_greenleaf_manzanita_a", "plant_greenleaf_manzanita_b", "plant_whitethorn"], ft=(5000, 8800), on=(SCRUB,), per=6, n=(2, 4), r=60, gap=50),
    dict(what=["plant_chinquapin"], ft=(6000, 8400), on=(FIR, SUBALPINE), per=1.8, n=(1, 3), r=56, rock=(0, 0.6), shade=(0.2, 1), gap=52),
    dict(what=["plant_whitethorn"], ft=(5500, 8400), on=(FIR, SUBALPINE), per=1.4, n=(1, 3), r=60, shade=(0, 0.6), water=(0, 0.3), gap=52),
    dict(what=["plant_huckleberry_oak_a", "plant_huckleberry_oak_b"], ft=(5500, 9800), on=(FIR, SUBALPINE, SCRUB, SAND, TALUS, GRANITE), per=4,
         n=(2, 4), r=64, rock=(0.6, 1), gap=54),
    dict(what=["plant_pinemat_a", "plant_pinemat_b"], ft=(6500, 10000), on=(FIR, SUBALPINE, GRANITE, SAND), per=3.4, n=(2, 4), r=56, rock=(0.45, 1), gap=44),
    dict(what=["plant_mountain_pride"], ft=(5500, 10500), on=(GRANITE, TALUS), per=3, n=(1, 3), r=40, gap=36),
    # ---- forest floor
    dict(what=["plant_snow_plant"], ft=(4000, 8800), on=(FOREST, FIR), per=1.2, n=(1, 3), r=30, shade=(0.5, 1), gap=22),
    dict(what=["plant_lupine"], ft=(4000, 9500), on=(FOREST, FIR, SUBALPINE), per=1.0, n=(3, 5), r=50, shade=(0, 0.7), gap=26),
    dict(what=["plant_mules_ears"], ft=(5500, 8600), on=(FIR, SCRUB, MEADOW, SUBALPINE), per=1.3, n=(4, 7), r=64, water=(0, 0.2), shade=(0, 0.5), gap=34),
    dict(what=["plant_fireweed"], ft=(5000, 9600), on=(FIR, SUBALPINE), per=0.5, n=(3, 5), r=44, shade=(0, 0.6), gap=22),
    dict(what=["plant_columbine", "plant_leopard_lily"], ft=(4000, 7600), on=(FOREST, FIR, MEADOW, SAND), per=3.5, n=(2, 3), r=36, water=(0.6, 1), gap=24),
    dict(what=["plant_columbine"], ft=(7600, 9600), on=(SUBALPINE, MEADOW), per=2.5, n=(2, 3), r=36, water=(0.6, 1), gap=24),
    # ---- meadows
    dict(what=["plant_milkweed"], ft=(3500, 5000), on=(MEADOW,), per=3, n=(2, 4), r=48, gap=28),
    dict(what=["plant_goldenrod", "plant_aster"], ft=(3500, 8600), on=(MEADOW,), per=4, n=(3, 5), r=50, gap=24),
    dict(what=["plant_cow_parsnip"], ft=(3500, 9000), on=(MEADOW, WET_MEADOW, FOREST), per=3, n=(2, 3), r=40, wetwater=(0.6, 1), gap=36),
    dict(what=["plant_shooting_star"], ft=(3500, 10500), on=(WET_MEADOW, MEADOW), per=4, n=(3, 5), r=52, wetwater=(0.6, 1), gap=28),
    dict(what=["plant_camas"], ft=(3500, 7000), on=(MEADOW, WET_MEADOW), per=7, n=(6, 10), r=70, gap=18,
         only=("wawona", "crane_flat", "hetch_hetchy", "big_oak_flat_junction")),
    dict(what=["plant_monkeyflower"], ft=(0, 10000), on=(FOREST, FIR, SUBALPINE, MEADOW, WET_MEADOW, SAND, FOOTHILL, ALPINE), per=5, n=(2, 4), r=30,
         water=(0.6, 1), gap=22),
    dict(what=["plant_sedge"], ft=(3500, 11500), on=(WET_MEADOW, MEADOW, SUBALPINE, ALPINE, SAND), per=7, n=(3, 5), r=40, water=(0.6, 1), gap=22),
    dict(what=["plant_sedge"], ft=(3500, 11500), on=(WET_MEADOW,), per=10, n=(3, 5), r=44, gap=22),
    # ---- the high country
    dict(what=["plant_willow_low_a", "plant_willow_low_b"], ft=(7000, 11000), on=(SUBALPINE, MEADOW, WET_MEADOW, ALPINE, FIR), per=6, n=(2, 4), r=48,
         water=(0.6, 1), gap=40),
    dict(what=["plant_cornlily"], ft=(6000, 10000), on=(WET_MEADOW, MEADOW), per=3, n=(4, 7), r=56, gap=30),
    dict(what=["plant_elephant_heads"], ft=(7000, 10500), on=(WET_MEADOW, MEADOW), per=3, n=(2, 4), r=48, wetwater=(0.6, 1), gap=28),
    dict(what=["plant_aster", "plant_paintbrush"], ft=(8000, 10800), on=(MEADOW, SUBALPINE, ALPINE), per=2.2, n=(3, 5), r=50, wet=(0.4, 1), gap=24),
    dict(what=["plant_bilberry"], ft=(8000, 11000), on=(MEADOW, WET_MEADOW, ALPINE), per=5, n=(4, 8), r=64, gap=30),
    dict(what=["plant_red_heather"], ft=(8500, 11000), on=(SUBALPINE, ALPINE, GRANITE), per=6, n=(3, 5), r=48, wetwater=(0.6, 1), gap=30),
    dict(what=["plant_lupine_high"], ft=(8000, 10600), on=(SUBALPINE, SAND), per=1.6, n=(3, 5), r=56, shade=(0, 0.5), water=(0, 0.3), gap=32),
    dict(what=["plant_sagebrush"], ft=(8500, 10600), on=(SUBALPINE, MEADOW, ALPINE), per=0.8, n=(2, 4), r=60, shade=(0, 0.3), water=(0, 0.2), gap=40,
         only=("tuolumne_meadows", "tioga_pass", "mono_pass", "gaylor_lakes", "lyell_canyon", "upper_long_meadow")),
    dict(what=["plant_cushion_a", "plant_cushion_b"], ft=(9800, 12500), on=(ALPINE, SCREE, GRANITE), per=6, n=(2, 4), r=44, gap=26),
    dict(what=["plant_alpine_gold"], ft=(10000, 12500), on=(ALPINE, SCREE, TALUS), per=0.8, n=(2, 3), r=36, gap=22),
]

_sizes: dict[str, tuple[int, int]] = {}


def size_of(name: str) -> tuple[int, int]:
    if name not in _sizes:
        _sizes[name] = Image.open(os.path.join(ROOT, "assets/sprites", art_path(name))).size
    return _sizes[name]


def art_path(name: str) -> str:
    """The picture's path under assets/sprites/: shared flora lives in
    ahwahnee/, a name with a folder ("lyell/krummholz_0") is its own."""
    return name + ".png" if "/" in name else "ahwahnee/" + name + ".png"


def krummholz_row(region: str) -> int:
    """The tile row from which an area's whitebark grows as krummholz,
    low wind-shorn mats, not upright trees (flora_zones.json
    "krummholz_row"; -1 for none). Upright whitebark stops a little above
    10,000 ft on the Sierra crest; above that it hugs the ground."""
    zones = json.load(open(os.path.join(ROOT, "data/park/flora_zones.json")))
    return int(zones["regions"].get(region, {}).get("krummholz_row", -1))


def elevations() -> tuple[dict[str, int], dict[str, int]]:
    src = open(os.path.join(ROOT, "scripts/world/climate.gd")).read()
    a = src[src.index("const ELEVATION"):src.index("const HUB_ELEVATION")]
    b = src[src.index("const HUB_ELEVATION"):src.index("const VALLEY_FT")]
    pat = re.compile(r'"([a-z0-9_]+)": (\d+)')
    return {k: int(v) for k, v in pat.findall(a)}, {k: int(v) for k, v in pat.findall(b)}


def overlay_points(region: str) -> list[tuple[float, float]]:
    """Where the story, the doors and the hand-placed dressing put things."""
    pts = []
    for d in ("scenes/story", "scenes/story/content", "scenes/story/doors", "scenes/story/dressing"):
        p = os.path.join(ROOT, d, region + ".tscn")
        if os.path.exists(p):
            for m in re.finditer(r'\nposition = Vector2\(([-\d.e]+), ([-\d.e]+)\)', open(p).read()):
                pts.append((float(m.group(1)), float(m.group(2))))
    return pts


def data_points(region: str) -> list[tuple[float, float]]:
    """Places the park's data files name in this area (finds, vistas, rock
    notes...): anything with this region's id beside an x and a y."""
    pts = []
    base = os.path.join(ROOT, "data/park")
    for f in os.listdir(base):
        if not f.endswith(".json"):
            continue
        try:
            data = json.load(open(os.path.join(base, f)))
        except ValueError:
            continue

        def walk(o):
            if isinstance(o, dict):
                if region in o.values() and "x" in o and "y" in o and isinstance(o["x"], (int, float)):
                    pts.append((float(o["x"]), float(o["y"])))
                if region in o.values() and isinstance(o.get("pos"), list) and len(o["pos"]) == 2:
                    pts.append((float(o["pos"][0]), float(o["pos"][1])))
                for k, v in o.items():
                    if k == region and isinstance(v, (list, dict)):
                        grab(v)
                    walk(v)
            elif isinstance(o, list):
                for v in o:
                    walk(v)

        def grab(o):
            if isinstance(o, dict):
                if "x" in o and "y" in o and isinstance(o["x"], (int, float)):
                    pts.append((float(o["x"]), float(o["y"])))
                for v in o.values():
                    grab(v)
            elif isinstance(o, list):
                if len(o) == 2 and all(isinstance(v, (int, float)) for v in o):
                    pts.append((float(o[0]), float(o[1])))
                for v in o:
                    grab(v)
        walk(data)
    return pts


class Area:
    def __init__(self, region: str, dump: dict, feet: int, valley_floor: bool) -> None:
        self.region, self.feet, self.valley_floor = region, feet, valley_floor
        self.g = Ground(dump)
        self.W, self.H = self.g.w * TILE, self.g.h * TILE
        # an 8px grid of what is taken
        self.cw, self.ch = self.W // 8, self.H // 8
        self.taken = np.zeros((self.ch, self.cw), bool)
        self.way = np.kron(np.isin(self.g.k, WAYS), np.ones((4, 4), bool))
        self.trees: list[tuple[float, float]] = []
        for s in dump["sprites"]:
            base = os.path.basename(s["tex"])
            if s["z"] < 0 or "wall" in base or "ground" in base.lower() or not s["visible"] or s["parent"] in ("GroundDetail",):
                continue
            try:
                w, h = Image.open(os.path.join(ROOT, s["tex"].replace("res://", ""))).size
            except OSError:
                continue
            if s["region"]:
                w, h = s["region"][2], s["region"][3]
            w, h = w * abs(s["sx"]) / max(1, s["hf"]), h * abs(s["sy"]) / max(1, s["vf"])
            cx = s["x"] + s["ox"] + (0 if s["centered"] else w / 2)
            bottom = s["y"] + s["oy"] + (h / 2 if s["centered"] else h)
            if base.startswith("tree_") and "fallen" not in base:
                self.trees.append((cx, bottom - 8))
                self.block(cx - 14, bottom - 26, cx + 14, bottom + 2)
            elif base.startswith(("plant_", "garden_", "wild_")):
                self.block(cx - w * 0.3, bottom - 14, cx + w * 0.3, bottom)
            elif w * h > 400000:
                continue  # a backdrop painting
            elif w * h <= 48 * 48:
                # a sign or a post: something you walk up to; a plant much
                # below it would be drawn over it (tests/hidden_spots_test)
                self.block(cx - w / 2 - 14, bottom - h - 6, cx + w / 2 + 14, bottom + 56)
            else:
                self.block(cx - w / 2 - 10, bottom - h - 6, cx + w / 2 + 10, bottom + 14)
        for x, y in list(dump["markers"].values()) + overlay_points(region) + data_points(region):
            self.block(x - 44, y - 44, x + 44, y + 80)  # tall plants below would draw over it
        # the edges: other areas are laid alongside, and people arrive there
        e = 5
        self.taken[:e, :] = self.taken[-e:, :] = True
        self.taken[:, :e] = self.taken[:, -e:] = True
        self.tree_grid = np.zeros((self.g.h, self.g.w), np.float32)
        for x, y in self.trees:
            cx, cy = int(x // TILE), int(y // TILE)
            if 0 <= cx < self.g.w and 0 <= cy < self.g.h:
                self.tree_grid[cy, cx] += 1
        p = np.pad(self.tree_grid, 1)
        near = sum(p[1 + dy:1 + dy + self.g.h, 1 + dx:1 + dx + self.g.w] for dy in (-1, 0, 1) for dx in (-1, 0, 1))
        self.shade_grid = np.clip(near / 2.0, 0, 1)
        self.placed: list[tuple[float, float, str, float]] = []

    def block(self, x0: float, y0: float, x1: float, y1: float) -> None:
        a, b = max(0, int(x0 // 8)), max(0, int(y0 // 8))
        c, d = min(self.cw, int(x1 // 8) + 1), min(self.ch, int(y1 // 8) + 1)
        if c > a and d > b:
            self.taken[b:d, a:c] = True

    def shade(self, x: float, y: float) -> float:
        return float(self.shade_grid[min(max(int(y // TILE), 0), self.g.h - 1), min(max(int(x // TILE), 0), self.g.w - 1)])

    def suits(self, rc: dict, x: float, y: float) -> bool:
        g = self.g
        if g.kind(x, y) not in rc["on"]:
            return False
        feats = {
            "water": g.near(WATER, x, y, 2), "rock": g.near((GRANITE, CLIFF, TALUS, SCREE), x, y, 2),
            "wet": g.near((MEADOW, WET_MEADOW), x, y, 2), "shade": self.shade(x, y),
        }
        feats["wetwater"] = max(feats["water"], g.near((WET_MEADOW,), x, y, 2), 0.75 * feats["wet"] if rc.get("tree") else 0)
        for k, v in feats.items():
            if k in rc and not (rc[k][0] <= v <= rc[k][1]):
                return False
        return True

    def free(self, x: float, y: float, half: float, tree: bool) -> bool:
        if not (16 <= x < self.W - 16 and 16 <= y < self.H - 16):
            return False
        a, b = int((x - half) // 8), int((y - 10) // 8)
        c, d = int((x + half) // 8) + 1, int(y // 8) + 1
        if a < 0 or b < 0 or c > self.cw or d > self.ch or self.taken[b:d, a:c].any():
            return False
        if self.g.kind(x - half, y) in NO_GO or self.g.kind(x + half, y) in NO_GO or self.g.kind(x, y - 8) in NO_GO \
                or self.g.kind(x, y + 6) in NO_GO:  # the road painter draws a few px past its tiles
            return False
        if tree:
            # a trunk: two tiles clear of anywhere people walk
            a, b = max(0, int((x - 64) // 8)), max(0, int((y - 64) // 8))
            c, d = min(self.cw, int((x + 64) // 8) + 1), min(self.ch, int((y + 64) // 8) + 1)
            if self.way[b:d, a:c].any():
                return False
        return True


def plant(region: str, dump: dict, feet: int, valley_floor: bool) -> list[tuple[float, float, str, bool]]:
    area = Area(region, dump, feet, valley_floor)
    g = area.g
    out: list[tuple[float, float, str, bool]] = []
    kz = krummholz_row(region)
    for ri, rc in enumerate(RECIPES):
        if not (rc["ft"][0] <= feet < rc["ft"][1]):
            continue
        if "only" in rc and region not in rc["only"]:
            continue
        if rc.get("no_valley") and valley_floor:
            continue
        cells = [(cx, cy) for cy in range(g.h) for cx in range(g.w)
                 if g.k[cy, cx] in rc["on"] and area.suits(rc, cx * TILE + 16, cy * TILE + 16)]
        if not cells:
            continue
        drifts = int(round(rc["per"] * len(cells) / 100.0 + h01(region, ri, "round") * 0.6))
        cells.sort(key=lambda c: h01(region, ri, c[0], c[1]))
        tree = bool(rc.get("tree"))
        mine: list[tuple[float, float]] = []
        budget = rc.get("cap", TREE_CAP if tree else PLANT_CAP)
        made = 0
        for di, (cx, cy) in enumerate(cells):
            if made >= drifts or di >= drifts * 3 or len(mine) >= budget:
                break
            n = rc["n"][0] + int(h01(region, ri, di, "n") * (rc["n"][1] - rc["n"][0] + 1))
            what = rc["what"][int(h01(region, ri, di, "what") * len(rc["what"]))]
            got = 0
            for k in range(n * 3):
                if got >= n or len(mine) >= budget:
                    break
                ang = h01(region, ri, di, k, "a") * 6.283
                rad = rc["r"] * math.sqrt(h01(region, ri, di, k, "r"))
                x = round(cx * TILE + 16 + math.cos(ang) * rad + (h01(region, ri, di, k, "jx") - 0.5) * 20)
                y = round(cy * TILE + 16 + math.sin(ang) * rad * 0.7 + (h01(region, ri, di, k, "jy") - 0.5) * 20)
                name = what
                if len(rc["what"]) > 1 and h01(region, ri, di, k, "mix") < 0.3:
                    name = rc["what"][int(h01(region, ri, di, k, "w3") * len(rc["what"]))]
                w, _h = size_of(name)
                half = 8 if tree else w * 0.3
                if not area.suits(rc, x, y) or not area.free(x, y, half, tree):
                    continue
                if any((x - px) ** 2 + ((y - py) * 1.6) ** 2 < rc["gap"] ** 2 for px, py in mine):
                    continue
                if any((x - px) ** 2 + ((y - py) * 1.8) ** 2 < pg ** 2 for px, py, _n, pg in area.placed):
                    continue
                mine.append((x, y))
                area.placed.append((x, y, name, 34 if tree else min(22, w * 0.3)))
                if kz >= 0 and name.startswith("tree_whitebark") and y >= kz * TILE:
                    # above the treeline: a krummholz mat, walked round, not a tree
                    out.append((x, y, "lyell/krummholz_%d" % int(h01(region, "kz", x, y) * 3), False))
                else:
                    out.append((x, y, name, tree))
                got += 1
                if tree:
                    area.block(x - 14, y - 22, x + 14, y + 4)
            if got:
                made += 1
    return out


def write(region: str, items: list[tuple[float, float, str, bool]]) -> None:
    path = os.path.join(ROOT, OUT_DIR, region + ".tscn")
    if not items:
        if os.path.exists(path):
            os.remove(path)
        return
    names = sorted({n for _x, _y, n, _t in items})
    lines = ["[gd_scene format=3]", ""]
    for n in names:
        lines.append('[ext_resource type="Texture2D" path="res://assets/sprites/%s" id="%s"]' % (art_path(n), n.replace("/", "_")))
    lines += ["", '[sub_resource type="RectangleShape2D" id="trunk"]', "size = Vector2(12, 8)", "",
              '[node name="Flora" type="Node2D"]', "y_sort_enabled = true", ""]
    for i, (x, y, n, tree) in enumerate(sorted(items, key=lambda t: (t[1], t[0]))):
        w, h = size_of(n)
        # the foot of a tree or shrub is 8 pixels up its picture, of a herb 4
        foot = 8 if n.startswith("tree_") else 6
        label = "".join(p.capitalize() for p in n.split("/")[-1].split("_")) + str(i)
        flip = h01(region, "flip", x, y) < 0.5 and not n.startswith("tree_")
        if tree:
            lines += ['[node name="%s" type="StaticBody2D" parent="."]' % label, "position = Vector2(%d, %d)" % (x, y),
                      "collision_mask = 0", "", '[node name="Sprite" type="Sprite2D" parent="%s"]' % label,
                      'texture = ExtResource("%s")' % n, "offset = Vector2(0, %g)" % -(h / 2 - foot), "",
                      '[node name="Collision" type="CollisionShape2D" parent="%s"]' % label, "position = Vector2(0, -4)",
                      'shape = SubResource("trunk")', ""]
        else:
            lines += ['[node name="%s" type="Sprite2D" parent="."]' % label, "position = Vector2(%d, %d)" % (x, y),
                      'texture = ExtResource("%s")' % n.replace("/", "_"), "offset = Vector2(0, %g)" % -(h / 2 - foot)]
            if flip:
                lines.append("flip_h = true")
            lines.append("")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "w").write("\n".join(lines))


def main() -> None:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    report = "--report" in sys.argv
    dump_dir = args[0]
    elev, hub_elev = elevations()
    regions = args[1:] or sorted(f[:-5] for f in os.listdir(dump_dir) if f.endswith(".json"))
    total = 0
    for r in regions:
        dump = json.load(open(os.path.join(dump_dir, r + ".json")))
        scene = open(os.path.join(ROOT, "scenes/regions", r + ".tscn")).read()
        hub = re.search(r'hub_id = "([^"]+)"', scene)
        hub_id = hub.group(1) if hub else ""
        feet = elev.get(r, hub_elev.get(hub_id, VALLEY_FT))
        valley_floor = r not in elev and hub_id not in hub_elev
        items = plant(r, dump, feet, valley_floor)
        total += len(items)
        counts: dict[str, int] = {}
        for _x, _y, n, _t in items:
            k = re.sub(r"_[abc]$", "", n.replace("plant_", "").replace("tree_", "T:"))
            counts[k] = counts.get(k, 0) + 1
        print("%-24s %5d ft %4d  %s" % (r, feet, len(items), " ".join("%s:%d" % kv for kv in sorted(counts.items(), key=lambda kv: -kv[1]))))
        if not report:
            write(r, items)
    print("planted", total)


if __name__ == "__main__":
    main()
