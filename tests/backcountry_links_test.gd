extends Node
## Walks every way between the backcountry areas (the High Sierra Camps, the
## wilderness sections between them, Lyell Canyon and Donohue Pass, Clouds
## Rest, Little Yosemite Valley, Tenaya Canyon, the Grand Canyon of the
## Tuolumne and Pate Valley), both ways, on the ground rather than on the
## graph (trail_network_test checks the graph against the real trails):
##   - every exit and trail post leads to an area and a spot that are there,
##   - the spot you arrive at is open ground, not inside a rock or a tree,
##   - from where you arrive you can walk to every other way out of that area
##     (no area split in two, no dead end you walk into and can't leave),
##   - the area you arrive in has a way back, and you arrive beside it (not
##     on the far side of the map from the trail you came by),
##   - a way out on a map edge that takes no clock time lines up with a spot
##     on the facing edge of the next area, so it is walked over as a seam.
## Crow's Camp is a secret on purpose: it is checked like the rest, but has
## no trail (see eggs_test).
## Environment: LINKS_REGIONS comma-separated region ids (default: AREAS).
## Run: godot --headless --path . res://tests/backcountry_links_test.tscn
## Exit code is the number of failed checks.

const AREAS := [
	"tuolumne_meadows", "glen_aulin", "mcgee_lake", "may_lake",
	"grand_canyon_tuolumne", "pate_valley", "cathedral_lakes", "upper_long_meadow",
	"sunrise_lakes", "sunrise_camp", "echo_creek", "merced_lake", "merced_river", "fletcher_creek",
	"vogelsang", "lyell_canyon", "donohue_pass", "clouds_rest",
	"little_yosemite_valley", "half_dome", "illilouette", "tenaya_canyon",
	"crows_camp", "mirror_lake", "snow_creek", "tenaya_lake", "white_wolf",
	"happy_isles",
]
## Areas whose own links are another thread's (the Valley floor, the Tioga
## Road): only their ways into the AREAS above are checked, and the spots
## they're arrived at from those.
const EDGE_AREAS := ["tuolumne_meadows", "tenaya_lake", "white_wolf", "happy_isles", "mirror_lake"]

## No trail on purpose (Crow's Camp is found off trail).
const NO_TRAIL := ["crows_camp"]

## How far from the spot you arrive at the way back may be (px). A trail
## post's spot stands a step off it; a seam's spot is on the same edge.
const BACK_NEAR := 360.0
const STEP := 8.0
const Terrain = preload("res://scripts/world/terrain.gd")
const TrailPaths = preload("res://tests/trail_paths_test.gd")
## Ground you walk along a trail on.
const ON_TRAIL := [Terrain.ROAD, Terrain.PARKING, Terrain.BRIDGE, Terrain.TRAIL, Terrain.PAVED, Terrain.CAMP, Terrain.BUILT]

## Known and meant: "area>WayName" -> why.
const OK := {
}

