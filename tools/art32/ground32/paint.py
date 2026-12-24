#!/usr/bin/env python3
"""Paints the ground of the park's hand-made outdoor areas again, for the
32px game, from the terrain grid that decides where the player can walk (so
collision and foraging are unchanged).

The 16px builders paint each area's ground and the 32px pass upgrades it,
which left blotchy camouflage, glyph-like dither marks, muddy roads and
salt-and-pepper lots. This paints the ground at the game's own grain (one art
pixel is one game pixel, nothing painted small and doubled), in calm pools of
flat tone with the texture in small hand-shaped motifs rather than noise:

- Valley meadow as tufts of blades with seed heads and a few lupine, yarrow,
  buttercup and shooting stars; ponderosa and cedar needle duff with cones and
  twigs; mown lawn in soft patches with clover; oak litter and grass cured gold in
  the foothills; red fir duff, cones and granite grit at Glacier Point;
  chaparral soil with manzanita leaves; grass leaning over every edge.
- Asphalt roads with a double yellow line, worn white fog lines and gravel
  shoulders, run on over the water at a bridge between two low granite
  parapets; lots striped round the cars parked in them, with oil stains;
  concrete walks with saw-cut joints and granite curbs; cut stone on the
  Ahwahnee's terraces and a cobble curb round its entrance circle.
- The Merced deepening from a cobbled bed in the shallows to blue-green pools,
  with current streaks, sun glints and a broken foam line, wet dark banks,
  and sand bars with ripples and pebbles; Mirror Lake still and green.
- Creeks and trails traced as lines (creeks.py, trails.py), unbroken from one
  edge of the map to the other.
- The Valley's bike paths (data/park/bike_paths.json, tools/bikes) in sun-faded
  asphalt with a worn dashed line, along their own smooth lines.
- Granite slabs peeling in sheets with cracks and lichen, Half Dome shaped as
  the dome it is (dome.py); talus as lit blocks.
- No tile steps: grass, duff, sand and walkable rock are rounded off before
  their borders are warped, grass thins out in tufts over the ground beyond
  it, and lake and river shores wander a few pixels (see _shore_mask).
- A shadow under every tree, building, rock, car and bench, cast down and to
  the right (the light is from the upper left), on the ground's own ramps.
- Crisp edges (finish.py): a lit lip on turf where it stands over bare
  ground, a dark foot under it and a shadow cast onto the dirt below.

    godot --headless --path . res://tools/art32/ground32/dump.tscn -- DUMP_DIR
    python3 tools/art32/ground32/paint.py DUMP_DIR [region ids]
    python3 tools/art32/ground32/paint.py --out DIR DUMP_DIR [ids]   # write elsewhere, to look first

Then `godot --headless --path . --import`. Needs Pillow and numpy.
"""
from __future__ import annotations

import json
import os
import sys
import time

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "bikes"))

import creeks as CR  # noqa: E402
import field as F  # noqa: E402
import finish as FIN  # noqa: E402
import granite  # noqa: E402
import lines as BL  # noqa: E402
import talus  # noqa: E402
import roads as RD  # noqa: E402
import shadows  # noqa: E402
import dome  # noqa: E402
import trails as TR  # noqa: E402
from ramps import COLORS, RAMPS  # noqa: E402

(FOREST, MEADOW, WET_MEADOW, FOOTHILL, FIR, SUBALPINE, SCRUB, GRANITE, CLIFF, TALUS, SCREE,
 RIVER, LAKE, CREEK, FALLS, SAND, ROAD, PARKING, BRIDGE, TRAIL, PAVED, CAMP, SNOW, ALPINE,
 LAWN, BUILT) = range(26)
# The tiles of the bike paths, PAVED in the grid, are a kind of their own here
# (their line is painted, not their tiles).
BIKE = 26
WATER_SET = (RIVER, LAKE, CREEK, FALLS)
NO_APRON = ("ostrander_lake",)
PAVE_SET = (PARKING, PAVED, BUILT, BRIDGE)


# Seam crossings each map's roads are bent to meet (see roads.anchor_end):
# {region: [{"side": [sx, sy], "at": game px along the edge, "width": tiles}]}.
_SEAMS_PATH = os.path.join(HERE, "road_seams.json")
_SEAMS = json.load(open(_SEAMS_PATH)) if os.path.exists(_SEAMS_PATH) else {}
ROAD_SEAMS = _SEAMS.get("regions", {})
# and the same for trails and creeks (see trails.meet_seams)
TRAIL_SEAMS = _SEAMS.get("trails", {})
CREEK_SEAMS = _SEAMS.get("creeks", {})
_BIKES = BL.load()
BIKE_AREAS = _BIKES["areas"]
# Half the width of a bike path, its worn rim, the gravel along it, and the
# dashes down its middle: how long, how far from one to the next, how wide.
BIKE_HALF = float(_BIKES["half"])
BIKE_RIM = 2.5
BIKE_GRAVEL = 6
DASH, DASH_EVERY, DASH_HALF = 14.0, 32.0, 1.0
# A piece of sand of this many tiles is a beach; a smaller one by a river is
# part of a sand bar.
BEACH = 24
# How far (in tiles) from the end of the pavement a trail is joined on to it.
ROAD_END_REACH = 2.6
# The share of the trail's half width that is its worn rim.
EDGE_SHARE = TR.EDGE / TR.HALF
# The parapets of a road's bridge: how thick, the tone of each row from the
# lit top down to the foot of its face, and how far they run on past the water.
PARAPET = 8
PARAPET_TONES = np.array([2.0, 6.0, 7.0, 6.0, 5.0, 3.0, 2.0, 1.0], np.float32)
ABUTMENT = 12.0

# Per-area settings: what the forest kind is in that place, and the shapes
# the 16px builders drew over the tile ground.
REGIONS: dict[str, dict] = {
    "lamon_homestead": {"forest": "orchard"},
    "el_portal": {"forest": "oakwood"},
    "hetch_hetchy": {"forest": "oakwood"},
    "curry_village": {"lawn": (26, 28, 53, 23)},
    "the_ahwahnee": {"hotel": True, "flagstone": True},
    # One great rock, from the forest to the summit (dome.py).
    "half_dome": {"dome": True},
    # The roof of the range east of the Tuolumne: red-brown and slate-dark
    # metamorphic rock (Dana, Gibbs, the Gaylor ridge), not granite.
    "gaylor_lakes": {"fell": "hornfels"},
    "mono_pass": {"fell": "hornfels"},
    "tioga_pass": {"fell": "hornfels"},
}

C = {k: F.hexrgb(v) for k, v in COLORS.items()}
RAMP = {k: np.array([F.hexrgb(h) for h in v], np.uint8) for k, v in RAMPS.items()}
MATS = list(RAMPS.keys())
MAT = {m: i for i, m in enumerate(MATS)}


def S(rows, key):
    return F.Stamp(rows, key)


def _mirrored(stamps: list) -> list:
    """The stamps and their mirror images, so a scatter repeats less."""
    out = list(stamps)
    for st in stamps:
        m = F.Stamp(["."], {})
        m.cells = [(-dx, dy, v) for dx, dy, v in st.cells]
        out.append(m)
    return out


TONE = {"3": 3, "2": 2, "1": 1, "0": 0, "d": -1, "D": -2, "E": -3}
# Grass: fans of one-pixel blades, lit at the tips and dark at the root.
TUFTS = _mirrored([
    S(["2.....2", ".1..2..", ".1..1.1", "..1.1.1", "..dd1d.", "..dDDd."], TONE),
    S(["..2....", "..1..2.", "2.1.1..", ".1d.1..", ".dddd..", "..DD..."], TONE),
    S([".2...", ".1..2", "..1.1", "2.1d.", ".ddd.", "..D.."], TONE),
    S(["...2", "..1.", ".1..", "1d.2", "dd1.", ".Dd."], TONE),
    S(["2..2", "1..1", ".11.", "dDDd"], TONE),
    S(["..2.....2", "..1..2..1", "2.1..1.1.", ".11.11.1.", ".dddddddd", "..DDD.DD."], TONE),
    S(["2.2", "1.1", "dDd"], TONE),
])
DARK_BLADES = _mirrored([
    S(["d..", "D..", ".D.", ".DE"], TONE), S(["d...d", ".D.d.", ".DDD."], TONE),
    S(["d", "D", "D"], TONE), S([".d", ".D", "D."], TONE),
])
FINE = _mirrored([S(["1.", ".d"], TONE), S(["11", "dd"], TONE), S([".1", "1d"], TONE),
                  S(["1", "1", "d"], TONE), S(["dd"], TONE), S(["1"], TONE)])
NEEDLES = _mirrored([
    S(["1...", ".1..", "..1.", "...d"], TONE), S(["11..", "..1d"], TONE), S(["111dd"], TONE),
    S(["2.2", ".1.", ".d."], TONE), S(["d...", ".dD.", "...D"], TONE), S(["DDd", "..."], TONE),
    S(["2..", ".1.", ".1.", "..d"], TONE), S(["1", "1", "d", "D"], TONE),
])
STRAW = _mirrored([
    S(["2.", "2.", ".1", ".1", ".d", ".D"], TONE), S(["2..2", ".1.1", ".1.1", "..d."], TONE),
    S(["..2", "..1", ".1.", "1..", "d.."], TONE), S(["2.2.2", "1.1.1", ".1d1.", ".ddd.", "..D.."], TONE),
    S(["111d"], TONE),
])
# Cones lie on their sides or stand: scales lit on top, dark between.
CONE_KEY = {"h": "cone_hi", "c": "cone", "d": "cone_dk"}
CONE = _mirrored([
    S([".hh..", "hcdh.", "cdchd", ".dcdc", "..ddd"], CONE_KEY),
    S([".hhh.", "hdcdc", "cdhdc", ".dcd."], CONE_KEY),
])
FIR_CONE = _mirrored([
    S(["..h..", ".hch.", "hcdcd", ".cdc.", "hcdcd", ".cdc.", "..d.."], CONE_KEY),
    S([".hhhhh.", "hcdcdcd", ".ddddd."], CONE_KEY),
])
TWIG_KEY = {"t": "twig", "T": "twig_hi"}
TWIG = _mirrored([
    S(["T.......", ".TT...T.", "..tTTT..", "......tt"], TWIG_KEY),
    S(["..T.....", "TTtTTTT.", "......tt"], TWIG_KEY),
    S(["T....", ".T...", ".tT..", "..tTT", "...t."], TWIG_KEY),
])
PEB_KEY = {"a": "peb_a", "b": "peb_b", "c": "peb_c", "d": "peb_d", "s": "peb_sh"}
PEBBLE = _mirrored([
    S([".aa.", "aabs", ".ss."], PEB_KEY), S([".dd..", "daabb", "abbbs", ".sss."], PEB_KEY),
    S(["da", "as"], PEB_KEY), S([".ab.", "abbs", ".sss"], PEB_KEY), S(["bs"], PEB_KEY),
    S([".c", "cs"], PEB_KEY),
])
SEED_KEY = {"s": "seed", "k": "seed_dk"}
SEED = _mirrored([
    S(["s", "k", "s", "k", "k"], SEED_KEY), S([".s.", "sks", ".k.", ".k."], SEED_KEY),
    S(["s..", "ks.", ".k.", ".k."], SEED_KEY),
])
# Flowers at their own size: a head of petals on a short stem.
FLOWERS = [
    S([".L.", "LlL", ".L.", "lLl", ".g.", "gg."], {"L": "lupine_hi", "l": "lupine", "g": "manz_leaf2"}),
    S([".yy.y", "yyyyy", ".y.y.", "..g..", "..g.."], {"y": "yarrow", "g": "manz_leaf2"}),
    S([".b.", "bob", ".b.", ".g.", "gg."], {"b": "buttercup", "o": "yellow_dk", "g": "manz_leaf2"}),
    S(["p.p", ".p.", ".q.", ".g.", ".g."], {"p": "shooting", "q": "yellow", "g": "manz_leaf2"}),
    S([".y.", "yoy", ".y.", ".g."], {"y": "yarrow", "o": "buttercup", "g": "manz_leaf2"}),
]
OATS = _mirrored([S(["s.", "sk", ".s", "sk", ".k", ".k"], SEED_KEY), S(["..s", ".sk", "sk.", "k..", "k.."], SEED_KEY)])
LEAF_KEY = {"a": "leaf_oak", "b": "leaf_oak2", "d": "leaf_dk"}
LEAVES = _mirrored([
    S([".aa..", "aabaa", "dabad", ".dd.."], LEAF_KEY), S(["..bb", ".bdb", "bdb.", "d..."], LEAF_KEY),
    S([".a.a", "aada", ".adb", "..d."], LEAF_KEY), S(["bbd", ".dd"], LEAF_KEY), S(["aa.", "bbd"], LEAF_KEY),
])
MANZ_KEY = {"m": "manz_leaf", "n": "manz_leaf2", "k": "twig"}
MANZ = _mirrored([
    S([".mm.", "mmmn", ".nn."], MANZ_KEY), S(["mm...", "mnk..", "..kmm", "...nn"], MANZ_KEY),
    S(["mm", "nn"], MANZ_KEY),
])
LICHEN = _mirrored([
    S([".ll.", "llLl", ".LL."], {"l": "lichen", "L": "lichen_dk"}), S([".o.", "ooo", ".o."], {"o": "lichen_o"}),
    S(["l.l", ".ll", "l.."], {"l": "lichen"}), S(["LL.", ".LL"], {"L": "lichen_dk"}),
])
LIMBS = _mirrored([
    S(["TTTT..........", "ttttTTTTT.....", "....ttttTTTTTT", "..........tttt"], TWIG_KEY),
    S(["t.........", "Tt....t...", ".TTt.Tt...", "...TTTt...", "....ttTTTT", "........tt"], TWIG_KEY),
    S(["TTTTTTTTT.", "tttttttttt", "...t......", "..t......."], TWIG_KEY),
])
WOLF_KEY = {"w": "wolf", "W": "wolf_dk"}
WOLF = _mirrored([S(["w.w", ".wW", "wW."], WOLF_KEY), S([".w..", "wWw.", ".WwW"], WOLF_KEY), S(["ww", "W."], WOLF_KEY)])
# Cobbles lying on the sand: lit on top, a shadow under the low side.
COBBLE = _mirrored([
    S([".ddd..", "ddaaa.", "daaaab", "aabbbs", ".ssss."], PEB_KEY),
    S([".dd...", "daaadd", "aaabaa", ".sbbbs", "..sss."], PEB_KEY),
    S([".aab.", "aabbb", "bbbbs", ".sss."], PEB_KEY),
    S([".da.", "daab", ".sss"], PEB_KEY),
])
CUSH_KEY = {"a": "cush_hi", "b": "cush", "c": "cush_dk", "p": "shooting", "y": "buttercup", "l": "lupine_hi"}
CUSHION = [
    S(["..aab..", ".aabbab", "aabbbbc", "bbbcbcc", ".ccccc."], CUSH_KEY),
    S([".aa.", "abbc", ".cc."], CUSH_KEY),
    S([".p.ap..", "aapbbap", "abbbpbc", ".ccccc."], CUSH_KEY),
    S([".yaay.", "abybbc", "bbbbyc", ".cccc."], CUSH_KEY),
    S([".l.l..", "alaabb", "bblbbc", ".cccc."], CUSH_KEY),
]
CLOVER = _mirrored([S([".c.c.", "ccgcc", ".cgc."], {"c": "clover", "g": "manz_leaf"}),
                    S([".c.", "cgc"], {"c": "clover", "g": "manz_leaf"})])
GLINT = [S([".f.", "fff", ".f."], {"f": "foam_hi"}), S(["ffff.", ".fffff"], {"f": "foam_hi"}),
         S(["ff"], {"f": "foam_hi"})]
