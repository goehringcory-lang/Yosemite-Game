class_name MapRoute
extends RefCounted
## The way to a destination drawn on the park map, the way an open-world
## game draws it: from where you stand, along the trails, roads and paths you
## would actually walk through each area (data/park/map_paths.json, baked by
## tools/map/bake_map_paths.tscn), over the trail doors, drives and shuttle
## rides between them (Tracker.route picks which), to the destination.
##
## plan() gives the line as longitude/latitude points with its length and a
## hiker's time, for the map's gold route, its distance tag and the "Route"
## line under a place's name. Areas missing from the baked file fall back to
## straight lines between area middles.

const DATA := "res://data/park/map_paths.json"
## A hiker's pace, as Tracker prices a walk over a seam.
const WALK_MINUTES_PER_KM := Tracker.WALK_MINUTES_PER_KM
## Same-area trips this short (meters) are drawn straight.
const STRAIGHT_UNDER := 250.0
## A path through the area is only followed if it's at most this many times
## the straight way (else the place is off the trails and you head across).
const MOST_DETOUR := 2.2
## Plans are remembered this long (ms), keyed by start and goal: the map asks
## once a redraw, and the HUD may ask every few frames.
const KEEP_MS := 1500

static var _areas: Dictionary = {}
static var _loaded := false
static var _plans: Dictionary = {}


## The way from [param here] (longitude/latitude, in [param region_id]) to
## [param goal] (in [param goal_region]; "" = the outdoor area nearest it):
## {points: PackedVector2Array of longitude/latitude, meters, minutes,
## steps (Tracker.route's ways)}, or {} when there's no way.
static func plan(region_id: String, here: Vector2, goal: Vector2, goal_region := "") -> Dictionary:
	if region_id == "" or here == Vector2.INF or goal == Vector2.INF:
		return {}
	if goal_region == "":
		goal_region = Tracker.nearest_region(goal)
	var key := "%s|%.5f,%.5f|%.5f,%.5f|%s" % [region_id, here.x, here.y, goal.x, goal.y, goal_region]
	var now := Time.get_ticks_msec()
	if _plans.has(key) and now - int(_plans[key][0]) < KEEP_MS:
		return _plans[key][1]
	var out := _plan(region_id, here, goal, goal_region)
	if _plans.size() > 32:
		_plans.clear()
	_plans[key] = [now, out]
	return out


## Forgets remembered plans (after the map data or the world changes).
static func forget() -> void:
	_plans.clear()


## "3.2 km · 1 h 20 min" for a plan.
static func summary(trip: Dictionary) -> String:
	if trip.is_empty():
		return ""
	return "%s · %s" % [Tracker.distance_text(float(trip.meters)), Tracker.time_text(int(trip.minutes))]


## True when [param region_id]'s inside ways were baked.
static func has_area(region_id: String) -> bool:
	_load()
	return _areas.has(region_id)


## Where the way out of (or into) [param region_id] toward [param key] is, as
## longitude/latitude: key is the area it leads to, "shuttle", "kiosk" or
## "middle". INF when not baked.
static func end_of(region_id: String, key: String) -> Vector2:
	_load()
	var ends: Dictionary = _areas.get(region_id, {}).get("ends", {})
	if not ends.has(key):
		return Vector2.INF
	return Vector2(ends[key][0], ends[key][1])


## The baked path inside [param region_id] from end [param a] to end [param
## b], or empty.
static func path(region_id: String, a: String, b: String) -> PackedVector2Array:
	_load()
	var paths: Dictionary = _areas.get(region_id, {}).get("paths", {})
	var flip := b < a
	var key := "%s>%s" % [b, a] if flip else "%s>%s" % [a, b]
	if not paths.has(key):
		return PackedVector2Array()
	var out := _points(paths[key])
	if flip:
		out.reverse()
	return out


