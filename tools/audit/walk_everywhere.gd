extends Node
## Walks the whole game on foot, in the real World (so everything the world
## itself puts out is there: camp crews and their fire rings, festival
## things, cabin pieces, the people who are out at this hour), one area and
## room after another, and then joins the areas up by their ways:
##   - every spot you can arrive at is open ground (not inside a rock, a
##     tent or a person),
##   - an area isn't split: from any spot you arrive at you can walk to
##     every other one and to every way out,
##   - every way out leads to an area and a spot that are there,
##   - everything you can press can be walked to,
##   - from where a new game starts you can get to every area and room, and
##     from every one of them you can get home again, by the ways that are
##     open on this date (snow closures, story locks).
## Environment:
##   WALK_SEASON   0-3 (spring, summer, fall, winter; default 1)
##   WALK_DAY      day of the season (default 14)
##   WALK_HOUR     hour of the day (default 12)
##   WALK_STORY    "start" (a new game) or "done" (every quest finished; default)
##   WALK_FAT      pixels to widen the walker's body by on every side, to find
##                 ways through that only just fit (a gap a player has to
##                 hunt for is as good as shut; default 0)
##   WALK_ENTER    the spot to stand at while an area is walked (which says
##                 which neighbour is laid out past its edge; default: where
##                 you usually arrive)
##   WALK_REGIONS  comma-separated region ids (default: every region scene)
##   WALK_DUMP     a folder for a picture of each area that has a finding
##   WALK_DUMP_ALL 1 to write a picture of every area
## Run: godot --headless --path . res://tools/audit/walk_everywhere.tscn
## Exit code is the number of findings.

const REGION_DIR := "res://scenes/regions/"
const STEP := 8.0
const Reach = preload("res://tests/reach_everything_test.gd")

## Known and meant: "area:what" -> why (see _ok).
const OK := {
	# one bridge, crossed once, north to south (see README, "one way")
	"el_capitan_meadow>ToElCapBridge:back": "one way on purpose",
}

var findings := 0
var world: Node
var player: Player
var body := Rect2()
var mask := 1
var helper: Node
var story := "done"
## Whether the last _what_blocks found only people standing there.
var _only_people := false
## region id -> {bounds, spawns {name: comp or -1}, blocked [names], ways
## [{name, kind, to, spawn, comp, closed, label}], comps (count), sizes [cells]}
var info := {}


func find(what: String) -> void:
	print("FAIL  " + what)
	findings += 1


func _ready() -> void:
	SaveManager.save_path = "user://walk_everywhere_save.json"
	SaveManager.delete_save()
	story = OS.get_environment("WALK_STORY") if OS.get_environment("WALK_STORY") != "" else "done"
	GameClock.season = int(OS.get_environment("WALK_SEASON")) if OS.get_environment("WALK_SEASON") != "" else 1
	GameClock.day = int(OS.get_environment("WALK_DAY")) if OS.get_environment("WALK_DAY") != "" else 14
	var hour := int(OS.get_environment("WALK_HOUR")) if OS.get_environment("WALK_HOUR") != "" else 12
	GameClock.minutes = hour * 60
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	player = world.player
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.seconds_per_tick = 1.0e9
	GameClock.minutes = hour * 60
	# (the world starts a new game as it loads: the story is played out after)
	if story == "done":
		for quest: QuestData in QuestLog.QUESTS:
			if not QuestLog.is_completed(quest.id):
				QuestLog.completed.append(quest.id)
		QuestLog.final_entry = 0
		# home was set up as a new game has it: set it up again
		var home: String = world.region.region_id
		world._enter_region("yosemite_chapel", "")
		var old: Region = world._regions.get(home)
		if old:
			world._regions.erase(home)
			old.free()
	helper = Reach.new()
	helper._read_player()
	body = helper.body
	mask = player.collision_mask
	print("date: season %d day %d hour %d, story %s, open world %s" % [GameClock.season, GameClock.day, GameClock.hour, story, Park.open_world])

	var ids: Array[String] = []
	for file in DirAccess.get_files_at(REGION_DIR):
		if file.ends_with(".tscn"):
			ids.append(file.get_basename())
	if OS.get_environment("WALK_REGIONS") != "":
		ids.assign(OS.get_environment("WALK_REGIONS").split(","))
	ids.sort()
	for id in ids:
		await _read(id)
	_spots()
	if OS.get_environment("WALK_REGIONS") == "":
		_join()
	print("\n%s: %d finding(s)" % ["OK" if findings == 0 else "FOUND", findings])
	helper.free()
	get_tree().quit(mini(findings, 100))


