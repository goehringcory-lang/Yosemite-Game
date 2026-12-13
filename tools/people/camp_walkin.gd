extends Node
## Who you meet walking into each High Sierra Camp (a copy of
## tests/hsc_routes_test that counts the people on screen on arrival):
##   WALK_SEASON=1 WALK_DAY=20 godot --headless --path . res://tools/people/camp_walkin.tscn
## Walks from the Tuolumne Meadows visitor center to every High Sierra Camp
## the way a player would: steering along a path found over each area's real
## collision (the player's own body shape), over each map edge into the next
## area, and on to the camp. Also checks that each trail out of Tuolumne
## toward a camp is signed with the camps it leads to.
## Run: godot --headless --path . res://tests/hsc_routes_test.tscn
## Exit code is the number of failed checks.

## Each route: the exits to walk through, one per area, from Tuolumne's
## arrival (or from where the last route ended, for "from": "last"), then
## the camp's area and its marker.
const ROUTES := [
	{"camp": "glen_aulin", "exits": ["GlenAulinTrail"], "region": "glen_aulin", "marker": "camp"},
	{"camp": "may_lake", "from": "last", "exits": ["MayLakeTrail", "ToMayLake"], "region": "may_lake", "marker": "camp"},
	{"camp": "sunrise", "exits": ["JMTSouth", "JMTSouth", "ToSunriseCamp"], "region": "sunrise_camp", "marker": "camp"},
	{"camp": "vogelsang", "exits": ["RaffertyCreekTrail"], "region": "vogelsang", "marker": "camp"},
	{"camp": "merced_lake", "from": "last", "exits": ["MercedLakeTrail", "ToMercedLake"], "region": "merced_lake", "marker": "camp"},
]
## The trails out of Tuolumne, and words a sign beside each must say.
const SIGNS := {
	"GlenAulinTrail": ["Glen Aulin High Sierra Camp"],
	"JMTSouth": ["Cathedral", "Sunrise High Sierra Camp"],
	"RaffertyCreekTrail": ["Vogelsang High Sierra Camp"],
}
## How near the way to the trail's exit a sign must stand (the path found
## cuts corners the trail goes round), in pixels, and the grid the paths are
## found on.
const SIGN_NEAR := 256.0
const STEP := 8

var failures := 0
var world: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://hsc_routes_test_save.json"
	SaveManager.delete_save()
	# The camps are open in summer (HighSierraCamps.is_open); walk there then.
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = int(OS.get_environment("WALK_DAY")) if OS.get_environment("WALK_DAY") != "" else 20
	GameClock.season = int(OS.get_environment("WALK_SEASON")) if OS.get_environment("WALK_SEASON") != "" else 1
	GameClock.minutes = int(OS.get_environment("WALK_HOUR")) * 60 if OS.get_environment("WALK_HOUR") != "" else 9 * 60
	Engine.time_scale = 4.0
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	await world.go_to_region("tuolumne_meadows", "arrival")
	await _settle()
	_check_signs()
	for route: Dictionary in ROUTES:
		if route.get("from", "") != "last":
			await world.go_to_region("tuolumne_meadows", "arrival")
			await _settle()
		var from: String = world.region.region_id
		var ok := true
		for exit_name: String in route.exits:
			var exit := world.region.get_node_or_null("Exits/" + exit_name) as RegionExit
			check(exit != null, "%s: %s has the exit %s" % [route.camp, world.region.region_id, exit_name])
			if exit == null:
				ok = false
				break
			var into := exit.target_region
			var was: String = world.region.region_id
			var got: bool = await _walk(exit.global_position, into)
			check(got, "%s: walked from %s over %s into %s" % [route.camp, was, exit_name, into])
			if not got:
				ok = false
				break
		if not ok:
			continue
		check(world.region.region_id == route.region, "%s: the trail ends in %s" % [route.camp, route.region])
		var marker := world.region.get_node_or_null("Markers/" + route.marker) as Node2D
		check(marker != null, "%s: %s marks the camp" % [route.camp, route.region])
		if marker:
			var got: bool = await _walk(marker.global_position, "")
			check(got, "%s: walked from %s to the camp (now %s)" % [route.camp, from, world.region.to_local(world.player.global_position)])
			for i in 60:
				await get_tree().process_frame
			_count(route.camp)
	Engine.time_scale = 1.0
	SaveManager.delete_save()
	get_tree().quit(failures)


func _settle() -> void:
	for i in 20:
		await get_tree().physics_frame


## Each trail out of Tuolumne toward a camp has a sign by its start that
## names where it goes.
func _check_signs() -> void:
	var signs: Array = []
	for s in world.region.find_children("*", "InfoSign", true, false):
		signs.append(s)
	for exit_name: String in SIGNS:
		var exit := world.region.get_node("Exits/" + exit_name) as Node2D
		var path := _path(_grid(), exit.global_position)
		var found := false
		for s: InfoSign in signs:
			var words := "%s %s" % [s.title, s.text]
			var says := true
			for w: String in SIGNS[exit_name]:
				says = says and words.contains(w)
			if not says:
				continue
			# beside the way there, not off somewhere else
			for p: Vector2 in path:
				if p.distance_to(s.global_position) < SIGN_NEAR:
					found = true
					break
			if found:
				break
		check(found, "tuolumne_meadows: a sign beside the way to %s names %s" % [exit_name, SIGNS[exit_name]])