STREAK_H = [S(["1111111"], TONE), S(["..1111111111", "111........."], TONE), S(["1111"], TONE),
            S(["ddddd..", "....ddd"], TONE)]
STREAK_V = [S(["1"] * 7, TONE), S(["..1"] * 4 + [".1."] * 3 + ["1.."] * 2, TONE), S(["1"] * 4, TONE),
            S(["d"] * 5 + [".d"] * 3, TONE)]
APPLE = S([".g.", "rRr", "rrr", ".r."], {"r": "lichen_o", "R": "buttercup", "g": "manz_leaf2"})
FOAM = [S([".f.", "fff"], {"f": "foam"}), S(["ff", "f."], {"f": "foam_lo"}), S(["f", "f", "f"], {"f": "foam"})]


# A fog line is rubbed away where the wear noise is under this.
WORN_OFF = 0.2


def _spread(tiles: np.ndarray, r: int) -> np.ndarray:
    """A tile mask grown by [param r] tiles every way."""
    for _ in range(r):
        P = np.pad(tiles, 1)
        tiles = np.zeros_like(tiles)
        for dy in (0, 1, 2):
            for dx in (0, 1, 2):
                tiles |= P[dy:dy + tiles.shape[0], dx:dx + tiles.shape[1]]
    return tiles


def _stepped(tiles: np.ndarray) -> np.ndarray:
    """The tiles near a step or an elbow in the outline of a tile mask: an
    inside corner with an outside corner no more than two tiles from it."""
    P = np.pad(tiles.astype(np.int32), 1)
    four = P[:-1, :-1] + P[:-1, 1:] + P[1:, :-1] + P[1:, 1:]
    step = (four == 3) & _spread(four == 1, 2)
    return _spread(step[:-1, :-1] | step[:-1, 1:] | step[1:, :-1] | step[1:, 1:], 2)


def _line_dist(shape, pts: np.ndarray, reach: float) -> np.ndarray:
    """Each pixel's distance to the line through [param pts], up to [param
    reach] (more than that reads as reach + 1)."""
    across = np.full(shape, 9.0, np.float32)
    TR._stamp(across, pts, np.full(len(pts), reach, np.float32))
    return np.where(across <= 1.0, across * reach, reach + 1.0)




def _without_scraps(mask: np.ndarray, least: int) -> np.ndarray:
    """[param mask] without its pieces (joined at sides or corners) of fewer
    than [param least] pixels: the crumbs left at the ends of a worn stretch."""
    out = mask.copy()
    seen = np.zeros(mask.shape, bool)
    h, w = mask.shape
    for y0, x0 in zip(*np.nonzero(mask)):
        if seen[y0, x0]:
            continue
        seen[y0, x0] = True
        piece = [(y0, x0)]
        i = 0
        while i < len(piece):
            y, x = piece[i]
            i += 1
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    yy, xx = y + dy, x + dx
                    if 0 <= yy < h and 0 <= xx < w and mask[yy, xx] and not seen[yy, xx]:
                        seen[yy, xx] = True
                        piece.append((yy, xx))
        if len(piece) < least:
            for y, x in piece:
                out[y, x] = False
    return out


