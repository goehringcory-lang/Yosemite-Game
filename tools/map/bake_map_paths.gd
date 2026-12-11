extends Node
## Writes res://data/park/map_paths.json: inside every outdoor area, the way
## you'd actually walk between its ways out (exits, trail doors, building
## doors, road and shuttle stops) and its middle, following its trails, roads
## and paths where it has them, as longitude/latitude polylines. The park
## map's route line (MapRoute) strings these together, so a route bends along
## the trails you'll walk instead of cutting straight from area to area.
##
##   godot --headless --path . res://tools/map/bake_map_paths.tscn [-- region ids]
##
## Run it again after an area's exits or trails change (tests/map_route_test
## fails when an outdoor area's ways out are missing from the file).

const DATA := "res://data/park/map_paths.json"
## Steps over a trail, road or path are this cheap; other open ground costs
## OPEN, ground the player can't stand on (cliff, water, a blocker) SOLID,
## so a path never needs to fail but goes round what it can.
const WAY := 1.0
const OPEN := 3.5
const SOLID := 40.0
## Kept bends of the simplified line are at most this far (tiles) off it.
const SIMPLIFY := 0.9
const PATH_KINDS := [16, 17, 18, 19, 20, 21, 25] # ROAD PARKING BRIDGE TRAIL PAVED CAMP BUILT
const SOLID_KINDS := [8, 9, 10, 11, 12, 14] # CLIFF TALUS SCREE RIVER LAKE FALLS


func _ready() -> void:
	var only := Array(OS.get_cmdline_user_args())
	var out := {}
	if FileAccess.file_exists(DATA) and not only.is_empty():
		out = (JSON.parse_string(FileAccess.get_file_as_string(DATA)) as Dictionary).get("areas", {})
	var ids := PackedStringArray()
	for file in DirAccess.get_files_at("res://scenes/regions/"):
		if file.ends_with(".tscn"):
			ids.append(file.get_basename())
	ids.sort()
	var started := Time.get_ticks_msec()
	for id in ids:
		if not only.is_empty() and id not in only:
			continue
		var area := await bake(self, id)
		if area.is_empty():
			out.erase(id)
			continue
		out[id] = area
		print("%s: %d ends, %d paths" % [id, area.ends.size(), area.paths.size()])
	var keys := out.keys()
	keys.sort()
	var sorted := {}
	for key in keys:
		sorted[key] = out[key]
	var file := FileAccess.open(DATA, FileAccess.WRITE)
	file.store_string(JSON.stringify({
		"_note": "Written by tools/map/bake_map_paths.tscn. Run it again after an area's exits or trails change.",
		"areas": sorted,
	}) + "\n")
	file.close()
	print("%d areas in %.1f s" % [sorted.size(), (Time.get_ticks_msec() - started) / 1000.0])
	get_tree().quit()


## One area's ends {key: [lon, lat]} and paths {"a>b": [[lon, lat], ...]}
## (a < b; read backward for b to a), or {} for an indoor area or one with
## no ground.
static func bake(host: Node, id: String) -> Dictionary:
	var region: Region = (load("res://scenes/regions/%s.tscn" % id) as PackedScene).instantiate()
	host.add_child(region)
	StoryContent.attach(region)
	await host.get_tree().process_frame
	var ground := region.get_ground()
	if region.indoors or ground == null:
		region.free()
		return {}
	var tile := ground.tile_set.tile_size.x
	var used := ground.get_used_rect()
	var size := used.end
	var blocker := region.get_node_or_null("Blocker") as TileMapLayer
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, size)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for y in size.y:
		for x in size.x:
			var cell := Vector2i(x, y)
			var kind := ground.get_cell_atlas_coords(cell).y if ground.get_cell_source_id(cell) >= 0 else -1
			var weight := OPEN
			if kind in PATH_KINDS:
				weight = WAY
			if kind < 0 or kind in SOLID_KINDS or (blocker and blocker.get_cell_source_id(cell) >= 0):
				weight = SOLID
			grid.set_point_weight_scale(cell, weight)
	# the ends: every way out, by the area it leads to, and the middle
	var ends := {}
	for node in region.find_children("*", "RegionExit", true, false):
		var exit := node as RegionExit
		for to in [exit.target_region, exit.stop_region]:
			if to != "" and not ends.has(to):
				ends[to] = region.to_local(exit.global_position)
	for node in region.find_children("*", "RegionDoor", true, false):
		var door := node as RegionDoor
		if door.target_region != "" and not ends.has(door.target_region):
			ends[door.target_region] = region.to_local(door.global_position)
	for node in region.find_children("*", "ShuttleStop", true, false):
		var key := "shuttle"
		if not ends.has(key):
			ends[key] = region.to_local((node as Node2D).global_position)
	for node in region.find_children("*", "TravelPoint", true, false):
		if not ends.has("kiosk"):
			ends["kiosk"] = region.to_local((node as Node2D).global_position)
	ends["middle"] = region.get_bounds().get_center()
	var cells := {}
	for key: String in ends:
		var at: Vector2 = ends[key]
		cells[key] = Vector2i((at / tile).floor()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
	var keys := ends.keys()
	keys.sort()
	var paths := {}
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			var a: String = keys[i]
			var b: String = keys[j]
			var line := grid.get_id_path(cells[a], cells[b])
			if line.is_empty():
				continue
			var points := PackedVector2Array()
			points.append(ends[a])
			for cell in _simplified(line):
				points.append((Vector2(cell) + Vector2(0.5, 0.5)) * tile)
			points.append(ends[b])
			paths["%s>%s" % [a, b]] = _lonlats(region, points)
	var end_lonlats := {}
	for key: String in keys:
		end_lonlats[key] = _lonlat(region, ends[key])
	region.free()
	return {"ends": end_lonlats, "paths": paths}


static func _lonlat(region: Region, at: Vector2) -> Array:
	var p := Wayfinding.lonlat_of(region, at)
	return [snappedf(p.x, 0.00001), snappedf(p.y, 0.00001)]


static func _lonlats(region: Region, points: PackedVector2Array) -> Array:
	var out: Array = []
	for p in points:
		var lonlat := _lonlat(region, p)
		if out.is_empty() or out[-1] != lonlat:
			out.append(lonlat)
	return out


## Ramer-Douglas-Peucker on the cells of a path, the ends kept.
static func _simplified(line: Array[Vector2i]) -> Array[Vector2i]:
	if line.size() < 3:
		return line
	var keep := PackedByteArray()
	keep.resize(line.size())
	keep[0] = 1
	keep[line.size() - 1] = 1
	var stack: Array[Vector2i] = [Vector2i(0, line.size() - 1)]
	while not stack.is_empty():
		var span: Vector2i = stack.pop_back()
		var a := Vector2(line[span.x])
		var b := Vector2(line[span.y])
		var far := -1.0
		var far_at := -1
		for k in range(span.x + 1, span.y):
			var d := _off_line(Vector2(line[k]), a, b)
			if d > far:
				far = d
				far_at = k
		if far > SIMPLIFY:
			keep[far_at] = 1
			stack.append(Vector2i(span.x, far_at))
			stack.append(Vector2i(far_at, span.y))
	var out: Array[Vector2i] = []
	for k in line.size():
		if keep[k]:
			out.append(line[k])
	return out


static func _off_line(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	if ab.length_squared() < 0.0001:
		return p.distance_to(a)
	return absf(ab.cross(p - a)) / ab.length()
