#!/usr/bin/env python3
"""Lays the Valley's paved bike paths into the areas' terrain grids.

data/park/bike_paths.json holds each path as a few hand-placed knots. This
works out the smooth line through them and the tiles it covers, writes both
back into the file (the ground painter and the game follow the line; the
tiles tell bike path from plaza), and sets those tiles to PAVED in the Ground
layer of scenes/regions/<id>.tscn, with the walls of its Blocker layer moved
out of the way. Roads, lots, plazas, bridges and water keep their own tiles. The dirt trail a path replaces is taken up inside the
file's "clear" rectangles, back to the ground round it, and water inside its
"bridge" rectangles is decked over. (Its "foot" rectangles are boardwalks
that join the pavement but aren't for bikes: only the game reads those.)

    python3 tools/bikes/lay_bike_paths.py [--dry]

Running it again changes nothing. To move a path, put its area's scene back
first (git checkout), change the knots and run it again. Then repaint the
area's ground: tools/bikes/repaint.sh.
"""
from __future__ import annotations

import base64
import json
import os
import re
import struct
import sys

import numpy as np

import lines as L

(FOREST, MEADOW, WET_MEADOW, FOOTHILL, FIR, SUBALPINE, SCRUB, GRANITE, CLIFF, TALUS, SCREE,
 RIVER, LAKE, CREEK, FALLS, SAND, ROAD, PARKING, BRIDGE, TRAIL, PAVED, CAMP, SNOW, ALPINE,
 LAWN, BUILT) = range(26)
# Tiles a path runs up to or over without changing them.
WATER = (RIVER, LAKE, CREEK, FALLS)
SOLID = (CLIFF, TALUS, SCREE, RIVER, LAKE, FALLS)
# The TileSet's sources (tools/mapgen/art.gd).
SOURCE_TERRAIN, SOURCE_BLOCKER = 1, 3
KEPT = (ROAD, PARKING, BRIDGE, BUILT) + WATER
WAYS = KEPT + (TRAIL, PAVED, SAND)


def _scene(rid: str) -> str:
    return os.path.join(L.ROOT, "scenes", "regions", rid + ".tscn")


def _grid_data(text: str, layer: str = "Ground") -> tuple:
    at = text.index(f'[node name="{layer}"')
    m = re.compile(r'tile_map_data = PackedByteArray\("([^"]*)"\)').search(text, at)
    return m, bytearray(base64.b64decode(m.group(1)))


def read_grid(rid: str) -> np.ndarray:
    """The terrain grid of an area's scene (-1 where there is no tile)."""
    _m, raw = _grid_data(open(_scene(rid), encoding="utf-8").read())
    cells = [struct.unpack_from("<hhHHHH", raw, k) for k in range(2, len(raw), 12)]
    w = max(c[0] for c in cells) + 1
    h = max(c[1] for c in cells) + 1
    g = np.full((h, w), -1, np.int32)
    for x, y, _src, _ax, ay, _alt in cells:
        if x >= 0 and y >= 0:
            g[y, x] = ay
    return g


def write_grid(rid: str, g: np.ndarray, was: np.ndarray) -> int:
    """Sets the tiles that changed; returns how many."""
    text = open(_scene(rid), encoding="utf-8").read()
    m, raw = _grid_data(text)
    n = 0
    for k in range(2, len(raw), 12):
        x, y, _src, _ax, ay, alt = struct.unpack_from("<hhHHHH", raw, k)
        if x >= 0 and y >= 0 and g[y, x] != was[y, x] and ay == was[y, x]:
            struct.pack_into("<hhHHHH", raw, k, x, y, SOURCE_TERRAIN, (x * 7 + y * 13) % 4, int(g[y, x]), alt)
            n += 1
    if n:
        data = base64.b64encode(bytes(raw)).decode()
        with open(_scene(rid), "w", encoding="utf-8") as f:
            f.write(text[:m.start(1)] + data + text[m.end(1):])
    return n