class Painter:
    def __init__(self, dump: dict):
        self.d = dump
        self.id = dump["id"]
        self.cfg = REGIONS.get(self.id, {})
        # One painted pixel is one game pixel.
        self.T = dump["tile"]
        self.tw = dump["w"]
        self.th = dump["h"]
        self.W = self.tw * self.T
        self.H = self.th * self.T
        self.grid = np.array(dump["kinds"], np.int32).reshape(self.th, self.tw)
        self.seed = sum(ord(c) * (i + 1) for i, c in enumerate(self.id)) * 7919
        # The high country (any subalpine or alpine ground): lodgepole needles
        # on granite sand, short cool turf, borders shaped by snowmelt.
        self.high = bool(np.isin(self.grid, (SUBALPINE, ALPINE)).any())
        # Places where a building stands on the bare ground (a stone ski hut
        # at 8,500 ft has no paved plaza): its built tiles take the ground
        # round them.
        if self.id in NO_APRON:
            built = self.grid == BUILT
            self.grid = np.where(built, self._fill_nearest(~built, self.grid, 8), self.grid)
        # where roads, trails and creeks cross the seams to the next maps
        # (road_seams.py)
        self.road_anchors = [dict(a) for a in ROAD_SEAMS.get(self.id, [])]
        self.trail_anchors = [dict(a) for a in TRAIL_SEAMS.get(self.id, [])]
        self.creek_anchors = [dict(a) for a in CREEK_SEAMS.get(self.id, [])]
        # the paved bike paths laid through the area
        self.bikes = []
        area = BIKE_AREAS.get(self.id)
        if area:
            laid = BL.mask(area["tiles"], self.tw, self.th) & (self.grid == PAVED)
            if laid.any():
                self.grid[laid] = BIKE
                for path in area["paths"]:
                    way = TR.Trail(BL.curve(path["knots"]))
                    way.half = BIKE_HALF
                    for k in (0, 1):
                        x, y = way.pts[-1 if k else 0]
                        off = x <= 0 or y <= 0 or x >= self.W or y >= self.H
                        way.ends[k] = "edge" if off else (path.get("ends", "join") if k else "join")
                    self.bikes.append(way)

    # ------------------------------------------------------------ layout

    def _fill_nearest(self, member: np.ndarray, values: np.ndarray, reach: int = 4) -> np.ndarray:
        """Each tile takes its own value if a member, else the nearest member's."""
        out = np.where(member, values, -1)
        for _ in range(reach):
            if (out >= 0).all():
                break
            for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                sh = np.roll(np.roll(out, dy, axis=0), dx, axis=1)
                out = np.where((out < 0) & (sh >= 0), sh, out)
        return out

    def _smooth_mask(self, tiles: np.ndarray, r: int, wobble: np.ndarray | None = None) -> tuple[np.ndarray, np.ndarray]:
        up = F.upsample(tiles.astype(np.float32), self.T)
        b = F.blur(up, r)
        cut = 0.5 if wobble is None else 0.5 + wobble
        return b > cut, b

    def _shore_mask(self, wet_tiles: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
        """Where the water is, with natural shores: lakes and wide rivers are
        rounded off over most of a tile (no flat runs along a tile row, no
        45-degree terraces) and their banks wander a few art pixels in and out
        on a warp; narrow creeks keep their width and only wobble a little.
        The shore never strays more than about a third of a tile from the
        tiles the player can't walk on, and stays put by bridges, falls and
        the map's edges, where the next area's water carries on."""
        H, W, T = self.H, self.W, self.T
        g = self.grid
        s = self.seed
        up = F.upsample(wet_tiles.astype(np.float32), T)
        # How wide the water is round each tile: a share of its 5x5 tiles.
        P = np.pad(wet_tiles.astype(np.float32), 2)
        wide_t = sum(P[dy:dy + self.th, dx:dx + self.tw] for dy in range(5) for dx in range(5)) / 25.0
        wide = np.clip((F.blur(F.upsample(wide_t, T), 24) - 0.14) / 0.36, 0.0, 1.0)
        b = F.blur(up, 20) * (1.0 - wide) + F.blur(up, 40) * wide
        # Hold still beside bridges, falls and the edges of the map.
        hold_t = np.isin(g, (BRIDGE, FALLS)).astype(np.float32)
        still = F.blur(F.upsample(hold_t, T), 28) * 3.0
        yy, xx = np.mgrid[0:H, 0:W]
        edge = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)).astype(np.float32)
        free = np.clip(1.0 - still, 0.0, 1.0) * np.clip((edge - 8.0) / 28.0, 0.0, 1.0)
        amp = (0.4 + 0.6 * wide) * free
        wx = ((F.fbm(H, W, 96, s + 40, 2) - 0.5) * 28.0 + (F.value_noise(H, W, 26, s + 41) - 0.5) * 10.0
              + (F.value_noise(H, W, 7, s + 44) - 0.5) * 3.0) * amp
        wy = ((F.fbm(H, W, 96, s + 42, 2) - 0.5) * 28.0 + (F.value_noise(H, W, 26, s + 43) - 0.5) * 10.0
              + (F.value_noise(H, W, 7, s + 45) - 0.5) * 3.0) * amp
        sx = np.clip(np.rint(xx + wx).astype(np.int32), 0, W - 1)
        sy = np.clip(np.rint(yy + wy).astype(np.int32), 0, H - 1)
        bw = b[sy, sx]
        del sx, sy, wx, wy, xx, yy
        # Rivers swell and narrow a little along their length.
        cut = 0.5 + ((self.Nl - 0.5) * 0.36 + (self.Nm - 0.5) * 0.2) * (0.5 + 0.5 * free)
        m = bw > cut
        # Never pinched shut: the middle of every wet tile run stays water,
        # and nothing far from the water turns wet.
        core = F.blur((F.box_blur(up, 8) > 0.999).astype(np.float32), 5) > 0.5
        m = (m | core) & (b > 0.06)
        # no nicks or square corners left where the one took over from the other
        m = F.blur(m.astype(np.float32), 4) > 0.5
        return m, bw

    def _bank_sand(self) -> np.ndarray:
        """The scraps of sand the builders strewed along the rivers and creeks,
        a tile or a few at a time (a real beach, a piece of BEACH tiles or
        more, keeps its shape)."""
        g = self.grid
        out = np.zeros(g.shape, bool)
        near = _spread(np.isin(g, (RIVER, CREEK)), 2)
        for piece in RD._components(g == SAND):
            if len(piece) < BEACH:
                for c in piece:
                    out[c] = near[c]
        return out

    def _bars(self, bank_sand: np.ndarray, wet: np.ndarray) -> np.ndarray:
        """Where that sand lies: along each sandy reach one long low bar that
        hugs the water, swells on the inside of the bends and narrows away at
        its ends. (Each tile rounded off on its own made a row of pointed
        teeth down both banks.)"""
        T = self.T
        rivers = np.isin(self.grid, (RIVER, CREEK))
        bank = _spread(rivers, 1) & ~rivers
        here = F.blur(F.upsample(bank_sand.astype(np.float32), T), 80)
        most = F.blur(F.upsample(bank.astype(np.float32), T), 80)
        sandy = np.clip(here / np.maximum(most, 0.04), 0.0, 1.0)
        swell = np.clip((sandy - 0.1) * 1.5 + (self.Nl - 0.5) * 2.2, 0.0, 1.0)
        swell = swell * swell * (3.0 - 2.0 * swell) * np.clip(sandy * 12.0, 0.0, 1.0)
        near = F.blur(wet.astype(np.float32), 40)
        return near > 0.5 - swell * 0.47 + (self.Ns - 0.5) * 0.03

    def trail_lines(self, ford: np.ndarray) -> list:
        """The map's trails as lines (see trails.py), each bent to meet the
        next map's where it crosses a seam. [param ford]: tiles where a trail
        fords a creek (see _find_fords)."""
        g = self.grid
        anchors = np.isin(g, (ROAD, PARKING, BRIDGE, PAVED, CAMP, BUILT, BIKE))
        leads = [(sp["x"], sp["y"]) for sp in self.d["sprites"] if sp["parent"].endswith(("Sign", "Viewer"))]
        leads += [at for name, at in self.d["markers"].items() if "switchback" not in name.lower()]
        lines = TR.trace((g == TRAIL) & ~ford, anchors | ford, self.T, leads=leads)
        self._onto_bikes(lines)
        TR.meet_seams(lines, self.trail_anchors, self.W, self.H, self.T)
        return lines

    def _onto_bikes(self, lines: list) -> None:
        """Runs each trail that ends at a bike path's tiles on to the path
        itself, which is narrower than they are: its last step is let go (the
        thinned end of a broad trail points off at a corner) and it goes
        straight from there to the nearest point of the path."""
        T = self.T
        for tr in lines:
            for k in (0, 1):
                pts = tr.pts if k else tr.pts[::-1]
                if tr.ends[k] != "join" or len(pts) < 3 * T:
                    continue
                x, y = (pts[-1] // T).astype(int)
                if not (self.grid[max(y - 1, 0):y + 2, max(x - 1, 0):x + 2] == BIKE).any():
                    continue
                pts = pts[:-int(1.4 * T)]
                to = self._bike_near(pts[-1], 4.0 * T)
                if to is None:
                    continue
                pts = np.vstack([pts, RD._resample(np.vstack([pts[-1], to]), 1.0)[1:]])
                turn = min(6 * T, len(pts))
                pts = np.vstack([pts[:-turn], RD._smooth(pts[-turn:], 3 * T)])
                tr.pts = pts if k else pts[::-1]

    def _bike_near(self, at: np.ndarray, reach: float):
        """The nearest point to [param at] on a bike path's middle line, or
        None if none comes within [param reach] pixels."""
        best = None
        for way in self.bikes:
            d = np.hypot(*(way.pts - at).T)
            i = int(np.argmin(d))
            if d[i] <= reach:
                best, reach = way.pts[i], float(d[i])
        return best

    def creek_lines(self, creek: np.ndarray, broad: np.ndarray) -> list:
        """The same for the creeks in a mask of creek tiles, which run into
        the rivers and lakes of [param broad] and under the roads and walks."""
        ways = np.isin(self.grid, (ROAD, PARKING, PAVED, BUILT, BRIDGE, TRAIL, BIKE))
        lines = CR.trace(creek, broad | ways & ~creek, self.T)
        TR.meet_seams(lines, self.creek_anchors, self.W, self.H, self.T)
        return lines + self._culverts(lines)

    def _culverts(self, creeks: list) -> list:
        """The stretches of creek that run on under a trail. A lane's tread is
        narrower than its tiles, so a creek that comes to one is carried on
        beneath it (the tread is painted over it): to the creek on the far
        side where there is one within reach, else to the middle of the lane.
        Without this the water stopped in a round pool a stride short."""
        T = self.T

        def on_trail(p) -> bool:
            x, y = (p / T).astype(int)
            return 0 <= x < self.tw and 0 <= y < self.th and self.grid[y, x] == TRAIL

        ends = []
        for i, c in enumerate(creeks):
            for k in (0, 1):
                if c.ends[k] != "join":
                    continue
                e = c.pts[-1] if k else c.pts[0]
                d = TR._end_dir(c, k)
                if any(on_trail(e + d * step) for step in range(0, T, 8)):
                    ends.append((i, k, e, d))
        out = []
        met = set()
        pairs = sorted((float(np.hypot(*(a[2] - b[2]))), n, m)
                       for n, a in enumerate(ends) for m, b in enumerate(ends) if n < m and a[0] != b[0])
        for gap, n, m in pairs:
            a, b = ends[n][2], ends[m][2]
            if gap > 5.0 * T or n in met or m in met or gap < 1.0:
                continue
            between = [on_trail(a + (b - a) * u) for u in np.linspace(0.1, 0.9, 9)]
            if sum(between) < 4:
                continue
            met |= {n, m}
            out.append(TR.Trail(a[None, :] + (b - a)[None, :] * np.linspace(0.0, 1.0, max(int(gap), 2))[:, None]))
        for n, (_i, _k, e, d) in enumerate(ends):
            run = 0
            while run < 4 * T and on_trail(e + d * run):
                run += 4
            if n not in met and run >= 8:
                out.append(TR.Trail(e[None, :] + d[None, :] * np.arange(0.0, run * 0.5)[:, None]))
        for c in out:
            c.ends = ["join", "join"]
        return out

    def layout(self) -> None:
        H, W, T = self.H, self.W, self.T
        g = self.grid
        s = self.seed
        self.Nl = F.fbm(H, W, 220, s + 1, 3)
        self.Nm = F.fbm(H, W, 64, s + 2, 2)
        self.Ns = F.value_noise(H, W, 6, s + 3)
        self.Np = F.fbm(H, W, 110, s + 4, 3)
        self.R = F.hash2(*np.mgrid[0:H, 0:W][::-1], s + 5)
        lawn = self.cfg.get("lawn")
        if lawn:
            x0, y0, lw, lh = lawn
            sub = g[y0:y0 + lh, x0:x0 + lw]
            sub[sub == MEADOW] = LAWN

        hard = np.isin(g, WATER_SET + PAVE_SET + (ROAD, TRAIL, BIKE))
        # sand strewn along a river's bank is laid later, as bars (_bars)
        bank_sand = self._bank_sand()
        natural = self._fill_nearest(~hard & ~bank_sand, g, 8)
        natural[natural < 0] = FOREST
        soft = (MEADOW, WET_MEADOW, SUBALPINE, FOREST, FIR, SAND, FOOTHILL, SCRUB, CAMP)
        loose = soft + (GRANITE,)
        # Soft ground and walkable rock first lose their tile steps: each kind
        # rounded off over a third of a tile and the strongest one kept, so a
        # border the builders drew as a staircase runs as a slant. (Cliffs,
        # talus and the rest keep their tiles.)
        nat_px = F.upsample(natural, T)
        lp = np.isin(nat_px, loose)
        kinds = [k for k in loose if (natural == k).any()]
        if len(kinds) > 1:
            best = np.full((H, W), -1.0, np.float32)
            pick = nat_px.copy()
            for k in kinds:
                f = F.blur(F.upsample((natural == k).astype(np.float32), T), 24)
                win = f > best
                pick[win] = k
                best = np.maximum(best, f)
                del f, win
            nat_px = np.where(lp, pick, nat_px)
            del best, pick
        del lp
        yy, xx = np.mgrid[0:H, 0:W]

        def look(wx, wy):
            px = np.clip((xx + wx).astype(np.int32), 0, W - 1)
            py = np.clip((yy + wy).astype(np.int32), 0, H - 1)
            return nat_px[py, px]

        # Natural ground: a warped lookup, so the borders between grass,
        # duff and rock are ragged rather than ruled.
        fine = (F.value_noise(H, W, 4, s + 14) - 0.5) * 4
        wx = (F.fbm(H, W, 40, s + 6, 2) - 0.5) * 32 + (F.value_noise(H, W, 11, s + 12) - 0.5) * 13 + fine
        wy = (F.fbm(H, W, 40, s + 7, 2) - 0.5) * 32 + (F.value_noise(H, W, 11, s + 13) - 0.5) * 13 - fine
        K = look(wx, wy)
        del wx, wy
        # Rock and soft ground meet along a looser line than the close warp
        # gives: long runs of a tile row or column read as a ruler edge.
        wx = (F.fbm(H, W, 68, s + 10, 3) - 0.5) * 60
        wy = (F.fbm(H, W, 68, s + 11, 3) - 0.5) * 60
        K3 = look(wx, wy)
        K = np.where(np.isin(K, loose) & np.isin(K3, loose), K3, K)
        del wx, wy, K3
        # The meadow, the forest floor and the sand meet in long tongues and
        # bays, not along the grid's straight runs: a second, wider warp, used
        # only where both kinds are soft ground (the rock and cliffs keep the
        # closer warps, so what blocks stays put). Widest up high, where the
        # borders are shaped by snowmelt.
        reach = 120 if self.high else 128
        wx = (F.fbm(H, W, 92, s + 8, 3) - 0.5) * reach
        wy = (F.fbm(H, W, 92, s + 9, 3) - 0.5) * reach
        K2 = look(wx, wy)
        K = np.where(np.isin(K, soft) & np.isin(K2, soft), K2, K)
        del wx, wy, K2, nat_px

        # Smoothed groups, lowest priority first.
        # Trails traced to one clean line each and painted at a steady width
        # (see trails.py), not the tiles rounded off one by one.
        # A ford (see _find_fords): the trail runs up to it from each side,
        # the creek runs on through it, and stepping stones cross it.
        ford = self._find_fords()
        self.trails = self.trail_lines(ford)
        # a pull-out is a bay with broad, easy corners, not a card laid down
        self.bays = self._bays()
        road_m = self._road_layout()
        self.trails += self._road_end_links() + self._between_decks(ford) + self._bike_ends()
        self.ford_lines = self._ford_lines()
        for p0, p1 in self.ford_lines:
            n = max(int(np.hypot(*(p1 - p0))), 2)
            link = TR.Trail(p0[None, :] + (p1 - p0)[None, :] * np.linspace(0.0, 1.0, n)[:, None])
            link.ends = ["join", "join"]
            self.trails.append(link)
        trail_m, self.trail_x = TR.paint_mask(self.trails, g == TRAIL, T, (H, W), self.Nl)
        K = np.where(trail_m, TRAIL, K)
        # The bike paths over the trails that come out onto them, and under
        # the roads, lots and plazas they run into.
        self.bike_x = np.full((H, W), 9.0, np.float32)
        for way in self.bikes:
            half = np.full(len(way.pts), way.half, np.float32)
            if way.ends[1] == "dead":
                # broken off square, its corners crumbled round
                left = np.arange(len(way.pts))[::-1]
                half *= np.sqrt(np.clip((left + 4.0) / 14.0, 0.0, 1.0))
            TR._stamp(self.bike_x, way.pts, half)
        bike_m = self.bike_x <= 1.0
        K = np.where(bike_m, BIKE, K)
        crossed = self._walks_across()
        g = np.where(crossed, PAVED, g)
        # A bridge a road runs over is the road itself, carried on over the
        # water between two parapets (see _road_bridge): not a slab the shape
        # of its tiles, which sat square across a road on a slant.
        self.road_spans = self._road_spans(ford)
        carried = np.zeros(g.shape, bool)
        leaning = np.zeros(g.shape, bool)
        for span in self.road_spans:
            for t in span["tiles"]:
                carried[t] = True
                leaning[t] = span["leans"]
        pave_tiles = np.isin(g, PAVE_SET) & ~ford & ~self.deck_wet & ~carried
        pave_m, self.pave_b = self._smooth_mask(pave_tiles, 12)
        # A walk or plaza the builders laid on a slant runs in steps of a
        # tile: the wider blur draws the slant, and the middle of every tile
        # stays paved so a narrow walk keeps its width.
        slant = F.blur(F.upsample(pave_tiles.astype(np.float32), T), 24) > 0.5
        core = F.box_blur(F.upsample(pave_tiles.astype(np.float32), T), 8) > 0.999
        edge = np.isin(self.grid, (BRIDGE, ROAD))
        square = F.blur(F.upsample(edge.astype(np.float32), T), 16) > 0.02
        # (only where it does run in steps: a walk that simply stops has a
        # square end with its corners eased, not a round one like a pill)
        square |= ~(F.blur(F.upsample(_stepped(pave_tiles).astype(np.float32), T), 10) > 0.5)
        pave_m = np.where(square, pave_m, slant | core)
        if self.bays.any():
            pave_m = (pave_m & ~F.upsample(self.bays, T).astype(bool)) | self._smooth_mask(self.bays, 22)[0]
        pave_kind = self._fill_nearest(pave_tiles, g, 3)
        K = np.where(pave_m, F.upsample(np.maximum(pave_kind, 0), T), K)
        K = np.where(road_m, ROAD, K)
        if self.bays.any():
            # and no wedge of dirt left between its round corner and the road
            near = F.blur(F.upsample(self.bays, T).astype(np.float32), 14) > 0.02
            tar = F.blur(np.isin(K, (ROAD, PARKING)).astype(np.float32), 14) > 0.5
            K = np.where(near & tar & ~np.isin(K, WATER_SET + PAVE_SET), ROAD, K)
        # The water runs on under every bridge: the fords and short plank
        # decks show it, and beside a big deck the river comes up to the
        # planks at its full width rather than rounding off short of them.
        spanned = self._spanned() | leaning
        under = ford | self.deck_wet | spanned
        wet_tiles = np.isin(g, WATER_SET) | under
        wet_kind = self._fill_nearest(wet_tiles & ~under, g, 8)
        wet_kind = np.where(under & (wet_kind < 0), CREEK, wet_kind)
        # Rivers and lakes keep to the tiles nobody can walk on; a creek, which
        # anyone can wade, is a ribbon laid along the middle of its tiles.
        creek_t = wet_tiles & (wet_kind == CREEK)
        broad_t = wet_tiles & ~creek_t
        broad_m, _ = self._shore_mask(broad_t)
        # the shore wanders, but never up onto the road at the end of a bridge
        broad_m &= ~(road_m & F.upsample(g == ROAD, T).astype(bool))
        broad_m &= ~(bike_m & F.upsample(g == BIKE, T).astype(bool))
        K = np.where(broad_m, F.upsample(np.maximum(wet_kind, 0), T), K)
        wet_m = broad_m
        self.creek_in = np.zeros((H, W), np.float32)
        if creek_t.any():
            self.creeks = self.creek_lines(creek_t, broad_t)
            quick = 0.65 * F.value_noise(H, W, 22, s + 46) + 0.35 * F.value_noise(H, W, 8, s + 47)
            creek_m, self.creek_in = CR.water(self.creeks, creek_t, T, (H, W), self.Nm, quick)
            # it runs under a road or a walk, and up to a trail's tread
            # (but over the tread at a ford, which is stones there)
            dry = np.isin(K, (ROAD, TRAIL, BIKE) + PAVE_SET + WATER_SET)
            at_ford = (K == TRAIL) & (F.blur(F.upsample(ford.astype(np.float32), T), 22) > 0.03)
            creek_m &= ~dry | at_ford | (F.upsample(creek_t, T).astype(bool) & ~np.isin(K, (ROAD, BIKE)))
            K = np.where(creek_m, CREEK, K)
            wet_m = wet_m | creek_m
            # rounds where a creek comes into a river or a lake
            mouth = (F.blur(wet_m.astype(np.float32), 7) > 0.5) & ~wet_m & (F.blur(broad_m.astype(np.float32), 7) > 0.05)
            mouth &= ~np.isin(K, (ROAD, TRAIL, BIKE) + PAVE_SET)
            K = np.where(mouth, CREEK, K)
            wet_m = wet_m | mouth
        if bank_sand.any():
            K = np.where(self._bars(bank_sand, wet_m) & np.isin(K, soft + (GRANITE,)), SAND, K)
        bridge_m, _ = self._smooth_mask((g == BRIDGE) & ~ford & ~self.deck_wet & ~carried, 6)
        K = np.where(bridge_m, BRIDGE, K)
        K = np.where(road_m & F.upsample(spanned & (g == ROAD), T).astype(bool), ROAD, K)
        # (its edges too, where the asphalt is a little wider than its tiles)
        for span in self.road_spans:
            K = np.where(RD.stamp_road((H, W), span["road"], T, self._span_reach(span)), ROAD, K)
        self.K = K
        # Depth inside the water: 0 at the shore, 1 in the middle of a wide
        # channel (which carries on under a bridge).
        wm = (np.isin(K, WATER_SET) | wet_m & np.isin(K, (BRIDGE, ROAD))).astype(np.float32)
        d1 = F.blur(wm, 14)
        d2 = F.blur(wm, 52)
        self.depth = np.clip((d1 - 0.5) * 2.0 * 0.3 + (d2 - 0.5) * 2.0 * 0.85, 0.0, 1.0) * wm
        # a creek is ankle to knee deep down its middle, pools a little deeper
        self.depth = np.maximum(self.depth, np.sqrt(self.creek_in) * (0.34 + self.Nm * 0.36) * (K == CREEK))
        self.wet_near = F.blur(wm, 4)
        # Flow runs along the channel: horizontal unless its banks run up and down.
        gy, gx = np.gradient(d2)
        self.flow_v = np.abs(gx) > np.abs(gy) * 1.4

    def _road_layout(self) -> np.ndarray:
        """Traces the roads (see roads.py) and returns where the asphalt goes:
        each road at its steady width, the aprons of road tiles the roads
        don't cover (driveways, pull-outs), and small rounds in the corners."""
        H, W, T = self.H, self.W, self.T
        g = self.grid
        carriage = g == ROAD
        for y0, y1, x0, x1, _vertical, road, _beside in self._bridge_spans():
            if road:
                carriage[y0:y1, x0:x1] = True
        # A walk or trail laid across a road (a tile or two wide) doesn't cut it.
        P = np.pad(carriage, 2)
        h, w = carriage.shape
        up = P[1:h + 1, 2:-2] | P[0:h, 2:-2]
        down = P[3:h + 3, 2:-2] | P[4:h + 4, 2:-2]
        left = P[2:-2, 1:w + 1] | P[2:-2, 0:w]
        right = P[2:-2, 3:w + 3] | P[2:-2, 4:w + 4]
        across = (up & down) | (left & right)
        carriage |= across & np.isin(g, (PAVED, BUILT, TRAIL))
        # nor does the corner of a step where its tiles only touch corner to
        # corner (the trail fixer fills those with trail)
        near = [P[2 + dy:h + 2 + dy, 2 + dx:w + 2 + dx] for dy, dx in ((-1, 0), (0, 1), (1, 0), (0, -1))]
        turn = np.zeros_like(carriage)
        for i in range(4):
            turn |= near[i] & near[(i + 1) % 4]
        carriage |= turn & (g == TRAIL) & (sum(n.astype(np.int32) for n in near) == 2) & self._loose_steps(carriage)
        through = self._through_lots(carriage)
        carriage |= through
        lots = np.isin(g, (PARKING, PAVED, BUILT)) & ~through
        lot_px = F.upsample(lots, T).astype(bool)
        # Traced twice: the second time without the driveways and pull-outs
        # the first found, which pull the line off the road's middle.
        for _ in range(2):
            self.roads = RD.trace(carriage, T, self.road_anchors)
            for r in self.roads:
                RD.reach_lots(r, lot_px, T)
            clean = np.zeros((H, W), bool)
            for r in self.roads:
                clean |= RD.stamp_road((H, W), r, T)
            # Road tiles the traced road (mostly) misses are a driveway or
            # pull-out when they touch a lot or a walk; otherwise they're only
            # the corners of a stair-stepped road, and grow over.
            cover = clean.reshape(self.th, T, self.tw, T).mean(axis=(1, 3))
            left = (g == ROAD) & (cover < 0.25)
            P = np.pad(lots, 1)
            apron_t = left & (P[:-2, 1:-1] | P[2:, 1:-1] | P[1:-1, :-2] | P[1:-1, 2:])
            carriage &= ~apron_t
        apron = F.upsample(apron_t, T).astype(bool)
        union = (clean & ~lot_px) | apron
        # rounds in the corners, and no sliver of ground left between a road
        # and the lot it runs along (only beside a road: the corners of a
        # plaza with no road near them are the plaza's own)
        beside = F.blur(union.astype(np.float32), 12) > 0.12
        bay = F.upsample(self.bays, T).astype(np.float32)
        square = lot_px & (bay < 0.5)
        road = union | ((F.blur((union | square).astype(np.float32), 12) > 0.5) & ~lot_px & beside)
        if self.bays.any():
            # a pull-out opens onto its road along its whole length (its own
            # corners are rounded in layout())
            mouth = (F.blur(union.astype(np.float32), 22) > 0.1) & (F.blur(bay, 22) > 0.1)
            road |= mouth & (F.blur(np.maximum(union, bay).astype(np.float32), 22) > 0.42) & ~lot_px
        self.road_clean = clean
        # asphalt beyond the traced roads' edges, where fog lines stop
        beyond = road & ~(F.box_blur(clean.astype(np.float32), 2) > 0)
        self.road_beyond = F.box_blur(beyond.astype(np.float32), 2) > 0.999
        return road

    def _road_end_links(self) -> list:
        """Where the pavement stops with a trail passing or ending close by,
        the short stretch of trail between the two."""
        out = []
        for r in self.roads:
            for k in (0, 1):
                if r.ends[k] != "dead" or not self.trails:
                    continue
                pts = r.pts if k else r.pts[::-1]
                e = pts[-1]
                if self._bike_near(e, ROAD_END_REACH * self.T) is not None:
                    continue  # it runs on as a bike path
                near = min((t.pts for t in self.trails if len(t.pts)), key=lambda p: np.hypot(*(p - e).T).min())
                gap = np.hypot(*(near - e).T)
                if gap.min() > ROAD_END_REACH * self.T:
                    continue
                to = near[int(np.argmin(gap))]
                start = pts[max(len(pts) - self.T, 0)]
                link = TR.Trail(RD._resample(np.vstack([start, e, to]), 1.0))
                link.ends = ["join", "join"]
                out.append(link)
        return out

    def _bike_ends(self) -> list:
        """Where a bike path stops in the open, the bit of worn ground beyond
        it where wheels have run on, thinning out into the grass."""
        out = []
        for way in self.bikes:
            e = way.pts[-1]
            if way.ends[1] != "dead" or any(np.hypot(*(t.pts - e).T).min() < self.T for t in self.trails if len(t.pts)):
                continue
            d = TR._end_dir(way, 1)
            worn = TR.Trail(e[None, :] + d[None, :] * np.arange(-self.T, 2.2 * self.T)[:, None], True)
            worn.ends = ["join", "dead"]
            out.append(worn)
        return out

    def _between_decks(self, ford: np.ndarray) -> list:
        """The trail over a gravel bar from one footbridge to the next: a tile
        or two, too short for the tracer, which left the two decks standing
        with grass between them."""
        T, g = self.T, self.grid
        deck_of = {t: n for n, tiles in enumerate(RD._components((g == BRIDGE) & ~ford)) for t in tiles}
        walked = np.zeros(g.shape, bool)
        for t in self.trails:
            at = (t.pts / T).astype(int)
            on = (at >= 0).all(axis=1) & (at[:, 0] < self.tw) & (at[:, 1] < self.th)
            walked[at[on, 1], at[on, 0]] = True
        out = []
        for bar in RD._components(g == TRAIL):
            if len(bar) > 4 or any(walked[t] for t in bar):
                continue
            heads = {}  # each deck's tiles in the row (or column) facing the bar
            for y, x in bar:
                for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                    n = deck_of.get((y + dy, x + dx))
                    if n is None or n in heads:
                        continue
                    heads[n] = [t for t, m in deck_of.items() if m == n and (t[0] == y + dy if dy else t[1] == x + dx)]
            if len(heads) != 2:
                continue
            a, b = [(np.mean(h, axis=0)[::-1] + 0.5) * T for h in heads.values()]
            link = TR.Trail(RD._resample(np.vstack([a, b]), 1.0), min(len(h) for h in heads.values()) > 1)
            link.ends = ["join", "join"]
            out.append(link)
        return out

    def _loose_steps(self, tiles: np.ndarray) -> np.ndarray:
        """The two empty corners of every place where two of [param tiles]
        touch corner to corner and nowhere else."""
        out = np.zeros(tiles.shape, bool)
        nw, ne, sw, se = tiles[:-1, :-1], tiles[:-1, 1:], tiles[1:, :-1], tiles[1:, 1:]
        falls, rises = nw & se & ~ne & ~sw, ne & sw & ~nw & ~se
        out[:-1, 1:] |= falls
        out[1:, :-1] |= falls
        out[:-1, :-1] |= rises
        out[1:, 1:] |= rises
        return out

    def _walks_across(self) -> np.ndarray:
        """The trail tiles where a dirt lane crosses a paved walk: a walk no
        wider than five tiles that stops at the lane and starts again beyond
        it, in line with itself, is one walk laid across the lane."""
        out = np.zeros(self.grid.shape, bool)
        for g, o in ((self.grid, out), (self.grid.T, out.T)):
            h, w = g.shape
            paved = g == PAVED

            def run(y, x):
                a = b = x
                while a > 0 and paved[y, a - 1]:
                    a -= 1
                while b < w - 1 and paved[y, b + 1]:
                    b += 1
                return a, b

            for x in range(w):
                ys = np.nonzero(paved[:, x])[0]
                for y0, y1 in zip(ys[:-1], ys[1:]):
                    if not 1 < y1 - y0 <= 7 or not (g[y0 + 1:y1, x] == TRAIL).all():
                        continue
                    a, b = run(y0, x)
                    if b - a < 5 and run(y1, x) == (a, b):
                        o[y0 + 1:y1, x] = True
        return out

    def _bays(self) -> np.ndarray:
        """The parking tiles of the roadside pull-outs: small lots that lie
        against a road."""
        g = self.grid
        out = np.zeros(g.shape, bool)
        P = np.pad(g == ROAD, 1)
        by_road = P[:-2, 1:-1] | P[2:, 1:-1] | P[1:-1, :-2] | P[1:-1, 2:]
        for lot in RD._components(g == PARKING):
            if len(lot) <= 24 and any(by_road[c] for c in lot):
                for c in lot:
                    out[c] = True
        return out

    def _drives(self) -> np.ndarray:
        """The road tiles of the short drives between a lot and the road it
        opens off: no wider than four tiles, no longer than three."""
        out = np.zeros(self.grid.shape, bool)
        for g, o in ((self.grid, out), (self.grid.T, out.T)):
            for step in (-1, 1):
                for y, x in zip(*np.nonzero(g == PARKING)):
                    y += step
                    way = []
                    while 0 <= y < g.shape[0] and g[y, x] == ROAD and len(way) < 4:
                        a = b = x
                        while a > 0 and g[y, a - 1] == ROAD:
                            a -= 1
                        while b < g.shape[1] - 1 and g[y, b + 1] == ROAD:
                            b += 1
                        if b - a >= 4:
                            break
                        way.append(y)
                        y += step
                    if len(way) < 4:
                        for t in way:
                            o[t, x] = True
        return out

    def _through_lots(self, carriage: np.ndarray) -> np.ndarray:
        """The tiles of a small lot that a road runs through: where a road
        comes to a pull-out on one side and leaves it on another, it carries
        on between the two, and what's left of the lot is a bay beside it."""
        g = self.grid
        out = np.zeros(g.shape, bool)
        for lot in RD._components(g == PARKING):
            if len(lot) > 24:
                continue
            # the road tiles that touch it, in groups
            near = np.zeros(g.shape, bool)
            for y, x in lot:
                for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                    a, b = y + dy, x + dx
                    if 0 <= a < self.th and 0 <= b < self.tw and carriage[a, b]:
                        near[a, b] = True
            gates = RD._components(near)
            if len(gates) != 2:
                continue
            a, b = (np.mean(np.array(c, np.float32), axis=0) for c in gates)
            # The longer one lies along the road the other runs into: head
            # for the tile of it nearest the shorter.
            if max(len(c) for c in gates) > 3:
                long, short = (gates[0], b) if len(gates[0]) > len(gates[1]) else (gates[1], a)
                a = short
                b = np.array(min(long, key=lambda c: np.hypot(c[0] - short[0], c[1] - short[1])), np.float32)
            n = int(np.hypot(*(b - a)) * 4) + 1
            for t in np.linspace(0.0, 1.0, n):
                p = a + (b - a) * t
                for y, x in lot:
                    if np.hypot(y - p[0], x - p[1]) < 1.15:
                        out[y, x] = True
        return out

    # ------------------------------------------------------------ materials

    def materials(self) -> np.ndarray:
        """The ground material at each pixel (an index into MATS)."""
        K = self.K
        forest = self.cfg.get("forest", "forest")
        M = np.full(K.shape, MAT["duff"], np.int16)
        # Patches (grass among the trees, bare soil in the foothills) have
        # ragged edges from the small noise, not dithered ones.
        P = self.Np + (self.Ns - 0.5) * 0.08
        isf = K == FOREST
        self.canopy = shadows.canopy_field(self.d, self.H, self.W, ROOT, 1.0)
        if forest == "forest":
            # Duff under the crowns, grass in the openings between them.
            self.green = isf & (P * 0.95 + (1.0 - self.canopy) * 0.32 + (self.Nm - 0.5) * 0.25 > 0.7)
            # in clearings and stands, not crumbs of one in the other
            self.green = isf & (F.blur(self.green.astype(np.float32), 11) > 0.5 + (self.Ns - 0.5) * 0.12)
        elif forest == "orchard":
            self.green = isf & (P > 0.28)
        else:
            self.green = np.zeros(K.shape, bool)
        M[isf] = MAT["litter"] if forest == "oakwood" else MAT["duff"]
        self.oak_straw = isf & (P > 0.52) if forest == "oakwood" else np.zeros(K.shape, bool)
        M[self.green] = MAT["grass"]
        M[self.oak_straw] = MAT["straw"]
        M[np.isin(K, (MEADOW, LAWN))] = MAT["grass"]
        M[K == WET_MEADOW] = MAT["sedge"]
        M[K == FOOTHILL] = MAT["straw"]
        M[(K == FOOTHILL) & (P < 0.22)] = MAT["soil"]
        # chaparral: red foothill soil down low, pale granite grit up on the rims
        low = forest in ("oakwood", "orchard")
        M[K == SCRUB] = MAT["soil"] if low else MAT["grit"]
        M[(K == SCRUB) & (P > 0.62)] = MAT["straw"] if low else MAT["sand"]
        M[K == FIR] = MAT["firduff"]
        # openings of granite sand in the fir forest, with thin grey needles
        # round each one so the duff thins out into it (on the smooth field:
        # frayed, the narrow ring broke up into grey specks)
        opening = self.Np * 0.88 + self.Nm * 0.12
        M[(K == FIR) & (opening > 0.648)] = MAT["needles"]
        M[(K == FIR) & (opening > 0.68)] = MAT["sand"]
        M[np.isin(K, (GRANITE, CLIFF, TALUS, SCREE, ALPINE, SNOW))] = MAT["granite"]
        M[np.isin(K, (SUBALPINE, SAND))] = MAT["sand"]
        if self.high:
            # Lodgepole country: grey granite sand, the needles lying thick
            # under each crown and thinning out into the open, with tufts of
            # short turf where the snow lay longest.
            sub = K == SUBALPINE
            stands = F.blur(self.canopy, 36)
            litter = stands * 1.3 + (self.Nl - 0.5) * 0.9 + (self.Nm - 0.5) * 0.35 + (self.Ns - 0.5) * 0.08
            self.litter = np.clip((litter - 0.1) / 0.5, 0.0, 1.0)
            M[sub & (litter > 0.62)] = MAT["needles"]
            # small, solid pockets (no ring round a stand), fewer far from water
            wet_pull = F.blur(np.isin(K, WATER_SET + (WET_MEADOW, MEADOW)).astype(np.float32), 80)
            turf = (self.Nm - 0.5) * 0.9 + (self.Nl - 0.5) * 0.5 + (self.Ns - 0.5) * 0.06 + wet_pull * 0.5 - F.blur(self.canopy, 12) * 0.5
            M[sub & (turf > 0.26)] = MAT["dryturf"]
            M[M == MAT["grass"]] = MAT["alpine"]
            # Bedrock breaks through the sand in low knobs, away from the stands.
            knob = F.fbm(self.H, self.W, 52, self.seed + 31, 2) + (self.Ns - 0.5) * 0.05 - stands * 0.25
            self.knob = sub & (knob > 0.71) & (M == MAT["sand"])
            M[self.knob] = MAT["granite"]
            # Above the trees: frost-shattered rock with mats of short turf
            # in the lee of it, thickest where the snowmelt runs.
            alp = K == ALPINE
            mat_f = (self.Np - 0.5) * 1.0 + (self.Nm - 0.5) * 0.5 + (self.Ns - 0.5) * 0.08 + wet_pull * 0.6
            M[alp & (mat_f > 0.2)] = MAT["alpine"]
            self.fell = alp & (M == MAT["granite"])
            if self.cfg.get("fell"):
                M[self.fell] = MAT[self.cfg["fell"]]
        else:
            self.knob = np.zeros(K.shape, bool)
            self.fell = np.zeros(K.shape, bool)
        M[K == CAMP] = MAT["camp"]
        M[K == TRAIL] = MAT["trail"]
        M[K == BIKE] = MAT["path"]
        M[np.isin(K, (ROAD, PARKING))] = MAT["asphalt"]
        M[np.isin(K, (PAVED, BUILT, BRIDGE))] = MAT["concrete"]
        # One water for river, creek and lake, so where they meet there is no seam.
        M[np.isin(K, (RIVER, CREEK, FALLS, LAKE))] = MAT["water"]
        return M

    def macro(self, base: float, steps=(0.42, 0.64), lo: float = 0.0) -> np.ndarray:
        """Flat tone clusters: base, base + 1, base + 2 where the large and
        medium fields run high (and base - 1 below [param lo])."""
        f = 0.55 * self.Nl + 0.45 * self.Nm + (self.Ns - 0.5) * 0.06
        t = np.full(f.shape, base, np.float32)
        for th in steps:
            t += (f > th)
        if lo > 0:
            t -= (f < lo)
        return t

    def _cracks(self, cell: int, share: float, seed: int) -> np.ndarray:
        """Short jagged cracks, one in the middle of a [param share] of the
        cells of a grid [param cell] pixels square."""
        yy, xx = np.mgrid[0:self.H, 0:self.W]
        cx, cy = xx // cell, yy // cell
        a = F.hash2(cx, cy, seed) * np.pi
        lx = xx % cell - cell / 2.0
        ly = yy % cell - cell / 2.0
        along = lx * np.cos(a) + ly * np.sin(a)
        across = -lx * np.sin(a) + ly * np.cos(a)
        jag = (F.hash2((along // 4).astype(np.int64), cx * 31 + cy, seed + 1) - 0.5) * 2.5
        return (F.hash2(cx, cy, seed + 2) < share) & (np.abs(along) < cell * 0.32) & (np.abs(across + jag) < 0.55)

    def paint(self) -> np.ndarray:
        t0 = time.time()
        self.layout()
        H, W = self.H, self.W
        K = self.K
        M = self.materials()
        R = self.R
        tone = np.zeros((H, W), np.float32)
        over = np.zeros((H, W, 3), np.uint8)
        over_m = np.zeros((H, W), bool)
        s = self.seed
        xx = np.arange(W)[None, :]
        yy = np.arange(H)[:, None]

        def m(name):
            return M == MAT[name]

        def scatter(cell, dens, seed, mask, stamps):
            ys, xs, pick = F.scatter(H, W, cell, dens, s + seed, mask)
            n = len(stamps)
            for i, st in enumerate(stamps):
                sel = (pick * n).astype(int) == i
                F.apply_tone(tone, mask, ys[sel], xs[sel], st)

        def dots(cell, dens, seed, mask, stamps, spill=None):
            ys, xs, pick = F.scatter(H, W, cell, dens, s + seed, mask)
            dest = mask if spill is None else spill
            n = len(stamps)
            for i, st in enumerate(stamps):
                sel = (pick * n).astype(int) == i
                for dx, dy, v in st.cells:
                    y = ys[sel] + dy
                    x = xs[sel] + dx
                    ok = (y >= 0) & (y < H) & (x >= 0) & (x < W)
                    y, x = y[ok], x[ok]
                    ok = dest[y, x]
                    over[y[ok], x[ok]] = C[v] if isinstance(v, str) else v
                    over_m[y[ok], x[ok]] = True

        # Motifs gather in clumps with quiet ground between them.
        clump = F.fbm(H, W, 52, s + 7, 2)
        thick = np.clip((clump - 0.42) * 3.2, 0.0, 1.0).astype(np.float32)

        def clumped(lo, hi):
            return (lo + (hi - lo) * thick).astype(np.float32)

        # ---- grass: meadow, lawn, the green under the trees
        g = m("grass")
        lawn = g & (K == LAWN)
        meadow = g & ~lawn
        tone[meadow] = self.macro(4.0, (0.47,), 0.18)[meadow]
        tone[meadow & (K == FOREST)] -= 1.0
        # mown lawn: the meadow's greens in soft patches, short blades, no
        # mow stripes (hard bands read as a pattern at game scale)
        tone[lawn] = self.macro(4.0, (0.52,))[lawn]
        scatter(9, clumped(0.04, 0.7), 11, meadow, TUFTS)
        scatter(11, clumped(0.03, 0.45), 12, meadow, DARK_BLADES)
        scatter(7, 0.22, 13, lawn, FINE)
        dots(21, clumped(0.0, 0.35), 14, lawn, CLOVER)
        open_meadow = meadow & (K == MEADOW)
        dots(17, clumped(0.0, 0.3), 15, open_meadow, SEED)
        flower_zone = self.Np > 0.56
        # drifts of one kind of flower at a time
        which = np.clip((F.fbm(H, W, 150, s + 9, 2) * 1.6 - 0.3) * len(FLOWERS), 0, len(FLOWERS) - 1).astype(int)
        for i, fl in enumerate(FLOWERS):
            dens = np.where(flower_zone & (which == i), 0.12 + thick * 0.6, 0.015).astype(np.float32)
            dots(12, dens, 160 + i, open_meadow, [fl])
        if self.cfg.get("forest") == "orchard":
            dots(46, 0.15, 17, g, [APPLE])

        # ---- wet meadow sedge
        sg = m("sedge")
        tone[sg] = self.macro(3.0, (0.54,), 0.2)[sg]
        scatter(8, clumped(0.12, 0.75), 21, sg, TUFTS)
        dots(22, 0.14, 22, sg, [FLOWERS[3], FLOWERS[0], FLOWERS[2]])

        # ---- high-country turf: short, cool, fewer flowers than the Valley's
        al = m("alpine")
        al_open = al
        tone[al] = self.macro(4.0, (0.5,), 0.2)[al]
        dt = m("dryturf")
        tone[dt] = self.macro(4.0, (0.58,), 0.24)[dt]
        scatter(9, clumped(0.05, 0.6), 29, dt, TUFTS)
        dots(14, clumped(0.0, 0.3), 30, dt, SEED)
        scatter(9, clumped(0.05, 0.6), 18, al, TUFTS)
        scatter(11, clumped(0.03, 0.35), 19, al, DARK_BLADES)
        dots(18, clumped(0.0, 0.25), 20, al_open, SEED)
        dots(16, np.where(flower_zone, thick * 0.35, 0.008).astype(np.float32), 24, al_open,
             [FLOWERS[0], FLOWERS[3], FLOWERS[2], FLOWERS[1]])
        dots(38, 0.1, 23, al | dt, PEBBLE)

        # ---- lodgepole needle litter
        ne = m("needles")
        tone[ne] = self.macro(4.0, (0.56,), 0.24)[ne]
        scatter(7, clumped(0.08, 0.7), 25, ne, NEEDLES)
        dots(36, 0.2, 26, ne, CONE)
        dots(44, 0.22, 27, ne, TWIG)
        dots(17, 0.12, 28, ne, PEBBLE[:2])

        # ---- needle duff
        du = m("duff")
        tone[du] = self.macro(3.0, (0.56,), 0.2)[du]
        scatter(7, clumped(0.1, 0.75), 31, du, NEEDLES)
        dots(32, 0.28, 32, du, CONE)
        dots(40, 0.28, 33, du, TWIG)
        dots(34, 0.12, 34, du, PEBBLE)

        # ---- oak litter
        li = m("litter")
        tone[li] = self.macro(3.0, (0.56,))[li]
        scatter(9, clumped(0.05, 0.4), 41, li, NEEDLES)
        dots(8, clumped(0.08, 0.7), 42, li, LEAVES)
        dots(42, 0.2, 43, li, TWIG)

        # ---- cured foothill grass
        st = m("straw")
        tone[st] = self.macro(3.6, (0.56,), 0.2)[st]
        scatter(7, clumped(0.1, 0.75), 51, st, STRAW)
        dots(14, clumped(0.02, 0.4), 52, st, OATS)
        dots(36, 0.1, 53, st, PEBBLE)

        # ---- chaparral and bare foothill soil
        so = m("soil") | m("grit")
        tone[so] = self.macro(3.0, (0.56,))[so]
        scatter(9, 0.25, 61, so, FINE)
        dots(7, np.where(K == SCRUB, thick * 0.6, thick * 0.15).astype(np.float32), 62, so, MANZ)
        dots(13, 0.22, 63, so, PEBBLE)

        # ---- red fir duff
        fd = m("firduff")
        # Red fir duff: a deep brown mat, a step lighter in the sun flecks
        # between the crowns, littered with big cones, shed limbs and the
        # chartreuse wolf lichen that falls off them.
        tone[fd] = (self.macro(3.0, (), 0.24) + (self.canopy < 0.25) * 1.0)[fd]
        scatter(7, clumped(0.08, 0.65), 71, fd, NEEDLES)
        dots(34, 0.3, 72, fd, FIR_CONE)
        dots(18, 0.1, 73, fd, PEBBLE[:2])
        dots(40, 0.26, 74, fd, TWIG)
        dots(34, 0.28, 75, fd, LIMBS)
        dots(18, np.where(self.canopy > 0.3, 0.25, 0.05).astype(np.float32), 76, fd, WOLF)

        # ---- sand bars, granite grit
        sa = m("sand")
        tone[sa] = self.macro(4.0, (0.56,))[sa]
        rip = np.sin(xx * 0.09 + yy * 0.55 + self.Nm * 12.0 + self.Ns * 0.6) > 0.93
        tone[sa & rip & (K == SAND) & (self.Np > 0.45)] += 1.0
        dots(11, clumped(0.04, 0.3), 81, sa, PEBBLE)
        scatter(7, 0.14, 88, sa, FINE)
        if self.high:
            # granite grit and a few stray needles on the open sand
            hs = sa & (K == SUBALPINE)
            lit = self.litter
            # the sand darkens a step where the needles lie thick, broken up
            tone[hs & (lit + (self.Ns - 0.5) * 0.4 > 0.55)] -= 1.0
            scatter(7, (0.03 + lit * 0.6).astype(np.float32), 82, hs, NEEDLES)
            dots(32, (lit * 0.22).astype(np.float32), 84, hs, CONE)
            dots(42, (lit * 0.2).astype(np.float32), 85, hs, TWIG)
            # cobbles the ice dropped, gathered in lags rather than strewn evenly
            lag = F.fbm(H, W, 60, s + 86, 2)
            dots(11, np.clip((lag - 0.55) * 3.0, 0.0, 0.6).astype(np.float32), 87, hs, COBBLE)
            # darker, damper sand in the hollows
            tone[hs & (lag < 0.3) & (lit < 0.4)] -= 1.0

        # ---- campground dirt
        ca = m("camp")
        tone[ca] = self.macro(3.0, (0.57,), 0.18)[ca]
        scatter(10, clumped(0.02, 0.3), 91, ca, NEEDLES)
        dots(12, clumped(0.04, 0.3), 92, ca, PEBBLE)
        dots(46, 0.16, 93, ca, CONE)
        dots(64, 0.14, 94, ca, TWIG)

        # ---- trails: decomposed granite, worn pale down the middle
        tr = m("trail")
        # A worn rim darker than the ground round it, packed tread inside, a
        # paler line down the middle where feet go, and grit thinned out
        # there; a step paler again in sand, which is the tread's own colour.
        x = self.trail_x
        sandy = (F.blur(np.isin(M, (MAT["sand"], MAT["granite"])).astype(np.float32), 16) > 0.35) | self.high
        tone[tr] = (4.0 + (x < 0.45) + (self.Nm > 0.55) * (x < 0.75) + sandy * 2.0)[tr]
        # (no rim where two treads run side by side as one broad way)
        inside = F.box_blur(tr.astype(np.float32), 4) > 0.999
        rim = tr & (x > 1.0 - EDGE_SHARE) & ~inside
        tone[rim] = 2.0 + (self.Ns[rim] > 0.72)
        dots(9, 0.3, 101, tr & (x > 0.45), PEBBLE)
        scatter(8, 0.2, 102, tr & (x > 0.3), FINE)

        # ---- granite: slabs peeling in sheets, cracks, lichen; talus as blocks
        gr = m("granite")
        fell = self.fell
        slab = (gr & np.isin(K, (GRANITE, CLIFF, SNOW)) | self.knob) & ~fell
        one_rock = bool(self.cfg.get("dome"))
        walls = (K == CLIFF) if (self.high or one_rock) else None
        granite.slab(self, tone, slab, over, over_m, RAMP, C, walls, dome.relief(self.H, self.W) if one_rock else None)
        if fell.any():
            granite.fellfield(self, tone, fell, over, over_m, RAMP, C, dots, CUSHION)
        # A slab stands a little proud of the sand and turf round it: a lit
        # edge toward the light, a dark one and a thin shadow on the far side.
        sb = F.blur(slab.astype(np.float32), 2)
        sgy, sgx = np.gradient(sb)
        soft = np.isin(M, (MAT["sand"], MAT["needles"], MAT["dryturf"], MAT["alpine"], MAT["firduff"], MAT["grass"], MAT["duff"]))
        rim = slab & (sb < 0.8) & (F.box_blur(soft.astype(np.float32), 2) > 0.05)
        tone[rim & (sgx + sgy > 0.015)] = 8.0
        tone[rim & (sgx + sgy < -0.015)] = 3.0
        tone[soft & (sb > 0.04) & (sgx + sgy < -0.01)] -= 1.0
        if self.high and not one_rock:
            # The walls above the walking ground: a shade darker than the
            # slabs underfoot, streaked down the fall line where water runs.
            cl = slab & (K == CLIFF)
            far = F.blur((K == CLIFF).astype(np.float32), 12) > 0.92
            tone[cl & far] -= 1.0
            col = F.hash2((xx + (self.Ns * 3).astype(np.int64)) // 4, yy // 140 + 0 * xx, s + 181)
            tone[cl & far & (col > 0.93) & (self.Nm > 0.5)] -= 1.0
        if one_rock:
            cl = slab & (K == CLIFF)
            shade, above, below = dome.sheets(self.H, self.W, s + 180)
            tone[cl] += shade[cl]
            tone[cl] -= dome.streaks(self.H, self.W, s + 181)[cl]
            # each plate thins to a lit edge, and throws its shadow on the next
            tone[cl & (above < 2.0)] += 1.0
            tone[cl & (below < 9.0 + (self.Nm - 0.5) * 8.0)] -= 1.0
            tone[cl & (below < 1.6)] = 2.0
        tal = gr & np.isin(K, (TALUS, SCREE))
        if tal.any():
            talus.talus(tone, tal, s + 120)
            dots(14, 0.2, 123, tal, LICHEN)

        # ---- asphalt: roads and lots
        asp = m("asphalt")
        # (a drive into a lot is the lot's own asphalt, not a dark square of road)
        lot = (K == PARKING) | (K == ROAD) & F.upsample(self._drives(), self.T).astype(bool)
        tone[asp] = 3.0 + ((self.Nl[asp] > 0.62) & ~lot[asp]) + lot[asp]
        # aggregate: single stones catching the light, and the pits between
        tone[asp & (R > 0.965)] += 1.0
        tone[asp & (R < 0.018)] -= 1.0
        # Patched repairs: crisp darker rectangles of fresher asphalt, now and
        # then along a road (in a lot they looked like holes between the cars).
        cy_, cx_ = yy // 80, xx // 80
        hp = F.hash2(cx_ + 0 * yy, cy_ + 0 * xx, s + 132)
        px0 = (F.hash2(cx_ + 0 * yy, cy_ + 0 * xx, s + 133) * 40).astype(np.int32)
        py0 = (F.hash2(cx_ + 0 * yy, cy_ + 0 * xx, s + 134) * 48).astype(np.int32)
        pw_ = 16 + (F.hash2(cx_ + 0 * yy, cy_ + 0 * xx, s + 135) * 36).astype(np.int32)
        ph_ = 12 + (F.hash2(cx_ + 0 * yy, cy_ + 0 * xx, s + 136) * 20).astype(np.int32)
        lx_ = xx % 80 - px0
        ly_ = yy % 80 - py0
        patch = (hp < 0.05) & (K == ROAD) & (lx_ >= 0) & (lx_ < pw_) & (ly_ >= 0) & (ly_ < ph_)
        tone[asp & patch] -= 1.0
        # a short crack sealed with tar here and there
        tone[asp & self._cracks(96, 0.12, s + 137)] -= 1.0
        # The edges are sun-faded where no tires run.
        inner = F.box_blur((K == ROAD).astype(np.float32), 10) > 0.999
        tone[asp & ~inner & (K == ROAD) & ~lot] += 1.0

        # ---- bike paths: old asphalt gone pale in the sun
        bk = m("path")
        if bk.any():
            x = self.bike_x
            tone[bk] = 4.0 + (self.Nl[bk] * 0.6 + self.Nm[bk] * 0.4 > 0.58)
            tone[bk & (R > 0.965)] += 1.0
            tone[bk & (R < 0.018)] -= 1.0
            # cracked across in places, where the pines' roots have lifted it
            tone[bk & self._cracks(56, 0.22, s + 144)] = 2.0
            # its broken edges, darker, and nibbled into by the gravel
            nib = F.value_noise(H, W, 5, s + 145)
            rim = bk & (x > 1.0 - BIKE_RIM / BIKE_HALF) & (F.box_blur(bk.astype(np.float32), 3) < 0.999)
            tone[rim] = 2.0
            crumb = rim & (x > 1.0 - 1.2 / BIKE_HALF) & (nib > 0.66)
            K[crumb] = TRAIL
            M[crumb] = MAT["trail"]
            tone[crumb] = 3.0

        # ---- concrete walks and plazas, or the Ahwahnee's cut stone
        co = m("concrete")
        if self.cfg.get("flagstone"):
            ys, xs = np.nonzero(co)
            if len(ys):
                y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
                bid, d1, gap, bdx, bdy = F.voronoi(y1 - y0, x1 - x0, 14, s + 140)
                base = np.floor(3.6 + F.hash2(bid, bid * 3, s + 141) * 2.6)
                lit = (-bdx - bdy) / 14.0
                t = base + (lit > 0.45) - (lit < -0.5)
                t = np.where(gap < 1.8, 1.0, t)
                t += (R[y0:y1, x0:x1] > 0.95) * (gap >= 1.8)
                sub = co[y0:y1, x0:x1]
                tone[y0:y1, x0:x1][sub] = t[sub]
        else:
            # Slabs poured one at a time, a few a shade lighter, saw-cut between.
            slab_t = (F.hash2(xx // 64 + 0 * yy, yy // 64 + 0 * xx, s + 142) > 0.9).astype(np.float32)
            tone[co] = (4.0 + slab_t)[co]
            tone[co & (R > 0.965)] += 1.0
            tone[co & (R < 0.02)] -= 1.0
            joint = np.broadcast_to(xx % 64 == 0, (H, W)) | np.broadcast_to(yy % 64 == 0, (H, W))
            tone[co & joint] = 2.0
            lit = np.broadcast_to(xx % 64 == 1, (H, W)) | np.broadcast_to(yy % 64 == 1, (H, W))
            tone[co & lit & ~joint] += 1.0
            tone[co & ~joint & self._cracks(64, 0.07, s + 143)] = 2.0

        # ---- water
        wa = m("water")
        lk = m("lake")
        D = self.depth
        creek = wa & (K == CREEK)
        # Deep water settles: the depth's contours wander less the deeper
        # they lie, so the middle of a lake or a big river is one calm colour
        # (the noise used to break it into a map of islands), and in the
        # middle of a broad lake the bottom drops away once more.
        settle = 1.0 - np.clip((D - 0.62) / 0.3, 0.0, 1.0)
        wt = 9.5 - D * 6.4 + (self.Nl - 0.5) * 0.8 * settle
        if (K == LAKE).any():
            broad = F.blur((K == LAKE).astype(np.float32), 130)
            wt -= np.clip((broad - 0.7) / 0.25, 0.0, 1.0) * 0.9
        tone[wa] = wt[wa]
        if self.high:
            # clear snowmelt over granite: no paler than a shallow run
            tone[creek] = np.minimum(tone[creek], 6.6)
        tone[lk] = (7.0 - D * 3.8 + (self.Nl - 0.5) * 0.8)[lk]
        # The bed shows through the shallows: cobbles.
        shallow = (wa | lk) & (D < 0.55)
        if shallow.any():
            ys, xs = np.nonzero(shallow)
            y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
            bid, d1, gap, bdx, bdy = F.voronoi(y1 - y0, x1 - x0, 9, s + 150)
            fade = 1.0 - np.clip(D[y0:y1, x0:x1] / 0.65, 0, 1)
            lit = (-bdx - bdy) / 9.0
            t = (F.hash2(bid, bid * 5, s + 151) - 0.5) * 2.0 + (lit > 0.35) * 1.0 - (lit < -0.45) * 0.5
            t = np.where(gap < 1.5, -1.0, t) * fade
            sub = shallow[y0:y1, x0:x1]
            tone[y0:y1, x0:x1][sub] += t[sub]
        zone = self.Nm > 0.52
        # still water (the lake, and a little way into the stream beside it)
        stillw = F.blur((K == LAKE).astype(np.float32), 24) > 0.3
        moving = wa & zone & ~stillw
        ys, xs, pick = F.scatter(H, W, 10, 0.5, s + 152, moving)
        for i, stp in enumerate(STREAK_H):
            sel = ((pick * len(STREAK_H)).astype(int) == i) & ~self.flow_v[ys, xs]
            F.apply_tone(tone, wa, ys[sel], xs[sel], stp)
        for i, stp in enumerate(STREAK_V):
            sel = ((pick * len(STREAK_V)).astype(int) == i) & self.flow_v[ys, xs]
            F.apply_tone(tone, wa, ys[sel], xs[sel], stp)
        dots(26, 0.22, 153, wa & zone & (D > 0.15) & (D < 0.7) & ~stillw, GLINT)
        dots(46, 0.12, 156, wa & stillw & (D > 0.2) & (D < 0.6), [GLINT[1]])
        dots(46, 0.12, 154, lk & (D > 0.2) & (D < 0.6), [GLINT[1]])
        falls = wa & (K == FALLS)
        if falls.any():
            dots(5, 0.6, 155, falls, FOAM)

        if self.cfg.get("hotel"):
            self._hotel(tone, M, over, over_m)
        self._bridges(tone, M, over, over_m)

        # ---- edges
        # Wet banks: a darker band on land along the water.
        land_wet = ~(wa | lk) & (self.wet_near > 0.05) & ~np.isin(K, (ROAD, PARKING, PAVED, BUILT, BRIDGE, BIKE))
        tone[land_wet] -= np.where(self.wet_near[land_wet] > 0.25, 2.0, 1.0)
        # (and a lit pixel along the very lip of the bank)
        tone[land_wet & (self.wet_near > 0.14) & (self.wet_near < 0.2)] += 1.0
        # Foam along the shore, broken.
        froth = F.value_noise(H, W, 5, s + 157)
        edge = (wa | lk) & (D < 0.06) & (self.Ns > 0.3)
        fo = edge & (froth > 0.34)
        if self.high:
            # a narrow creek is all shore: only the odd fleck of foam on it
            fo &= (K != CREEK) | (froth > 0.8)
        over[fo] = np.where((froth[fo] > 0.68)[:, None], C["foam_hi"], C["foam"])
        over_m |= fo
        lo = (wa | lk) & (D >= 0.075) & (D < 0.11) & (self.Ns > 0.55) & (froth > 0.45)
        over[lo] = C["foam_lo"]
        over_m |= lo

        # Stones along a creek: cobbles half in the water, half on the bank.
        if creek.any():
            by_creek = (creek & (self.creek_in < 0.35)) | land_wet & (F.box_blur(creek.astype(np.float32), 4) > 0)
            by_creek &= ~np.isin(K, (TRAIL, ROAD, BIKE) + PAVE_SET)
            stony = 0.34 if self.high else 0.2
            dots(13, clumped(0.02, stony), 159, by_creek, COBBLE, by_creek | creek | land_wet)

        # Road shoulders: gravel along the asphalt; then the lines.
        # (Lots have a narrower one: bare asphalt cut straight out of the
        # grass read as a black card lying on it.)
        rd = (K == ROAD).astype(np.float32)
        lot = (K == PARKING).astype(np.float32)
        shoulder = ((F.box_blur(rd, 10) > 0) | (F.blur(lot, 6) > 0.06 + self.Ns * 0.08)) & ~np.isin(K, WATER_SET + PAVE_SET + (ROAD, BIKE))
        M[shoulder] = MAT["trail"]
        tone[shoulder] = (2.0 + (F.box_blur(rd + lot, 4) > 0) + (R > 0.86) - (R < 0.08))[shoulder]
        if bk.any():
            # a narrower one down each side of a bike path, wandering a little
            by = F.blur((K == BIKE).astype(np.float32), BIKE_GRAVEL)
            gravel = (by > 0.05 + self.Ns * 0.07) & ~shoulder & ~np.isin(K, WATER_SET + PAVE_SET + (ROAD, BIKE, TRAIL))
            M[gravel] = MAT["trail"]
            tone[gravel] = (2.0 + (by > 0.2) + (R > 0.86) - (R < 0.08))[gravel]
            shoulder |= gravel
        dots(6, 0.3, 161, shoulder, PEBBLE)
        self._road_lines(over, over_m, M)
        self._bike_lines(over, over_m, M)
        self._parking_lines(over, over_m, tone)

        # Curbs where paving meets the ground, with a shadow outside them.
        pv = np.isin(K, (PAVED, BUILT)) & (M == MAT["concrete"])
        # (none across the mouth of a bike path)
        pb = F.blur((pv | (K == BIKE)).astype(np.float32), 2)
        curb = pv & (pb < 0.7)
        gyp, _ = np.gradient(pb)
        over[curb] = C["curb"]
        over[curb & (gyp > 0.01)] = C["curb_hi"]
        over[curb & (gyp < -0.01)] = C["curb_dk"]
        # joints between the curbstones
        over[curb & (((xx + yy) % 18) == 0)] = C["curb_dk"]
        over_m |= curb
        outside = ~pv & (K != BIKE) & (F.blur(pv.astype(np.float32), 2) > 0.02) & (gyp < -0.01) & ~(wa | lk)
        tone[outside] -= 1.0

        # Grass leaning over the edges of everything it meets.
        grassy = np.isin(M, (MAT["grass"], MAT["sedge"], MAT["alpine"], MAT["dryturf"])) & ~over_m
        gb = F.blur(grassy.astype(np.float32), 2)
        fringe = ~grassy & (gb > 0.12) & ~(wa | lk) & ~curb
        key = {"a": "g_hi", "b": "g_lo"}
        blades = _mirrored([S(["a..", "a.a", "bab", ".b."], key), S([".a", "ab", "b."], key),
                            S(["a...a", ".a.a.", ".bab.", "..b.."], key), S(["a", "b", "b"], key)])
        turf = "alpine" if self.high else "grass"
        C["g_hi"] = RAMP[turf][6]
        C["g_lo"] = RAMP[turf][4]
        dots(5, 0.55, 171, fringe, blades)
        # And thinning out over the ground beyond: tufts of the same grass a
        # little way out from the turf, rarer the further they stand, so
        # meadow gives way to duff or sand over a band rather than a line.
        bare = np.isin(M, (MAT["duff"], MAT["firduff"], MAT["needles"], MAT["sand"], MAT["soil"], MAT["grit"],
                           MAT["litter"], MAT["straw"], MAT["camp"])) & ~over_m
        reach = F.blur(grassy.astype(np.float32), 16)
        band = bare & ~grassy & (reach > 0.02) & ~(wa | lk) & ~curb
        dens = np.clip(reach * 2.0, 0.0, 0.65).astype(np.float32)
        dots(8, dens, 173, band, blades)
        strawy = (M == MAT["straw"]) & ~over_m
        sb = F.blur(strawy.astype(np.float32), 2)
        sfringe = ~strawy & ~grassy & (sb > 0.12) & ~(wa | lk) & ~curb
        C["s_hi"] = RAMP["straw"][6]
        C["s_lo"] = RAMP["straw"][3]
        dots(5, 0.5, 172, sfringe, _mirrored([S(["a..", ".a.", ".b."], {"a": "s_hi", "b": "s_lo"}),
                                              S(["a", "a", "b"], {"a": "s_hi", "b": "s_lo"})]))

        # crisp lips where turf stands over bare ground (finish.py)
        FIN.edges(tone, M, MAT, over_m)

        self._fords(tone, M, over, over_m, C)

        # ---- contact shadows
        shade = shadows.shade_field(self.d, H, W, ROOT, 1.0)
        tone -= shade
        # ---- colorize: flat steps throughout. The water's depth contours
        # wander on a slow noise instead of a dither (which the game's water
        # shader blew up into a mesh over every deep pool).
        wander = np.where(np.isin(M, (MAT["water"], MAT["lake"])), F.fbm(H, W, 34, s + 158, 2) - 0.5, 0.0) * 1.3 * settle
        idx = np.floor(tone + wander).astype(np.int32)
        out = np.zeros((H, W, 3), np.uint8)
        for name, i in MAT.items():
            sel = M == i
            if not sel.any():
                continue
            ramp = RAMP[name]
            out[sel] = ramp[np.clip(idx[sel], 0, len(ramp) - 1)]
        # Overlays (flecks, foam, lines) take the shadow as a cool darkening.
        if over_m.any():
            o = over[over_m].astype(np.float32)
            k = np.clip(shade[over_m], 0, 3)[:, None]
            o = o * (1.0 - 0.16 * k) + np.array([18, 22, 40], np.float32) * 0.06 * k
            out[over_m] = np.clip(o, 0, 255).astype(np.uint8)
        rgba = np.concatenate([out, np.full((H, W, 1), 255, np.uint8)], axis=2)
        print(f"  {self.id}: painted {W}x{H} in {time.time() - t0:.1f}s")
        return rgba

    # ------------------------------------------------------------ roads and lots

    def _road_lines(self, over, over_m, M) -> None:
        """A double yellow line down the middle of every traced road, across
        its bridges too, stopping at the edge of the road it runs into and a
        tile short of a dead end; and worn white fog lines just inside each
        edge, broken where a driveway, lot or bridge opens off the road."""
        H, W, T = self.H, self.W, self.T
        Kr = self.K == ROAD
        deck = ((self.K == BRIDGE) | self.deck_px) & (M == MAT["asphalt"])
        yel = C["yellow"]
        self.road_paint = np.zeros((H, W), bool)
        for r in self.roads:
            s = RD.arc_length(r.pts)
            cut = []
            for k in (0, 1):
                cut.append({"join": r.meet[k] + 6.0, "dead": float(T), "lot": 0.0, "edge": 0.0}[r.ends[k]])
            sel = (s >= cut[0]) & (s <= s[-1] - cut[1])
            if sel.sum() < T:
                continue
            pts = RD._resample(r.pts[sel], 0.5)
            d = _line_dist((H, W), pts, 5.0)
            line = (d >= 2.0) & (d < 4.0) & (Kr | deck)
            # the two lines just stop: no hairpin round the end of the middle
            for k in (0, 1):
                e, back = (pts[-1], pts[-9]) if k else (pts[0], pts[8])
                if r.ends[k] == "edge" or not (0 <= e[0] < W and 0 <= e[1] < H):
                    continue
                x0, y0 = np.maximum(np.floor(e).astype(int) - 6, 0)
                yy, xx = np.mgrid[y0:min(y0 + 13, H), x0:min(x0 + 13, W)]
                past = (xx + 0.5 - e[0]) * (e[0] - back[0]) + (yy + 0.5 - e[1]) * (e[1] - back[1]) > 0.0
                line[y0:y0 + past.shape[0], x0:x0 + past.shape[1]] &= ~past
            over[line] = yel
            # paint scuffed to the darker yellow in short runs
            # (never near a map edge, where the line meets the next map's)
            inner = np.zeros((H, W), bool)
            inner[96:-96, 96:-96] = True
            over[line & inner & (self.Nm < 0.12) & (self.Ns > 0.65)] = C["yellow_dk"]
            over_m |= line
            self.road_paint |= line
        # Fog lines: a worn white line just inside each edge of the traced road.
        cl = self.road_clean.astype(np.float32)
        k2 = F.box_blur(cl, 4) > 0.999
        k3 = F.box_blur(cl, 6) > 0.999
        other = self.road_beyond | np.isin(self.K, (PARKING, BRIDGE, BIKE))
        fog = Kr & k2 & ~k3 & ~(F.box_blur(other.astype(np.float32), 8) > 0)
        for r in self.roads:
            for k in (0, 1):
                if r.ends[k] == "dead":
                    fog &= ~RD.stamp_disks((H, W), r.pts[[-1 if k else 0]], r.end_width[k] * T / 2.0 + 8)
        # Worn in whole stretches: the paint is rubbed off over a few tiles
        # here and there and fades out towards each bare stretch, rather than
        # missing a pixel every few (which read as static along the road).
        wear = F.value_noise(H, W, 52, self.seed + 61)
        fog &= wear > WORN_OFF
        fog = _without_scraps(fog, 16)
        faded = (wear < WORN_OFF + 0.09) | (self.Ns < 0.1)
        over[fog] = np.where(faded[fog][:, None], C["white_dk"], C["white"])
        over_m |= fog
        self.road_paint |= fog

    def _bike_lines(self, over, over_m, M) -> None:
        """The dashed line down the middle of each bike path, worn thin, that
        keeps riders to their own side. It starts a few dashes in from where a
        path opens off a road or a plaza, and from its end."""
        H, W = self.H, self.W
        for way in self.bikes:
            s = np.arange(len(way.pts), dtype=np.float32)
            clear = F.box_blur((M == MAT["path"]).astype(np.float32), 13)
            at = np.floor(way.pts).astype(int)
            on = (at >= 0).all(axis=1) & (at[:, 0] < W) & (at[:, 1] < H)
            open_ = np.zeros(len(s), bool)
            # (whole width of path to either side: not in the mouth of it)
            open_[on] = clear[at[on, 1], at[on, 0]] > 0.99
            for start in np.arange(DASH_EVERY, len(s) - DASH_EVERY * 0.75, DASH_EVERY):
                run = (s >= start) & (s < start + DASH)
                if not open_[run].all():
                    continue
                line = (_line_dist((H, W), way.pts[run], DASH_HALF) <= DASH_HALF) & (M == MAT["path"])
                over[line] = np.where((self.Nm[line] < 0.4)[:, None], C["dash_dk"], C["dash"])
                over_m |= line

    def _car_rows(self, cars: list[dict]) -> list[list[dict]]:
        """The cars that stand side by side: in one lot, their feet within half
        a car's length of each other."""
        T = self.T
        lots = RD._components(self.grid == PARKING)
        lot_of = {}
        for n, tiles in enumerate(lots):
            for t in tiles:
                lot_of[t] = n
        by_lot: dict[int, list[dict]] = {}
        for c in cars:
            at = (int(c["y"] - 24) // T, int(c["x"]) // T)
            by_lot.setdefault(lot_of.get(at, -1), []).append(c)
        rows = []
        for parked in by_lot.values():
            parked.sort(key=lambda c: c["y"])
            for c in parked:
                if rows and rows[-1][0] in parked and c["y"] - rows[-1][0]["y"] < 48:
                    rows[-1].append(c)
                else:
                    rows.append([c])
        return rows

    def _gates(self, y_top: int, y_bot: int) -> np.ndarray:
        """The columns where a drive comes into a lot from a road across the
        head or foot of a row of stalls: a road's end, no wider than a road."""
        T, g = self.T, self.grid
        out = np.zeros(self.W, bool)
        for y, step in ((max(y_top, 0) // T, -1), (min(y_bot, self.H - 1) // T, 1)):
            for ty in (y, y + step, y + 2 * step):
                if not 0 <= ty < self.th:
                    break
                xs = np.nonzero(g[ty] == ROAD)[0]
                if not len(xs):
                    continue
                for run in np.split(xs, np.nonzero(np.diff(xs) > 1)[0] + 1):
                    if len(run) <= 4:
                        out[run[0] * T:(run[-1] + 1) * T] = True
                break
        return out

    def _stalls(self, xs: list[float]) -> tuple[float, float]:
        """The stall width and the middle of one stall that sit best under a
        row of cars at [xs]: one even set of stripes for the whole row."""
        best = (1e9, 72.0, xs[0])
        for pitch in np.arange(64.0, 90.0, 2.0):
            for shift in np.arange(0.0, pitch, 2.0):
                off = [(x - xs[0] - shift + pitch / 2.0) % pitch - pitch / 2.0 for x in xs]
                cost = max(abs(o) for o in off) + 0.05 * abs(pitch - 72.0)
                if cost < best[0]:
                    best = (cost, float(pitch), xs[0] + float(shift))
        return best[1], best[2]

    def _parking_lines(self, over, over_m, tone) -> None:
        """White stall lines round the cars parked in each lot, carried on at
        the same pitch along the row but for the way in from the road, and an
        oil stain in each stall."""
        cars = [sp for sp in self.d["sprites"] if "/car_" in sp["tex"] and sp["visible"]]
        if not cars:
            return
        H, W = self.H, self.W
        lot = self.K == PARKING
        for row in self._car_rows(cars):
            xs = sorted(float(c["x"]) for c in row)
            pitch, stall = self._stalls(xs)
            foot = float(np.median([c["y"] for c in row]))
            y_top = int(foot - 88)
            y_bot = int(foot + 4)
            mid = min(max((y_top + y_bot) // 2, 0), H - 1)
            lines = []
            x = stall - pitch / 2.0
            while 0 < x < W and lot[mid, int(x)]:
                lines.append(x)
                x -= pitch
            x = stall + pitch / 2.0
            while 0 < x < W and lot[mid, int(x)]:
                lines.append(x)
                x += pitch
            gate = self._gates(y_top, y_bot)
            for lx in lines:
                xi = int(round(lx))
                if gate[max(xi - 6, 0):xi + 8].any():
                    continue
                for yy in range(max(y_top, 0), min(y_bot, H)):
                    for xj in (xi, xi + 1):
                        if not (0 <= xj < W and lot[yy, xj]):
                            continue
                        # A whole line, scuffed in short runs rather than dotted.
                        over[yy, xj] = C["white_dk"] if self.Ns[yy, xj] < 0.22 else C["white"]
                        over_m[yy, xj] = True
                # Every stall gets a stain, parked in or not.
                cx, cy = int(lx + pitch / 2.0), int(foot - 16)
                if 0 <= cx < W and lot[min(cy, H - 1), min(cx, W - 1)] and F.hash2(np.array([cx]), np.array([cy]), 9)[0] < 0.55:
                    ey, ex = np.ogrid[-9:10, -14:15]
                    e = (ex / 11.0) ** 2 + (ey / 6.0) ** 2 + (F.hash2((ex + cx) // 3, (ey + cy) // 3, 7) - 0.5) * 0.6 < 1.0
                    y0, x0 = cy - 9, cx - 14
                    if 0 <= y0 and y0 + 19 <= H and 0 <= x0 and x0 + 29 <= W:
                        sub = tone[y0:y0 + 19, x0:x0 + 29]
                        sub[e & lot[y0:y0 + 19, x0:x0 + 29]] -= 1.0

    # ------------------------------------------------------------ bridges

    def _bridge_spans(self):
        """Each bridge in the grid: its tile rectangle (y0, y1, x0, x1), whether
        its deck runs north-south, whether a road crosses it (road at both
        ends), and whether it stands beside a road (a parapet)."""
        g = self.grid
        seen = np.zeros(g.shape, bool)
        out = []
        self._span_tiles = {}
        for ty, tx in zip(*np.nonzero(g == BRIDGE)):
            if seen[ty, tx]:
                continue
            comp = []
            stack = [(ty, tx)]
            seen[ty, tx] = True
            while stack:
                y, x = stack.pop()
                comp.append((y, x))
                for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                    ny, nx = y + dy, x + dx
                    if 0 <= ny < self.th and 0 <= nx < self.tw and not seen[ny, nx] and g[ny, nx] == BRIDGE:
                        seen[ny, nx] = True
                        stack.append((ny, nx))
            ys = [c[0] for c in comp]
            xs = [c[1] for c in comp]
            y0, y1, x0, x1 = min(ys), max(ys) + 1, min(xs), max(xs) + 1
            self._span_tiles[(y0, x0)] = comp
            # It spans the way the water isn't: water left and right means the
            # deck runs north-south.
            wl = np.isin(g[y0:y1, max(x0 - 1, 0)], WATER_SET).sum() + np.isin(g[y0:y1, min(x1, self.tw - 1)], WATER_SET).sum()
            wu = np.isin(g[max(y0 - 1, 0), x0:x1], WATER_SET).sum() + np.isin(g[min(y1, self.th - 1), x0:x1], WATER_SET).sum()
            vertical = wl > wu if wl != wu else (y1 - y0) >= (x1 - x0)
            if vertical:
                ends = (g[max(y0 - 1, 0), x0:x1] == ROAD).any() and (g[min(y1, self.th - 1), x0:x1] == ROAD).any()
            else:
                ends = (g[y0:y1, max(x0 - 1, 0)] == ROAD).any() and (g[y0:y1, min(x1, self.tw - 1)] == ROAD).any()
            beside_road = np.isin(g[max(y0 - 1, 0):y1 + 1, max(x0 - 1, 0):x1 + 1], (ROAD,)).any()
            out.append((y0, y1, x0, x1, vertical, bool(ends), beside_road))
        return out

    def _road_spans(self, ford: np.ndarray) -> list[dict]:
        """The bridges a traced road runs over: that road, the stretch of its
        line inside the bridge (pixels along it), the bridge's tiles, and
        whether the road leans, crossing the tiles on a slant."""
        T = self.T
        out = []
        for y0, y1, x0, x1, vertical, road, _beside in self._bridge_spans():
            if not road or ford[y0, x0] or self._under_sprite(y0, y1, x0, x1):
                continue
            best = None
            for r in self.roads:
                x, y = r.pts.T
                on = (x >= x0 * T) & (x < x1 * T) & (y >= y0 * T) & (y < y1 * T)
                if on.sum() >= T // 2 and (best is None or on.sum() > best[1].sum()):
                    best = (r, on)
            if best is None:
                continue
            r, on = best
            s = RD.arc_length(r.pts)[on]
            across = r.pts[on][:, 0 if vertical else 1]
            out.append({"road": r, "from": float(s[0]), "to": float(s[-1]),
                        "tiles": self._span_tiles[(y0, x0)], "leans": float(np.ptp(across)) > T / 4})
        return out

    def _span_reach(self, span: dict) -> np.ndarray:
        """Which points of the road are on a bridge of _road_spans() or near it."""
        s = RD.arc_length(span["road"].pts)
        return (s >= span["from"] - 4 * self.T) & (s <= span["to"] + 4 * self.T)

    def _spanned(self) -> np.ndarray:
        """The bridge and road tiles with water on both sides of them, across
        the way the bridge runs: the river carries on underneath. (A road
        bridge in the grid is its road with a parapet of bridge tiles down
        each side, or just the road, with water up to it on either hand.)"""
        g = self.grid
        out = np.zeros(g.shape, bool)
        wet = np.isin(g, WATER_SET)
        deck = np.isin(g, (BRIDGE, ROAD))
        for y0, y1, x0, x1, vertical, _road, _beside in self._bridge_spans():
            for ty, tx in self._span_tiles[(y0, x0)]:
                run = [(ty, tx)]
                ends = 0
                for step in (-1, 1):
                    y, x = ty, tx
                    for _ in range(9):
                        y, x = (y, x + step) if vertical else (y + step, x)
                        if not (0 <= y < self.th and 0 <= x < self.tw):
                            break
                        if wet[y, x]:
                            ends += 1
                            break
                        if not deck[y, x]:
                            break
                        run.append((y, x))
                if ends == 2:
                    for y, x in run:
                        out[y, x] = True
        for g2, wet2, out2 in ((g, wet, out), (g.T, wet.T, out.T)):
            for y in range(g2.shape[0]):
                xs = np.nonzero(g2[y] == ROAD)[0]
                if not len(xs):
                    continue
                for run in np.split(xs, np.nonzero(np.diff(xs) > 1)[0] + 1):
                    a, b = run[0] - 1, run[-1] + 1
                    if len(run) <= 6 and a >= 0 and b < g2.shape[1] and wet2[y, a] and wet2[y, b]:
                        out2[y, run] = True
        return out

    def _bridge_sprites(self) -> list:
        """The art-pixel rectangles (x0, y0, x1, y1) of the bridge sprites
        standing in the area: the ground under them is left to them."""
        if hasattr(self, "_bsprites"):
            return self._bsprites
        out = []
        for sp in self.d["sprites"]:
            if "bridge" not in sp["tex"].lower():
                continue
            try:
                w, h = Image.open(os.path.join(ROOT, sp["tex"].replace("res://", ""))).size
            except OSError:
                continue
            w *= abs(sp["sx"]) / max(sp.get("hf", 1), 1)
            h *= abs(sp["sy"]) / max(sp.get("vf", 1), 1)
            x = sp["x"] + sp["ox"] - (w / 2 if sp["centered"] else 0)
            y = sp["y"] + sp["oy"] - (h / 2 if sp["centered"] else 0)
            s = 1.0
            out.append((x * s, y * s, (x + w) * s, (y + h) * s))
        self._bsprites = out
        return out

    def _under_sprite(self, y0, y1, x0, x1) -> bool:
        T = self.T
        for sx0, sy0, sx1, sy1 in self._bridge_sprites():
            if sx0 < x1 * T and sx1 > x0 * T and sy0 < y1 * T and sy1 > y0 * T:
                return True
        return False

    def _find_fords(self) -> np.ndarray:
        """Bridge tiles that can't hold a straight plank deck: where a trail
        meets a creek on a slant the builders stamp bridge tiles touching only
        at their corners, or a tile or two without water along both sides,
        and a deck per tile came out as loose planks lying about the bank.
        These short crossings are made the high-country way instead: stepping
        stones along the trail, the creek running on under them (see _fords).
        A short straight bridge with water along both its sides keeps its
        planks, with the creek run on under it too (deck_wet). Longer and wider
        bridges, road bridges, their parapets, and the ground under a bridge
        sprite keep what they had."""
        g = self.grid
        ford = np.zeros(g.shape, bool)
        # small plank bridges over a creek, which the water runs on under
        self.deck_wet = np.zeros(g.shape, bool)
        wet = np.isin(g, WATER_SET)
        br = g == BRIDGE
        big = np.zeros(g.shape, bool)
        for y0, y1, x0, x1, _v, _r, _b in self._bridge_spans():
            if len(self._span_tiles[(y0, x0)]) > 2:
                big[y0:y1, x0:x1] = True
        for y0, y1, x0, x1, vertical, road, beside_road in self._bridge_spans():
            if road or beside_road or self._under_sprite(y0, y1, x0, x1):
                continue
            tiles = self._span_tiles[(y0, x0)]
            mine = set(tiles)
            filled = len(tiles) == (y1 - y0) * (x1 - x0)
            small = len(tiles) <= 2
            # big bridges keep their decks, and so do the short pieces off
            # their corners and a bridge at the map's edge (the next area's
            # half carries on from it)
            edge = y0 == 0 or x0 == 0 or y1 == self.th or x1 == self.tw
            near_big = big[max(y0 - 1, 0):y1 + 1, max(x0 - 1, 0):x1 + 1].any()
            if not small or edge or near_big:
                continue
            corner = any(
                0 <= y + dy < self.th and 0 <= x + dx < self.tw and br[y + dy, x + dx] and (y + dy, x + dx) not in mine
                for y, x in tiles for dy in (-1, 0, 1) for dx in (-1, 0, 1))
            if vertical:
                sides = wet[y0:y1, max(x0 - 1, 0)].any() and wet[y0:y1, min(x1, self.tw - 1)].any()
            else:
                sides = wet[max(y0 - 1, 0), x0:x1].any() and wet[min(y1, self.th - 1), x0:x1].any()
            if filled and sides and not corner:
                for ty, tx in tiles:
                    self.deck_wet[ty, tx] = True
                continue
            for ty, tx in tiles:
                ford[ty, tx] = True
        # A footpath laid straight over a creek, with no bridge, is a ford
        # too (a broad way is not: the creek goes under it).
        cut = np.zeros(g.shape, bool)
        for ty, tx in zip(*np.nonzero(g == TRAIL)):
            for ay, ax in ((0, 1), (1, 0), (1, 1), (1, -1)):
                met = 0
                for step in (-1, 1):
                    y, x = ty, tx
                    for _ in range(3):
                        y, x = y + ay * step, x + ax * step
                        if not (0 <= y < self.th and 0 <= x < self.tw):
                            break
                        if g[y, x] == CREEK:
                            met += 1
                            break
                        if g[y, x] != TRAIL:
                            break
                if met == 2:
                    cut[ty, tx] = True
        for group in RD._components(cut):
            if len(group) <= 3:
                for c in group:
                    ford[c] = True
        # one crossing, one way over it: a plank deck touching a ford is
        # stepping stones as well
        P = np.pad(ford, 1)
        beside = np.zeros(g.shape, bool)
        for dy in (0, 1, 2):
            for dx in (0, 1, 2):
                beside |= P[dy:dy + self.th, dx:dx + self.tw]
        ford |= self.deck_wet & beside
        self.deck_wet &= ~ford
        self.ford_t = ford
        return ford

    def _ford_lines(self) -> list:
        """For each ford (ford tiles touching, corners too), the straight line
        across it between the two trail ends that come down to it farthest
        apart: the tread is painted along it on dry ground and stepping stones
        on the water."""
        T = self.T
        g = self.grid
        out = []
        seen = np.zeros(g.shape, bool)
        ends = []
        for tr in self.trails:
            if len(tr.pts):
                ends += [tr.pts[0], tr.pts[-1]]
        ends = np.array(ends) if ends else np.zeros((0, 2))
        for ty, tx in zip(*np.nonzero(self.ford_t)):
            if seen[ty, tx]:
                continue
            group, stack = [], [(ty, tx)]
            seen[ty, tx] = True
            while stack:
                y, x = stack.pop()
                group.append((y, x))
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        ny, nx = y + dy, x + dx
                        if 0 <= ny < self.th and 0 <= nx < self.tw and self.ford_t[ny, nx] and not seen[ny, nx]:
                            seen[ny, nx] = True
                            stack.append((ny, nx))
            cen = np.array([[(x + 0.5) * T, (y + 0.5) * T] for y, x in group])
            if len(ends):
                dist = np.min(np.hypot(*(ends[:, None, :] - cen[None, :, :]).transpose(2, 0, 1)), axis=1)
                near = ends[dist < T * 1.6]
            else:
                near = np.zeros((0, 2))
            if len(near) < 2:
                continue
            dd = np.hypot(*(near[:, None, :] - near[None, :, :]).transpose(2, 0, 1))
            i, j = np.unravel_index(np.argmax(dd), dd.shape)
            p0, p1 = near[i], near[j]
            L = float(np.hypot(*(p1 - p0)))
            if L < 8.0:
                continue
            out.append((p0, p1))
        return out

    def _fords(self, tone, M, over, over_m, C) -> None:
        """Stepping stones where a trail fords a creek: flat granite slabs a
        stride apart along the tread, lit on top, a dark wet foot in the water
        and a fleck of foam upstream. (And the shore's foam, laid on after the
        decks, taken back off them, all but a road's painted lines.)"""
        over_m[self.deck_px & ~self.road_paint] = False
        if not self.ford_t.any():
            return
        T = self.T
        H, W = self.H, self.W
        wa = np.isin(M, (MAT["water"], MAT["lake"]))
        spots = []
        # stones a stride apart on the water along each ford's line
        for p0, p1 in self.ford_lines:
            L = float(np.hypot(*(p1 - p0)))
            u = (p1 - p0) / L
            n = np.array([-u[1], u[0]])
            # from bank to bank: the tread may stop short of the water's edge
            # or run a little way into it
            lead = [0.0, 0.0]
            for j, (q0, way) in enumerate(((p0, -u), (p1, u))):
                for step in range(4, 72, 4):
                    q = q0 + way * step
                    if not (0 <= q[0] < W and 0 <= q[1] < H) or not wa[int(q[1]), int(q[0])]:
                        break
                    lead[j] = float(step)
            k = 0
            for t in np.arange(7.0 - lead[0], L - 4.0 + lead[1], 15.0):
                q = p0 + u * t
                if not (0 <= q[0] < W and 0 <= q[1] < H) or not wa[int(q[1]), int(q[0])]:
                    continue
                off = (2.4 if k % 2 else -2.4) * (0.6 + float(F.hash2(np.array(int(t)), np.array(k), self.seed + 191)))
                spots.append(q + n * off)
                k += 1
        # and one on any ford tile the tread missed that shows water, where
        # the player can still walk
        for ty, tx in zip(*np.nonzero(self.ford_t & (self.grid == BRIDGE))):
            c = np.array([(tx + 0.5) * T, (ty + 0.5) * T])
            if wa[int(c[1]), int(c[0])] and all(np.hypot(*(c - q)) > 14.0 for q in spots):
                spots.append(c)
        R = self.R
        for j, (cx, cy) in enumerate(spots):
            h = float(F.hash2(np.array(int(cx)), np.array(int(cy)), self.seed + 193))
            rx, ry = 6.8 + 2.0 * h, 4.8 + 1.2 * (1.0 - h)
            x0, x1 = int(cx - rx - 4), int(cx + rx + 5)
            y0, y1 = int(cy - ry - 4), int(cy + ry + 5)
            if x0 < 0 or y0 < 0 or x1 > W or y1 > H:
                continue
            yy, xx = np.mgrid[y0:y1, x0:x1]
            dx = xx + 0.5 - cx
            dy = yy + 0.5 - cy
            stone = (dx / rx) ** 2 + (dy / ry) ** 2 <= 1.0
            foot = ((dx - 1.6) / (rx + 1.2)) ** 2 + ((dy - 2.4) / (ry + 1.2)) ** 2 <= 1.0
            ring = ((dx + 1.2) / (rx + 2.0)) ** 2 + ((dy + 1.2) / (ry + 2.0)) ** 2 <= 1.0
            sub_t = tone[y0:y1, x0:x1]
            sub_m = M[y0:y1, x0:x1]
            sub_w = wa[y0:y1, x0:x1]
            # the wet foot: water darkened just below and right of the stone
            sub_t[foot & ~stone & sub_w] -= 2.0
            # foam caught on the upstream side
            fm = ring & ~stone & ~foot & sub_w & (R[y0:y1, x0:x1] > 0.35)
            over[y0:y1, x0:x1][fm] = C["foam"]
            over_m[y0:y1, x0:x1] |= fm
            sub_m[stone] = MAT["granite"]
            sub_t[stone] = 5.0
            sub_t[stone & (dy < -ry * 0.3)] = 6.0
            sub_t[stone & (dy > ry * 0.4)] = 3.0
            sub_t[stone & (dx > rx * 0.55) & (dy > 0)] = 2.0
            grain = R[y0:y1, x0:x1]
            sub_t[stone & (grain > 0.93)] += 1.0
            sub_t[stone & (grain < 0.06)] -= 1.0
            over_m[y0:y1, x0:x1][stone] = False

    def _bridges(self, tone, M, over, over_m) -> None:
        """Bridges with no sprite of their own: a plank footbridge with rails,
        or, where a road crosses, the road between two parapets. Each casts a
        shadow on the water beside it."""
        T = self.T
        H, W = self.H, self.W
        self.deck_px = np.zeros((H, W), bool)
        carried = set()
        for span in self.road_spans:
            self._road_bridge(span, tone, M)
            carried.update(span["tiles"])
        for y0, y1, x0, x1, vertical, road, beside_road in self._bridge_spans():
            if self.ford_t[y0, x0] or self._under_sprite(y0, y1, x0, x1):
                continue
            if self._span_tiles[(y0, x0)][0] in carried:
                continue
            if not road and beside_road:
                # A parapet beside a road bridge: a granite wall, lit on top.
                py0, py1, px0, px1 = y0 * T, y1 * T, x0 * T, x1 * T
                sub_t = tone[py0:py1, px0:px1]
                M[py0:py1, px0:px1] = MAT["granite"]
                yy, xx = np.mgrid[py0:py1, px0:px1]
                block = F.hash2(xx // 16 + (yy // 10) * 3, yy // 10, self.seed + 183)
                sub_t[:] = 5.0 + (block > 0.6) - (block < 0.2)
                sub_t[(yy % 10 == 1) | ((xx + (yy // 10) * 8) % 16 == 1)] += 1.0
                sub_t[(xx + (yy // 10) * 8) % 16 == 0] = 3.0
                sub_t[yy % 10 == 0] = 3.0
                sub_t[self.R[py0:py1, px0:px1] > 0.94] += 1.0
                sub_t[yy < py0 + 2] = 7.0
                sub_t[yy >= py1 - 2] = 2.0
                over_m[py0:py1, px0:px1] = False
                continue
            py0, py1, px0, px1 = y0 * T, y1 * T, x0 * T, x1 * T
            if vertical:
                px0 += 4
                px1 -= 4
            else:
                py0 += 4
                py1 -= 4
            yy, xx = np.mgrid[py0:py1, px0:px1]
            along = (yy - py0) if vertical else (xx - px0)
            across = (xx - px0) if vertical else (yy - py0)
            width = (px1 - px0) if vertical else (py1 - py0)
            sub_t = tone[py0:py1, px0:px1]
            sub_m = M[py0:py1, px0:px1]
            if road:  # (no road was traced over it)
                sub_m[:] = MAT["asphalt"]
                sub_t[:] = 3.0 + (self.R[py0:py1, px0:px1] > 0.965)
                rail = (across < 6) | (across >= width - 6)
                sub_m[rail] = MAT["concrete"]
                sub_t[rail] = np.where((across[rail] < 2) | ((across[rail] >= width - 6) & (across[rail] < width - 4)), 6.0, 4.0)
                sub_t[rail & (along % 24 == 0)] = 2.0
                sub_t[((across >= 4) & (across < 6)) | (across >= width - 2)] = 2.0
            else:
                sub_m[:] = MAT["wood"]
                plank = along // 6
                sub_t[:] = 3.0 + (F.hash2(plank, plank * 3, self.seed + 181) > 0.55)
                sub_t[along % 6 == 1] += 1.0
                sub_t[along % 6 == 0] -= 1.0
                # wood grain along each plank, and a nail at either end
                sub_t[(F.hash2(plank * 7 + along % 6, (across + plank * 5) // 7, self.seed + 182) > 0.86) & (along % 6 > 1)] -= 1.0
                sub_t[(along % 6 == 3) & ((across == 6) | (across == width - 7))] = 1.0
                rail = (across < 4) | (across >= width - 4)
                sub_t[rail] = 5.0
                sub_t[(across == 0) | (across == width - 4)] = 6.0
                sub_t[((across >= 2) & (across < 4)) | (across >= width - 2)] = 2.0
                sub_t[rail & (along % 20 < 4)] += 1.0
            # The shadow on the water to the right of, or below, the deck.
            if vertical:
                sy0, sy1, sx0, sx1 = py0 + 4, py1, px1, min(px1 + 6, W)
            else:
                sy0, sy1, sx0, sx1 = py1, min(py1 + 6, H), px0 + 4, px1
            sh = np.isin(M[sy0:sy1, sx0:sx1], (MAT["water"], MAT["lake"]))
            tone[sy0:sy1, sx0:sx1][sh] -= 2.0
            over_m[py0:py1, px0:px1] = False
            self.deck_px[py0:py1, px0:px1] = True

    def _road_bridge(self, span: dict, tone, M) -> None:
        """A road's bridge: the road runs on over the water, and a low granite
        parapet follows each edge of it from bank to bank, lit on top, with
        its face in shade."""
        H, W, T = self.H, self.W, self.T
        r = span["road"]
        near = self._span_reach(span)
        pts, at, half = r.pts[near], RD.arc_length(r.pts)[near], RD.radii(r, T)[near]
        pad = int(half.max()) + 2 * PARAPET + 2
        x0, y0 = np.maximum(np.floor(pts.min(axis=0)).astype(int) - pad, 0)
        x1, y1 = np.minimum(np.ceil(pts.max(axis=0)).astype(int) + pad, (W, H))
        yy, xx = np.mgrid[y0:y1, x0:x1]
        i = np.empty(yy.shape, np.int32)
        d = np.empty(yy.shape, np.float32)
        for row in range(yy.shape[0]):  # the point of the line nearest each pixel
            gap = np.hypot(xx[row][:, None] + 0.5 - pts[:, 0], yy[row][:, None] + 0.5 - pts[:, 1])
            i[row] = gap.argmin(axis=1)
            d[row] = gap.min(axis=1)
        out = d - half[i]  # how far outside the asphalt
        along = at[i]
        run = np.gradient(pts, axis=0)[i]
        level = np.abs(run[..., 0]) >= np.abs(run[..., 1])
        # below the road, or on its right where it runs north and south
        fore = np.where(level, yy + 0.5 > pts[i][..., 1], xx + 0.5 > pts[i][..., 0])
        wet = np.isin(self.K[y0:y1, x0:x1], WATER_SET) & (out >= 0) & (out < PARAPET + 2)
        wet &= (along > at[0] + 1.0) & (along < at[-1] - 1.0)
        lo, hi = span["from"], span["to"]
        if wet.any():
            lo, hi = along[wet].min() - ABUTMENT, along[wet].max() + ABUTMENT
        on = (along >= lo) & (along <= hi)
        wall = on & (out >= 0) & (out < PARAPET)
        course = np.where(fore, np.floor(out), PARAPET - 1 - np.floor(out)).astype(np.int32)
        sub_t, sub_m = tone[y0:y1, x0:x1], M[y0:y1, x0:x1]
        sub_m[wall] = MAT["concrete"]
        sub_t[wall] = np.take(PARAPET_TONES, np.clip(course, 0, PARAPET - 1))[wall]
        joint = ((along - lo).astype(np.int32) % 24 == 0) | (along - lo < 1.0) | (hi - along < 1.0)
        sub_t[wall & joint] = 1.0
        shade = on & fore & (out >= PARAPET) & (out < 2 * PARAPET) & np.isin(sub_m, (MAT["water"], MAT["lake"]))
        sub_t[shade] -= 2.0
        self.deck_px[y0:y1, x0:x1] |= on & (out < PARAPET)

    # ------------------------------------------------------------ the Ahwahnee

    def _hotel(self, tone, M, over, over_m) -> None:
        """The entrance circle (a gravel drive with a cobble curb round a lawn
        island) and the rose garden's four beds, as build_ahwahnee.gd lays them."""
        T = self.T
        g = self.grid
        H, W = self.H, self.W
        cols = [x for x in range(self.tw) if self.th > 46 and (g[46:, x] == PARKING).all()]
        if cols:
            cx = (cols[len(cols) // 2] + 0.5) * T
            cy = 42.0 * T
            ro = (10.5 * T, 5.6 * T)
            ri = (7.3 * T, 3.2 * T)
            yy, xx = np.mgrid[0:H, 0:W]
            dx = xx + 0.5 - cx
            dy = yy + 0.5 - cy
            eo = (dx / ro[0]) ** 2 + (dy / ro[1]) ** 2
            ei = (dx / ri[0]) ** 2 + (dy / ri[1]) ** 2
            ring = (eo <= 1.0) & (ei >= 1.0)
            curb = ring & ((eo > 0.9) | (ei < 1.16))
            drive = ring & ~curb
            island = ei < 1.0
            south = (self.K == PARKING) & (yy > cy) & (np.abs(dx) < 1.6 * T) & (eo > 1.0)
            gravel = drive | south
            M[gravel] = MAT["trail"]
            tone[gravel] = (4.0 + (self.Nm[gravel] > 0.55) + (self.R[gravel] > 0.9) - (self.R[gravel] < 0.06))
            out_lot = (self.K == PARKING) & (eo > 1.0) & ~south
            for sel in (island, out_lot):
                M[sel] = MAT["grass"]
                tone[sel] = 4.0 + (self.Nl[sel] > 0.4) + (self.Nm[sel] > 0.7)
            cob = F.hash2((xx[curb] + yy[curb]) // 6, (xx[curb] - yy[curb]) // 4, 90)
            col = np.where((cob > 0.5)[:, None], C["curb_hi"], C["curb"])
            joint = (eo[curb] > 0.975) | (ei[curb] < 1.04)
            col[joint] = C["curb_dk"]
            over[curb] = col
            over_m[curb] = True
        for qx, qy in ((63, 38), (70, 38), (63, 43), (70, 43)):
            mx = (qx + 3) * T
            my = (qy + 2) * T
            x0, y0, w, h = mx - 56, my - 28, 112, 56
            sub = np.zeros((H, W), bool)
            sub[y0 + 2:y0 + h - 2, x0:x0 + w] = True
            sub[y0:y0 + h, x0 + 2:x0 + w - 2] = True
            M[sub] = MAT["bed"]
            tone[sub] = 2.0 + (self.Ns[sub] > 0.55) + (self.R[sub] > 0.9) * 2


def main() -> None:
    args = sys.argv[1:]
    if not args:
        print(__doc__)
        sys.exit(1)
    out_dir = None
    if "--out" in args:
        i = args.index("--out")
        out_dir = args[i + 1]
        del args[i:i + 2]
        os.makedirs(out_dir, exist_ok=True)
    dump_dir = args[0]
    wanted = set(args[1:])
    for name in sorted(os.listdir(dump_dir)):
        if not name.endswith(".json"):
            continue
        rid = name[:-5]
        if wanted and rid not in wanted:
            continue
        dump = json.load(open(os.path.join(dump_dir, name)))
        out = Painter(dump).paint()
        path = os.path.join(ROOT, dump["ground"].replace("res://", ""))
        if out_dir:
            path = os.path.join(out_dir, os.path.basename(path))
        Image.fromarray(out, "RGBA").save(path)
        print("wrote", path)


if __name__ == "__main__":
    main()
