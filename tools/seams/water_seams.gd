extends Node
## Lists where rivers, creeks and lakes don't line up across area edges: for
## every pair of outdoor areas laid out side by side in the game (walking
## seams through an exit, and ValleyAtlas areas beside each other), compares
## the water in the two maps' Ground tiles along the strip where they overlap.
## Prints one line per pair with water at the edge, worst first, with the
## stretches that are water on one map and dry on the other.
## Run headless: godot --headless --path . res://tools/seams/water_seams.tscn
## WATER_ONLY=four_mile_trailhead,bridalveil_fall limits it to pairs
## touching those areas. WATER_JSON=path also writes the results as JSON.

const Terrain := preload("res://scripts/world/terrain.gd")
const WATER := [Terrain.RIVER, Terrain.LAKE, Terrain.CREEK, Terrain.FALLS]
## How far inside the first map's edge to sample (px): inside the overlap.
const DEPTH := [8.0, 24.0, 40.0, 56.0]
const STEP := 8.0

var _regions := {}


func _region(id: String) -> Region:
	if not _regions.has(id):
		var path := "res://scenes/regions/%s.tscn" % id
		_regions[id] = load(path).instantiate() if ResourceLoader.exists(path) else null
		if _regions[id]:
			_regions[id].process_mode = Node.PROCESS_MODE_DISABLED
			add_child(_regions[id])
			print("loaded ", id)
	return _regions[id]


static func water_at(r: Region, pos: Vector2) -> int:
	var ground := r.find_child("Ground", true, false) as TileMapLayer
	if ground == null:
		return -1
	var cell := ground.local_to_map(ground.to_local(r.to_global(pos)))
	if ground.get_cell_source_id(cell) != ForageSpawner.SOURCE_TERRAIN:
		return 0
	return 1 if ground.get_cell_atlas_coords(cell).y in WATER else 0


func _ready() -> void:
	var only := OS.get_environment("WATER_ONLY").split(",", false)
	var ids: Array[String] = []
	for f in DirAccess.get_files_at("res://scenes/regions/"):
		if f.ends_with(".tscn"):
			ids.append(f.get_basename())
	ids.sort()
	var pairs := {}
	var results: Array = []
	for id in ids:
		var r := _region(id)
		if r == null or r.indoors:
			continue
		var seams: Array = []
		for exit in Seam.candidates(r):
			var n := _region(exit.target_region)
			if n == null:
				continue
			var s := Seam.make(r, exit, n)
			if s:
				seams.append(s)
		if ValleyAtlas.has(id):
			for other: String in ValleyAtlas.ids():
				if other != id:
					var n := _region(other)
					var s := Seam.beside(r, n) if n else null
					if s:
						seams.append(s)
		for s: Seam in seams:
			var key := "%s|%s" % ([id, s.neighbor.region_id] if id < s.neighbor.region_id else [s.neighbor.region_id, id])
			if pairs.has(key) or (not only.is_empty() and not id in only and not s.neighbor.region_id in only):
				continue
			pairs[key] = true
			var res := _compare(r, s)
			if res.water > 0:
				results.append(res)
	results.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.bad > b.bad)
	for res: Dictionary in results:
		print("%-44s %-5s water %4d px  mismatch %4d px  %s" % [res.pair, res.side, res.water, res.bad, res.runs])
	if OS.get_environment("WATER_JSON") != "":
		var f := FileAccess.open(OS.get_environment("WATER_JSON"), FileAccess.WRITE)
		f.store_string(JSON.stringify(results, "\t"))
	get_tree().quit()


## Water along the shared edge of [param r] and the seam's neighbor.
func _compare(r: Region, s: Seam) -> Dictionary:
	var bounds := r.get_bounds()
	var axis := 1 if s.side.x != 0 else 0
	var nb := s.neighbor_bounds()
	var lo := maxf(bounds.position[axis], nb.position[axis])
	var hi := minf(bounds.end[axis], nb.end[axis])
	var edge := s.point
	var water := 0
	var bad := 0
	var runs: Array = []
	var run_start := -1.0
	var t := lo
	while t < hi:
		var mine := 0
		var theirs := 0
		for d: float in DEPTH:
			var p := edge - Vector2(s.side) * d
			p[axis] = t
			mine = maxi(mine, water_at(r, p))
			theirs = maxi(theirs, water_at(s.neighbor, p - s.offset))
		if mine or theirs:
			water += int(STEP)
		var off := mine != theirs
		if off:
			bad += int(STEP)
			if run_start < 0:
				run_start = t
		if (not off or t + STEP >= hi) and run_start >= 0:
			runs.append([int(run_start), int(t), "mine" if mine and not off else ""])
			run_start = -1.0
		t += STEP
	var label := {Vector2i.LEFT: "west", Vector2i.RIGHT: "east", Vector2i.UP: "north", Vector2i.DOWN: "south"}
	return {"pair": "%s > %s" % [r.region_id, s.neighbor.region_id], "side": label.get(s.side, "?"),
		"water": water, "bad": bad, "runs": runs.map(func(x: Array) -> String: return "%d-%d" % [x[0], x[1]]),
		"region": r.region_id, "neighbor": s.neighbor.region_id, "axis": axis, "edge": [s.point.x, s.point.y],
		"offset": [s.offset.x, s.offset.y]}