var failures := 0
var body := Rect2()
var reach := 0.0
var reach_size := Vector2()
## region id -> {bounds, spawns: {name: Vector2}, ways: [{name, kind, to,
## spawn, minutes, at: Vector2, rect: Rect2, edge: Vector2i}], blocked:
## {spawn: true}, reach: {spawn: {way name: true}}}
var info := {}


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	Park.open_world = true
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 14
	_read_player()
	var ids: Array = AREAS.duplicate()
	if OS.get_environment("LINKS_REGIONS") != "":
		ids = Array(OS.get_environment("LINKS_REGIONS").split(","))
	# Every area any of them leads to is read too, for its spots and its way back.
	var todo: Array = ids.duplicate()
	var seen := {}
	while not todo.is_empty():
		var id: String = todo.pop_front()
		if seen.has(id):
			continue
		seen[id] = true
		var data := await _read(id)
		if data.is_empty():
			continue
		info[id] = data
		if id in ids and not id in EDGE_AREAS:
			for way: Dictionary in data.ways:
				if way.to != "" and not seen.has(way.to):
					todo.append(way.to)
	for id: String in ids:
		if info.has(id):
			_check_area(id)
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _check_area(id: String) -> void:
	var here: Dictionary = info[id]
	if not id in EDGE_AREAS and not id in NO_TRAIL:
		var groups: Array = here.get("trail_groups", [])
		check(groups.size() <= 1, "%s: its trails join every way out by trail, with nothing standing across them%s" % [id,
				"" if groups.size() <= 1 else " (apart: " + " | ".join(groups.map(func(g: Array) -> String: return ", ".join(g))) + ")"])
	for way: Dictionary in here.ways:
		# a way within the area (Half Dome's cables) isn't a link
		if way.to == "" or way.to == id:
			continue
		if id in EDGE_AREAS and not (way.to in AREAS and not way.to in EDGE_AREAS):
			continue
		var key := "%s>%s" % [id, way.name]
		if OK.has(key):
			print("SKIP  %s (%s)" % [key, OK[key]])
			continue
		var what := "%s %s (%s) to %s:%s" % [id, way.name, way.kind, way.to, way.spawn]
		var there: Dictionary = info.get(way.to, {})
		check(not there.is_empty(), "%s: the area is there" % what)
		if there.is_empty():
			continue
		var spawn: String = way.spawn
		check(spawn != "" and there.spawns.has(spawn), "%s: the spot is there" % what)
		if not there.spawns.has(spawn):
			continue
		var at: Vector2 = there.spawns[spawn]
		check(not there.blocked.has(spawn), "%s: you arrive on open ground at %s" % [what, at.round()])
		# Every way out of where you arrive can be walked to.
		var missed: Array[String] = []
		for other: Dictionary in there.ways:
			if other.to != way.to and not there.reach.get(spawn, {}).has(other.name):
				missed.append("%s %s" % [other.name, other.at.round()])
		check(missed.is_empty(), "%s: every way out of %s can be walked to from there%s" % [what, way.to,
				"" if missed.is_empty() else " (not: " + ", ".join(missed) + ")"])
		# A way back, beside where you arrive.
		var back := {}
		var near := INF
		for other: Dictionary in there.ways:
			if other.to == id:
				var d: float = other.rect.grow(0.0).get_center().distance_to(at)
				d = minf(d, _rect_distance(other.rect, at))
				if d < near:
					near = d
					back = other
		check(not back.is_empty(), "%s: %s has a way back to %s" % [what, way.to, id])
		if back.is_empty():
			continue
		check(near <= BACK_NEAR, "%s: you arrive beside the way back (%s, %d px off)" % [what, back.name, near])
		# A way over a map edge with no clock time is a seam: it needs a spot
		# on the facing edge (Seam._landing), and the way back too.
		if way.kind == "exit" and way.edge != Vector2i.ZERO and way.minutes == 0:
			var landing := Seam._side_of(there.bounds, at, Seam.SPAWN_SLACK)
			var back_edge: Vector2i = back.edge if back.kind == "exit" else Vector2i.ZERO
			check(landing == -way.edge or back_edge == -way.edge,
					"%s: walks over as a seam (leaves the %s edge, arrives on the %s)" % [what, _edge_name(way.edge), _edge_name(landing)])


func _read(id: String) -> Dictionary:
	var hub := Park.get_hub(id)
	var path: String = hub.scene_path() if hub else "res://scenes/regions/%s.tscn" % id
	if not ResourceLoader.exists(path):
		return {}
	var region: Region = (load(path) as PackedScene).instantiate()
	add_child(region)
	StoryContent.attach(region)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var bounds := region.get_bounds()
	var out := {"bounds": bounds, "spawns": {}, "ways": [], "blocked": {}, "reach": {}}
	for parent_path in ["Markers", "Map/Spawns", "Spawns", "Entities"]:
		var parent := region.get_node_or_null(parent_path)
		if parent == null:
			continue
		for node in parent.get_children():
			if node is Marker2D and not out.spawns.has(node.name):
				out.spawns[String(node.name)] = (node as Marker2D).global_position
	for node in region.find_children("*", "RegionExit", true, false):
		var exit := node as RegionExit
		var rect := _area_rect(exit)
		var to := exit.target_region
		var spawn := exit.target_spawn
		if to == "" and exit.stop_region != "":
			to = exit.stop_region
			spawn = exit.stop_spawn
		out.ways.append({"name": String(exit.name), "kind": "exit", "to": to, "spawn": spawn,
				"minutes": exit.minutes, "at": exit.global_position, "rect": rect,
				"edge": Seam._side_of(bounds, region.to_local(exit.global_position), Seam.EXIT_SLACK),
				"drive": exit.drive_to != "" or exit.travel_to != "", "label": exit.label})
	for node in region.find_children("*", "RegionDoor", true, false):
		var door := node as RegionDoor
		var rect := Rect2(door.global_position - Vector2(16, 16), Vector2(32, 32))
		for area: Area2D in door.find_children("*", "Area2D", true, false):
			rect = _area_rect(area)
		out.ways.append({"name": String(door.name), "kind": "door", "to": door.target_region,
				"spawn": door.target_spawn, "minutes": door.minutes, "at": door.global_position,
				"rect": rect, "edge": Vector2i.ZERO, "drive": false, "label": door.label})
	# Walk from each spot.
	var space := region.get_world_2d().direct_space_state
	var shape := RectangleShape2D.new()
	shape.size = body.size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 1
	for spawn: String in out.spawns:
		var at: Vector2 = out.spawns[spawn]
		query.transform = Transform2D(0.0, at + body.get_center())
		var start := at
		if not space.intersect_shape(query, 1).is_empty():
			out.blocked[spawn] = true
			# still walk from the nearest open ground, to find splits as well
			start = _nearest_open(space, query, at)
			if start == Vector2.INF:
				continue
		var walked := _walk(space, query, bounds, start)
		var reached := {}
		for way: Dictionary in out.ways:
			if way.kind == "exit" and _touches_exit(way.rect, walked):
				reached[way.name] = true
			elif way.kind == "door" and _can_use(way.rect, walked):
				reached[way.name] = true
		out.reach[spawn] = reached
	out["trail_groups"] = _trail_groups(region, space, query, bounds, out.ways)
	remove_child(region)
	region.free()
	return out


