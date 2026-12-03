#!/usr/bin/env python3
"""Bends the painted rivers, creeks and lakes near the edge two areas share
so the water on one map meets the water on the other, instead of breaking
off 50 pixels north of it (tools/seams/water_paint_audit.py finds those).

Unlike morph_seams.py, which redraws a band from the tiles with the ground
painter, this slides the picture that is already there: in a band along the
edge, each stretch of water (with the ground for a little either side of it)
moves along the edge toward where the other map has it, fully across the
strip the maps overlap and easing back to nothing further in. The ground
between is stretched or squeezed a little; nothing is painted anew, so the
later passes' work (tree shadows, worn trails, rock) stays as it was. The
same bend moves, in the band:
  * the Ground, Blocker, Flora and OakCanopy tiles, cell by cell,
  * the trees, rocks and props in Entities and the wild/flora dressing,
then the normal map is made again from the picture (tools/normals) and
water_cells.json is brought up to date for the grounds that changed.

Roads, parking and bridges never bend (another pass owns the roads): a
stretch whose bend would reach one is left, and said so.

    godot --headless --path . res://tools/seams/export_seams.tscn -- /tmp/seams.json
    python3 tools/seams/meet_water.py /tmp/seams.json --pairs a:b,c:d [--plan]

A pair "a:b" bends both maps half way each; "a>b" bends only b onto a
(a is kept as it is); the Valley's hand-made areas (HAND) never bend.
Needs Pillow and numpy.
"""

from __future__ import annotations

import json
import os
import re
import subprocess
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import morph_seams as ms  # noqa: E402
import water_paint_audit as wpa  # noqa: E402

ROOT = ms.ROOT
TILE = 32
# The strip two maps overlap (Seam.OVERLAP): bent all the way.
OVERLAP = 64
# How far in from the edge the bend eases back to nothing: at least this, and
# more for a longer bend, so it slants no more than 1 across for STEEP in.
BAND = 224
STEEP = 4.0
MOST_BAND = 448
# How far along the edge either side of a stretch of water the ground gives
# way to make room: at least this, and RAMP times the bend.
LEAST_RAMP = 96
RAMP = 3.0
# Stretches of water shorter than this along the edge are specks.
LEAST_RUN = 12
# Two stretches further apart than this along the edge aren't the same water.
FARTHEST = 220
# Already meeting: both ends within this many pixels.
CLOSE = 4
# The Valley's hand-made areas: the others meet them.
HAND = {"yosemite_village", "curry_village", "the_ahwahnee"}
# Tile kinds that never bend (morph_seams' rows): roads and trails cross
# the edge where the seam's nudge lines them up.
KEEP = {ms.ROAD, ms.PARKING, ms.BRIDGE, ms.PAVED, ms.TRAIL}


def water_mask(rgb: np.ndarray) -> np.ndarray:
    """Painted water, the white of falls and cascades included."""
    r, g, b = (rgb[..., i].astype(int) for i in range(3))
    foam = (r > 170) & (g > 200) & (b > 195) & (b >= r + 8)
    return wpa.water_mask(rgb) | foam


def smooth(t):
    t = np.clip(t, 0.0, 1.0)
    return t * t * (3 - 2 * t)


class Map:
    """One area's picture and tiles, seen with the edge on its west side:
    index [along, across], across 0 at the edge."""

    def __init__(self, area: str):
        self.id = area
        self.area = ms.Area(area)
        self.art = ms.art_path(self.area.text)
        self.pic = np.array(Image.open(self.art).convert("RGBA"))
        self.layers = {}
        for name in ("Ground", "Blocker", "Flora", "OakCanopy"):
            if ms.layer_match(self.area.text, name):
                self.layers[name] = ms.read_layer(self.area.text, name)
        self.moves: list = []
        self.changed = False

    def save(self) -> None:
        if not self.changed:
            return
        Image.fromarray(self.pic).save(self.art)
        text = self.area.text
        for name, cells in self.layers.items():
            text = ms.write_layer(text, name, cells)
        open(ms.scene_path(self.id), "w").write(text)


# --- the edge, turned so it is always the west one ---------------------------

