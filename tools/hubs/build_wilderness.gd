extends "res://tools/hubs/build_outer_hub.gd"
## What the wilderness sections share: walkable backcountry areas that take
## the place of a timed trail door between two areas, so the walk between
## them is real country to roam, not a fade. Each section's builder extends
## this one (build_long_meadow.gd, ...) and lays out:
##
##  - the trail itself, joined to both neighbors by seams (scripts/world/
##    seam.gd) at the map edges, with Region.walk_minutes keeping the old
##    door's clock time (laid out along the map's long side, which is what
##    the corridor clock measures: scripts/world/world_stream.gd);
##  - country off it worth leaving the trail for: tarns and lakes, creeks,
##    granite benches, a summit shoulder, an old camp. Use trails start off
##    the main trail and fade out (_use_trail), so the player follows them
##    a while and then goes on cross-country;
##  - ragged walls of cliff and talus at the edges, with the peaks on them,
##    so the edges read as ridges rather than tree hedges;
##  - "wild_<name>" markers at the off-trail spots, for finds, plants and
##    wildlife to be placed at (data/park/finds.json and friends).
##
## Run tools/hubs/rebuild_wilderness.sh <section>... to build, migrate onto
## the 32px grid, paint native 32px ground, dress wild clutter, and make
## normal maps and water cells.

const LY := "res://assets/sprites/lyell/"


## A peak's solid base: rock under its foot, talus round its front.
func _peak_base(at_t: Vector2, size: Vector3i) -> void:
	var rx := size.x * 0.46 / T
	var depth := size.z * 0.82 / T
	for y in range(int(at_t.y - depth), int(at_t.y) + 1):
		var f := (at_t.y - y) / depth
		var half := rx * sqrt(maxf(0.0, 1.0 - f * f * 0.5))
		for x in range(int(at_t.x - half) - 1, int(at_t.x + half) + 2):
			if x >= 0 and x < w and y >= 0 and y < h:
				put(x, y, Terrain.TALUS if y >= int(at_t.y) - 1 else Terrain.CLIFF)


## Every peak in [param peaks] ({name: foot tile}) drawn from [param dir],
## its sprite's foot on the tile, sized by [param sizes] ({name: Vector3i}).
func _peak_sprites(peaks: Dictionary, dir: String) -> void:
	for m: String in peaks:
		var at_t: Vector2 = peaks[m]
		decor(m.to_pascal_case(), dir + m + ".png", Vector2(at_t.x * T + T / 2.0, at_t.y * T))


## A ragged wall of cliff along one side of the map, [param depth] tiles
## deep (plus or minus [param ragged]) between rows (or columns)
## [param from] and [param to], with a talus foot.
func _edge_wall(side: String, from: int, to: int, depth: float, ragged := 2.0, talus := 2) -> void:
	for i in range(from, to):
		var d := int(depth + noise.get_noise_1d(i * 3.0 + side.hash() % 977) * ragged)
		match side:
			"west":
				fill(0, i, d, i, Terrain.CLIFF)
				fill(d + 1, i, d + talus, i, Terrain.TALUS)
			"east":
				fill(w - 1 - d, i, w - 1, i, Terrain.CLIFF)
				fill(w - 1 - d - talus, i, w - 2 - d, i, Terrain.TALUS)
			"north":
				fill(i, 0, i, d, Terrain.CLIFF)
				fill(i, d + 1, i, d + talus, Terrain.TALUS)
			_:
				fill(i, h - 1 - d, i, h - 1, Terrain.CLIFF)
				fill(i, h - 1 - d - talus, i, h - 2 - d, Terrain.TALUS)


## A tarn or lake: a sand shore ring, then the water.
func _tarn(cx: float, cy: float, rx: float, ry: float) -> void:
	var shore := [Terrain.SUBALPINE, Terrain.GRANITE, Terrain.MEADOW, Terrain.WET_MEADOW, Terrain.SAND, Terrain.ALPINE]
	_ellipse(cx, cy, rx + 1.4, ry + 1.2, Terrain.SAND, 0.2, shore)
	_ellipse(cx, cy, rx, ry, Terrain.LAKE, 0.22, shore)