## The ways out by trail, grouped by which can be walked to from which
## keeping to the trails (within a tile of a trail, road, walk or camp
## ground): a rock or a fence standing across a trail splits it. One group
## means every trail joins up.
func _trail_groups(region: Region, space: PhysicsDirectSpaceState2D, query: PhysicsShapeQueryParameters2D,
		bounds: Rect2, ways: Array) -> Array:
	var ground := region.get_ground()
	if ground == null:
		return []
	var tile := float(ground.tile_set.tile_size.x)
	var near := {}
	for c in ground.get_used_cells():
		if ground.get_cell_atlas_coords(c).y in ON_TRAIL:
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					near[c + Vector2i(dx, dy)] = true
	var trail_ways: Array = []
	for way: Dictionary in ways:
		if way.to != "" and TrailPaths.is_trail_way(way.get("label", ""), way.name):
			trail_ways.append(way)
	var groups: Array = []
	var dumps: Array = []
	var placed := {}
	for way: Dictionary in trail_ways:
		if placed.has(way.name):
			continue
		var group: Array[String] = [way.name]
		placed[way.name] = true
		# seed: open cells on the trail beside the way
		var seeds: Array[Vector2i] = []
		var from := Vector2i(((way.rect.position - body.end) / STEP).floor()) - Vector2i(2, 2)
		var to := Vector2i(((way.rect.end - body.position) / STEP).ceil()) + Vector2i(2, 2)
		for y in range(from.y, to.y + 1):
			for x in range(from.x, to.x + 1):
				var cell := Vector2i(x, y)
				var pos := Vector2(cell) * STEP
				if not near.has(Vector2i((pos / tile).floor())):
					continue
				if Rect2(pos + body.position, body.size).grow(STEP * 2).intersects(way.rect):
					query.transform = Transform2D(0.0, pos + body.get_center())
					if space.intersect_shape(query, 1).is_empty():
						seeds.append(cell)
		var walked := {}
		for cell in seeds:
			walked[cell] = true
		var queue: Array[Vector2i] = seeds.duplicate()
		var limit := bounds.grow(STEP * 6)
		while not queue.is_empty():
			var at: Vector2i = queue.pop_back()
			for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next: Vector2i = at + step
				var pos := Vector2(next) * STEP
				if walked.has(next) or not limit.has_point(pos):
					continue
				if not near.has(Vector2i(((pos + body.get_center()) / tile).floor())):
					continue
				query.transform = Transform2D(0.0, pos + body.get_center())
				if space.intersect_shape(query, 1).is_empty():
					walked[next] = true
					queue.append(next)
		for other: Dictionary in trail_ways:
			if placed.has(other.name):
				continue
			var hit := false
			if other.kind == "exit":
				hit = _touches_exit(other.rect.grow(STEP * 2), walked)
			else:
				hit = _can_use(other.rect, walked)
			if hit:
				group.append(other.name)
				placed[other.name] = true
		groups.append(group)
		dumps.append(walked)
	if groups.size() > 1 and OS.get_environment("LINKS_DUMP") != "":
		_dump(region, near, dumps, tile, OS.get_environment("LINKS_DUMP").path_join(region.region_id + ".png"))
	return groups


