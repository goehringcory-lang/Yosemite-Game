class_name BikePaths
extends RefCounted
## The Valley's paved bike paths: where each runs (data/park/bike_paths.json,
## laid out by tools/bikes/lay_bike_paths.py). The ground is painted from the
## same lines, so a bike keeps to the asphalt you see and not to whole tiles.
##
##   BikePaths.at("curry_village", spot)         # the path there, or {}
##   BikePaths.owns("curry_village", cell)       # is that tile a bike path's?
##   BikePaths.lane("curry_village", spot, dir, 60.0, 50.0) # which way to steer

const PATH := "res://data/park/bike_paths.json"
const TILE := 32.0
## How far beyond the asphalt a spot still belongs to a path, for lane().
const BESIDE := 10.0
## How far right of a path's middle to ride: single file, on your own side.
const KEEP_RIGHT := 10.0

## How far the asphalt reaches either side of a path's line, in pixels.
static var half := 22.0
## Area id -> {"paths", "from" and "to" (each piece of line), "of" (the path
## it's part of), "near" (tile -> the pieces that pass by it), "owned" (tile
## -> true)}.
static var _areas: Dictionary = {}


## True if there's a bike path in area [param area_id].
static func has(area_id: String) -> bool:
	return not _area(area_id).is_empty()


## The path under [param spot] (in the area's own pixels), or no more than
## [param beside] pixels (up to BESIDE) from it: its entry in the file ("id",
## "name", "own_only" if it's closed to the Bike Share), or {}.
static func at(area_id: String, spot: Vector2, beside := 0.0) -> Dictionary:
	var area := _area(area_id)
	if area.is_empty():
		return {}
	var from: PackedVector2Array = area.from
	var to: PackedVector2Array = area.to
	var reach := half + beside
	for i: int in area.near.get(_cell(spot), []):
		if Geometry2D.get_closest_point_to_segment(spot, from[i], to[i]).distance_squared_to(spot) <= reach * reach:
			return area.paths[area.of[i]]
	return {}


## True if [param cell] was paved for a bike path (and isn't a plaza's).
static func owns(area_id: String, cell: Vector2i) -> bool:
	var area := _area(area_id)
	return not area.is_empty() and area.owned.has(cell)


## The spot on a path's line nearest [param spot], no more than
## [param reach] pixels off, or Vector2.INF.
static func nearest(area_id: String, spot: Vector2, reach: float) -> Vector2:
	var area := _area(area_id)
	var best := Vector2.INF
	if area.is_empty():
		return best
	for i in area.from.size():
		var p := Geometry2D.get_closest_point_to_segment(spot, area.from[i], area.to[i])
		if p.distance_to(spot) <= reach:
			reach = p.distance_to(spot)
			best = p
	return best


## The way to steer from [param spot] to ride along a path there, on the
## right of it, toward a point [param ahead] pixels on: of the paths and the
## ways along them, the one nearest to going [param want], if that is within
## [param most] degrees. Vector2.ZERO if there is none.
static func lane(area_id: String, spot: Vector2, want: Vector2, ahead: float, most: float) -> Vector2:
	var area := _area(area_id)
	var best := Vector2.ZERO
	if area.is_empty():
		return best
	var fit := cos(deg_to_rad(most))
	var reach := half + BESIDE
	for i: int in area.near.get(_cell(spot), []):
		var on := Geometry2D.get_closest_point_to_segment(spot, area.from[i], area.to[i])
		if on.distance_squared_to(spot) > reach * reach:
			continue
		for way: int in [1, -1]:
			var to := _lane_point(area, i, on, way, ahead) - spot
			var fits := to.normalized().dot(want)
			if fits > fit:
				fit = fits
				best = to.normalized()
	return best


## The spot [param ahead] pixels along the path from [param on] (on piece
## [param i]), going its way (1) or back along it (-1), on the right of it.
## Past the path's end it runs straight on.
static func _lane_point(area: Dictionary, i: int, on: Vector2, way: int, ahead: float) -> Vector2:
	var at := on
	while true:
		var end: Vector2 = area.to[i] if way > 0 else area.from[i]
		var along: Vector2 = (area.to[i] - area.from[i]).normalized() * way
		var left := at.distance_to(end)
		var next := i + way
		if left >= ahead or next < 0 or next >= area.of.size() or area.of[next] != area.of[i]:
			# (turned a quarter round clockwise as you see it: your right)
			return at + along * ahead + Vector2(-along.y, along.x) * KEEP_RIGHT
		ahead -= left
		at = end
		i = next
	return at


static func _cell(spot: Vector2) -> Vector2i:
	return Vector2i((spot / TILE).floor())


static func _area(area_id: String) -> Dictionary:
	if _areas.is_empty():
		_load()
	return _areas.get(area_id, {})


static func _load() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not data is Dictionary:
		push_error("BikePaths: can't read " + PATH)
		_areas = {"": {}}
		return
	half = float(data.half)
	for id: String in data.areas:
		var entry: Dictionary = data.areas[id]
		var area := {"paths": entry.paths, "from": PackedVector2Array(), "to": PackedVector2Array(),
			"of": PackedInt32Array(), "near": {}, "owned": {}}
		for n in entry.paths.size():
			var line: Array = entry.paths[n].line
			for i in line.size() - 1:
				_add_piece(area, n, Vector2(line[i][0], line[i][1]), Vector2(line[i + 1][0], line[i + 1][1]))
		for run: Array in entry.get("tiles", []):
			for x in range(int(run[1]), int(run[2]) + 1):
				area.owned[Vector2i(x, int(run[0]))] = true
		_areas[id] = area


static func _add_piece(area: Dictionary, path: int, a: Vector2, b: Vector2) -> void:
	var i: int = area.from.size()
	area.from.append(a)
	area.to.append(b)
	area.of.append(path)
	var box := Rect2(a, Vector2.ZERO).expand(b).grow(half + BESIDE)
	var first := _cell(box.position)
	var last := _cell(box.end)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var near: PackedInt32Array = area.near.get(Vector2i(x, y), PackedInt32Array())
			near.append(i)
			area.near[Vector2i(x, y)] = near