func _ok(key: String) -> bool:
	if OK.has(key):
		print("SKIP   %s (%s)" % [key, OK[key]])
		return true
	return false


func _enter(id: String, at_spawn := "") -> void:
	for i in 240:
		if not world._busy:
			break
		await get_tree().process_frame
	world._door_back = {}
	var r: Region = world._get_region(id)
	var spawn := at_spawn
	if spawn == "":
		for spawn_name in ["arrival", "south_entry", "door"]:
			if r.get_spawn(spawn_name):
				spawn = spawn_name
				break
	world._enter_region(id, spawn)
	player.can_act = true
	# people come out a frame at a time (CampLife), things settle
	for i in (12 if at_spawn == "" else 3):
		await get_tree().physics_frame


func _read(id: String) -> void:
	await _enter(id)
	var region: Region = world.region
	var bounds := region.get_bounds()
	var out := {"bounds": bounds, "spawns": {}, "at": {}, "blocked": {}, "ways": [], "indoors": region.indoors}
	# Arrive at each spot in turn, as a way in would put you there (the
	# area past the nearest edge is laid out beside it): is it open ground?
	var names: Array[String] = []
	for parent_path in ["Markers", "Map/Spawns", "Spawns", "Entities"]:
		var parent := region.get_node_or_null(parent_path)
		if parent == null:
			continue
		for node in parent.get_children():
			if node is Marker2D and not node is Place and not String(node.name) in names:
				names.append(String(node.name))
	for spawn in names:
		await _enter(id, spawn)
		# (the body laid on the spot as well as the engine's own test, which
		# lets a pixel's overlap with a trunk go)
		if player.test_move(player.global_transform, Vector2.ZERO) or _what_blocks(world.region, player.global_position) != "":
			out.blocked[spawn] = _what_blocks(world.region, player.global_position)
			# someone standing there for now (Galen Clark eats his noon meal
			# at the cabin door): people move, and the world steps you clear
			if _only_people:
				out["people"] = out.get("people", {})
				out.people[spawn] = true
	await _enter(id, OS.get_environment("WALK_ENTER"))
	region = world.region
	# The area is walked as itself: the neighbour laid out past the nearest
	# edge is put away (its own rim would lie across this one's far end,
	# where in play it is long gone by the time you walk there), unless
	# WALK_ENTER asks for the area as it is from that spot.
	world.set_process(false)
	world.set_physics_process(false)
	if OS.get_environment("WALK_ENTER") == "":
		world._drop_seam()
		world._clear_fades()
		world._clear_extras()
		await get_tree().physics_frame
		await get_tree().physics_frame
	var space := region.get_world_2d().direct_space_state
	var shape := RectangleShape2D.new()
	shape.size = body.size + Vector2.ONE * 2.0 * float(OS.get_environment("WALK_FAT"))
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = mask
	query.exclude = [player.get_rid()]
	var limit := bounds.grow(STEP * 2)
	var comps: Array[Dictionary] = []

	var spawns := {}
	for parent_path in ["Markers", "Map/Spawns", "Spawns", "Entities"]:
		var parent := region.get_node_or_null(parent_path)
		if parent == null:
			continue
		for node in parent.get_children():
			if node is Marker2D and not node is Place and not spawns.has(String(node.name)):
				spawns[String(node.name)] = (node as Marker2D).global_position
	for spawn: String in spawns:
		var at: Vector2 = spawns[spawn]
		out.at[spawn] = at
		var start := at
		query.transform = Transform2D(0.0, at + body.get_center())
		if not space.intersect_shape(query, 1).is_empty():
			start = _nearest_open(space, query, at)
			if start == Vector2.INF:
				out.spawns[spawn] = -1
				continue
		out.spawns[spawn] = _comp_of(comps, space, query, limit, start)

	# the ways out
	var ways: Array[Dictionary] = []
	for node in region.find_children("*", "RegionExit", true, false):
		var exit := node as RegionExit
		if not region.is_ancestor_of(exit) or Region.staged(exit):
			continue
		var to := exit.target_region
		var spawn := exit.target_spawn
		var kind := "exit"
		if to == "" and exit.stop_region != "":
			to = exit.stop_region
			spawn = exit.stop_spawn
			kind = "drive"
		elif to == "" and exit.drive_to != "":
			kind = "drive"
			to = TravelNet._arrival(exit.drive_to)
			var leg := Park.best_leg(region.hub_id, exit.drive_to, "drive")
			spawn = str(leg.get("spawn", "arrival"))
		elif to == "":
			kind = "map" if exit.travel_to != "" else "message"
		ways.append({"name": String(exit.name), "kind": kind, "to": to, "spawn": spawn, "node": exit,
				"rect": helper_rect(exit), "label": exit.label, "minutes": exit.minutes})
	for node in region.find_children("*", "RegionDoor", true, false):
		var door := node as RegionDoor
		if not region.is_ancestor_of(door):
			continue
		var rect := Rect2(door.global_position - Vector2(16, 16), Vector2(32, 32))
		for area: Area2D in door.find_children("*", "Area2D", true, false):
			rect = helper_rect(area)
		ways.append({"name": String(door.name), "kind": "door", "to": door.target_region, "spawn": door.target_spawn,
				"node": door, "rect": rect, "label": door.label, "minutes": door.minutes})
	for node in region.find_children("*", "ShuttleStop", true, false):
		var stop := node as Node2D
		var rect := Rect2(stop.global_position - Vector2(16, 16), Vector2(32, 32))
		for area: Area2D in stop.find_children("*", "Area2D", true, false):
			if area.collision_layer & 4:
				rect = helper_rect(area)
		ways.append({"name": String(stop.name), "kind": "shuttle", "to": "", "spawn": "", "node": stop,
				"rect": rect, "label": "Valley shuttle", "minutes": 0})
	for node in region.find_children("*", "", true, false):
		if node is RegionExit or node is RegionDoor or not node is Node2D or not region.is_ancestor_of(node):
			continue
		var to := ""
		var spawn := ""
		var kind := "other"
		if "target_region" in node and "target_spawn" in node and str(node.get("target_region")) != "":
			to = str(node.get("target_region"))
			spawn = str(node.get("target_spawn"))
		elif "route" in node and node.get("route") is RouteData and (node.get("route") as RouteData).destination() != "":
			to = (node.get("route") as RouteData).destination()
			spawn = (node.get("route") as RouteData).destination_spawn
			kind = "climb"
		else:
			continue
		var rect := Rect2((node as Node2D).global_position - Vector2(16, 16), Vector2(32, 32))
		for area: Area2D in node.find_children("*", "Area2D", true, false):
			if area.collision_layer & 4:
				rect = helper_rect(area)
		ways.append({"name": String(node.name), "kind": kind, "to": to, "spawn": spawn, "node": node,
				"rect": rect, "label": String(node.name), "minutes": 0})
	for way: Dictionary in ways:
		way["comp"] = -1
		way["locked"] = way.node is RegionDoor and not (way.node as RegionDoor).is_unlocked()
		way["closure"] = str(way.node.get("closure")) if "closure" in way.node else ""
		way["drive_to"] = (way.node as RegionExit).drive_to if way.node is RegionExit and (way.node as RegionExit).target_region == "" else ""
		way["stop"] = way.node is RegionExit and (way.node as RegionExit).stop_region != ""
		way["hub"] = region.hub_id
		for i in comps.size():
			if _touches(way, comps[i]):
				way.comp = i
				break
		if way.comp == -1:
			# nowhere a spot leads to: walk from the way itself
			var start := _beside(space, query, way)
			if start != Vector2.INF:
				way.comp = _comp_of(comps, space, query, limit, start)
		way["node_exit_spawn"] = str(way.node.get("exit_spawn")) if "exit_spawn" in way.node else ""
		var rec := way.duplicate()
		rec.erase("node")
		out.ways.append(rec)
	out["comps"] = comps.size()
	out["sizes"] = comps.map(func(c: Dictionary) -> int: return c.size())
	# which parts of a seam edge each walk comes up to (for Valley areas
	# that meet with no exit between them)
	out["edge_cells"] = _edge_cells(comps, bounds)

	# what you can press
	var things: Array[Dictionary] = helper._things(region)
	var missed: Array[String] = []
	for thing: Dictionary in things:
		if thing.node is RegionDoor or not (thing.node as Node2D).is_visible_in_tree():
			continue
		var hit := false
		for comp in comps:
			if helper._can_use(thing.rect, comp):
				hit = true
				break
		if not hit:
			missed.append("%s %s at %s" % [thing.kind, thing.name, (thing.node as Node2D).global_position.round()])
	out["missed"] = missed
	info[id] = out
	_report(id, region, comps, things)
	world.set_process(true)
	world.set_physics_process(true)


