#!/usr/bin/env python3
"""Turns the Tenaya Lake area north-up (run once, 2026-12-05).

It was drawn "looking south" like the Valley maps: the Tioga Road along the
bottom and the lake above it, so the lake lay north of the road. Really the
road runs along the lake's north shore. This mirrors the finished area top to
bottom, keeping every sprite upright: the painted ground (its normal map drawn again),
the terrain and blocker tiles, every tree, rock, sign, marker, place and exit,
the flora dressing, the story overlays and the data that pins spots in it by
pixel. Tenaya Peak's cliff, which hung along the top as a wall, goes: south of
the lake its talus now runs off the bottom of the map, and the top is the
granite apron of Polly Dome above the road.

Done once already: don't run it again bare, or it flips everything back.
rebuild_tenaya_lake.sh runs it with --rebuild after the builder (which still
lays the area out looking south) to turn the rebuilt area itself north-up;
the overlays, dressing and data outside it stay as they are.

    python3 tools/hubs/flip_tenaya_north_up.py            # once (2026-12-05)
    python3 tools/hubs/flip_tenaya_north_up.py --rebuild  # after a rebuild
"""
import base64
import json
import re
import struct
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
REGION = "tenaya_lake"
H = 1472  # px
CELL = 32
ROWS = H // CELL


def flip_y(y: float) -> float:
	"""A spot on the map: mirrored about the middle."""
	return H - y