## Walks to [param goal]: over the map's edge there into [param into], or,
## with no [param into], up to the spot in this area. Steers along a path
## over the area's real collision, as a player holding the stick would.
func _walk(goal: Vector2, into: String) -> bool:
	var from: String = world.region.region_id
	var pts := _path(_grid(), goal)
	if pts.is_empty():
		return false
	var k := 0
	var stuck := 0
	var last: Vector2 = world.player.global_position
	for frame in 12000:
		if into != "" and world.region.region_id == into:
			_release()
			await _settle()
			return world.region.region_id == into
		if world.region.region_id != from:
			_release()
			print("  ended up in %s" % world.region.region_id)
			return false
		var p: Vector2 = world.player.global_position
		if into == "" and p.distance_to(goal) < 24.0:
			_release()
			return true
		while k < pts.size() - 1 and p.distance_to(pts[k]) < 10.0:
			k += 1
		var aim: Vector2 = pts[k] - p
		if k >= pts.size() - 1:
			aim = _outward(goal) if into != "" else goal - p
		_press(aim.normalized())
		# hold the day still (a long walk at 4x could run past bedtime)
		GameClock.paused = true
		await get_tree().physics_frame
		if frame % 60 == 59:
			if world.player.global_position.distance_to(last) < 4.0 and world.player.can_act:
				stuck += 1
				if stuck > 5:
					print("  stuck in %s at %s (step %d of %d)" % [from, world.region.to_local(world.player.global_position), k, pts.size()])
					break
			else:
				stuck = 0
			last = world.player.global_position
	_release()
	return false


## Which STEP-sized cells of this area the player's body fits in.
func _grid() -> Dictionary:
	var region: Node2D = world.region
	var player: CharacterBody2D = world.player
	var bounds: Rect2 = region.get_bounds()
	var col: CollisionShape2D = player.get_node("Collision")
	var space := player.get_world_2d().direct_space_state
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = col.shape
	q.collision_mask = player.collision_mask
	q.exclude = [player.get_rid()]
	var origin := region.to_global(bounds.position)
	var w := int(bounds.size.x / STEP)
	var h := int(bounds.size.y / STEP)
	var free := PackedByteArray()
	free.resize(w * h)
	for y in h:
		for x in w:
			q.transform = Transform2D(0, origin + Vector2(x * STEP, y * STEP) + col.position)
			free[y * w + x] = 1 if space.intersect_shape(q, 1).is_empty() else 0
	return {"origin": origin, "w": w, "h": h, "free": free}


## The way (global points) from the player to the free cell nearest
## [param goal], found breadth first over the grid.
func _path(g: Dictionary, goal: Vector2) -> Array:
	var w: int = g.w
	var h: int = g.h
	var free: PackedByteArray = g.free
	var origin: Vector2 = g.origin
	var start := Vector2i(((world.player.global_position - origin) / STEP).round())
	start = start.clamp(Vector2i.ZERO, Vector2i(w - 1, h - 1))
	var parent := PackedInt32Array()
	parent.resize(w * h)
	parent.fill(-1)
	var si := start.y * w + start.x
	parent[si] = si
	var queue := PackedInt32Array([si])
	var head := 0
	var gc := (goal - origin) / STEP
	var best := si
	var best_d := INF
	while head < queue.size():
		var i: int = queue[head]
		head += 1
		var c := Vector2i(i % w, i / w)
		var d: float = Vector2(c).distance_squared_to(gc)
		if d < best_d:
			best_d = d
			best = i
		for dd: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + dd
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h:
				continue
			var ni := n.y * w + n.x
			if parent[ni] == -1 and free[ni] == 1:
				parent[ni] = i
				queue.append(ni)
	var pts := []
	var i := best
	while i != si:
		pts.push_front(origin + Vector2(i % w, i / w) * STEP)
		i = parent[i]
	pts.append(origin + Vector2(best % w, best / w) * STEP)
	return pts


## Out over the nearest map edge from [param at].
func _outward(at: Vector2) -> Vector2:
	var b: Rect2 = world.region.get_bounds()
	var l: Vector2 = world.region.to_local(at)
	var d := [l.x - b.position.x, b.end.x - l.x, l.y - b.position.y, b.end.y - l.y]
	return [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN][d.find(d.min())]


func _press(dir: Vector2) -> void:
	_release()
	if dir.x > 0.01:
		Input.action_press("move_right", dir.x)
	if dir.x < -0.01:
		Input.action_press("move_left", -dir.x)
	if dir.y > 0.01:
		Input.action_press("move_down", dir.y)
	if dir.y < -0.01:
		Input.action_press("move_up", -dir.y)


func _release() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)


func _count(camp: String) -> void:
	var seen := []
	var near := []
	var view := get_viewport().get_visible_rect().size / world.get_viewport().get_camera_2d().zoom
	for node in world.region.find_children("*", "", true, false):
		if not (node is NPC or node is HappeningFigure) or not (node as CanvasItem).is_visible_in_tree():
			continue
		var nm: String = node.character.id if node is NPC and node.character else str(node.name)
		var d: Vector2 = (node as Node2D).global_position - world.player.global_position
		if absf(d.x) < view.x / 2 and absf(d.y) < view.y / 2:
			seen.append(nm)
		near.append(nm)
	print("WALKIN %s %s %s: %d in area, %d on screen %s" % [camp, GameClock.SEASON_NAMES[GameClock.season], GameClock.time_string() if GameClock.has_method("time_string") else "%d:%02d" % [GameClock.minutes / 60, GameClock.minutes % 60], near.size(), seen.size(), seen])