## The findings inside one area.
func _report(id: String, region: Region, comps: Array[Dictionary], things: Array[Dictionary]) -> void:
	var here: Dictionary = info[id]
	var before := findings
	# the biggest walk is the area; anything a way or a used spot leads to
	# outside it is cut off
	var main := 0
	for i in comps.size():
		if comps[i].size() > comps[main].size():
			main = i
	here["main"] = main
	# walks joined by a way within the area (Half Dome's cables, a ladder)
	# are one
	var group: Array[int] = []
	for i in comps.size():
		group.append(i)
	var changed := true
	while changed:
		changed = false
		for way: Dictionary in here.ways:
			if way.to == id and way.comp != -1 and here.spawns.get(way.spawn, -1) != -1:
				var a: int = group[way.comp]
				var b: int = group[here.spawns[way.spawn]]
				if a != b:
					for i in group.size():
						if group[i] == maxi(a, b):
							group[i] = mini(a, b)
					changed = true
	here["group"] = group
	for spawn: String in here.spawns:
		if here.spawns[spawn] == -1 or group[here.spawns[spawn]] != group[main]:
			here["apart"] = here.get("apart", {})
			here.apart[spawn] = "walled in" if here.spawns[spawn] == -1 else "%d cells against %d" % [comps[here.spawns[spawn]].size(), comps[main].size()]
	if not here.blocked.is_empty() or here.has("apart"):
		findings += 1 # for the picture; counted properly in _spots
		before = findings - 1
	for way: Dictionary in here.ways:
		if way.kind == "message":
			continue
		if (way.comp == -1 or group[way.comp] != group[main]) and not _ok("%s>%s:apart" % [id, way.name]):
			find("%s: the way out %s (%s, to %s) at %s can't be walked to from the rest of the area%s" % [id, way.name, way.kind, way.to,
					way.rect.get_center().round(), "" if way.comp == -1 else " (%d cells against %d)" % [comps[way.comp].size(), comps[main].size()]])
	if not here.missed.is_empty():
		find("%s: can't be walked to: %s" % [id, "; ".join(here.missed)])
	var dump := OS.get_environment("WALK_DUMP")
	if dump != "" and (findings > before or OS.get_environment("WALK_DUMP_ALL") != ""):
		_dump(region, comps, things, dump.path_join("%s.png" % id))
	if not here.blocked.is_empty() or here.has("apart"):
		findings -= 1
	print("AREA   %s: %d spots, %d ways, %d things, %d walk(s) %s" % [id, here.spawns.size(), here.ways.size(), things.size(), comps.size(), here.sizes])


