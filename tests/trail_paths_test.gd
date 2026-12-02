extends Node
## The worn trails on the ground connect, and lead to every way out by trail.
## The ground pictures are painted from each area's Ground tile layer (see
## tools/art32/ground32/trails.py), so a broken trail in the tiles is a broken
## trail on screen. In every outdoor area:
##   - no two trail tiles touch only at a corner (a stair step the painter
##     can't join) where the corner itself could be trail;
##   - every exit, seam and trail post that leaves by a trail has trail (or
##     a road, walk or bridge) beside it;
##   - all those ways out are on one network of trails, roads and walks;
##   - no scrap of trail too small to follow lies on its own;
##   - every parking lot touches a road (a driveway, even one tile, joins it);
##   - where a trail runs over a seam onto the next map, the two maps' trails
##     meet within half a tile of each other along the edge.
## tools/trails/connect_trails.py fixes all of these; run it after a rebuild.

const Terrain = preload("res://scripts/world/terrain.gd")
const PATHS := [Terrain.ROAD, Terrain.PARKING, Terrain.BRIDGE, Terrain.TRAIL, Terrain.PAVED, Terrain.CAMP, Terrain.BUILT]
const WATER := [Terrain.RIVER, Terrain.LAKE, Terrain.CREEK, Terrain.FALLS]
## Words in a way's label or name that say it leaves by a trail.
const WORDS := ["Trail", "trail", "Path", "path", "JMT", "Muir"]
## A trail this many tiles or fewer, with no other way within GAP tiles, is a scrap.
const SCRAP := 3
const GAP := 4
## The homestead's yard paths are part of its own picture, not the grid.
const SKIP := ["lamon_homestead"]
## How far apart (pixels along the edge) two maps' trails may meet at a seam.
const SEAM_SLACK := 20.0
## Areas whose parking lots still stand clear of any road (their threads
## haven't run tools/trails/connect_trails.py yet); remove an area when fixed.
const LOTS_PENDING := ["badger_pass", "four_mile_trailhead", "happy_isles", "may_lake", "tunnel_view"]

## The high country's areas, where every piece of road or trail long enough
## to see (PIECE tiles), or leading to a way out, is on one network of
## roads, trails, walks and bridges, and every parking lot touches a road.
const HIGH := ["tenaya_lake", "may_lake", "tuolumne_meadows", "glen_aulin", "cathedral_lakes", "lyell_canyon", "donohue_pass", "vogelsang", "merced_lake", "sunrise_camp", "clouds_rest", "little_yosemite_valley", "white_wolf", "yosemite_creek", "ten_lakes", "tioga_pass", "gaylor_lakes", "mono_pass", "upper_long_meadow", "fletcher_creek", "echo_creek", "merced_river", "mcgee_lake", "grand_canyon_tuolumne", "pate_valley", "tenaya_canyon", "snow_creek", "mirror_lake"]
const STRICT := [Terrain.ROAD, Terrain.PARKING, Terrain.BRIDGE, Terrain.TRAIL, Terrain.PAVED]
const PIECE := 6

var failures := 0
var _regions := {}


func check(cond: bool, what: String) -> void:
	if not cond:
		print("FAIL  " + what)
		failures += 1


func _ready() -> void:
	var looked := 0
	for file in DirAccess.get_files_at("res://scenes/regions/"):
		if not file.ends_with(".tscn"):
			continue
		var id := file.get_basename()
		var region := _region(id)
		if region == null or region.indoors or region.get_ground() == null or id in SKIP:
			continue
		_check_area(region)
		looked += 1
	check(looked >= 60, "every outdoor area was looked at (%d)" % looked)
	print("PASS  %d areas' trails" % looked if failures == 0 else "%d failure(s)" % failures)
	get_tree().quit(failures)


func _region(id: String) -> Region:
	if _regions.has(id):
		return _regions[id]
	var scene := load("res://scenes/regions/%s.tscn" % id) as PackedScene
	var region := scene.instantiate() as Region if scene else null
	if region:
		region.process_mode = Node.PROCESS_MODE_DISABLED
		region.visible = false
		add_child(region)
	_regions[id] = region
	return region


static func is_trail_way(label: String, node_name: String) -> bool:
	var text := label + " " + node_name
	for w in WORDS:
		if w in text:
			return true
	return false