def flip_foot(y: float) -> float:
	"""A sprite's foot: its tile row mirrored, its place in the tile kept, so
	it stands on the same cell of ground it stood on."""
	row = int(y // CELL)
	return (ROWS - 1 - row) * CELL + (y - row * CELL)


def fmt(v: float) -> str:
	return str(int(v)) if float(v).is_integer() else repr(round(v, 4))


def flip_tiles(data: str) -> str:
	raw = base64.b64decode(data)
	head, body = raw[:2], raw[2:]
	out = bytearray(head)
	for i in range(0, len(body), 12):
		x, y = struct.unpack_from("<hh", body, i)
		out += struct.pack("<hh", x, ROWS - 1 - y) + body[i + 4:i + 12]
	return base64.b64encode(bytes(out)).decode()


def flip_scene(path: Path, parents: dict) -> None:
	"""Mirrors the position of each node whose parent is a key of parents
	(the value: flip_foot or flip_y), and every tile layer's cells."""
	text = path.read_text()
	blocks = re.split(r"\n(?=\[)", text)
	out = []
	for block in blocks:
		head = block.split("\n", 1)[0]
		m = re.match(r'\[node name="[^"]+"[^\]]*?(?: parent="([^"]+)")?[^\]]*\]', head)
		parent = None
		if m:
			pm = re.search(r'parent="([^"]+)"', head)
			parent = pm.group(1) if pm else None
		if m and parent in parents:
			fn = parents[parent]
			block = re.sub(r"^position = Vector2\(([-\d.e]+), ([-\d.e]+)\)$",
				lambda g: "position = Vector2(%s, %s)" % (g.group(1), fmt(fn(float(g.group(2))))), block, count=1, flags=re.M)
		block = re.sub(r'^tile_map_data = PackedByteArray\("([^"]*)"\)$',
			lambda g: 'tile_map_data = PackedByteArray("%s")' % flip_tiles(g.group(1)), block, flags=re.M)
		out.append(block)
	path.write_text("\n".join(out))


def drop_wall(path: Path) -> None:
	"""Takes the TenayaLakeWall sprite (Tenaya Peak's cliff along the top)
	and its texture out of the scene."""
	text = path.read_text()
	m = re.search(r'\[ext_resource type="Texture2D"[^\]]*path="res://assets/sprites/valley/tenaya_lake_wall.png" id="([^"]+)"\]\n', text)
	if m:
		text = text.replace(m.group(0), "")
		text = re.sub(r'\n\[node name="TenayaLakeWall" type="Sprite2D" parent="\."[^\]]*\]\n(?:[^\[\n][^\n]*\n|\n(?!\[))*', "\n", text)
		text = re.sub(r"load_steps=(\d+)", lambda g: "load_steps=%d" % (int(g.group(1)) - 1), text, count=1)
	path.write_text(text.rstrip("\n") + "\n")


def flip_png(path: Path, normal: bool = False) -> None:
	im = Image.open(path)
	im = im.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
	if normal:
		r, g, b, *a = im.split()
		g = g.point(lambda v: 255 - v)
		im = Image.merge(im.mode, (r, g, b, *a))
	im.save(path)


def flip_area() -> None:
	"""The area itself: its scene (less the wall), its ground and normal map.
	rebuild_tenaya_lake.sh runs this (--rebuild) after the builder, which
	still lays the area out looking south."""
	scene = ROOT / "scenes/regions/tenaya_lake.tscn"
	flip_scene(scene, {"Entities": flip_foot, "Markers": flip_y, "Places": flip_y, "Exits": flip_y})
	drop_wall(scene)
	park_cars(scene)
	east_on_road(scene)
	flip_png(ROOT / "assets/sprites/ahwahnee/ground_tenaya_lake.png")
	# its normal map: drawn again from the flipped ground, as the rebuilds do
	import subprocess
	subprocess.run(["python3", str(ROOT / "tools/normals/normals.py"), str(ROOT / "assets/sprites/ahwahnee/ground_tenaya_lake.png")], check=True)


def park_cars(path: Path) -> None:
	"""Cars stand at the foot of their lot: mirrored, they stood in its top
	half with their roofs on the road, so set each down 64 px."""
	text = path.read_text()
	text = re.sub(r'(\[node name="Car\d+_\d+" type="StaticBody2D" parent="Entities"[^\]]*\]\nposition = Vector2\([-\d.]+, )([-\d.]+)\)',
		lambda g: g.group(1) + fmt(float(g.group(2)) + 64.0) + ")", text)
	path.write_text(text)


def east_on_road(path: Path) -> None:
	"""Mirroring puts the Tioga Road east exit 4 px above the road's middle
	instead of 4 px below it, where Tuolumne's west exit sits, so the painted
	road jogged 8 px at the seam (road_seams_test). Set the exit and the east
	spawn to y 264, 4 px below the road at 260."""
	text = path.read_text()
	for name, parent in (("TiogaRoadEast", "Exits"), ("east", "Markers")):
		text = re.sub(r'(\[node name="%s" type="[A-Za-z0-9]+" parent="%s"[^\]]*\]\nposition = Vector2\([-\d.]+, )([-\d.]+)\)' % (name, parent),
			lambda g: g.group(1) + "264)", text)
	path.write_text(text)


def main() -> None:
	"""Once: the area, then everything kept outside it. (By hand after: the
	Snow Creek Trail door, which stood just south of the road, mirrored onto
	its north side; it was put back south, beside the Olmsted lot. And the
	Tenaya Lake Basin fishing hole, placed by its top-left corner: set to
	y 858 so its 140 px oval covers the same water.)"""
	flip_area()
	flip_scene(ROOT / "scenes/regions/dressing/flora/tenaya_lake.tscn", {".": flip_foot})
	# story overlays: their root's children
	for overlay in ["scenes/story/content/tenaya_lake.tscn", "scenes/story/doors/tenaya_lake.tscn"]:
		flip_scene(ROOT / overlay, {".": flip_y})
	flip_data()
	south_slope()





def flip_data() -> None:
	"""The data that pins spots in the area by pixel."""
	for name in ["challenges", "finds", "rock_notes", "vistas"]:
		path = ROOT / ("data/park/%s.json" % name)
		data = json.loads(path.read_text())
		n = 0
		for entries in data.values():
			for e in entries if isinstance(entries, list) else []:
				if isinstance(e, dict) and e.get("region") == REGION and "pos" in e:
					e["pos"][1] = float(flip_y(e["pos"][1]))
					n += 1
		path.write_text(json.dumps(data, indent="\t", ensure_ascii=False) + "\n")
		print(name, n)
	# trailheads.json: one point a line
	path = ROOT / "data/park/trailheads.json"
	lines = path.read_text().split("\n")
	for i, line in enumerate(lines):
		if '"region":"%s"' % REGION in line:
			lines[i] = re.sub(r'"pos":\[([-\d.]+),([-\d.]+)\]', lambda g: '"pos":[%s,%.1f]' % (g.group(1), flip_y(float(g.group(2)))), line)
	path.write_text("\n".join(lines))
	# geo_pins: one pin a line in its region's list
	pins = ROOT / "data/park/geo_pins.json"
	text = pins.read_text()
	head, _, rest = text.partition('"%s": [' % REGION)
	block, _, tail = rest.partition("]")
	block = re.sub(r'"at": \[(\d+), (\d+)\]', lambda g: '"at": [%s, %d]' % (g.group(1), flip_y(int(g.group(2)))), block)
	pins.write_text(head + '"%s": [' % REGION + block + "]" + tail)
	# regions.json: the exit points of this region's entry
	regions = ROOT / "data/park/regions.json"
	text = regions.read_text()
	i = text.index('"id": "%s"' % REGION)
	j = text.rindex('"exit_points"', 0, i)
	part = re.sub(r'("at": \[\s*[-\d]+,\s*)(\d+)', lambda g: g.group(1) + str(int(flip_y(int(g.group(2))))), text[j:i])
	regions.write_text(text[:j] + part + text[i:])
	# road_seams.json: where the Tioga Road meets Tuolumne Meadows' edge
	seams = ROOT / "tools/art32/ground32/road_seams.json"
	text = seams.read_text()
	i = text.index('"%s"' % REGION)
	j = text.index("]\n  }", i) if "]\n  }" in text[i:] else len(text)
	part = re.sub(r'("at": )([\d.]+)', lambda g: g.group(1) + "%.1f" % flip_y(float(g.group(2))), text[i:j], count=1)
	seams.write_text(text[:i] + part + text[j:])


def fmt_json(v: float) -> str:
	return "%.1f" % v




def south_slope() -> None:
	"""Where Tenaya Peak's cliff hung, its talus now runs off the bottom of
	the map: stand whitebark, lodgepole and boulders on it, cloned from the
	area's own, so the peak's lower slopes aren't bare."""
	import random
	scene = ROOT / "scenes/regions/tenaya_lake.tscn"
	text = scene.read_text()
	m = re.search(r'\[node name="Ground" type="TileMapLayer"[^\n]*\n(?:[^\[][^\n]*\n)*?tile_map_data = PackedByteArray\("([^"]*)"\)', text)
	raw = base64.b64decode(m.group(1))[2:]
	terrain = {}
	for i in range(0, len(raw), 12):
		x, y, _src, _ax, ay, _alt = struct.unpack_from("<hhhhhh", raw, i)
		terrain[(x, y)] = ay
	CLIFF = 8
	# Clone trees and boulders onto the slope.
	blocks = re.split(r"\n(?=\[)", text)
	used = set(int(u) for u in re.findall(r"unique_id=(\d+)", text))
	rng = random.Random(1851)

	def family(name):
		return [b for b in blocks if re.match(r'\[node name="%s" ' % name, b) or ('parent="Entities/%s"' % name) in b.split("\n", 1)[0]]

	def names(prefix):
		return [n for n in re.findall(r'\[node name="(%s[A-Za-z]*\d+)" type="StaticBody2D" parent="Entities"' % prefix, text)]

	def new_id():
		while True:
			u = rng.randrange(10 ** 8, 2 * 10 ** 9)
			if u not in used:
				used.add(u)
				return u

	added = []
	cliff_cells = sorted(c for c, t in terrain.items() if t == CLIFF and 0 <= c[1] < ROWS)
	for prefix, count in [("TreeLodgepole", 14), ("TreeWhitebark", 10), ("RockGranite", 22)]:
		pool = names(prefix)
		for k in range(count):
			cx, cy = rng.choice(cliff_cells)
			x = cx * CELL + rng.randrange(4, 28)
			y = cy * CELL + rng.randrange(20, 30)
			src_name = rng.choice(pool)
			name = "%sSlope%d" % (prefix, k)
			for b in family(src_name):
				b = b.replace('name="%s"' % src_name, 'name="%s"' % name, 1).replace("Entities/%s" % src_name, "Entities/%s" % name)
				b = re.sub(r"unique_id=\d+", lambda _g: "unique_id=%d" % new_id(), b, count=1)
				if b.startswith('[node name="%s" ' % name):
					b = re.sub(r"^position = Vector2\([^)]*\)$", "position = Vector2(%d, %d)" % (x, y), b, count=1, flags=re.M)
				added.append(b)
	i = next(k for k, b in enumerate(blocks) if b.startswith('[node name="Markers"'))
	blocks[i:i] = [b.rstrip("\n") + "\n" for b in added]
	scene.write_text("\n".join(blocks))
	print("slope: %d nodes" % len(added))


if __name__ == "__main__":
	import sys
	if "--rebuild" in sys.argv:
		flip_area()
		south_slope()
	else:
		main()