## The spots some way names (a way out of an area, a shuttle stop, a
## trailhead, a drive, home, the bed): "area:spot" -> who.
func _used_spawns() -> Dictionary:
	var used := {"%s:%s" % [Park.HOME_REGION, Park.HOME_SPAWN]: "home", "%s:%s" % [Cabin.ROOM_REGION, CabinRoom.BED_SPOT]: "bed"}
	for id: String in info:
		for way: Dictionary in info[id].ways:
			if way.to != "":
				used["%s:%s" % [way.to, way.spawn]] = "%s>%s" % [id, way.name]
			if way.node_exit_spawn != "":
				used["%s:%s" % [id, way.node_exit_spawn]] = "%s>%s (back out)" % [id, way.name]
		for w: Dictionary in TravelNet.ways_from(id):
			used["%s:%s" % [w.to, w.spawn]] = "%s %s" % [w.mode, w.label]
	for stop: Dictionary in ShuttleStop.STOPS:
		used["%s:%s" % [stop.region, stop.spawn]] = "shuttle"
	for point: Dictionary in Trailheads.all():
		used["%s:%s" % [point.region, point.spawn]] = "trailhead %s" % point.id
	return used


## The findings about spots: one you arrive at inside something solid, or
## that is cut off from its area.
func _spots() -> void:
	var used := _used_spawns()
	var whole := OS.get_environment("WALK_REGIONS") == ""
	for id: String in info:
		var here: Dictionary = info[id]
		for spawn: String in here.blocked:
			var key := "%s:%s" % [id, spawn]
			var line := "%s: you arrive at the spot '%s' %s inside something solid (%s)%s" % [id, spawn, here.at[spawn].round(), here.blocked[spawn],
					(", used by " + used[key]) if used.has(key) else ""]
			if used.has(key) and not here.get("people", {}).has(spawn) and not _ok(key + ":blocked"):
				find(line)
			else:
				print("NOTE   " + line)
		for spawn: String in here.get("apart", {}):
			var key := "%s:%s" % [id, spawn]
			var line := "%s: from the spot '%s' %s you can't walk to the rest of the area (%s)%s" % [id, spawn, here.at[spawn].round(), here.apart[spawn],
					(", used by " + used[key]) if used.has(key) else ""]
			if used.has(key) and not _ok(key + ":apart"):
				find(line)
			elif not used.has(key):
				print("NOTE   " + line)
	if not whole:
		print("(part of the park only: spots no way in these areas names are notes)")