static func _plan(region_id: String, here: Vector2, goal: Vector2, goal_region: String) -> Dictionary:
	if goal_region == region_id or goal_region == "":
		var inside := _across(region_id, here, goal)
		return _priced(inside, [], inside)
	var trip := Tracker.route(region_id, goal_region)
	if trip.is_empty():
		return {}
	var points := PackedVector2Array([here])
	# walked stretches (priced at a hiker's pace) and the rest (priced by
	# their own minutes)
	var walked_meters := 0.0
	var enter := ""
	var first := true
	for step: Dictionary in trip.steps:
		var from := str(step.from)
		var to := str(step.to)
		var mode := str(step.mode)
		var leave := _leave_key(from, to, mode)
		var inside := PackedVector2Array()
		if first:
			inside = _from_spot(from, here, leave)
		elif enter != "":
			inside = path(from, enter, leave)
		if inside.is_empty():
			var out_at := end_of(from, leave)
			inside = PackedVector2Array([points[-1], out_at if out_at != Vector2.INF else MapFog.region_lonlat(to)])
		walked_meters += _length(inside)
		_append(points, inside)
		first = false
		# over to the next area
		enter = _enter_key(to, from, mode)
		var arrive := end_of(to, enter)
		if arrive == Vector2.INF:
			arrive = MapFog.region_lonlat(to)
			enter = ""
		if arrive == Vector2.INF:
			continue
		var crossing := TripRoute.route_lonlats({"from": points[-1], "to": arrive, "from_region": from, "to_region": to,
				"on_foot": not mode in ["drive", "road"], "path": []})
		if mode == "walk":
			walked_meters += _length(crossing)
		_append(points, crossing)
	var last := PackedVector2Array()
	if enter != "":
		last = _to_spot(goal_region, enter, goal)
	if last.is_empty():
		last = PackedVector2Array([points[-1], goal])
	walked_meters += _length(last)
	_append(points, last)
	var minutes := walked_meters / 1000.0 * WALK_MINUTES_PER_KM
	for step: Dictionary in trip.steps:
		if str(step.mode) != "walk":
			minutes += Tracker.step_minutes(step)
	return {"points": points, "meters": _length(points), "minutes": maxi(1, roundi(minutes)), "steps": trip.steps}


static func _priced(points: PackedVector2Array, steps: Array, walked: PackedVector2Array) -> Dictionary:
	var meters := _length(points)
	return {"points": points, "meters": meters, "minutes": maxi(1, roundi(_length(walked) / 1000.0 * WALK_MINUTES_PER_KM)), "steps": steps}


## Which baked end a step leaves [param from] by.
static func _leave_key(from: String, to: String, mode: String) -> String:
	if mode == "shuttle" and end_of(from, "shuttle") != Vector2.INF:
		return "shuttle"
	if end_of(from, to) != Vector2.INF:
		return to
	if mode == "drive" and end_of(from, "kiosk") != Vector2.INF:
		return "kiosk"
	return "middle"


## Which baked end a step arrives in [param to] at.
static func _enter_key(to: String, from: String, mode: String) -> String:
	if mode == "shuttle" and end_of(to, "shuttle") != Vector2.INF:
		return "shuttle"
	if end_of(to, from) != Vector2.INF:
		return from
	if mode == "drive" and end_of(to, "kiosk") != Vector2.INF:
		return "kiosk"
	return "middle"


## From a spot in an area to its way out [param leave]: join the area's
## paths to that way out where they pass nearest the spot.
static func _from_spot(region_id: String, spot: Vector2, leave: String) -> PackedVector2Array:
	var exit := end_of(region_id, leave)
	if exit == Vector2.INF:
		return PackedVector2Array()
	var straight := _meters(spot, exit)
	if straight < STRAIGHT_UNDER:
		return PackedVector2Array([spot, exit])
	var best := PackedVector2Array()
	var best_cost := INF
	for key: String in _ends(region_id):
		if key == leave:
			continue
		var line := path(region_id, key, leave)
		if line.size() < 2:
			continue
		var near := _nearest_on(line, spot)
		var rest := PackedVector2Array([spot, near.point])
		rest.append_array(line.slice(int(near.index) + 1))
		var cost := _length(rest)
		if cost < best_cost:
			best_cost = cost
			best = rest
	if best.is_empty() or best_cost > straight * MOST_DETOUR:
		return PackedVector2Array([spot, exit])
	return best