def view(arr: np.ndarray, side) -> np.ndarray:
    """[param arr] ([y, x, ...]) turned so [param side]'s edge is at
    across 0: indexed [along, across]."""
    sx, sy = side
    if sx < 0:
        return arr
    if sx > 0:
        return arr[:, ::-1]
    if sy < 0:
        return arr.swapaxes(0, 1)
    return arr.swapaxes(0, 1)[:, ::-1]


def to_xy(side, along: float, across: float, w: int, h: int):
    """Picture pixel (x, y) of [param along], [param across] from
    [param side]'s edge."""
    sx, sy = side
    if sx < 0:
        return across, along
    if sx > 0:
        return w - 1 - across, along
    if sy < 0:
        return along, across
    return along, h - 1 - across


def to_along(side, x: float, y: float, w: int, h: int):
    sx, sy = side
    if sx < 0:
        return y, x
    if sx > 0:
        return y, w - 1 - x
    if sy < 0:
        return x, y
    return x, h - 1 - y


# --- where the water crosses -------------------------------------------------

def runs(line: np.ndarray) -> list:
    out = []
    i = 0
    n = len(line)
    while i < n:
        if line[i]:
            j = i
            while j < n and line[j]:
                j += 1
            if j - i >= LEAST_RUN:
                out.append([i, j])
            i = j
        else:
            i += 1
    # join stretches split by a rock or a speck of bank
    joined = []
    for r in out:
        if joined and r[0] - joined[-1][1] <= 10:
            joined[-1][1] = r[1]
        else:
            joined.append(r)
    return joined


def crossing(m: Map, side, lo: int, hi: int, depths) -> list:
    """The stretches of painted water crossing [param side]'s edge between
    [param lo] and [param hi] along it, [start, end) in m's along pixels."""
    mask = view(water_mask(m.pic[..., :3]), side)
    lo, hi = max(lo, 0), min(hi, mask.shape[0])
    if hi <= lo:
        return []
    line = np.zeros(hi - lo, dtype=int)
    for d in depths:
        line += mask[lo:hi, d]
    found = runs(line * 2 >= len(depths))
    return [[a + lo, b + lo] for a, b in found]


def pair_runs(a: list, b: list) -> list:
    pairs = []
    used = set()
    for ra in a:
        best = None
        for j, rb in enumerate(b):
            if j in used:
                continue
            gap = abs((ra[0] + ra[1]) / 2 - (rb[0] + rb[1]) / 2)
            overlap = min(ra[1], rb[1]) - max(ra[0], rb[0])
            if gap <= FARTHEST and (best is None or gap < best[0]):
                best = (gap, j, overlap)
        if best:
            used.add(best[1])
            pairs.append((ra, b[best[1]]))
    return pairs


# --- the bend ---------------------------------------------------------------