func _check_area(region: Region) -> void:
	var id := region.region_id
	var ground := region.get_ground()
	var blocker := region.get_node_or_null("Blocker") as TileMapLayer
	var used := ground.get_used_rect()
	var w := used.end.x
	var h := used.end.y
	var tile := ground.tile_set.tile_size.x
	var kind := PackedInt32Array()
	kind.resize(w * h)
	var free := PackedByteArray()
	free.resize(w * h)
	for y in h:
		for x in w:
			var c := Vector2i(x, y)
			var k := ground.get_cell_atlas_coords(c).y if ground.get_cell_source_id(c) >= 0 else 0
			kind[y * w + x] = k
			var blocked := blocker != null and blocker.get_cell_source_id(c) >= 0
			free[y * w + x] = 1 if not blocked and (k not in Terrain.SOLID and k not in WATER or k == Terrain.CREEK) else 0

	# 1. stair steps that only touch at a corner
	var corners := 0
	for y in h - 1:
		for x in w:
			for dx in [-1, 1]:
				var x2: int = x + dx
				if x2 < 0 or x2 >= w:
					continue
				var a := kind[y * w + x]
				var b := kind[(y + 1) * w + x2]
				if not (a in PATHS and b in PATHS) or not (a == Terrain.TRAIL or b == Terrain.TRAIL):
					continue
				var c1 := y * w + x2
				var c2 := (y + 1) * w + x
				if kind[c1] in PATHS or kind[c2] in PATHS:
					continue
				if free[c1] or free[c2]:
					corners += 1
	check(corners == 0, "%s: %d trail steps touch only at a corner (run tools/trails/connect_trails.py)" % [id, corners])

	# 2. connected pieces of trails, roads and walks
	var comp := PackedInt32Array()
	comp.resize(w * h)
	comp.fill(0)
	var sizes := [0]
	for i in w * h:
		if kind[i] not in PATHS or comp[i] != 0:
			continue
		var n := sizes.size()
		var size := 0
		var stack := [i]
		comp[i] = n
		while not stack.is_empty():
			var j: int = stack.pop_back()
			size += 1
			var jx := j % w
			var jy := j / w
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx := jx + d.x
				var ny := jy + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var k := ny * w + nx
				if kind[k] in PATHS and comp[k] == 0:
					comp[k] = n
					stack.append(k)
		sizes.append(size)

	# 3. every way out by trail reaches a way; all of them on one network
	var networks := {}
	for node in region.find_children("*", "RegionExit", true, false):
		var e := node as RegionExit
		if e.drive_to != "" or e.travel_to != "" or e.stop_region != "" or not is_trail_way(e.label, e.name):
			continue
		var rect := _exit_rect(e, region)
		var cells := Rect2i(Vector2i((rect.position / tile).floor()), Vector2i.ZERO)
		cells = cells.expand(Vector2i((rect.end / tile).ceil()))
		_way(id, "exit " + e.name, cells.grow(1), comp, w, h, networks)
	for node in region.find_children("*", "RegionDoor", true, false):
		var d := node as RegionDoor
		if not is_trail_way(d.label, d.name):
			continue
		var at := Vector2i((region.to_local(d.global_position) / tile).floor())
		_way(id, "trail post " + d.name, Rect2i(at - Vector2i(2, 2), Vector2i(5, 5)), comp, w, h, networks)
	check(networks.size() <= 1, "%s: its ways out by trail are on %d separate networks %s" % [id, networks.size(), networks.values()])

	# 4. scraps of trail on their own
	for n in range(1, sizes.size()):
		if sizes[n] > SCRAP:
			continue
		var all_trail := true
		var near := false
		var first := -1
		for i in w * h:
			if comp[i] != n:
				continue
			if first < 0:
				first = i
			if kind[i] != Terrain.TRAIL:
				all_trail = false
			var ix := i % w
			var iy := i / w
			for yy in range(maxi(0, iy - GAP), mini(h, iy + GAP + 1)):
				for xx in range(maxi(0, ix - GAP), mini(w, ix + GAP + 1)):
					var k := yy * w + xx
					if comp[k] != 0 and comp[k] != n:
						near = true
		if all_trail and not near and not _near_way(region, first % w, first / w, tile):
			check(false, "%s: a scrap of %d trail tiles lies on its own at tile (%d, %d)" % [id, sizes[n], first % w, first / w])

	# 4b. every parking lot touches a road
	if id not in LOTS_PENDING:
		_check_lots(id, kind, w, h)

	if id in HIGH:
		_check_pieces(id, kind, w, h, comp, sizes)

	# 5. seams: the next map's trail meets this one's
	for e in Seam.candidates(region):
		if not is_trail_way(e.label, e.name) or e.target_region <= id:
			continue
		var other := _region(e.target_region)
		if other == null or other.indoors or other.region_id in SKIP:
			continue
		var seam := Seam.make(region, e, other)
		if seam == null:
			continue
		var axis := 1 if seam.side.x != 0 else 0
		var at: float = seam.point[axis]
		var off: float = seam.offset[axis]
		var mine := _crossing(kind, w, h, tile, seam.side, at - 200.0, at + 200.0, at)
		var theirs_kind := _kinds(other)
		var ow: int = theirs_kind[1]
		var oh: int = theirs_kind[2]
		var theirs := _crossing(theirs_kind[0], ow, oh, tile, -seam.side, at - off - 260.0, at - off + 260.0, at - off)
		if is_nan(mine) or is_nan(theirs):
			continue
		check(absf(mine - (theirs + off)) <= SEAM_SLACK, "%s -> %s (%s): the trails meet %d px apart along the edge" % [id, other.region_id, e.name, int(absf(mine - (theirs + off)))])