## Joins the areas by their ways and checks the whole park.
func _join() -> void:
	# every way leads somewhere that is there
	for id: String in info:
		for way: Dictionary in info[id].ways:
			if way.kind in ["message", "map", "shuttle"]:
				continue
			var there: Dictionary = info.get(way.to, {})
			if there.is_empty():
				find("%s>%s: leads to '%s', which isn't an area" % [id, way.name, way.to])
				continue
			if not there.spawns.has(way.spawn):
				find("%s>%s: leads to %s:%s, a spot that isn't there" % [id, way.name, way.to, way.spawn])
				continue
			# a way back
			if not way.kind in ["drive", "climb"] and not _ok("%s>%s:back" % [id, way.name]):
				var back := false
				for other: Dictionary in there.ways:
					if other.to == id:
						back = true
				if not back and not _beside_in_atlas(id, way.to):
					find("%s>%s: %s has no way back to %s" % [id, way.name, way.to, id])
	# Then the park as a whole, on the date walked and through the year:
	# midsummer, deep winter (the Tioga and Glacier Point roads shut), the
	# first day of spring, late fall.
	var season := GameClock.season
	var day := GameClock.day
	_join_on(season, day)
	if OS.get_environment("WALK_SEASON") == "":
		for date: Array in [[GameClock.Season.WINTER, 14], [GameClock.Season.SPRING, 1], [GameClock.Season.FALL, 26]]:
			_join_on(date[0], date[1])
	GameClock.season = season
	GameClock.day = day