## From an area's way in [param enter] to a spot in it: follow its paths
## from that way in to where they pass nearest the spot.
static func _to_spot(region_id: String, enter: String, spot: Vector2) -> PackedVector2Array:
	var start := end_of(region_id, enter)
	if start == Vector2.INF:
		return PackedVector2Array()
	var straight := _meters(start, spot)
	if straight < STRAIGHT_UNDER:
		return PackedVector2Array([start, spot])
	var best := PackedVector2Array()
	var best_cost := INF
	for key: String in _ends(region_id):
		if key == enter:
			continue
		var line := path(region_id, enter, key)
		if line.size() < 2:
			continue
		var near := _nearest_on(line, spot)
		var way := line.slice(0, int(near.index) + 1)
		way.append(near.point)
		way.append(spot)
		var cost := _length(way)
		if cost < best_cost:
			best_cost = cost
			best = way
	if best.is_empty() or best_cost > straight * MOST_DETOUR:
		return PackedVector2Array([start, spot])
	return best


## Across one area from spot to spot: along whichever of its paths passes
## near both, or straight.
static func _across(region_id: String, a: Vector2, b: Vector2) -> PackedVector2Array:
	var straight := _meters(a, b)
	var direct := PackedVector2Array([a, b])
	if straight < STRAIGHT_UNDER or not has_area(region_id):
		return direct
	var best := direct
	var best_cost := straight * MOST_DETOUR
	for key: String in _area_paths(region_id):
		var line := _points(_area_paths(region_id)[key])
		var na := _nearest_on(line, a)
		var nb := _nearest_on(line, b)
		var way := PackedVector2Array([a, na.point])
		if int(na.index) < int(nb.index):
			way.append_array(line.slice(int(na.index) + 1, int(nb.index) + 1))
		elif int(na.index) > int(nb.index):
			var back := line.slice(int(nb.index) + 1, int(na.index) + 1)
			back.reverse()
			way.append_array(back)
		way.append(nb.point)
		way.append(b)
		var cost := _length(way)
		# the line must actually go somewhere along the path
		if cost < best_cost and float(na.off) + float(nb.off) < straight * 0.6:
			best_cost = cost
			best = way
	return best


## The point on [param line] nearest [param spot]: {point, index (of the
## segment's first point), off (meters away)}.
static func _nearest_on(line: PackedVector2Array, spot: Vector2) -> Dictionary:
	var best := {"point": line[0], "index": 0, "off": INF}
	var lat := cos(deg_to_rad(spot.y))
	for i in line.size() - 1:
		# in a flat frame scaled for longitude, so "nearest" is in meters
		var a := Vector2(line[i].x * lat, line[i].y)
		var b := Vector2(line[i + 1].x * lat, line[i + 1].y)
		var p := Vector2(spot.x * lat, spot.y)
		var ab := b - a
		var t := 0.0 if ab.length_squared() < 1e-14 else clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var q := a + ab * t
		var off := Wayfinding.meters_between(Vector2(q.x / lat, q.y), spot).length()
		if off < float(best.off):
			best = {"point": Vector2(q.x / lat, q.y), "index": i, "off": off}
	return best


static func _append(points: PackedVector2Array, more: PackedVector2Array) -> void:
	for p in more:
		if points.is_empty() or _meters(points[-1], p) > 1.0:
			points.append(p)


static func _length(points: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, points.size()):
		total += _meters(points[i - 1], points[i])
	return total


static func _meters(a: Vector2, b: Vector2) -> float:
	return Wayfinding.meters_between(a, b).length()


static func _points(pairs: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for pair: Array in pairs:
		out.append(Vector2(pair[0], pair[1]))
	return out


static func _ends(region_id: String) -> Array:
	_load()
	return (_areas.get(region_id, {}).get("ends", {}) as Dictionary).keys()


static func _area_paths(region_id: String) -> Dictionary:
	_load()
	return _areas.get(region_id, {}).get("paths", {})


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(DATA):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if data is Dictionary:
		_areas = data.get("areas", {})
