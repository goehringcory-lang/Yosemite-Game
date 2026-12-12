extends Node
## The wilderness sections (tools/hubs/build_wilderness.gd): areas walked end
## to end in place of a timed trail door, with country off the trail to roam.
## For each section:
## - it's a high-country, backcountry area with walk_minutes (the clock
##   moves on as you walk it), its ends walking exits on the map's edges
##   (seams), and each neighbor's exit leading back into it;
## - the trail runs end to end: you can walk from one end to the other
##   without leaving it;
## - most of the map is open ground you can roam, not just the trail;
## - its off-trail spots ("wild_" markers: tarns, a summit shoulder, a lake
##   in its own basin) can be reached on foot, well away from the trail;
## - it has water to drink and fish, and a camp to sleep at.
## Run: godot --headless --path . res://tests/wilderness_test.tscn
## Exit code is the number of failed checks.

const FindWalk := preload("res://scripts/story/find_walk.gd")

## Each section: its ends ([exit name, neighbor, the neighbor's exit back]),
## a trail post at one end in place of a seam ("door", optional), and how
## many off-trail spots it has at least.
const SECTIONS := {
	"upper_long_meadow": {
		"ends": [["ToCathedralLakes", "cathedral_lakes", "JMTSouth"], ["ToSunriseCamp", "sunrise_camp", "JMTNorth"]],
		"wild": 4,
	},
	"echo_creek": {
		"ends": [["ToSunriseCamp", "sunrise_camp", "MercedLakeTrail"], ["ToMercedLake", "merced_lake", "MercedRiverTrail"]],
		"wild": 6,
	},
	"mcgee_lake": {
		"ends": [["ToGlenAulin", "glen_aulin", "MayLakeTrail"], ["ToMayLake", "may_lake", "GlenAulinTrail"]],
		"wild": 6,
	},
	"merced_river": {
		"ends": [["ToEchoValley", "echo_creek", "MercedRiverTrail"]],
		"door": "LittleYosemiteTrail",
		"wild": 5,
	},
	"sunrise_lakes": {
		"ends": [["ToCloudsRest", "clouds_rest", "SunriseLakesTrail"], ["ToSunriseCamp", "sunrise_camp", "SunriseLakesTrail"]],
		"wild": 5,
	},
	"fletcher_creek": {
		"ends": [["ToVogelsang", "vogelsang", "MercedLakeTrail"], ["ToMercedLake", "merced_lake", "FletcherCreekTrail"]],
		"wild": 4,
	},
}
## How far from the trail's ground a hiker may step and still be on it.
const TRAIL_REACH := 48.0
## How near the far end the trail must come.
const END_REACH := 64.0
## How far off the trail an off-trail spot must be (px).
const OFF_TRAIL := 192.0
## The share of the map's ground (not counting the walls) that's open to walk.
const OPEN_SHARE := 0.45

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	for id: String in SECTIONS:
		await _section(id, SECTIONS[id])
	get_tree().quit(failures)