## A use trail: trodden at first, then fading out from [param fade] (0..1 of
## the way along), so the player follows it a while and finishes
## cross-country. Never crosses water or rock. The tiles run unbroken to
## where it has half faded and stop there; the ground painter narrows the
## tread to nothing at the end (tools/art32/ground32/trails.py). Dropping
## tiles at random made scattered scraps instead of a trail fading out.
func _use_trail(points: Array, fade := 0.5) -> void:
	var total := 0.0
	for i in points.size() - 1:
		total += (points[i + 1] as Vector2).distance_to(points[i])
	var gone := 0.0
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var steps := int(ceil(a.distance_to(b) * 2.0))
		for s in steps:
			var p := a.lerp(b, float(s) / steps)
			var t := (gone + a.distance_to(p)) / maxf(total, 0.001)
			var keep := 1.0 if t <= fade else 1.0 - (t - fade) / maxf(1.0 - fade, 0.001)
			var x := int(round(p.x))
			var y := int(round(p.y))
			if x < 0 or y < 0 or x >= w or y >= h or at(x, y) in Terrain.SOLID or at(x, y) in [Terrain.CREEK, Terrain.TRAIL]:
				continue
			# (the roll is kept so the rest of the area builds as it did)
			if rng.randf() >= 0.0 and keep >= 0.5:
				put(x, y, Terrain.TRAIL)
		gone += a.distance_to(b)


## Trail tiles laid over water become bridges or stepping stones.
func _bridge_crossings(water_before: PackedInt32Array) -> void:
	for y in h:
		for x in w:
			if at(x, y) == Terrain.TRAIL and water_before[y * w + x] in [Terrain.CREEK, Terrain.RIVER]:
				put(x, y, Terrain.BRIDGE)


## A low mat of whitebark krummholz (Lyell's art), its foot at tile (x, y).
func _krummholz(x: float, y: float) -> void:
	var node_name := "Krummholz%d_%d" % [int(x), int(y)]
	if _entities.has_node(node_name):
		return
	decor(node_name, LY + "krummholz_%d.png" % (int(absf(x * 7.0 + y * 13.0)) % 3), foot(x, y), Vector2(30, 6))


func _snow(x: float, y: float, cut: int) -> void:
	var snow := Sprite2D.new()
	snow.name = "SnowPatch%d_%d" % [int(x), int(y)]
	snow.texture = texture(LY + "snow_patch_%d.png" % cut)
	snow.position = tile_pos(x, y)
	snow.z_index = -8
	_root.add_child(snow)


## Dresses the unwalkable rock of the walls, seen from above: whitebark
## pines and krummholz in the cracks, boulders, and late snow lying in the
## hollows ([param snow] of the tries).
func _dress_rock(tries: int, snow: float) -> void:
	for i in tries:
		var tx := rng.randi_range(1, w - 2)
		var ty := rng.randi_range(1, h - 2)
		if at(tx, ty) != Terrain.CLIFF or _any_kind(tx, ty, [Terrain.TALUS, Terrain.MEADOW, Terrain.TRAIL, Terrain.RIVER, Terrain.CREEK, Terrain.LAKE], 2):
			continue
		var roll := rng.randf()
		if roll < snow:
			_snow(tx, ty, rng.randi_range(0, 2))
		elif roll < snow + 0.35:
			_krummholz(tx, ty)
		elif roll < snow + 0.5:
			_prop("tree_whitebark", foot(tx, ty), "WallPine%d_%d" % [tx, ty])
		else:
			_prop(_pick("rock_granite"), foot(tx, ty), "WallRock%d_%d" % [tx, ty])


## An off-trail spot: a "wild_<id>" marker (where finds, plants and
## wildlife can be placed) and a named place the map and journal learn
## when the player walks into it.
func _wild_spot(id: String, title: String, x: float, y: float, radius_tiles: float, label := true) -> void:
	marker("wild_" + id, x, y)
	place(title, x, y, radius_tiles, label)


## A fishing hole on a lake or creek.
func _fishing(node_name: String, title: String, x: float, y: float, size: Vector2) -> void:
	var fish := Node2D.new()
	fish.name = node_name
	fish.set_script(load("res://scripts/fishing/fishing_water.gd"))
	fish.position = foot(x, y)
	fish.set("kind", "hole")
	fish.set("size", size)
	fish.set("title", title)
	_entities.add_child(fish)


## A backcountry camp (scenes/objects/backcountry_camp.tscn) with its
## wake-up marker.
func _camp(node_name: String, place_name: String, wake_spot: String, x: float, y: float) -> void:
	var camp := instance_scene("res://scenes/objects/backcountry_camp.tscn", foot(x, y), node_name)
	camp.set("wake_spot", wake_spot)
	camp.set("place_name", place_name)
	marker(wake_spot, x + 2, y + 1)