def plan_bend(m: Map, side, own, goal, length: int) -> dict | None:
    """The bend taking [param own] (along px at m's edge) to [param goal],
    or None (with why) if a road is in the way."""
    shift = max(abs(goal[0] - own[0]), abs(goal[1] - own[1]))
    if shift <= CLOSE:
        return None
    band = int(min(MOST_BAND, max(BAND, OVERLAP + shift * STEEP)))
    ramp = int(max(LEAST_RAMP, shift * RAMP))
    lo_room = min(own[0], goal[0])
    hi_room = max(own[1], goal[1])
    # the ground that gives way must hold no road or trail: each side's
    # ramp stops short of the nearest one (which stays where it is, and the
    # ground between it and the water is squeezed or stretched instead)
    kinds = view_tiles(m, side)
    lo_k = max(0, lo_room - ramp)
    for ta in range(lo_room // TILE - 1, lo_k // TILE - 1, -1):
        if column_kept(kinds, ta, band):
            lo_k = (ta + 1) * TILE
            break
    hi_k = min(length, hi_room + ramp)
    for ta in range(hi_room // TILE + 1, (hi_k - 1) // TILE + 1):
        if column_kept(kinds, ta, band):
            hi_k = ta * TILE
            break
    if road_in(kinds, lo_room, hi_room, band):
        return {"skip": "a road or trail crosses where the water would go"}
    if lo_room - lo_k < 8 or own[0] - lo_k < 6 or goal[0] - lo_k < 6:
        return {"skip": "a road or trail is too close (%d px)" % (lo_room - lo_k)}
    if hi_k - hi_room < 8 or hi_k - own[1] < 6 or hi_k - goal[1] < 6:
        return {"skip": "a road or trail is too close (%d px)" % (hi_k - hi_room)}
    knots_in = [lo_k, own[0], own[1], hi_k]
    knots_out = [lo_k, goal[0], goal[1], hi_k]
    return {"band": band, "in": knots_in, "out": knots_out, "shift": shift, "own": own, "goal": goal}


def column_kept(kinds: dict, ta: int, band: int) -> bool:
    """Is there a road, bridge or trail in along tile [param ta] within the
    band?"""
    return any(kinds.get((ta, tc)) in KEEP for tc in range(0, band // TILE + 1))


def view_tiles(m: Map, side) -> dict:
    """Ground kinds by (along tile, across tile) from [param side]'s edge."""
    out = {}
    w, h = m.area.w, m.area.h
    for (x, y), cell in m.layers["Ground"].items():
        if cell[0] != ms.TERRAIN_SOURCE:
            continue
        a, c = to_along(side, x, y, w, h)
        out[(a, c)] = cell[2]
    return out


def road_in(kinds: dict, a0: int, a1: int, band: int) -> bool:
    for ta in range(a0 // TILE, (a1 - 1) // TILE + 1):
        for tc in range(0, band // TILE + 1):
            if kinds.get((ta, tc)) in KEEP:
                return True
    return False


def weight(across):
    """How much of the bend at [param across] px in from the edge (1 over
    the overlap, easing to 0 at the band's inner side)."""
    return lambda band: 1.0 - smooth((np.asarray(across, dtype=float) - OVERLAP) / (band - OVERLAP))


def source_along(bend: dict, along: np.ndarray, across: np.ndarray) -> np.ndarray:
    """Where the picture at ([param along], [param across]) comes from,
    along the edge, once bent (the bend's inverse)."""
    w = weight(across)(bend["band"])
    k_in = np.array(bend["in"], dtype=float)
    k_out = np.array(bend["out"], dtype=float)
    out = np.array(along, dtype=float)
    inside = (along > k_in[0]) & (along < k_in[-1])
    wk = w[..., None] * (k_out - k_in) + k_in  # bent knots, per spot
    src = np.empty_like(out)
    flat_a = np.broadcast_to(along, wk.shape[:-1]).astype(float)
    # piecewise-linear inverse, segment by segment
    src[...] = flat_a
    for s in range(3):
        a0, a1 = wk[..., s], wk[..., s + 1]
        b0, b1 = k_in[s], k_in[s + 1]
        seg = (flat_a >= a0) & (flat_a < a1) & inside
        t = np.where(a1 > a0, (flat_a - a0) / np.maximum(a1 - a0, 1e-6), 0.0)
        src = np.where(seg, b0 + t * (b1 - b0), src)
    return src


def dest_along(bend: dict, along: float, across: float) -> float:
    """Where a thing standing at ([param along], [param across]) goes."""
    w = float(weight(across)(bend["band"]))
    k_in = bend["in"]
    k_out = [ki + w * (ko - ki) for ki, ko in zip(k_in, bend["out"])]
    if along <= k_in[0] or along >= k_in[-1]:
        return along
    for s in range(3):
        if k_in[s] <= along < k_in[s + 1]:
            t = (along - k_in[s]) / max(k_in[s + 1] - k_in[s], 1e-6)
            return k_out[s] + t * (k_out[s + 1] - k_out[s])
    return along


def apply_bend(m: Map, side, bend: dict) -> None:
    h, w = m.pic.shape[:2]
    pic = view(m.pic, side)
    length, depth = pic.shape[:2]
    band = min(bend["band"], depth)
    a0 = max(0, int(bend["in"][0]))
    a1 = min(length, int(bend["in"][-1]) + 1)
    along = np.arange(a0, a1)[:, None].repeat(band, 1)
    across = np.arange(band)[None, :].repeat(a1 - a0, 0)
    src = np.clip(np.rint(source_along(bend, along, across)).astype(int), 0, length - 1)
    old = pic[:, :band].copy()
    pic[a0:a1, :band] = old[src, across]
    # tiles, sampled at each cell's middle
    tw, th = m.area.w, m.area.h
    for name, cells in m.layers.items():
        oldcells = dict(cells)
        lo_t, hi_t = a0 // TILE, (a1 - 1) // TILE
        for ta in range(lo_t, hi_t + 1):
            for tc in range(0, band // TILE):
                xy = to_xy(side, ta, tc, tw, th)
                xy = (int(xy[0]), int(xy[1]))
                if not (0 <= xy[0] < tw and 0 <= xy[1] < th):
                    continue
                sa = int(source_along(bend, np.array([ta * TILE + TILE / 2]), np.array([tc * TILE + TILE / 2]))[0] // TILE)
                sxy = to_xy(side, sa, tc, tw, th)
                sxy = (int(sxy[0]), int(sxy[1]))
                if sxy == xy:
                    continue
                if sxy in oldcells:
                    cells[xy] = oldcells[sxy]
                else:
                    cells.pop(xy, None)
    m.moves.append((side, bend))
    m.changed = True


# --- things standing in the band ---------------------------------------------

POS = re.compile(r"^position = Vector2\(([-\d.e]+), ([-\d.e]+)\)", re.M)


def move_things(text: str, parents, m: Map) -> tuple:
    """Moves the nodes under [param parents] (region pixels) with the bends
    made to m. Returns the new text and how many moved."""
    h, w = m.pic.shape[:2]
    blocks = re.split(r"(?=\n\[node )", text)
    moved = 0
    for i, block in enumerate(blocks):
        head = re.match(r'\n\[node name="[^"]+"[^\n]*?parent="([^"]*)"', block)
        if not head or head.group(1) not in parents:
            continue
        pos = POS.search(block)
        if not pos:
            continue
        x, y = float(pos.group(1)), float(pos.group(2))
        nx, ny = x, y
        for side, bend in m.moves:
            a, c = to_along(side, nx, ny, w, h)
            if c < 0 or c >= bend["band"]:
                continue
            na = dest_along(bend, a, c)
            nx, ny = to_xy(side, na, c, w, h)
        if abs(nx - x) >= 0.5 or abs(ny - y) >= 0.5:
            blocks[i] = block[:pos.start()] + "position = Vector2(%g, %g)" % (round(nx), round(ny)) + block[pos.end():]
            moved += 1
    return "".join(blocks), moved


def move_all(m: Map) -> int:
    n = 0
    m.area.text, k = move_things(m.area.text, {"Entities"}, m)
    n += k
    for sub in ("wild", "flora"):
        path = os.path.join(ROOT, "scenes", "regions", "dressing", sub, m.id + ".tscn")
        if os.path.exists(path):
            text = open(path).read()
            parents = set(re.findall(r'parent="([^"/]+)"', text)) | {"."}
            text, k = move_things(text, parents, m)
            if k:
                open(path, "w").write(text)
            n += k
    return n


# --- water that stops at the edge --------------------------------------------

WATER_KINDS = {ms.RIVER, ms.LAKE, ms.CREEK, ms.FALLS}
# How far into the other map to look for the water this one runs into.
REACH = 160
BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + 0.5) / 16.0


def extend(M: Map, side_m, N: Map, side_n, run: list, shift: int, plan_only: bool) -> str:
    """Carries M's water [param run] (along px in M) on across the edge into
    N, where N has no water there, until it meets N's own water a little
    further in (a creek running down into the river). [param shift] takes
    M's along to N's. Copies M's picture of the strip it overlaps, mirrored
    past M's edge, with feathered sides. Returns what it did."""
    mv = view(M.pic, side_m)
    nv = view(N.pic, side_n)
    n_water = view(water_mask(N.pic[..., :3]), side_n)
    s0, s1 = run[0] - shift, run[1] - shift
    if s0 < 0 or s1 > nv.shape[0]:
        return "runs past the other map"
    reach = None
    for d in range(OVERLAP, REACH):
        if n_water[s0:s1, d].mean() > 0.5:
            reach = d
            break
    if reach is None:
        return "no water within %d px in %s to meet" % (REACH, N.id)
    if plan_only:
        return "carried %d px into %s" % (reach, N.id)
    pad = 6
    end = reach + 6
    for a in range(max(0, s0 - pad), min(nv.shape[0], s1 + pad)):
        am = a + shift
        if not 0 <= am < mv.shape[0]:
            continue
        side_w = min(1.0, (a - (s0 - pad) + 0.5) / pad, ((s1 + pad) - a - 0.5) / pad)
        for dn in range(0, end):
            dm = OVERLAP - 1 - dn if dn < OVERLAP else dn - OVERLAP
            if dm >= mv.shape[1]:
                continue
            w = side_w * min(1.0, (end - dn) / 8.0)
            if w <= BAYER[a % 4, dn % 4]:
                continue
            nv[a, dn] = mv[am, dm]
    # the tiles: M's water kinds carried over, mirrored the same way
    tw_n, th_n, tw_m, th_m = N.area.w, N.area.h, M.area.w, M.area.h
    for name in ("Ground", "Blocker"):
        if name not in N.layers or name not in M.layers:
            continue
        for ta in range(s0 // TILE, (s1 - 1) // TILE + 1):
            for tc in range(0, (reach + TILE - 1) // TILE):
                dn = tc * TILE + TILE // 2
                dm = (OVERLAP - 1 - dn if dn < OVERLAP else dn - OVERLAP) // TILE
                src = tuple(int(v) for v in to_xy(side_m, ta + shift // TILE, dm, tw_m, th_m))
                dst = tuple(int(v) for v in to_xy(side_n, ta, tc, tw_n, th_n))
                ground = M.layers["Ground"].get(src)
                if ground is None or ground[0] != ms.TERRAIN_SOURCE or ground[2] not in WATER_KINDS:
                    continue
                if dst not in N.layers["Ground"]:
                    continue
                if name == "Ground":
                    N.layers["Ground"][dst] = ground
                elif src in M.layers["Blocker"]:
                    N.layers["Blocker"][dst] = M.layers["Blocker"][src]
                else:
                    N.layers["Blocker"].pop(dst, None)
    N.changed = True
    return "carried %d px into %s" % (reach, N.id)


# --- main --------------------------------------------------------------------

def main() -> None:
    args = sys.argv[1:]
    seams = json.load(open(args[0]))
    plan_only = "--plan" in args
    wanted = args[args.index("--pairs") + 1].split(",") if "--pairs" in args else []
    maps: dict = {}

    def get(a):
        if a not in maps:
            maps[a] = Map(a)
        return maps[a]

    for spec in wanted:
        keep = ">" in spec
        a, b = re.split(r"[:>]", spec)
        seam = next((s for s in seams if s["region"] == a and s["neighbor"] == b), None)
        if seam is None:
            seam = next((s for s in seams if s["region"] == b and s["neighbor"] == a), None)
            if seam is None:
                print("%s: no seam" % spec)
                continue
            a, b = b, a
            keep_a, keep_b = False, keep
        else:
            keep_a, keep_b = keep, False
        A, B = get(a), get(b)
        side_a = tuple(seam["side"])
        side_b = (-side_a[0], -side_a[1])
        ox, oy = seam["offset"]
        shift = oy if side_a[0] != 0 else ox  # B's along = A's along - shift
        bx, by, bw, bh = seam["bounds"]
        nx, ny, nw, nh = seam["neighbor_bounds"]
        if side_a[0] != 0:
            lo, hi = max(by, ny), min(by + bh, ny + nh)
        else:
            lo, hi = max(bx, nx), min(bx + bw, nx + nw)
        lo, hi = int(lo), int(hi)
        # along in A's pixels for A; B's own along is A's minus shift, but
        # the along axis may run the other way round in B's picture when
        # its edge is on the other side: to_along keeps x or y as along, so
        # it doesn't.
        depths = [OVERLAP // 2 - 16, OVERLAP // 2, OVERLAP // 2 + 16]
        # the line both maps show: A's own overlap strip and B's
        ra = crossing(A, side_a, lo, hi, depths)
        rb = [[r0 + int(shift), r1 + int(shift)] for r0, r1 in crossing(B, side_b, lo - int(shift), hi - int(shift), [OVERLAP - 1 - d for d in depths])]
        bends = []
        for wa, wb in pair_runs(ra, rb):
            if max(abs(wa[0] - wb[0]), abs(wa[1] - wb[1])) <= CLOSE:
                continue
            a_still = keep_a or a in HAND
            b_still = keep_b or b in HAND
            if a_still and b_still:
                print("%s <-> %s: water %s / %s, both kept" % (a, b, wa, wb))
                continue
            sides = ((A, side_a, wa, 0, a_still), (B, side_b, wb, int(shift), b_still))

            def plan(m, side, own, s, goal):
                length = view(m.pic, side).shape[0]
                return plan_bend(m, side, [own[0] - s, own[1] - s], [goal[0] - s, goal[1] - s], length)

            # half way each, or all the way for the one that can bend when
            # the other is kept or has a road in the way
            movable = [x for x in sides if not x[4]]
            middle = [round((wa[0] + wb[0]) / 2), round((wa[1] + wb[1]) / 2)]
            made = []
            if len(movable) == 2:
                made = [(x, plan(x[0], x[1], x[2], x[3], middle)) for x in movable]
                if any(bd and "skip" in bd for _, bd in made):
                    made = []
            if not made:
                for x in movable:
                    other = wb if x[0] is A else wa
                    bd = plan(x[0], x[1], x[2], x[3], other)
                    if bd and "skip" not in bd:
                        made = [(x, bd)]
                        break
                    print("%s <-> %s: %s's water at %s left: %s" % (a, b, x[0].id, x[2], bd["skip"] if bd else "close enough"))
            for x, bd in made:
                if bd:
                    bends.append((x[0], x[1], bd))
        print("%s <-> %s: water %s / %s%s" % (a, b, ra, rb, "" if not bends else "; bend " + ", ".join(
            "%s %s->%s (%d px, band %d)" % (m.id, bd["own"], bd["goal"], bd["shift"], bd["band"]) for m, _, bd in bends)))
        if not plan_only:
            for m, side, bend in bends:
                apply_bend(m, side, bend)
        # water on one side only, running into the other's water further in
        paired_a = [p[0] for p in pair_runs(ra, rb)]
        paired_b = [p[1] for p in pair_runs(ra, rb)]
        for m, side, n, nside, runs_m, paired, s in ((A, side_a, B, side_b, ra, paired_a, int(shift)),
                                                       (B, side_b, A, side_a, rb, paired_b, -int(shift))):
            for r in runs_m:
                if r in paired or "--extend" not in args:
                    continue
                own = [r[0] - (int(shift) if m is B else 0), r[1] - (int(shift) if m is B else 0)]
                said = extend(m, side, n, nside, own, s, plan_only)
                if said.startswith("carried") or "--taper" not in args or (m.id in HAND):
                    print("  %s's water at %s: %s" % (m.id, own, said))
                    continue
                # nothing to meet: the water narrows to nothing at the edge
                # instead of being cut off along it
                middle = (own[0] + own[1]) // 2
                length = view(m.pic, side).shape[0]
                bd = plan_bend(m, side, own, [middle - 2, middle + 2], length)
                if bd and "skip" not in bd:
                    bd["band"] = max(bd["band"], 320)
                    print("  %s's water at %s: narrows to nothing over %d px" % (m.id, own, bd["band"]))
                    if not plan_only:
                        apply_bend(m, side, bd)
                else:
                    print("  %s's water at %s: %s; can't narrow it: %s" % (m.id, own, said, bd["skip"] if bd else "-"))
    if plan_only:
        return
    touched = [m for m in maps.values() if m.changed]
    for m in touched:
        n = move_all(m)
        m.save()
        print("%s: bent, moved %d things" % (m.id, n))
    if touched:
        subprocess.run([sys.executable, os.path.join(ROOT, "tools", "normals", "normals.py")] + [m.art for m in touched],
                       check=True, stdout=subprocess.DEVNULL)
        update_water_cells([m.art for m in touched])


def update_water_cells(arts: list) -> None:
    """Runs tools/perf/water_cells.py and keeps its answer only for
    [param arts] (it would otherwise rewrite every ground's)."""
    path = os.path.join(ROOT, "data", "park", "water_cells.json")
    old = json.load(open(path))
    subprocess.run([sys.executable, os.path.join(ROOT, "tools", "perf", "water_cells.py")], check=True, stdout=subprocess.DEVNULL)
    new = json.load(open(path))
    for art in arts:
        key = "res://" + os.path.relpath(art, ROOT)
        if key in new["grounds"]:
            old["grounds"][key] = new["grounds"][key]
    open(path, "w").write(json.dumps(old, separators=(",", ":")) + "\n")


if __name__ == "__main__":
    main()