## Joins the areas by the ways open on a date, and checks you can get
## everywhere from home (bar what the season shuts) and home from everywhere.
func _join_on(season: int, day: int) -> void:
	GameClock.season = season
	GameClock.day = day
	# nodes: "area#walk"; edges by the ways open today
	var edges := {}
	var all_edges := {}
	for id: String in info:
		var here: Dictionary = info[id]
		for c in here.comps:
			edges["%s#%d" % [id, c]] = []
			all_edges["%s#%d" % [id, c]] = []
		for way: Dictionary in here.ways:
			if way.comp == -1:
				continue
			var from := "%s#%d" % [id, way.comp]
			var targets: Array = []
			if way.kind == "shuttle":
				for stop: Dictionary in ShuttleStop.STOPS:
					if stop.region != id:
						targets.append([stop.region, stop.spawn])
			elif way.kind == "map":
				for w: Dictionary in TravelNet.ways_from(id):
					if w.mode == "drive":
						targets.append([w.to, w.spawn])
			elif way.kind != "message":
				targets.append([way.to, way.spawn])
			for t: Array in targets:
				var there: Dictionary = info.get(t[0], {})
				if there.is_empty() or not there.spawns.has(t[1]) or there.spawns[t[1]] == -1:
					continue
				var to := "%s#%d" % [t[0], there.spawns[t[1]]]
				all_edges[from].append(to)
				if not _closed(id, way):
					edges[from].append(to)
		# drives from a parking kiosk and along the road table
		for w: Dictionary in TravelNet.ways_from(id):
			if w.mode in ["drive", "road"] and info.has(w.to) and info[w.to].spawns.get(w.spawn, -1) != -1:
				var from := "%s#%d" % [id, here.main]
				var to := "%s#%d" % [w.to, info[w.to].spawns[w.spawn]]
				edges[from].append(to)
				all_edges[from].append(to)
	# Valley areas that meet edge to edge are walked between with or
	# without an exit (Seam.beside)
	for a: String in ValleyAtlas.ids():
		for b: String in ValleyAtlas.ids():
			if a == b or not info.has(a) or not info.has(b):
				continue
			for pair: Array in _atlas_links(a, b):
				var from := "%s#%d" % [a, pair[0]]
				var to := "%s#%d" % [b, pair[1]]
				if not to in edges[from]:
					edges[from].append(to)
					all_edges[from].append(to)
	var home := "%s#%d" % [Park.HOME_REGION, info[Park.HOME_REGION].spawns.get(Park.HOME_SPAWN, 0)]
	var out := _flood(edges, home)
	var back := {}
	for node: String in edges:
		for to: String in edges[node]:
			if not back.has(to):
				back[to] = []
			back[to].append(node)
	var home_from := _flood(back, home)
	var anyway := _flood(all_edges, home)
	for id: String in info:
		var here: Dictionary = info[id]
		var node := "%s#%d" % [id, here.main]
		if not anyway.has(node):
			find("%s: no way leads here from home, on any date" % id)
		elif not out.has(node):
			print("SHUT   %s: can't be got to from home in season %d, day %d" % [id, season, day])
		if not home_from.has(node) and not _ok("%s:trap" % id):
			find("%s: no way home from here on this date (season %d day %d)" % [id, GameClock.season, GameClock.day])
	print("park, season %d day %d: %d areas, %d can be got to from home, %d have a way home" % [season, day, info.size(), _count_main(out), _count_main(home_from)])


func _count_main(seen: Dictionary) -> int:
	var n := 0
	for id: String in info:
		if seen.has("%s#%d" % [id, info[id].main]):
			n += 1
	return n


