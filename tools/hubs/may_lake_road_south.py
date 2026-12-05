#!/usr/bin/env python3
"""Brings May Lake Road into May Lake from the south (run once, 2026-12-05).

The road used to come in at the top of the map and run down its east side to
the trailhead lot, so it reached the lot from the north. Really it climbs 1.75
miles north from the Tioga Road (now along the top of the Tenaya Lake map) to
the trailhead, and the lake is 1.2 miles on by trail, north. This takes the
road's trail tiles off the east side and runs them from the lot straight off
the bottom edge instead, clears the trees, plants and ground clutter standing
in the way, moves the exit, its spawn and the arrival there, and puts Snow
Flat beside the road below the trailhead. Then repaint the ground where the
tiles changed (the delta recipe: paint before and after, copy only what
differs onto the committed picture, which carries hand touch-ups):

    godot --headless --path . res://tools/art32/ground32/dump.tscn -- /tmp/old may_lake   # before
    python3 tools/hubs/may_lake_road_south.py
    godot --headless --path . res://tools/art32/ground32/dump.tscn -- /tmp/new may_lake
    python3 tools/art32/ground32/paint.py --out /tmp/old_png /tmp/old may_lake
    python3 tools/art32/ground32/paint.py --out /tmp/new_png /tmp/new may_lake
    python3 tools/hubs/may_lake_road_south.py --composite /tmp/old_png /tmp/new_png
    python3 tools/normals/normals.py assets/sprites/ahwahnee/ground_may_lake.png
"""
import base64
import re
import struct
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SCENE = ROOT / "scenes/regions/may_lake.tscn"
GROUND = ROOT / "assets/sprites/ahwahnee/ground_may_lake.png"
CELL = 32
W, H = 3520, 2240
SUBALPINE, PARKING, TRAIL = 5, 17, 19
ROAD_X = 3328  # px: the new road's middle, below the lot
LOT_BOTTOM = 59 * CELL  # first row below the lot


def tiles(text: str, layer: str):
	m = re.search(r'(\[node name="%s" type="TileMapLayer"[^\n]*\n(?:[^\[][^\n]*\n)*?tile_map_data = PackedByteArray\(")([^"]*)("\))' % layer, text)
	raw = base64.b64decode(m.group(2))
	cells = {}
	for i in range(2, len(raw), 12):
		x, y = struct.unpack_from("<hh", raw, i)
		cells[(x, y)] = list(struct.unpack_from("<hhhh", raw, i + 4))
	return m, raw[:2], cells


def pack(head: bytes, cells: dict) -> str:
	out = bytearray(head)
	for (x, y), rest in cells.items():
		out += struct.pack("<hhhhhh", x, y, *rest)
	return base64.b64encode(bytes(out)).decode()


def dilate(mask: np.ndarray, r: int) -> np.ndarray:
	out = mask.copy()
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			out |= np.roll(np.roll(mask, dy, 0), dx, 1)
	return out


def main() -> None:
	text = SCENE.read_text()
	m, head, ground = tiles(text, "Ground")
	# The old road: the trail tiles east of x=96 from the top down to the lot.
	old_cells = [c for c, v in ground.items() if v[2] == TRAIL and c[0] >= 96 and 0 <= c[1] < 54]
	assert old_cells, "no road found"
	# Tiles: the old road back to forest floor, the new one trail.
	for c in old_cells:
		ground[c] = [ground[c][0], (c[0] + c[1]) % 4, SUBALPINE, ground[c][3]]
	for y in range(LOT_BOTTOM // CELL, H // CELL):
		for x in (ROAD_X // CELL - 1, ROAD_X // CELL):
			ground[(x, y)] = [ground[(x, y)][0], (x + y) % 4, TRAIL, ground[(x, y)][3]]
	text = text[:m.start(2)] + pack(head, ground) + text[m.end(2):]
	# Nodes: the exit, its spawn and the arrival at the bottom; Snow Flat by
	# the road below the lot; nothing standing on the new road.
	moves = {
		("Markers", "arrival"): (ROAD_X, 2144),
		("Markers", "tenaya_road"): (ROAD_X, 2144),
		("Markers", "snow_flat"): (3216, 2080),
		("Places", "SnowFlat"): (3200, 2064),
		("Exits", "MayLakeRoad"): (ROAD_X, H),
	}
	for (parent, name), (x, y) in moves.items():
		text, n = re.subn(r'(\[node name="%s" type="[^"]+" parent="%s"[^\]]*\]\n(?:[^\[\n][^\n]*\n)*?)position = Vector2\([^)]*\)' % (name, parent),
			lambda g: g.group(1) + "position = Vector2(%d, %d)" % (x, y), text, count=1)
		assert n == 1, (parent, name)
	SCENE.write_text(clear(text, "Entities"))
	for dressing, parent in [("scenes/regions/dressing/flora/may_lake.tscn", "."), ("scenes/regions/dressing/wild/may_lake.tscn", "GroundDetail")]:
		path = ROOT / dressing
		path.write_text(clear(path.read_text(), parent))
	print("May Lake Road now comes in from the south")


def clear(text: str, parent: str) -> str:
	"""Drops the nodes under parent (and their children) standing on the new
	road: within 40 px of its middle, below the lot."""
	blocks = re.split(r"\n(?=\[)", text)
	gone = set()
	out = []
	for b in blocks:
		head = b.split("\n", 1)[0]
		nm = re.match(r'\[node name="([^"]+)"[^\]]*parent="([^"]+)"', head)
		if nm and nm.group(2) == parent:
			p = re.search(r"^position = Vector2\(([-\d.e]+), ([-\d.e]+)\)$", b, re.M)
			if p and abs(float(p.group(1)) - ROAD_X) < 40 and float(p.group(2)) > LOT_BOTTOM - 8:
				gone.add(nm.group(1))
				continue
		if nm and nm.group(2).startswith(parent + "/") and nm.group(2).split("/", 1)[-1] in gone:
			continue
		if nm and parent == "." and nm.group(2) in gone:
			continue
		out.append(b)
	if gone:
		print(parent, "cleared:", sorted(gone))
	return "\n".join(out)


def composite(old_dir: str, new_dir: str) -> None:
	"""Copies the new paint onto the committed ground where it differs from
	the old paint (3 px round each change)."""
	name = "ground_may_lake.png"
	base = np.array(Image.open(GROUND).convert("RGBA"))
	old = np.array(Image.open(Path(old_dir) / name).convert("RGBA"))
	new = np.array(Image.open(Path(new_dir) / name).convert("RGBA"))
	mask = dilate((old != new).any(-1), 3)
	base[mask] = new[mask]
	Image.fromarray(base).save(GROUND)


if __name__ == "__main__":
	import sys
	if len(sys.argv) == 4 and sys.argv[1] == "--composite":
		composite(sys.argv[2], sys.argv[3])
	else:
		main()