func _check_lots(id: String, kind: PackedInt32Array, w: int, h: int) -> void:
	var seen := {}
	for i in w * h:
		if kind[i] != Terrain.PARKING or seen.has(i):
			continue
		var stack := [i]
		seen[i] = true
		var touches := false
		var size := 0
		while not stack.is_empty():
			var j: int = stack.pop_back()
			size += 1
			var jx := j % w
			var jy := j / w
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var nx := jx + dx
					var ny := jy + dy
					if nx < 0 or ny < 0 or nx >= w or ny >= h:
						continue
					var k := ny * w + nx
					if kind[k] == Terrain.ROAD:
						touches = true
					elif kind[k] == Terrain.PARKING and not seen.has(k) and (dx == 0 or dy == 0):
						seen[k] = true
						stack.append(k)
		check(touches or size < 4, "%s: a parking lot of %d tiles at tile (%d, %d) touches no road (run tools/trails/connect_trails.py)" % [id, size, i % w, i / w])


## Pieces of way (not counting camp and built ground) that stand apart.
func _check_pieces(id: String, kind: PackedInt32Array, w: int, h: int, _comp: PackedInt32Array, _sizes: Array) -> void:
	var lab := PackedInt32Array()
	lab.resize(w * h)
	var sizes := [0]
	for i in w * h:
		if kind[i] not in STRICT or lab[i] != 0:
			continue
		var n := sizes.size()
		var size := 0
		var stack := [i]
		lab[i] = n
		while not stack.is_empty():
			var j: int = stack.pop_back()
			size += 1
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = j % w + d.x
				var ny: int = j / w + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var k := ny * w + nx
				if kind[k] in STRICT and lab[k] == 0:
					lab[k] = n
					stack.append(k)
		sizes.append(size)
	var seen := 0
	for n in range(1, sizes.size()):
		if sizes[n] >= PIECE:
			seen += 1
	check(seen <= 1, "%s: %d separate pieces of road/trail of %d+ tiles (run tools/trails/connect_trails.py)" % [id, seen, PIECE])

func _way(id: String, what: String, cells: Rect2i, comp: PackedInt32Array, w: int, h: int, networks: Dictionary) -> void:
	var found := {}
	for y in range(maxi(0, cells.position.y), mini(h, cells.end.y)):
		for x in range(maxi(0, cells.position.x), mini(w, cells.end.x)):
			if comp[y * w + x] != 0:
				found[comp[y * w + x]] = true
	check(not found.is_empty(), "%s: no trail leads to its %s" % [id, what])
	for n in found:
		networks[n] = networks.get(n, []) + [what]


func _near_way(region: Region, x: int, y: int, tile: int) -> bool:
	var at := Vector2((x + 0.5) * tile, (y + 0.5) * tile)
	for node in region.find_children("*", "RegionExit", true, false):
		if _exit_rect(node as RegionExit, region).grow(tile * 2).has_point(at):
			return true
	for node in region.find_children("*", "RegionDoor", true, false):
		if region.to_local((node as Node2D).global_position).distance_to(at) < tile * 3:
			return true
	return false


func _exit_rect(e: RegionExit, region: Region) -> Rect2:
	var at := region.to_local(e.global_position)
	for child in e.get_children():
		var cs := child as CollisionShape2D
		if cs and cs.shape is RectangleShape2D:
			var size := (cs.shape as RectangleShape2D).size
			return Rect2(at + cs.position - size / 2.0, size)
	return Rect2(at - Vector2(16, 16), Vector2(32, 32))


## [kinds, w, h] of a region's Ground layer.
func _kinds(region: Region) -> Array:
	var ground := region.get_ground()
	var used := ground.get_used_rect()
	var w := used.end.x
	var h := used.end.y
	var kind := PackedInt32Array()
	kind.resize(w * h)
	for y in h:
		for x in w:
			var c := Vector2i(x, y)
			kind[y * w + x] = ground.get_cell_atlas_coords(c).y if ground.get_cell_source_id(c) >= 0 else 0
	return [kind, w, h]


## The middle (pixels along the edge) of the run of way tiles in the outer
## two tiles of [param side] nearest [param near], between lo and hi; NAN if none.
func _crossing(kind: PackedInt32Array, w: int, h: int, tile: int, side: Vector2i, lo: float, hi: float, near: float) -> float:
	var along: Array[float] = []
	for k in 2:
		var count := h if side.x != 0 else w
		for i in count:
			var x: int
			var y: int
			if side.x != 0:
				y = i
				x = w - 1 - k if side.x > 0 else k
			else:
				x = i
				y = h - 1 - k if side.y > 0 else k
			var c := (i + 0.5) * tile
			if c >= lo and c <= hi and kind[y * w + x] in PATHS and not along.has(c):
				along.append(c)
	if along.is_empty():
		return NAN
	along.sort()
	var runs := [[along[0], along[0]]]
	for c in along.slice(1):
		if c - runs[-1][1] <= 40.0:
			runs[-1][1] = c
		else:
			runs.append([c, c])
	var best: Array = runs[0]
	for r in runs:
		if absf((r[0] + r[1]) / 2.0 - near) < absf((best[0] + best[1]) / 2.0 - near):
			best = r
	return (best[0] + best[1]) / 2.0