func _flood(edges: Dictionary, from: String) -> Dictionary:
	var seen := {from: true}
	var queue: Array[String] = [from]
	while not queue.is_empty():
		var at: String = queue.pop_back()
		for to: String in edges.get(at, []):
			if not seen.has(to):
				seen[to] = true
				queue.append(to)
	return seen


func _beside_in_atlas(a: String, b: String) -> bool:
	if not ValleyAtlas.has(a) or not ValleyAtlas.has(b):
		return false
	var ra := Rect2(ValleyAtlas.pos(a), info[a].bounds.size)
	var rb := Rect2(ValleyAtlas.pos(b), info[b].bounds.size)
	return ra.grow(8).intersects(rb)


## [[walk in a, walk in b]] for walks that come up to the edge the two
## Valley areas share, at the same place along it.
func _atlas_links(a: String, b: String) -> Array:
	var out: Array = []
	if not _beside_in_atlas(a, b):
		return out
	var shift := ValleyAtlas.pos(a) - ValleyAtlas.pos(b)
	var cells_b: Dictionary = info[b].edge_cells
	var seen := {}
	for cell: Vector2i in info[a].edge_cells:
		var other := Vector2i(((Vector2(cell) * STEP + shift) / STEP).round())
		for dy in range(-12, 13):
			for dx in range(-12, 13):
				var c := other + Vector2i(dx, dy)
				if cells_b.has(c):
					var key := Vector2i(info[a].edge_cells[cell], cells_b[c])
					if not seen.has(key):
						seen[key] = true
						out.append([key.x, key.y])
	return out


## Walked cells within 5 tiles of the area's edges: cell -> walk.
func _edge_cells(comps: Array[Dictionary], bounds: Rect2) -> Dictionary:
	var out := {}
	if not ValleyAtlas.has(world.region.region_id):
		return out
	var inner := bounds.grow(-96.0)
	for i in comps.size():
		for cell: Vector2i in comps[i]:
			if not inner.has_point(Vector2(cell) * STEP):
				out[cell] = i
	return out


## Is the way shut on the clock's date (a snow closure, a story lock)? As
## RegionDoor.interact and World._drive_on have it.
func _closed(id: String, way: Dictionary) -> bool:
	if way.locked:
		return true
	if way.kind in ["door", "other"]:
		return way.closure != "" and not Park.is_open(way.closure) and not HighCountry.snow_lets_out(id, way.to)
	if way.drive_to != "":
		var leg := Park.best_leg(way.hub, way.drive_to, "drive")
		if leg.is_empty() and way.stop:
			return way.closure != "" and not Park.is_open(way.closure) and not HighCountry.snow_lets_out(id, way.drive_to)
		if leg.is_empty():
			return false
		return not leg.open and not (HighCountry.snow_lets_out(id, way.drive_to) and Park.is_hub_unlocked(leg.to))
	return false


## The index of the walk [param start] is in, walking a new one if it's in none.
func _comp_of(comps: Array[Dictionary], space: PhysicsDirectSpaceState2D, query: PhysicsShapeQueryParameters2D, limit: Rect2, start: Vector2) -> int:
	var cell := Vector2i((start / STEP).round())
	for i in comps.size():
		if comps[i].has(cell):
			return i
	var walked := {cell: true}
	var queue: Array[Vector2i] = [cell]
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
	# a walk that runs into one already made is that one (started a cell off)
	for i in comps.size():
		for c: Vector2i in walked:
			if comps[i].has(c):
				return i
	comps.append(walked)
	return comps.size() - 1


func _touches(way: Dictionary, walked: Dictionary) -> bool:
	if way.kind in ["door", "shuttle", "other", "climb"]:
		return helper._can_use(way.rect, walked)
	var rect: Rect2 = way.rect
	var from := Vector2i(((rect.position - body.end) / STEP).floor())
	var to := Vector2i(((rect.end - body.position) / STEP).ceil())
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			if walked.has(Vector2i(x, y)) and Rect2(Vector2(x, y) * STEP + body.position, body.size).intersects(rect):
				return true
	return false