func _section(id: String, spec: Dictionary) -> void:
	var path := "res://scenes/regions/%s.tscn" % id
	check(ResourceLoader.exists(path), "%s is built" % id)
	if not ResourceLoader.exists(path):
		return
	var region: Region = (load(path) as PackedScene).instantiate()
	add_child(region)
	StoryContent.attach(region)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(region.region_id == id and region.walk_minutes > 0, "%s: the clock moves on as you walk it (%d min)" % [id, region.walk_minutes])
	check(HighCountry.is_high(id) or Climate.elevation(id) < 8000, "%s: high country has the high country's air" % id)
	check(Backcountry.is_backcountry(id), "%s: a night out here is a night in the wilderness" % id)
	var bounds := region.get_bounds()
	var ends: Array[Vector2] = []
	for e: Array in spec.ends:
		var exit := region.get_node_or_null("Exits/" + str(e[0])) as RegionExit
		check(exit != null and exit.target_region == e[1] and exit.minutes == 0, "%s: %s walks on into %s" % [id, e[0], e[1]])
		if exit == null:
			continue
		var p := exit.position
		var on_edge := absf(p.x - bounds.position.x) < 48.0 or absf(p.x - bounds.end.x) < 48.0 \
				or absf(p.y - bounds.position.y) < 48.0 or absf(p.y - bounds.end.y) < 48.0
		check(on_edge, "%s: %s is on the map's edge (a seam)" % [id, e[0]])
		var back := _neighbor_exit(str(e[1]), str(e[2]))
		check(back != null and back.target_region == id and back.minutes == 0, "%s: %s's %s leads back into it" % [id, e[1], e[2]])
		if back != null:
			check(region.get_spawn(back.target_spawn) != null, "%s: ...arriving at its %s spot" % [id, back.target_spawn])
		ends.append(p)
	if spec.has("door"):
		var door := region.get_node_or_null("Entities/" + str(spec.door)) as Node2D
		check(door != null, "%s: its %s trail post goes on" % [id, spec.door])
		if door != null:
			ends.push_front(door.position)
	var grid := WalkGrid.finer(region, 8, Vector2(20, 12))
	if ends.size() >= 2:
		var a := grid.nearest_open(ends[0])
		var b := grid.nearest_open(ends[1])
		check(not grid.route(a, b).is_empty(), "%s: you can walk from one end to the other" % id)
		var gap := _trail_gap(region, grid, a, b)
		check(gap <= END_REACH, "%s: ...on the trail all the way (it stops %d px short)" % [id, gap])
	# Roaming room: most of the ground inside the walls is open.
	var open := 0
	var counted := 0
	var step := 32.0
	var y := bounds.position.y + step / 2.0
	while y < bounds.end.y:
		var x := bounds.position.x + step / 2.0
		while x < bounds.end.x:
			counted += 1
			if grid.is_open(Vector2(x, y)):
				open += 1
			x += step
		y += step
	var share := open / float(maxi(counted, 1))
	check(share >= OPEN_SHARE, "%s: %d%% of the map is open ground to roam" % [id, roundi(share * 100.0)])
	# The off-trail spots.
	var ground := region.get_ground()
	var wild := 0
	var start := grid.nearest_open(ends[0]) if not ends.is_empty() else Vector2.INF
	for m: Node in region.get_node("Markers").get_children():
		if not m.name.begins_with("wild_"):
			continue
		wild += 1
		var at := grid.nearest_open((m as Node2D).position)
		check(at != Vector2.INF and start != Vector2.INF and not grid.route(start, at).is_empty(), "%s: %s can be reached on foot" % [id, m.name])
		check(not Backpacking.near_type(ground, region.to_global((m as Node2D).position), FindWalk.PATHS, OFF_TRAIL * 0.5)
				or m.name.ends_with("_view"), "%s: %s is off the trail" % [id, m.name])
	check(wild >= int(spec.wild), "%s: %d off-trail spots to find (at least %d)" % [id, wild, int(spec.wild)])
	var lakes := 0
	var camps := 0
	for child in region.entities.get_children():
		if child is FishingWater:
			lakes += 1
		if child is BackcountryCamp:
			camps += 1
	check(lakes >= 1, "%s: there's water to fish" % id)
	check(camps >= 1, "%s: there's a backcountry camp to sleep at" % id)
	remove_child(region)
	region.free()


func _neighbor_exit(region_id: String, exit_name: String) -> RegionExit:
	var scene: Node = (load("res://scenes/regions/%s.tscn" % region_id) as PackedScene).instantiate()
	var exit := scene.get_node_or_null("Exits/" + exit_name) as RegionExit
	var copy: RegionExit = null
	if exit:
		copy = RegionExit.new()
		copy.target_region = exit.target_region
		copy.target_spawn = exit.target_spawn
		copy.minutes = exit.minutes
	scene.free()
	return copy


## How far short of [param b] you have to leave the trail, walking from
## [param a] within TRAIL_REACH of the trail's ground: 0 if it goes all the way.
func _trail_gap(region: Region, grid: WalkGrid, a: Vector2, b: Vector2) -> float:
	const STEP := 8.0
	var ground := region.get_ground()
	var start := Vector2i((a / STEP).round())
	var seen := {}
	var queue: Array[Vector2i] = []
	for dy in range(-8, 9):
		for dx in range(-8, 9):
			var c := start + Vector2i(dx, dy)
			if grid.is_open(Vector2(c) * STEP):
				seen[c] = true
				queue.append(c)
	var best := INF
	var i := 0
	while i < queue.size():
		var c: Vector2i = queue[i]
		i += 1
		best = minf(best, (Vector2(c) * STEP).distance_to(b))
		for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + n
			if seen.has(q):
				continue
			var p := Vector2(q) * STEP
			if not grid.is_open(p) or not Backpacking.near_type(ground, region.to_global(p), FindWalk.PATHS, TRAIL_REACH):
				continue
			seen[q] = true
			queue.append(q)
	return best
