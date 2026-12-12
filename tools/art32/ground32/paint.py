#!/usr/bin/env python3
"""Paints the ground of the park's hand-made outdoor areas again, for the
32px game, from the terrain grid that decides where the player can walk (so
collision and foraging are unchanged).

The 16px builders paint each area's ground and the 32px pass upgrades it,
which left blotchy camouflage, glyph-like dither marks, muddy roads and
salt-and-pepper lots. This paints the ground on the same two-pixel grain as
the sprites standing on it (art pixels of 2x2, rounded off by Scale2x as the
sprites were), in clusters of flat tone with the texture in small hand-shaped
motifs rather than noise:

- Valley meadow as tufts of blades with seed heads and a few lupine, yarrow,
  buttercup and shooting stars; ponderosa and cedar needle duff with cones and
  twigs; mown lawn in soft patches with clover; oak litter and grass cured gold in
  the foothills; red fir duff, cones and granite grit at Glacier Point;
  chaparral soil with manzanita leaves; grass leaning over every edge.
- Asphalt roads with a double yellow line, worn white fog lines and gravel
  shoulders; lots striped round the cars parked in them, with oil stains;
  concrete walks with saw-cut joints and granite curbs; cut stone on the
  Ahwahnee's terraces and a cobble curb round its entrance circle.
- The Merced deepening from a cobbled bed in the shallows to blue-green pools,
  with current streaks, sun glints and a broken foam line, wet dark banks,
  and sand bars with ripples and pebbles; Mirror Lake still and green.
- Granite slabs peeling in sheets with cracks and lichen; talus as lit blocks.
- No tile steps: grass, duff, sand and walkable rock are rounded off before
  their borders are warped, grass thins out in tufts over the ground beyond
  it, and lake and river shores wander a few pixels (see _shore_mask).
- A shadow under every tree, building, rock, car and bench, cast down and to
  the right (the light is from the upper left), on the ground's own ramps.
- A finish over it all (finish.py): an art pixel of dark lip under turf where
  it meets bare ground, a lit top edge, a shadow cast onto the dirt below,
  slabs rimmed light above and dark below, a worn lip along trails, and the
  small wobbles of tone flattened so tufts gather in clumps on quiet ground.

Tuolumne Meadows and Tenaya Lake keep their own ground; own_roads.py paints
their roads the way this paints everyone else's.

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

import field as F  # noqa: E402
import finish as FIN  # noqa: E402
import granite  # noqa: E402
import roads as RD  # noqa: E402
import shadows  # noqa: E402
import trails as TR  # noqa: E402
from pixel32 import scale2x  # noqa: E402
from ramps import COLORS, RAMPS  # noqa: E402

(FOREST, MEADOW, WET_MEADOW, FOOTHILL, FIR, SUBALPINE, SCRUB, GRANITE, CLIFF, TALUS, SCREE,
 RIVER, LAKE, CREEK, FALLS, SAND, ROAD, PARKING, BRIDGE, TRAIL, PAVED, CAMP, SNOW, ALPINE,
 LAWN, BUILT) = range(26)
WATER_SET = (RIVER, LAKE, CREEK, FALLS)
PAVE_SET = (PARKING, PAVED, BUILT, BRIDGE)

SKIP = {"tuolumne_meadows", "tenaya_lake"}
# Road and lot lines used to lose single pixels at random, which read as
# static along every road. mend_lines.py sets this to paint a ground the old
# way once more, so it can tell which pixels the change touched.
SPECKLED_LINES = False

# Seam crossings each map's roads are bent to meet (see roads.anchor_end):
# {region: [{"side": [sx, sy], "at": game px along the edge, "width": tiles}]}.
_SEAMS_PATH = os.path.join(HERE, "road_seams.json")
ROAD_SEAMS = json.load(open(_SEAMS_PATH)).get("regions", {}) if os.path.exists(_SEAMS_PATH) else {}
# The share of the trail's half width that is its worn rim.
EDGE_SHARE = TR.EDGE / TR.HALF

# Per-area settings: what the forest kind is in that place, and the shapes
# the 16px builders drew over the tile ground.
REGIONS: dict[str, dict] = {
    "lamon_homestead": {"forest": "orchard"},
    "el_portal": {"forest": "oakwood"},
    "hetch_hetchy": {"forest": "oakwood"},
    "curry_village": {"lawn": (26, 28, 53, 23)},
    "the_ahwahnee": {"hotel": True, "flagstone": True},
    # The back of Half Dome: steep rock round the summit and the saddle, and
    # the drop off the northwest face beyond the top two rows.
    "half_dome": {"steep": True, "drop": 2},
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


TONE = {"3": 3, "2": 2, "1": 1, "0": 0, "d": -1, "D": -2, "E": -3}
# Grass: tufts of blades, lit at the tips and dark at the root.
TUFTS = [
    S(["2...2", ".1.1.", "d1d1d"], TONE),
    S(["1.2", "1.1", "dDd"], TONE),
    S([".2.", "21.", "dd."], TONE),
    S(["2..", ".1.", ".d."], TONE),
    S(["..2", ".1.", ".d."], TONE),
    S(["2.1.2", "1.1.1", "dDdDd"], TONE),
]
DARK_BLADES = [S(["d", "D"], TONE), S(["d.d", "DdD"], TONE), S(["D"], TONE)]
FINE = [S(["1", "d"], TONE), S(["1"], TONE), S(["d"], TONE)]
NEEDLES = [
    S(["1.", ".1"], TONE), S([".1", "1."], TONE), S(["11"], TONE), S(["2"], TONE),
    S(["d.", ".d"], TONE), S([".d", "d."], TONE), S(["dd"], TONE), S(["D"], TONE),
]
STRAW = [
    S(["2", "1", "d"], TONE), S(["2.", ".1", ".d"], TONE), S([".2", "1.", "d."], TONE),
    S(["2.2", "1.1", "ddd"], TONE), S(["1", "d"], TONE),
]
CONE = S(["hc", "cd"], {"h": "cone_hi", "c": "cone", "d": "cone_dk"})
FIR_CONE = S([".h.", "chc", "cdc", ".d."], {"h": "cone_hi", "c": "cone", "d": "cone_dk"})
TWIG = [S(["ttT"], {"t": "twig", "T": "twig_hi"}), S(["t..", ".tT"], {"t": "twig", "T": "twig_hi"})]
PEBBLE = [
    S(["a", "s"], {"a": "peb_a", "s": "peb_sh"}), S(["ab", "ss"], {"a": "peb_a", "b": "peb_b", "s": "peb_sh"}),
    S(["d", "s"], {"d": "peb_d", "s": "peb_sh"}), S(["c"], {"c": "peb_c"}), S(["b"], {"b": "peb_b"}),
]
SEED = [S(["s"], {"s": "seed"}), S(["s", "k"], {"s": "seed", "k": "seed_dk"})]
FLOWERS = [
    S(["L", "l"], {"L": "lupine_hi", "l": "lupine"}),
    S(["y"], {"y": "yarrow"}), S(["b"], {"b": "buttercup"}), S(["p"], {"p": "shooting"}),
    S(["y.y"], {"y": "yarrow"}),
]
OATS = [S(["s", "k"], {"s": "seed", "k": "seed_dk"}), S(["s"], {"s": "seed"})]
LEAVES = [
    S(["ab"], {"a": "leaf_oak", "b": "leaf_oak2"}), S(["a", "d"], {"a": "leaf_oak", "d": "leaf_dk"}),
    S(["b"], {"b": "leaf_oak2"}), S(["a"], {"a": "leaf_oak"}),
]
MANZ = [S(["m"], {"m": "manz_leaf"}), S(["mn"], {"m": "manz_leaf", "n": "manz_leaf2"}), S(["n"], {"n": "manz_leaf2"})]
LICHEN = [
    S(["ll", "Ll"], {"l": "lichen", "L": "lichen_dk"}), S(["o"], {"o": "lichen_o"}),
    S(["l."], {"l": "lichen"}), S(["L"], {"L": "lichen_dk"}),
]
LIMBS = [
    S(["ttttT"], {"t": "twig", "T": "twig_hi"}), S(["t....", ".tt..", "...tT"], {"t": "twig", "T": "twig_hi"}),
    S(["...tT", ".tt..", "t...."], {"t": "twig", "T": "twig_hi"}), S(["t.", "t.", ".t", ".T"], {"t": "twig", "T": "twig_hi"}),
    S(["tttT.", "..t.."], {"t": "twig", "T": "twig_hi"}),
]
WOLF = [S(["w"], {"w": "wolf"}), S(["wW"], {"w": "wolf", "W": "wolf_dk"}), S(["w.", ".W"], {"w": "wolf", "W": "wolf_dk"})]
# Cobbles lying on the sand: lit on top, a shadow under the low side.
COBBLE = [
    S(["ab", "cs"], {"a": "peb_d", "b": "peb_a", "c": "peb_a", "s": "peb_sh"}),
    S(["aab", "bbs", ".ss"], {"a": "peb_d", "b": "peb_a", "s": "peb_sh"}),
    S(["ab", "ss"], {"a": "peb_a", "b": "peb_b", "s": "peb_sh"}),
    S(["a", "s"], {"a": "peb_d", "s": "peb_sh"}),
]
CUSHION = [
    S(["ab", "cc"], {"a": "cush_hi", "b": "cush", "c": "cush_dk"}), S(["a", "c"], {"a": "cush", "c": "cush_dk"}),
    S(["pa", "cc"], {"p": "shooting", "a": "cush", "c": "cush_dk"}), S(["ya", "cc"], {"y": "buttercup", "a": "cush", "c": "cush_dk"}),
    S(["la", "cc"], {"l": "lupine_hi", "a": "cush", "c": "cush_dk"}),
]
CLOVER = S(["c.c"], {"c": "clover"})
GLINT = [S(["f"], {"f": "foam_hi"}), S(["ff"], {"f": "foam_hi"})]
STREAK_H = [S(["11"], TONE), S(["111"], TONE), S(["1"], TONE), S(["dd"], TONE)]
STREAK_V = [S(["1", "1"], TONE), S(["1", "1", "1"], TONE), S(["d", "d"], TONE)]
APPLE = S(["r"], {"r": "lichen_o"})


# A fog line is rubbed away where the wear noise is under this.
WORN_OFF = 0.2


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
        # Painted on art pixels of 2x2 world pixels, then Scale2x'd.
        self.T = dump["tile"] // 2
        self.tw = dump["w"]
        self.th = dump["h"]
        self.W = self.tw * self.T
        self.H = self.th * self.T
        self.grid = np.array(dump["kinds"], np.int32).reshape(self.th, self.tw)
        self.seed = sum(ord(c) * (i + 1) for i, c in enumerate(self.id)) * 7919
        # The high country (any subalpine or alpine ground): lodgepole needles
        # on granite sand, short cool turf, borders shaped by snowmelt.
        self.high = bool(np.isin(self.grid, (SUBALPINE, ALPINE)).any())
        # where roads cross the seams to the next maps (road_seams.py), in art px
        self.road_anchors = [dict(a, at=a["at"] / 2.0) for a in ROAD_SEAMS.get(self.id, [])]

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
        wide = np.clip((F.blur(F.upsample(wide_t, T), 12) - 0.14) / 0.36, 0.0, 1.0)
        b = F.blur(up, 10) * (1.0 - wide) + F.blur(up, 20) * wide
        # Hold still beside bridges, falls and the edges of the map.
        hold_t = np.isin(g, (BRIDGE, FALLS)).astype(np.float32)
        still = F.blur(F.upsample(hold_t, T), 14) * 3.0
        yy, xx = np.mgrid[0:H, 0:W]
        edge = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)).astype(np.float32)
        free = np.clip(1.0 - still, 0.0, 1.0) * np.clip((edge - 4.0) / 14.0, 0.0, 1.0)
        amp = (0.4 + 0.6 * wide) * free
        wx = ((F.fbm(H, W, 48, s + 40, 2) - 0.5) * 14.0 + (F.value_noise(H, W, 13, s + 41) - 0.5) * 5.0) * amp
        wy = ((F.fbm(H, W, 48, s + 42, 2) - 0.5) * 14.0 + (F.value_noise(H, W, 13, s + 43) - 0.5) * 5.0) * amp
        sx = np.clip(np.rint(xx + wx).astype(np.int32), 0, W - 1)
        sy = np.clip(np.rint(yy + wy).astype(np.int32), 0, H - 1)
        bw = b[sy, sx]
        del sx, sy, wx, wy, xx, yy
        # Rivers swell and narrow a little along their length.
        cut = 0.5 + ((self.Nl - 0.5) * 0.36 + (self.Nm - 0.5) * 0.2) * (0.5 + 0.5 * free)
        m = bw > cut
        # Never pinched shut: the middle of every wet tile run stays water,
        # and nothing far from the water turns wet.
        core = F.box_blur(up, 4) > 0.999
        m = (m | core) & (b > 0.06)
        return m, bw

    def layout(self) -> None:
        H, W, T = self.H, self.W, self.T
        g = self.grid
        s = self.seed
        self.Nl = F.fbm(H, W, 110, s + 1, 3)
        self.Nm = F.fbm(H, W, 32, s + 2, 2)
        self.Ns = F.value_noise(H, W, 4, s + 3)
        self.Np = F.fbm(H, W, 55, s + 4, 3)
        self.R = F.hash2(*np.mgrid[0:H, 0:W][::-1], s + 5)
        self.B = F.bayer(H, W)
        lawn = self.cfg.get("lawn")
        if lawn:
            x0, y0, lw, lh = lawn
            sub = g[y0:y0 + lh, x0:x0 + lw]
            sub[sub == MEADOW] = LAWN

        hard = np.isin(g, WATER_SET + PAVE_SET + (ROAD, TRAIL))
        natural = self._fill_nearest(~hard, g, 8)
        natural[natural < 0] = FOREST
        soft = (MEADOW, WET_MEADOW, SUBALPINE, FOREST, FIR, SAND, FOOTHILL, SCRUB)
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
                f = F.blur(F.upsample((natural == k).astype(np.float32), T), 12)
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
        wx = (F.fbm(H, W, 20, s + 6, 2) - 0.5) * 16 + (F.value_noise(H, W, 6, s + 12) - 0.5) * 7 + (self.R - 0.5) * 2
        wy = (F.fbm(H, W, 20, s + 7, 2) - 0.5) * 16 + (F.value_noise(H, W, 6, s + 13) - 0.5) * 7
        K = look(wx, wy)
        del wx, wy
        # Rock and soft ground meet along a looser line than the close warp
        # gives: long runs of a tile row or column read as a ruler edge.
        wx = (F.fbm(H, W, 34, s + 10, 3) - 0.5) * 30
        wy = (F.fbm(H, W, 34, s + 11, 3) - 0.5) * 30
        K3 = look(wx, wy)
        K = np.where(np.isin(K, loose) & np.isin(K3, loose), K3, K)
        del wx, wy, K3
        # The meadow, the forest floor and the sand meet in long tongues and
        # bays, not along the grid's straight runs: a second, wider warp, used
        # only where both kinds are soft ground (the rock and cliffs keep the
        # closer warps, so what blocks stays put). Widest up high, where the
        # borders are shaped by snowmelt.
        reach = 60 if self.high else 64
        wx = (F.fbm(H, W, 46, s + 8, 3) - 0.5) * reach
        wy = (F.fbm(H, W, 46, s + 9, 3) - 0.5) * reach
        K2 = look(wx, wy)
        K = np.where(np.isin(K, soft) & np.isin(K2, soft), K2, K)
        del wx, wy, K2, nat_px

        # Smoothed groups, lowest priority first.
        # Trails traced to one clean line each and painted at a steady width
        # (see trails.py), not the tiles rounded off one by one.
        # A ford (see _find_fords): the trail runs up to it from each side,
        # the creek runs on through it, and stepping stones cross it.
        ford = self._find_fords()
        anchors = np.isin(g, (ROAD, PARKING, BRIDGE, PAVED, CAMP, BUILT))
        self.trails = TR.trace(g == TRAIL, anchors, T)
        self.ford_lines = self._ford_lines()
        for p0, p1 in self.ford_lines:
            n = max(int(np.hypot(*(p1 - p0))), 2)
            link = TR.Trail(p0[None, :] + (p1 - p0)[None, :] * np.linspace(0.0, 1.0, n)[:, None])
            link.ends = ["join", "join"]
            self.trails.append(link)
        trail_m, self.trail_x = TR.paint_mask(self.trails, g == TRAIL, T, (H, W), self.Nl)
        K = np.where(trail_m, TRAIL, K)
        pave_tiles = np.isin(g, PAVE_SET) & ~ford & ~self.deck_wet
        pave_m, self.pave_b = self._smooth_mask(pave_tiles, 6)
        pave_kind = self._fill_nearest(pave_tiles, g, 3)
        K = np.where(pave_m, F.upsample(np.maximum(pave_kind, 0), T), K)
        K = np.where(self._road_layout(), ROAD, K)
        under = ford | self.deck_wet
        wet_tiles = np.isin(g, WATER_SET) | under
        wet_m, self.wet_b = self._shore_mask(wet_tiles)
        wet_kind = self._fill_nearest(wet_tiles & ~under, g, 3)
        wet_kind = np.where(under & (wet_kind < 0), CREEK, wet_kind)
        K = np.where(wet_m, F.upsample(np.maximum(wet_kind, 0), T), K)
        bridge_m, _ = self._smooth_mask((g == BRIDGE) & ~ford & ~self.deck_wet, 3)
        K = np.where(bridge_m, BRIDGE, K)
        self.K = K
        # Depth inside the water: 0 at the shore, 1 in the middle of a wide channel.
        wm = np.isin(K, WATER_SET).astype(np.float32)
        d1 = F.blur(wm, 7)
        d2 = F.blur(wm, 26)
        self.depth = np.clip((d1 - 0.5) * 2.0 * 0.3 + (d2 - 0.5) * 2.0 * 0.85, 0.0, 1.0) * wm
        self.wet_near = F.blur(wm, 2)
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
        lots = np.isin(g, (PARKING, PAVED, BUILT))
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
        # and the lot it runs along
        road = union | ((F.blur((union | lot_px).astype(np.float32), 6) > 0.5) & ~lot_px)
        self.road_clean = clean
        # asphalt beyond the traced roads' edges, where fog lines stop
        beyond = road & ~(F.box_blur(clean.astype(np.float32), 1) > 0)
        self.road_beyond = F.box_blur(beyond.astype(np.float32), 1) > 0.999
        return road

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
        self.canopy = shadows.canopy_field(self.d, self.H, self.W, ROOT, 0.5)
        if forest == "forest":
            # Duff under the crowns, grass in the openings between them.
            self.green = isf & (P * 0.95 + (1.0 - self.canopy) * 0.32 + (self.Nm - 0.5) * 0.25 > 0.7)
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
        M[K == SCRUB] = MAT["soil"]
        M[(K == SCRUB) & (P > 0.62)] = MAT["straw"]
        M[K == FIR] = MAT["firduff"]
        # openings of granite sand in the fir forest, with thin grey needles
        # round each one so the duff thins out into it
        M[(K == FIR) & (P > 0.63)] = MAT["needles"]
        M[(K == FIR) & (P > 0.68)] = MAT["sand"]
        M[np.isin(K, (GRANITE, CLIFF, TALUS, SCREE, ALPINE, SNOW))] = MAT["granite"]
        M[np.isin(K, (SUBALPINE, SAND))] = MAT["sand"]
        if self.high:
            # Lodgepole country: grey granite sand, the needles lying thick
            # under each crown and thinning out into the open, with tufts of
            # short turf where the snow lay longest.
            sub = K == SUBALPINE
            stands = F.blur(self.canopy, 18)
            litter = stands * 1.3 + (self.Nl - 0.5) * 0.9 + (self.Nm - 0.5) * 0.35 + (self.Ns - 0.5) * 0.08
            self.litter = np.clip((litter - 0.1) / 0.5, 0.0, 1.0)
            M[sub & (litter > 0.62) & (self.R > 0.15)] = MAT["needles"]
            # small, solid pockets (no ring round a stand), fewer far from water
            wet_pull = F.blur(np.isin(K, WATER_SET + (WET_MEADOW, MEADOW)).astype(np.float32), 40)
            turf = (self.Nm - 0.5) * 0.9 + (self.Nl - 0.5) * 0.5 + (self.Ns - 0.5) * 0.06 + wet_pull * 0.5 - F.blur(self.canopy, 6) * 0.5
            M[sub & (turf > 0.26)] = MAT["dryturf"]
            M[M == MAT["grass"]] = MAT["alpine"]
            # Bedrock breaks through the sand in low knobs, away from the stands.
            knob = F.fbm(self.H, self.W, 26, self.seed + 31, 2) + (self.Ns - 0.5) * 0.05 - stands * 0.25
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
        M[np.isin(K, (ROAD, PARKING))] = MAT["asphalt"]
        M[np.isin(K, (PAVED, BUILT, BRIDGE))] = MAT["concrete"]
        # One water for river, creek and lake, so where they meet there is no seam.
        M[np.isin(K, (RIVER, CREEK, FALLS, LAKE))] = MAT["water"]
        return M

    def macro(self, base: float, steps=(0.42, 0.64), lo: float = 0.0) -> np.ndarray:
        """Flat tone clusters: base, base + 1, base + 2 where the large and
        medium fields run high (and base - 1 below [param lo]), with ragged edges."""
        f = 0.55 * self.Nl + 0.45 * self.Nm + (self.Ns - 0.5) * 0.12
        t = np.full(f.shape, base, np.float32)
        for th in steps:
            t += (f > th)
        if lo > 0:
            t -= (f < lo)
        return t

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

        # ---- grass: meadow, lawn, the green under the trees
        g = m("grass")
        lawn = g & (K == LAWN)
        meadow = g & ~lawn
        tone[meadow] = self.macro(4.0, (0.4, 0.66), 0.22)[meadow]
        tone[meadow & (K == FOREST)] -= 1.0
        # mown lawn: the meadow's greens in soft patches, without its tufts (no mow
        # stripes: hard bands read as a pattern, not a lawn, at game scale)
        tone[lawn] = self.macro(4.0, (0.4, 0.7))[lawn]
        scatter(3, 0.62, 11, meadow, TUFTS)
        scatter(4, 0.4, 12, meadow, DARK_BLADES)
        scatter(2, 0.35, 13, lawn, FINE)
        dots(9, 0.22, 14, lawn, [CLOVER])
        open_meadow = meadow & (K == MEADOW)
        dots(6, 0.28, 15, open_meadow, SEED)
        flower_zone = self.Np > 0.56
        dots(7, np.where(flower_zone, 0.3, 0.03).astype(np.float32), 16, open_meadow, FLOWERS)
        if self.cfg.get("forest") == "orchard":
            dots(23, 0.15, 17, g, [APPLE])

        # ---- wet meadow sedge
        sg = m("sedge")
        tone[sg] = self.macro(3.0, (0.42, 0.66))[sg]
        scatter(2, 0.55, 21, sg, TUFTS)
        dots(10, 0.18, 22, sg, [FLOWERS[3], FLOWERS[0]])

        # ---- high-country turf: short, cool, fewer flowers than the Valley's
        al = m("alpine")
        al_open = al
        tone[al] = self.macro(4.0, (0.42, 0.68), 0.24)[al]
        dt = m("dryturf")
        tone[dt] = self.macro(4.0, (0.45, 0.7), 0.24)[dt]
        scatter(3, 0.5, 29, dt, TUFTS)
        dots(5, 0.25, 30, dt, SEED)
        scatter(3, 0.5, 18, al, TUFTS)
        scatter(4, 0.35, 19, al, DARK_BLADES)
        dots(6, 0.2, 20, al_open, SEED)
        dots(8, np.where(flower_zone, 0.22, 0.02).astype(np.float32), 24, al_open,
             [FLOWERS[0], FLOWERS[3], FLOWERS[2], FLOWERS[1]])

        # ---- lodgepole needle litter
        ne = m("needles")
        tone[ne] = self.macro(4.0, (0.44, 0.7), 0.24)[ne]
        scatter(2, 0.5, 25, ne, NEEDLES)
        dots(16, 0.18, 26, ne, [CONE])
        dots(20, 0.2, 27, ne, TWIG)
        dots(5, 0.12, 28, ne, PEBBLE[:2])

        # ---- needle duff
        du = m("duff")
        tone[du] = self.macro(3.0, (0.42, 0.68), 0.2)[du]
        scatter(2, 0.55, 31, du, NEEDLES)
        dots(14, 0.25, 32, du, [CONE])
        dots(18, 0.25, 33, du, TWIG)

        # ---- oak litter
        li = m("litter")
        tone[li] = self.macro(3.0, (0.45, 0.68))[li]
        scatter(2, 0.45, 41, li, NEEDLES)
        dots(2, 0.4, 42, li, LEAVES)
        dots(18, 0.18, 43, li, TWIG)

        # ---- cured foothill grass
        st = m("straw")
        tone[st] = self.macro(3.6, (0.42, 0.68), 0.2)[st]
        scatter(2, 0.6, 51, st, STRAW)
        dots(5, 0.3, 52, st, OATS)

        # ---- chaparral and bare foothill soil
        so = m("soil")
        tone[so] = self.macro(3.0, (0.45, 0.68))[so]
        scatter(3, 0.35, 61, so, FINE)
        dots(2, np.where(K == SCRUB, 0.35, 0.08).astype(np.float32), 62, so, MANZ)
        dots(4, 0.3, 63, so, PEBBLE)

        # ---- red fir duff
        fd = m("firduff")
        # Red fir duff: a deep brown mat, a step lighter in the sun flecks
        # between the crowns, littered with big cones, shed limbs and the
        # chartreuse wolf lichen that falls off them.
        tone[fd] = (self.macro(3.0, (0.42, 0.68), 0.2) + (self.canopy < 0.25) * 1.0)[fd]
        scatter(2, 0.5, 71, fd, NEEDLES)
        dots(15, 0.3, 72, fd, [FIR_CONE])
        dots(4, 0.1, 73, fd, PEBBLE[:2])
        dots(18, 0.25, 74, fd, TWIG)
        dots(13, 0.3, 75, fd, LIMBS)
        dots(9, np.where(self.canopy > 0.3, 0.3, 0.06).astype(np.float32), 76, fd, WOLF)

        # ---- sand bars, granite grit
        sa = m("sand")
        tone[sa] = self.macro(3.6, (0.45, 0.7))[sa]
        rip = np.sin(xx * 0.18 + yy * 1.1 + self.Nm * 9.0) > 0.88
        tone[sa & rip & (K == SAND)] += 1.0
        dots(3, 0.3, 81, sa, PEBBLE)
        if self.high:
            # granite grit and a few stray needles on the open sand
            hs = sa & (K == SUBALPINE)
            lit = self.litter
            # the sand darkens a step where the needles lie thick, broken up
            tone[hs & (lit + (self.R - 0.5) * 0.5 > 0.55)] -= 1.0
            scatter(2, (0.08 + lit * 0.62).astype(np.float32), 82, hs, NEEDLES)
            scatter(4, 0.25, 83, hs, FINE)
            dots(15, (lit * 0.22).astype(np.float32), 84, hs, [CONE])
            dots(19, (lit * 0.2).astype(np.float32), 85, hs, TWIG)
            # cobbles the ice dropped, gathered in lags rather than strewn evenly
            lag = F.fbm(H, W, 30, s + 86, 2)
            dots(5, np.clip((lag - 0.55) * 3.0, 0.0, 0.6).astype(np.float32), 87, hs, COBBLE)
            # darker, damper sand in the hollows
            tone[hs & (lag < 0.3) & (lit < 0.4)] -= 1.0

        # ---- campground dirt
        ca = m("camp")
        tone[ca] = self.macro(3.0, (0.45, 0.7))[ca]
        scatter(2, 0.25, 91, ca, NEEDLES)
        dots(4, 0.22, 92, ca, PEBBLE)
        dots(21, 0.18, 93, ca, [CONE])

        # ---- trails: decomposed granite, worn pale down the middle
        tr = m("trail")
        # A worn rim darker than the ground round it, packed tread inside, a
        # paler line down the middle where feet go, and grit thinned out
        # there; a step paler again in sand, which is the tread's own colour.
        x = self.trail_x
        sandy = (F.blur(np.isin(M, (MAT["sand"], MAT["granite"])).astype(np.float32), 8) > 0.35) | self.high
        tone[tr] = (4.0 + (x < 0.45) + (self.Nm > 0.55) * (x < 0.75) + sandy * 2.0)[tr]
        rim = tr & (x > 1.0 - EDGE_SHARE)
        tone[rim] = np.where(sandy[rim], 2.0, 2.0) + (self.R[rim] > 0.85)
        dots(3, 0.22, 101, tr & (x > 0.45), PEBBLE)
        scatter(3, 0.16, 102, tr & (x > 0.3), [FINE[1], FINE[2]])

        # ---- granite: slabs peeling in sheets, cracks, lichen; talus as blocks
        gr = m("granite")
        fell = self.fell
        slab = (gr & np.isin(K, (GRANITE, CLIFF, SNOW)) | self.knob) & ~fell
        walls = (K == CLIFF) if (self.high or self.cfg.get("steep")) else None
        granite.slab(self, tone, slab, over, over_m, RAMP, C, walls)
        if fell.any():
            granite.fellfield(self, tone, fell, over, over_m, RAMP, C, dots, CUSHION)
        # A slab stands a little proud of the sand and turf round it: a lit
        # edge toward the light, a dark one and a thin shadow on the far side.
        sb = F.blur(slab.astype(np.float32), 1)
        sgy, sgx = np.gradient(sb)
        soft = np.isin(M, (MAT["sand"], MAT["needles"], MAT["dryturf"], MAT["alpine"], MAT["firduff"], MAT["grass"], MAT["duff"]))
        rim = slab & (sb < 0.8) & (F.box_blur(soft.astype(np.float32), 1) > 0.05)
        tone[rim & (sgx + sgy > 0.03)] = 8.0
        tone[rim & (sgx + sgy < -0.03)] = 3.0
        tone[soft & (sb > 0.04) & (sgx + sgy < -0.02)] -= 1.0
        if self.high and not self.cfg.get("steep"):
            # The walls above the walking ground: a shade darker than the
            # slabs underfoot, streaked down the fall line where water runs.
            cl = slab & (K == CLIFF)
            far = F.blur((K == CLIFF).astype(np.float32), 6) > 0.92
            tone[cl & far] -= 1.0
            col = F.hash2(xx // 2 + 0 * yy, yy // 70 + 0 * xx, s + 181)
            tone[cl & far & (col > 0.93) & (self.Nm > 0.5)] -= 1.0
        if self.cfg.get("steep"):
            # Steep granite (the cliff tiles) falls away from the rock you can
            # walk on: a shade darker, with dark water streaks down the fall
            # line, and a shadowed band below the edge of the walkable rock.
            cl = slab & (K == CLIFF)
            tone[cl] -= 1.5
            col = F.hash2(xx // 3 + 0 * yy, yy // 60 + 0 * xx, s + 181)
            tone[cl & (col > 0.88) & (self.Nm > 0.42)] -= 1.5
            walk = F.blur((K == GRANITE).astype(np.float32), 5)
            tone[cl & (walk > 0.04)] -= 1.0
            drop = int(self.cfg.get("drop", 0)) * self.T
            if drop:
                # Over the lip: nothing but haze, and the Valley far below.
                d = (yy < drop + (self.Nm - 0.5) * 10) & (K == CLIFF)
                t = np.clip((yy / max(drop, 1)) + 0.0 * xx, 0.0, 1.0)
                haze = np.array([118, 140, 170], np.float32) * (1.0 - t[..., None]) + np.array([66, 80, 108], np.float32) * t[..., None]
                over[d] = haze[d].astype(np.uint8)
                over_m |= d
        tal = gr & np.isin(K, (TALUS, SCREE))
        if tal.any():
            # Talus: angular blocks of every size lying on grey grit, each lit
            # on its upper left, dark on its lower right, with its shadow on
            # the grit beside it.
            ys, xs = np.nonzero(tal)
            y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
            sub = tal[y0:y1, x0:x1]
            hh, ww = y1 - y0, x1 - x0
            grit = 3.0 + (self.Ns[y0:y1, x0:x1] > 0.55) + (self.R[y0:y1, x0:x1] > 0.9) - (self.R[y0:y1, x0:x1] < 0.08)
            t = grit.copy()
            for cell, seed, keep in ((22, 126, 0.40), (13, 120, 0.58), (7, 124, 0.45), (4, 128, 0.30)):
                bid, d1, gap, bdx, bdy = F.voronoi(hh, ww, cell, s + seed)
                on = F.hash2(bid, bid * 7, s + seed + 1) < keep
                size = 0.30 + F.hash2(bid, bid * 3, s + seed + 2) * 0.20
                # angular: blocks are squarer where the hash says so
                sq = F.hash2(bid, bid * 11, s + seed + 5)
                reach = np.where(sq > 0.5, np.maximum(np.abs(bdx), np.abs(bdy)) * 0.8 + d1 * 0.2,
                                 np.maximum(np.abs(bdx), np.abs(bdy)) * 0.5 + d1 * 0.5)
                inside = on & (reach < cell * size)
                # each block has its own tone: some pale, some stained dark
                own = np.floor(F.hash2(bid, bid * 5, s + seed + 3) * 3.0) - 1.0
                base = 5.5 + own * 0.8
                lit = (-bdx - bdy) / cell
                bt = base + (lit > 0.12) * 1.5 - (lit < -0.22) * 1.0
                # lit top face of a block catches the sun
                bt = bt + ((-bdy / cell) > 0.12) * 0.5
                # the shadow each block throws down and to the right
                shadow = np.zeros_like(inside)
                shadow[2:, 2:] = inside[:-2, :-2]
                t = np.where(shadow & ~inside, np.minimum(t, 2.0), t)
                t = np.where(inside, bt, t)
            tone[y0:y1, x0:x1][sub] = t[sub]
            dots(6, 0.22, 123, tal, LICHEN)

        # ---- asphalt: roads and lots
        asp = m("asphalt")
        tone[asp] = 3.0 + ((self.Nl[asp] > 0.62) & (K[asp] == ROAD)) + (K[asp] == PARKING)
        tone[asp & (R > 0.94)] += 1.0
        tone[asp & (R < 0.03)] -= 1.0
        # Patched repairs: crisp darker rectangles of fresher asphalt.
        cy_, cx_ = yy // 40, xx // 40
        hp = F.hash2(cx_ + 0 * yy, cy_ + 0 * xx, s + 132)
        px0 = (F.hash2(cx_ + 0 * yy, cy_ + 0 * xx, s + 133) * 20).astype(np.int32)
        py0 = (F.hash2(cx_ + 0 * yy, cy_ + 0 * xx, s + 134) * 24).astype(np.int32)
        pw_ = 8 + (F.hash2(cx_ + 0 * yy, cy_ + 0 * xx, s + 135) * 18).astype(np.int32)
        ph_ = 6 + (F.hash2(cx_ + 0 * yy, cy_ + 0 * xx, s + 136) * 10).astype(np.int32)
        lx_ = xx % 40 - px0
        ly_ = yy % 40 - py0
        patch = (hp < 0.13) & (lx_ >= 0) & (lx_ < pw_) & (ly_ >= 0) & (ly_ < ph_)
        tone[asp & patch] -= 1.0
        # The edges are sun-faded where no tires run.
        inner = F.box_blur((K == ROAD).astype(np.float32), 5) > 0.999
        tone[asp & ~inner & (K == ROAD)] += 1.0

        # ---- concrete walks and plazas, or the Ahwahnee's cut stone
        co = m("concrete")
        if self.cfg.get("flagstone"):
            ys, xs = np.nonzero(co)
            if len(ys):
                y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
                bid, d1, gap, bdx, bdy = F.voronoi(y1 - y0, x1 - x0, 7, s + 140)
                base = np.floor(3.6 + F.hash2(bid, bid * 3, s + 141) * 2.6)
                t = base + ((-bdx - bdy) / 7.0 > 0.45)
                t = np.where(gap < 0.9, 1.0, t)
                sub = co[y0:y1, x0:x1]
                tone[y0:y1, x0:x1][sub] = t[sub]
        else:
            # Slabs poured one at a time, each its own shade, saw-cut between.
            slab_t = (F.hash2(xx // 32 + 0 * yy, yy // 32 + 0 * xx, s + 142) > 0.72).astype(np.float32)
            tone[co] = (4.0 + slab_t)[co]
            tone[co & (R > 0.96)] += 1.0
            tone[co & (R < 0.025)] -= 1.0
            joint = np.broadcast_to(xx % 32 == 0, (H, W)) | np.broadcast_to(yy % 32 == 0, (H, W))
            tone[co & joint] = 2.0
            lit = np.broadcast_to(xx % 32 == 1, (H, W)) | np.broadcast_to(yy % 32 == 1, (H, W))
            tone[co & lit & ~joint] += 1.0

        # ---- water
        wa = m("water")
        lk = m("lake")
        D = self.depth
        creek = wa & (K == CREEK)
        wt = 9.4 - D * 6.4 + (self.Nl - 0.5) * 0.8
        tone[wa] = wt[wa]
        # creeks run shallower and paler, blending into the river or lake they join
        cb = F.blur((K == CREEK).astype(np.float32), 10)
        tone[wa] += (cb * (0.0 if self.high else 1.2))[wa]
        if self.high:
            # clear snowmelt over granite: no paler than a shallow run
            tone[wa & (K == CREEK)] = np.minimum(tone[wa & (K == CREEK)], 6.0)
        tone[lk] = (7.0 - D * 3.8 + (self.Nl - 0.5) * 0.8)[lk]
        # The bed shows through the shallows: cobbles.
        shallow = (wa | lk) & (D < np.where(creek, 0.8, 0.55))
        if shallow.any():
            ys, xs = np.nonzero(shallow)
            y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
            bid, d1, gap, bdx, bdy = F.voronoi(y1 - y0, x1 - x0, 4, s + 150)
            fade = 1.0 - np.clip(D[y0:y1, x0:x1] / 0.65, 0, 1)
            t = (F.hash2(bid, bid * 5, s + 151) - 0.5) * 2.0 + ((-bdx - bdy) / 4.0 > 0.4) * 1.0
            t = np.where(gap < 0.8, -1.0, t) * fade
            sub = shallow[y0:y1, x0:x1]
            tone[y0:y1, x0:x1][sub] += t[sub]
        zone = self.Nm > 0.52
        # still water (the lake, and a little way into the stream beside it)
        stillw = F.blur((K == LAKE).astype(np.float32), 12) > 0.3
        moving = wa & zone & ~stillw
        ys, xs, pick = F.scatter(H, W, 3, 0.6, s + 152, moving)
        for i, stp in enumerate(STREAK_H):
            sel = ((pick * len(STREAK_H)).astype(int) == i) & ~self.flow_v[ys, xs]
            F.apply_tone(tone, wa, ys[sel], xs[sel], stp)
        for i, stp in enumerate(STREAK_V):
            sel = ((pick * len(STREAK_V)).astype(int) == i) & self.flow_v[ys, xs]
            F.apply_tone(tone, wa, ys[sel], xs[sel], stp)
        dots(11, 0.22, 153, wa & zone & (D > 0.15) & (D < 0.7) & ~stillw, GLINT)
        dots(21, 0.12, 156, wa & stillw & (D > 0.2) & (D < 0.6), [GLINT[1]])
        dots(21, 0.12, 154, lk & (D > 0.2) & (D < 0.6), [GLINT[1]])
        falls = wa & (K == FALLS)
        if falls.any():
            dots(2, 0.5, 155, falls, [S(["f"], {"f": "foam"}), S(["f"], {"f": "foam_lo"})])

        if self.cfg.get("hotel"):
            self._hotel(tone, M, over, over_m)
        self._bridges(tone, M, over, over_m)

        # ---- edges
        # Wet banks: a darker band on land along the water.
        land_wet = ~(wa | lk) & (self.wet_near > 0.05) & ~np.isin(K, (ROAD, PARKING, PAVED, BUILT, BRIDGE))
        tone[land_wet] -= np.where(self.wet_near[land_wet] > 0.25, 2.0, 1.0)
        # Foam along the shore, broken.
        edge = (wa | lk) & (D < 0.06) & (self.Ns > 0.3)
        fo = edge & (R > 0.2)
        if self.high:
            # a narrow creek is all shore: only the odd fleck of foam on it
            fo &= (K != CREEK) | (R > 0.85)
        over[fo] = np.where((R[fo] > 0.65)[:, None], C["foam_hi"], C["foam"])
        over_m |= fo
        lo = (wa | lk) & (D >= 0.06) & (D < 0.12) & (self.Ns > 0.55) & (R > 0.45)
        over[lo] = C["foam_lo"]
        over_m |= lo

        # Road shoulders: gravel along the asphalt; then the lines.
        rd = (K == ROAD).astype(np.float32)
        shoulder = (F.box_blur(rd, 5) > 0) & (K != ROAD) & ~np.isin(K, WATER_SET + PAVE_SET)
        M[shoulder] = MAT["trail"]
        tone[shoulder] = (2.0 + (F.box_blur(rd, 2) > 0) + (R > 0.8))[shoulder]
        dots(2, 0.35, 161, shoulder, PEBBLE)
        self._road_lines(over, over_m, M)
        self._parking_lines(over, over_m, tone)

        # Curbs where paving meets the ground, with a shadow outside them.
        pv = np.isin(K, (PAVED, BUILT)) & (M == MAT["concrete"])
        pb = F.blur(pv.astype(np.float32), 1)
        curb = pv & (pb < 0.7)
        gyp, _ = np.gradient(pb)
        over[curb] = C["curb"]
        over[curb & (gyp > 0.02)] = C["curb_hi"]
        over[curb & (gyp < -0.02)] = C["curb_dk"]
        over_m |= curb
        outside = ~pv & (pb > 0.02) & (gyp < -0.02) & ~(wa | lk)
        tone[outside] -= 1.0

        # Grass leaning over the edges of everything it meets.
        grassy = np.isin(M, (MAT["grass"], MAT["sedge"], MAT["alpine"], MAT["dryturf"])) & ~over_m
        gb = F.blur(grassy.astype(np.float32), 1)
        fringe = ~grassy & (gb > 0.12) & ~(wa | lk) & ~curb
        blades = [S(["a", "b"], {"a": "g_hi", "b": "g_lo"}), S(["a.a", "b.b"], {"a": "g_hi", "b": "g_lo"}),
                  S(["a"], {"a": "g_hi"}), S([".a", "b."], {"a": "g_hi", "b": "g_lo"})]
        turf = "alpine" if self.high else "grass"
        C["g_hi"] = RAMP[turf][6]
        C["g_lo"] = RAMP[turf][4]
        dots(2, 0.6, 171, fringe, blades)
        # And thinning out over the ground beyond: tufts of the same grass a
        # few art pixels out from the turf, rarer the further they stand, so
        # meadow gives way to duff or sand over a band rather than a line.
        bare = np.isin(M, (MAT["duff"], MAT["firduff"], MAT["needles"], MAT["sand"], MAT["soil"],
                           MAT["litter"], MAT["straw"], MAT["camp"])) & ~over_m
        reach = F.blur(grassy.astype(np.float32), 8)
        band = bare & ~grassy & (reach > 0.02) & ~(wa | lk) & ~curb
        dens = np.clip(reach * 2.4, 0.0, 0.75).astype(np.float32)
        dots(3, dens, 173, band, blades + [S(["a.", ".b"], {"a": "g_hi", "b": "g_lo"})])
        strawy = (M == MAT["straw"]) & ~over_m
        sb = F.blur(strawy.astype(np.float32), 1)
        sfringe = ~strawy & ~grassy & (sb > 0.12) & ~(wa | lk) & ~curb
        C["s_hi"] = RAMP["straw"][6]
        C["s_lo"] = RAMP["straw"][3]
        dots(2, 0.55, 172, sfringe, [S(["a", "b"], {"a": "s_hi", "b": "s_lo"}), S(["a"], {"a": "s_hi"})])

        self._fords(tone, M, over, over_m, C)

        # ---- contact shadows
        shade = shadows.shade_field(self.d, H, W, ROOT, 0.5)
        tone -= shade
        # ---- colorize: water keeps a fine dither on its depth, the rest is flat
        dith = np.where(np.isin(M, (MAT["water"], MAT["lake"])), (self.B - 0.5) * 0.9, 0.0)
        idx = np.floor(tone + dith).astype(np.int32)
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
        # the finish: dark lips, lit rims and cast shadows where turf, bare
        # ground and rock meet, and calmer tone inside each (finish.py)
        big = FIN.finish(scale2x(rgba))
        print(f"  {self.id}: painted {W * 2}x{H * 2} in {time.time() - t0:.1f}s")
        return big

    # ------------------------------------------------------------ roads and lots

    def _road_lines(self, over, over_m, M) -> None:
        """A double yellow line down the middle of every traced road, across
        its bridges too, stopping at the edge of the road it runs into and a
        tile short of a dead end; and worn white fog lines just inside each
        edge, broken where a driveway, lot or bridge opens off the road."""
        H, W, T = self.H, self.W, self.T
        Kr = self.K == ROAD
        deck = (self.K == BRIDGE) & (M == MAT["asphalt"])
        yel = C["yellow"]
        for r in self.roads:
            s = RD.arc_length(r.pts)
            cut = []
            for k in (0, 1):
                cut.append({"join": r.meet[k] + 3.0, "dead": float(T), "lot": 0.0, "edge": 0.0}[r.ends[k]])
            sel = (s >= cut[0]) & (s <= s[-1] - cut[1])
            if sel.sum() < 4:
                continue
            mid = RD._resample(r.pts[sel], 0.5)
            for d in (-1.5, 1.5):
                q = np.unique(np.floor(RD.offset_line(mid, d)).astype(np.int32), axis=0)
                xs, ys = q[:, 0], q[:, 1]
                ok = (ys >= 0) & (ys < H) & (xs >= 0) & (xs < W)
                xs, ys = xs[ok], ys[ok]
                ok = Kr[ys, xs] | deck[ys, xs]
                if SPECKLED_LINES:
                    ok &= self.R[ys, xs] > 0.04
                over[ys[ok], xs[ok]] = yel
                over_m[ys[ok], xs[ok]] = True
        # Fog lines: a worn white line just inside each edge of the traced road.
        cl = self.road_clean.astype(np.float32)
        k2 = F.box_blur(cl, 2) > 0.999
        k3 = F.box_blur(cl, 3) > 0.999
        other = self.road_beyond | np.isin(self.K, (PARKING, BRIDGE))
        fog = Kr & k2 & ~k3 & ~(F.box_blur(other.astype(np.float32), 4) > 0)
        for r in self.roads:
            for k in (0, 1):
                if r.ends[k] == "dead":
                    fog &= ~RD.stamp_disks((H, W), r.pts[[-1 if k else 0]], r.end_width[k] * T / 2.0 + 4)
        if SPECKLED_LINES:
            fog &= (self.Ns > 0.25) & (self.R > 0.12)
            over[fog] = np.where((self.R[fog] > 0.4)[:, None], C["white"], C["white_dk"])
            over_m |= fog
            return
        # Worn in whole stretches: the paint is rubbed off over a few tiles
        # here and there and fades out towards each bare stretch, rather than
        # missing a pixel every few (which read as static along the road).
        wear = F.value_noise(H, W, 26, self.seed + 61)
        fog &= wear > WORN_OFF
        fog = _without_scraps(fog, 4)
        faded = (wear < WORN_OFF + 0.09) | (self.Ns < 0.1)
        over[fog] = np.where(faded[fog][:, None], C["white_dk"], C["white"])
        over_m |= fog

    def _parking_lines(self, over, over_m, tone) -> None:
        """White stall lines round the cars parked in each lot, carried on at
        the same pitch along the row, and an oil stain in each stall."""
        cars = [sp for sp in self.d["sprites"] if "/car_" in sp["tex"] and sp["visible"]]
        if not cars:
            return
        H, W = self.H, self.W
        lot = self.K == PARKING
        rows: dict[int, list[dict]] = {}
        for c in cars:
            rows.setdefault(int(round(c["y"] / 8.0)), []).append(c)
        for row in rows.values():
            xs = sorted(c["x"] / 2.0 for c in row)
            gaps = [b - a for a, b in zip(xs, xs[1:]) if b - a > 20]
            pitch = min(gaps) if gaps else 36.0
            pitch = max(32.0, min(pitch, 48.0))
            foot = row[0]["y"] / 2.0
            y_top = int(foot - 44)
            y_bot = int(foot + 2)
            mid = min(max((y_top + y_bot) // 2, 0), H - 1)
            lines = []
            x = xs[0] - pitch / 2.0
            while 0 < x < W and lot[mid, int(x)]:
                lines.append(x)
                x -= pitch
            x = xs[0] + pitch / 2.0
            while 0 < x < W and lot[mid, int(x)]:
                lines.append(x)
                x += pitch
            for lx in lines:
                xi = int(round(lx))
                for yy in range(max(y_top, 0), min(y_bot, H)):
                    if not (0 <= xi < W and lot[yy, xi]):
                        continue
                    if SPECKLED_LINES:
                        if self.R[yy, xi] > 0.1:
                            over[yy, xi] = C["white"] if self.R[yy, xi] > 0.3 else C["white_dk"]
                            over_m[yy, xi] = True
                        continue
                    # A whole line, scuffed in short runs rather than dotted.
                    over[yy, xi] = C["white_dk"] if self.Ns[yy, xi] < 0.22 else C["white"]
                    over_m[yy, xi] = True
                # Every stall gets a stain, parked in or not.
                cx, cy = int(lx + pitch / 2.0), int(foot - 8)
                if 0 <= cx < W and lot[min(cy, H - 1), min(cx, W - 1)] and F.hash2(np.array([cx]), np.array([cy]), 9)[0] < 0.55:
                    ey, ex = np.ogrid[-4:5, -7:8]
                    e = (ex / 5.5) ** 2 + (ey / 3.0) ** 2 + (F.hash2(ex + cx, ey + cy, 7) - 0.5) * 0.6 < 1.0
                    y0, x0 = cy - 4, cx - 7
                    if 0 <= y0 and y0 + 9 <= H and 0 <= x0 and x0 + 15 <= W:
                        sub = tone[y0:y0 + 9, x0:x0 + 15]
                        sub[e & lot[y0:y0 + 9, x0:x0 + 15]] -= 1.0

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
            s = self.T / self.d["tile"]  # world pixels to art pixels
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
                near = ends[dist < T * 1.3]
            else:
                near = np.zeros((0, 2))
            if len(near) < 2:
                continue
            dd = np.hypot(*(near[:, None, :] - near[None, :, :]).transpose(2, 0, 1))
            i, j = np.unravel_index(np.argmax(dd), dd.shape)
            p0, p1 = near[i], near[j]
            L = float(np.hypot(*(p1 - p0)))
            if L < 4.0:
                continue
            out.append((p0, p1))
        return out

    def _fords(self, tone, M, over, over_m, C) -> None:
        """Stepping stones where a trail fords a creek: flat granite slabs a
        stride apart along the tread, lit on top, a dark wet foot in the water
        and a fleck of foam upstream. (And the shore's foam, laid on after the
        decks, taken back off them.)"""
        over_m[self.deck_px] = False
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
            k = 0
            for t in np.arange(3.5, L - 2.0, 7.0):
                q = p0 + u * t
                if not wa[int(q[1]), int(q[0])]:
                    continue
                off = (1.2 if k % 2 else -1.2) * (0.6 + float(F.hash2(np.array(int(t)), np.array(k), self.seed + 191)))
                spots.append(q + n * off)
                k += 1
        # and one on any ford tile the tread missed that shows water, where
        # the player can still walk
        for ty, tx in zip(*np.nonzero(self.ford_t)):
            c = np.array([(tx + 0.5) * T, (ty + 0.5) * T])
            if wa[int(c[1]), int(c[0])] and all(np.hypot(*(c - q)) > 7.0 for q in spots):
                spots.append(c)
        R = self.R
        for j, (cx, cy) in enumerate(spots):
            h = float(F.hash2(np.array(int(cx)), np.array(int(cy)), self.seed + 193))
            rx, ry = 3.4 + 1.0 * h, 2.4 + 0.6 * (1.0 - h)
            x0, x1 = int(cx - rx - 2), int(cx + rx + 3)
            y0, y1 = int(cy - ry - 2), int(cy + ry + 3)
            if x0 < 0 or y0 < 0 or x1 > W or y1 > H:
                continue
            yy, xx = np.mgrid[y0:y1, x0:x1]
            dx = xx + 0.5 - cx
            dy = yy + 0.5 - cy
            stone = (dx / rx) ** 2 + (dy / ry) ** 2 <= 1.0
            foot = ((dx - 0.8) / (rx + 0.6)) ** 2 + ((dy - 1.2) / (ry + 0.6)) ** 2 <= 1.0
            ring = ((dx + 0.6) / (rx + 1.0)) ** 2 + ((dy + 0.6) / (ry + 1.0)) ** 2 <= 1.0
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
            over_m[y0:y1, x0:x1][stone] = False

    def _bridges(self, tone, M, over, over_m) -> None:
        """Bridges with no sprite of their own: a plank footbridge with rails,
        or, where a road crosses, an asphalt deck between concrete parapets.
        Each casts a shadow on the water beside it."""
        T = self.T
        H, W = self.H, self.W
        self.deck_px = np.zeros((H, W), bool)
        for y0, y1, x0, x1, vertical, road, beside_road in self._bridge_spans():
            if self.ford_t[y0, x0] or self._under_sprite(y0, y1, x0, x1):
                continue
            if not road and beside_road:
                # A parapet beside a road bridge: a granite wall, lit on top.
                py0, py1, px0, px1 = y0 * T, y1 * T, x0 * T, x1 * T
                sub_t = tone[py0:py1, px0:px1]
                M[py0:py1, px0:px1] = MAT["granite"]
                yy, xx = np.mgrid[py0:py1, px0:px1]
                block = F.hash2(xx // 8 + (yy // 5) * 3, yy // 5, self.seed + 183)
                sub_t[:] = 5.0 + (block > 0.6) - (block < 0.2)
                sub_t[(xx + (yy // 5) * 4) % 8 == 0] = 3.0
                sub_t[yy % 5 == 0] = 3.0
                sub_t[yy == py0] = 7.0
                sub_t[yy == py1 - 1] = 2.0
                over_m[py0:py1, px0:px1] = False
                continue
            py0, py1, px0, px1 = y0 * T, y1 * T, x0 * T, x1 * T
            if vertical:
                px0 += 2
                px1 -= 2
            else:
                py0 += 2
                py1 -= 2
            yy, xx = np.mgrid[py0:py1, px0:px1]
            along = (yy - py0) if vertical else (xx - px0)
            across = (xx - px0) if vertical else (yy - py0)
            width = (px1 - px0) if vertical else (py1 - py0)
            sub_t = tone[py0:py1, px0:px1]
            sub_m = M[py0:py1, px0:px1]
            if road:
                sub_m[:] = MAT["asphalt"]
                sub_t[:] = 3.0 + (self.R[py0:py1, px0:px1] > 0.94)
                rail = (across < 3) | (across >= width - 3)
                sub_m[rail] = MAT["concrete"]
                sub_t[rail] = np.where((across[rail] == 0) | (across[rail] == width - 3), 6.0, 4.0)
                sub_t[(across == 2) | (across == width - 1)] = 2.0
            else:
                sub_m[:] = MAT["wood"]
                plank = along // 3
                sub_t[:] = 3.0 + (F.hash2(plank, plank * 3, self.seed + 181) > 0.55) + (along % 3 == 0) * -1.0
                sub_t[(F.hash2(plank, across // 6, self.seed + 182) > 0.93)] -= 1.0
                rail = (across < 2) | (across >= width - 2)
                sub_t[rail] = 5.0
                sub_t[(across == 1) | (across == width - 1)] = 2.0
            # The shadow on the water to the right of, or below, the deck.
            if vertical:
                sy0, sy1, sx0, sx1 = py0 + 2, py1, px1, min(px1 + 3, W)
            else:
                sy0, sy1, sx0, sx1 = py1, min(py1 + 3, H), px0 + 2, px1
            sh = np.isin(M[sy0:sy1, sx0:sx1], (MAT["water"], MAT["lake"]))
            tone[sy0:sy1, sx0:sx1][sh] -= 2.0
            over_m[py0:py1, px0:px1] = False
            self.deck_px[py0:py1, px0:px1] = True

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
            tone[gravel] = (4.0 + (self.Nm[gravel] > 0.55) + (self.R[gravel] > 0.85) - (self.R[gravel] < 0.1))
            out_lot = (self.K == PARKING) & (eo > 1.0) & ~south
            for sel in (island, out_lot):
                M[sel] = MAT["grass"]
                tone[sel] = 4.0 + (self.Nl[sel] > 0.4) + (self.Nm[sel] > 0.7)
            cob = F.hash2((xx[curb] + yy[curb]) // 3, (xx[curb] - yy[curb]) // 2, 90)
            col = np.where((cob > 0.5)[:, None], C["curb_hi"], C["curb"])
            joint = (eo[curb] > 0.975) | (ei[curb] < 1.04)
            col[joint] = C["curb_dk"]
            over[curb] = col
            over_m[curb] = True
        for qx, qy in ((63, 38), (70, 38), (63, 43), (70, 43)):
            mx = (qx + 3) * T
            my = (qy + 2) * T
            x0, y0, w, h = mx - 28, my - 14, 56, 28
            sub = np.zeros((H, W), bool)
            sub[y0 + 1:y0 + h - 1, x0:x0 + w] = True
            sub[y0:y0 + h, x0 + 1:x0 + w - 1] = True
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
        if rid in SKIP or (wanted and rid not in wanted):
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