## A picture of [param region]'s trails (grey), what was walked along them
## from each group of ways out (a colour each) and its blockers (dark), for
## looking into a split (LINKS_DUMP=<dir>).
func _dump(region: Region, near: Dictionary, walks: Array, tile: float, path: String) -> void:
	var bounds := region.get_bounds()
	var scale := 4.0
	var img := Image.create(int(bounds.size.x / scale) + 1, int(bounds.size.y / scale) + 1, false, Image.FORMAT_RGB8)
	img.fill(Color(0.1, 0.15, 0.1))
	var ground := region.get_ground()
	for c in ground.get_used_cells():
		if ground.get_cell_atlas_coords(c).y in ON_TRAIL:
			img.fill_rect(Rect2i(Vector2i(Vector2(c) * tile / scale), Vector2i.ONE * int(tile / scale)), Color(0.55, 0.55, 0.5))
	var colors := [Color.RED, Color.CYAN, Color.YELLOW, Color.MAGENTA, Color.ORANGE]
	for i in walks.size():
		for cell: Vector2i in walks[i]:
			var p := Vector2i(Vector2(cell) * STEP / scale)
			if Rect2i(Vector2i.ZERO, img.get_size()).has_point(p):
				img.set_pixelv(p, colors[i % colors.size()])
	img.save_png(path)


func _area_rect(area: Area2D) -> Rect2:
	var rect := Rect2(area.global_position, Vector2.ZERO)
	var first := true
	for shape_node: CollisionShape2D in area.find_children("*", "CollisionShape2D", false, false):
		if shape_node.shape == null:
			continue
		var r := shape_node.global_transform * shape_node.shape.get_rect()
		rect = r if first else rect.merge(r)
		first = false
	return rect


func _walk(space: PhysicsDirectSpaceState2D, query: PhysicsShapeQueryParameters2D, bounds: Rect2, from: Vector2) -> Dictionary:
	var start := Vector2i((from / STEP).round())
	var walked := {start: true}
	var queue: Array[Vector2i] = [start]
	var limit := bounds.grow(STEP * 6)
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = at + step
			var pos := Vector2(next) * STEP
			if walked.has(next) or not limit.has_point(pos):
				continue
			query.transform = Transform2D(0.0, pos + body.get_center())
			if space.intersect_shape(query, 1).is_empty():
				walked[next] = true
				queue.append(next)
	return walked


func _nearest_open(space: PhysicsDirectSpaceState2D, query: PhysicsShapeQueryParameters2D, at: Vector2) -> Vector2:
	for r in range(1, 9):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var pos := at + Vector2(dx, dy) * STEP
				query.transform = Transform2D(0.0, pos + body.get_center())
				if space.intersect_shape(query, 1).is_empty():
					return pos
	return Vector2.INF


func _touches_exit(rect: Rect2, walked: Dictionary) -> bool:
	var from := Vector2i(((rect.position - body.end) / STEP).floor())
	var to := Vector2i(((rect.end - body.position) / STEP).ceil())
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			if walked.has(Vector2i(x, y)):
				var b := Rect2(Vector2(x, y) * STEP + body.position, body.size)
				if b.intersects(rect):
					return true
	return false


func _can_use(hitbox: Rect2, walked: Dictionary) -> bool:
	var around := Vector2i((hitbox.get_center() / STEP).round())
	var span := int(ceil(maxf(hitbox.size.x, hitbox.size.y) / STEP / 2.0)) + 5
	for dy in range(-span, span + 1):
		for dx in range(-span, span + 1):
			var at := around + Vector2i(dx, dy)
			if not walked.has(at):
				continue
			for facing in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				if Rect2(Vector2(at) * STEP + facing * reach - reach_size / 2.0, reach_size).intersects(hitbox):
					return true
	return false


func _rect_distance(rect: Rect2, at: Vector2) -> float:
	var clamped := Vector2(clampf(at.x, rect.position.x, rect.end.x), clampf(at.y, rect.position.y, rect.end.y))
	return clamped.distance_to(at)


func _edge_name(side: Vector2i) -> String:
	match side:
		Vector2i.LEFT: return "west"
		Vector2i.RIGHT: return "east"
		Vector2i.UP: return "north"
		Vector2i.DOWN: return "south"
	return "no"


func _read_player() -> void:
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	var collision := player.get_node("Collision") as CollisionShape2D
	var size: Vector2 = (collision.shape as RectangleShape2D).size
	body = Rect2(collision.position - size / 2.0, size)
	var area := player.get_node("InteractionArea") as Area2D
	reach = area.position.length()
	reach_size = ((area.get_node("Shape") as CollisionShape2D).shape as RectangleShape2D).size
	player.free()