def move_walls(rid: str, g: np.ndarray, new: np.ndarray) -> int:
    """Takes the area's walls (Blocker tiles) off its paths' tiles and new
    bridge decks, and stands them on the solid ground beside those instead,
    as tools/mapgen/region_builder.gd lays them. Returns how many changed."""
    text = open(_scene(rid), encoding="utf-8").read()
    if '[node name="Blocker"' not in text:
        return 0
    m, raw = _grid_data(text, "Blocker")
    h, w = g.shape
    walls = {struct.unpack_from("<hh", raw, k): bytes(raw[k:k + 12]) for k in range(2, len(raw), 12)}
    was = dict(walls)
    for y, x in zip(*np.nonzero(new)):
        walls.pop((x, y), None)
        for ny in range(max(y - 1, 0), min(y + 2, h)):
            for nx in range(max(x - 1, 0), min(x + 2, w)):
                if g[ny, nx] in SOLID and (nx, ny) not in walls:
                    walls[(nx, ny)] = struct.pack("<hhHHHH", nx, ny, SOURCE_BLOCKER, 0, 0, 0)
    n = len(set(was) ^ set(walls))
    if n:
        data = base64.b64encode(bytes(raw[:2]) + b"".join(walls.values())).decode()
        with open(_scene(rid), "w", encoding="utf-8") as f:
            f.write(text[:m.start(1)] + data + text[m.end(1):])
    return n


def natural(g: np.ndarray) -> np.ndarray:
    """Each tile's own ground, or the nearest natural ground for a way."""
    out = np.where(np.isin(g, WAYS), -1, g)
    for _ in range(12):
        if (out >= 0).all():
            break
        P = np.pad(out, 1, constant_values=-1)
        for near in (P[1:-1, :-2], P[1:-1, 2:], P[:-2, 1:-1], P[2:, 1:-1]):
            out = np.where((out < 0) & (near >= 0), near, out)
    return out


def lay(rid: str, area: dict) -> tuple[np.ndarray, np.ndarray]:
    """(the area's grid with its paths laid, the grid as it was)."""
    was = read_grid(rid)
    h, w = was.shape
    before = L.mask(area.get("tiles", []), w, h)
    g = was.copy()
    laid = np.zeros((h, w), bool)
    for path in area["paths"]:
        line = L.curve(path["knots"])
        path["line"] = [[round(float(x), 1), round(float(y), 1)] for x, y in L.resample(line, 16.0)]
        laid |= L.tiles(line, w, h)
    for x0, y0, x1, y1 in area.get("bridge", []):
        over = g[y0:y1, x0:x1]
        over[np.isin(over, WATER)] = BRIDGE
    # (a plaza's own paving isn't bike path, unless this tool laid it)
    laid &= ~np.isin(g, KEPT) & ~((g == PAVED) & ~before)
    g[laid] = PAVED
    ground = natural(was)
    for x0, y0, x1, y1 in area.get("clear", []):
        box = np.zeros((h, w), bool)
        box[y0:y1, x0:x1] = True
        up = box & (g == TRAIL)
        g[up] = ground[up]
    area["tiles"] = L.runs(laid)
    return g, was


def dump(data: dict) -> str:
    """The file, one path to a line, so a change to one reads as one."""
    def short(v) -> str:
        return json.dumps(v, ensure_ascii=False)
    out = ["{", f' "_note": {short(data["_note"])},', f' "half": {short(data["half"])},', ' "areas": {']
    areas = list(data["areas"].items())
    for i, (rid, area) in enumerate(areas):
        out.append(f'  "{rid}": {{')
        out.append('   "paths": [')
        for j, path in enumerate(area["paths"]):
            out.append("    " + short(path) + ("," if j < len(area["paths"]) - 1 else ""))
        out.append("   ],")
        for key in ("clear", "bridge", "foot"):
            if area.get(key):
                out.append(f'   "{key}": {short(area[key])},')
        out.append(f'   "tiles": {short(area["tiles"])}')
        out.append("  }" + ("," if i < len(areas) - 1 else ""))
    return "\n".join(out + [" }", "}", ""])


def main() -> None:
    dry = "--dry" in sys.argv[1:]
    data = L.load()
    for rid, area in data["areas"].items():
        g, was = lay(rid, area)
        n = int((g != was).sum())
        print(f"{rid}: {len(area['paths'])} paths, {sum(b - a + 1 for _y, a, b in area['tiles'])} tiles, {n} changed")
        if dry:
            continue
        if n:
            write_grid(rid, g, was)
        new = L.mask(area["tiles"], g.shape[1], g.shape[0])
        for x0, y0, x1, y1 in area.get("bridge", []):
            new[y0:y1, x0:x1] |= g[y0:y1, x0:x1] == BRIDGE
        walls = move_walls(rid, g, new)
        if walls:
            print(f"  {walls} walls moved")
    if not dry:
        with open(L.DATA, "w", encoding="utf-8") as f:
            f.write(dump(data))


if __name__ == "__main__":
    main()