## Open ground at the way itself (in an exit, or in reach of a door).
func _beside(space: PhysicsDirectSpaceState2D, query: PhysicsShapeQueryParameters2D, way: Dictionary) -> Vector2:
	var rect: Rect2 = way.rect.grow(STEP * 5 if way.kind in ["door", "shuttle", "other", "climb"] else 0.0)
	var from := Vector2i(((rect.position - body.end) / STEP).floor())
	var to := Vector2i(((rect.end - body.position) / STEP).ceil())
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var pos := Vector2(x, y) * STEP
			query.transform = Transform2D(0.0, pos + body.get_center())
			if space.intersect_shape(query, 1).is_empty() and _touches(way, {Vector2i(x, y): true}):
				return pos
	return Vector2.INF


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


## What the player's body would stand in at [param at].
func _what_blocks(region: Region, at: Vector2) -> String:
	var space := region.get_world_2d().direct_space_state
	var shape := RectangleShape2D.new()
	shape.size = body.size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = mask
	query.exclude = [player.get_rid()]
	query.transform = Transform2D(0.0, at + body.get_center())
	var names: Array[String] = []
	_only_people = true
	for hit: Dictionary in space.intersect_shape(query, 4):
		var node := hit.collider as Node
		if not node is NPC:
			_only_people = false
		if node:
			names.append("%s%s" % [region.get_path_to(node) if region.is_ancestor_of(node) else node.get_path(),
					(" at %s" % (node as Node2D).global_position.round()) if node is Node2D else ""])
	return ", ".join(names)


func helper_rect(area: Node2D) -> Rect2:
	var rect := Rect2(area.global_position, Vector2.ZERO)
	var first := true
	for shape_node: CollisionShape2D in area.find_children("*", "CollisionShape2D", false, false):
		if shape_node.shape == null:
			continue
		var r := shape_node.global_transform * shape_node.shape.get_rect()
		rect = r if first else rect.merge(r)
		first = false
	return rect


## A picture of the area's walks (the biggest green, the others loud), its
## spots (white), ways (yellow) and things (blue, red out of reach).
func _dump(region: Region, comps: Array[Dictionary], things: Array[Dictionary], path: String) -> void:
	var bounds := region.get_bounds()
	var scale := 4.0
	var image := Image.create(int(bounds.size.x / scale) + 1, int(bounds.size.y / scale) + 1, false, Image.FORMAT_RGB8)
	image.fill(Color(0.12, 0.12, 0.12))
	var here: Dictionary = info[region.region_id]
	var colors := [Color.MAGENTA, Color.ORANGE, Color.CYAN, Color.RED, Color.YELLOW]
	var whole := Rect2i(Vector2i.ZERO, image.get_size())
	for i in comps.size():
		var color: Color = Color(0.2, 0.6, 0.3) if i == here.main else colors[i % colors.size()]
		for cell: Vector2i in comps[i]:
			var p := Vector2i((Vector2(cell) * STEP - bounds.position) / scale)
			image.fill_rect(Rect2i(p, Vector2i(2, 2)).intersection(whole), color)
	for thing: Dictionary in things:
		var r: Rect2 = thing.rect
		image.fill_rect(Rect2i(Vector2i((r.position - bounds.position) / scale), Vector2i((r.size / scale).ceil()).max(Vector2i(2, 2))).intersection(whole), Color.SKY_BLUE)
	for way: Dictionary in here.ways:
		var r: Rect2 = way.rect
		image.fill_rect(Rect2i(Vector2i((r.position - bounds.position) / scale), Vector2i((r.size / scale).ceil()).max(Vector2i(3, 3))).intersection(whole), Color.YELLOW)
	for spawn: String in here.at:
		var p := Vector2i((here.at[spawn] - bounds.position) / scale)
		image.fill_rect(Rect2i(p - Vector2i.ONE, Vector2i(3, 3)).intersection(whole), Color.WHITE)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	image.save_png(path)
