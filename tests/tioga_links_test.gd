extends Node
## Checks the ways in and out of the Tioga Road country and Hetch Hetchy
## (Crane Flat and its groves, Hetch Hetchy, White Wolf, Yosemite Creek, Ten
## Lakes, Tenaya Lake and Olmsted Point, May Lake, Tuolumne Meadows, Tioga
## Pass) pair up, both ways:
##   - every road, road stop, trail post and seam out of one of these areas,
##     or into one from a neighbour, lands on a spot the far area has;
##   - the far area has a way back, and taking it lands you back beside the
##     way you left by (not across the map);
##   - a trail takes about as long each way (climbs may take longer);
##   - every road or trail painted off a map's edge has a way out beside it,
##     so nothing you can see leads nowhere;
##   - the trails that join the Tioga Road country to the May Lake and Glen
##     Aulin trail are there: Ten Lakes round under Tuolumne Peak, and Murphy
##     Creek from Tenaya Lake;
##   - each road exit on the Tioga Road names the way it heads and the next
##     stop, so the two ends of a stretch don't both just say "Tioga Road".
## Run: godot --headless --path . res://tests/tioga_links_test.tscn
## Exit code is the number of failed checks.

const Terrain = preload("res://scripts/world/terrain.gd")
const LINE := [Terrain.ROAD, Terrain.PARKING, Terrain.BRIDGE, Terrain.TRAIL, Terrain.PAVED]
const AREAS := ["big_oak_flat_junction", "crane_flat", "tuolumne_grove", "merced_grove",
	"hetch_hetchy", "white_wolf", "yosemite_creek", "ten_lakes", "tenaya_lake", "may_lake",
	"tuolumne_meadows", "tioga_pass"]
## Neighbours whose ways into these areas are checked too.
const NEIGHBOURS := ["el_capitan_meadow", "el_portal", "pate_valley", "yosemite_point", "eagle_peak",
	"north_dome", "mcgee_lake", "glen_aulin", "clouds_rest", "snow_creek", "cathedral_lakes",
	"vogelsang", "lyell_canyon", "gaylor_lakes", "mono_pass"]
## How far the way back may land from the way you left by, in pixels.
const LAND_NEAR := 320.0
## A trail back may take this much longer, or shorter, than the trail out
## (up a canyon wall against down it).
const UPHILL := 1.4
## [area, way, area it leads to]: trails that must be there.
const MUST := [
	["ten_lakes", "McGeeLakeTrail", "mcgee_lake"],
	["mcgee_lake", "TenLakesTrail", "ten_lakes"],
	["tenaya_lake", "MurphyCreekTrail", "mcgee_lake"],
	["mcgee_lake", "MurphyCreekTrail", "tenaya_lake"],
]
## Areas whose message-only edges (a road out of the park, a use trail up a
## peak) are meant to end there: area -> way names.
const ENDS := {
	"tioga_pass": ["TiogaRoadEast", "DanaUseTrail"],
	"may_lake": ["HoffmannUseTrail"],
	"tuolumne_grove": ["ToHodgdonMeadow"],
	"merced_grove": ["ToForesta", "ToForestaFork"],
}

var failures := 0
var _regions := {}


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	var lane := {}
	for id: String in AREAS:
		lane[id] = true
	var links: Array = []
	for id: String in AREAS + NEIGHBOURS:
		links.append_array(_ways(id))
	for l: Dictionary in links:
		if l.kind == "drive" or not (lane.has(l.from) or lane.has(l.to)):
			continue
		var what := "%s.%s -> %s" % [l.from, l.name, l.to]
		var there := _region(l.to)
		check(there != null, what + ": the area is there")
		if there == null:
			continue
		var landing := there.get_spawn(l.spawn)
		check(landing != null, what + ": lands on '%s'" % l.spawn)
		var back: Array = links.filter(func(b: Dictionary) -> bool: return b.from == l.to and b.to == l.from)
		if not lane.has(l.from) and not _region(l.from):
			continue
		check(not back.is_empty(), what + ": there's a way back")
		if back.is_empty() or landing == null:
			continue
		# The way back nearest where you landed.
		var land_at := there.to_local(landing.global_position)
		back.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.distance_to(land_at) < b.at.distance_to(land_at))
		var b: Dictionary = back[0]
		if b.kind != "drive":
			var home := _region(l.from).get_spawn(b.spawn)
			var gap := INF if home == null else _region(l.from).to_local(home.global_position).distance_to(l.at)
			check(gap <= LAND_NEAR, what + ": coming back by %s lands beside it (%.0f px)" % [b.name, gap])
		if l.minutes > 0 and b.minutes > 0:
			var ratio := float(maxi(l.minutes, b.minutes)) / float(mini(l.minutes, b.minutes))
			check(ratio <= UPHILL, what + ": takes about as long each way (%d and %d min)" % [l.minutes, b.minutes])

	for m: Array in MUST:
		var found := links.filter(func(l: Dictionary) -> bool: return l.from == m[0] and l.name == m[1] and l.to == m[2])
		check(not found.is_empty(), "%s has the %s to %s" % m)

	for id: String in AREAS + ["mcgee_lake"]:
		_check_edges(id, links)

	for id: String in ["crane_flat", "white_wolf", "yosemite_creek", "tenaya_lake"]:
		for l: Dictionary in links:
			if l.from == id and l.kind == "stop":
				check(str(l.label).begins_with("Tioga Road, ") and Fingerposts.place_name(l.to) in str(l.label),
						"%s.%s says which way and to where (%s)" % [id, l.name, l.label])
	get_tree().quit(failures)


## Every road or trail on a map's outermost row or column has a way out
## (an exit, a road stop, a trail post) within a few tiles of it.
func _check_edges(id: String, links: Array) -> void:
	var region := _region(id)
	var ground := region.get_ground()
	var used := ground.get_used_rect()
	var ways: Array = []
	for node in region.find_children("*", "", true, false):
		if node is RegionExit or node is RegionDoor:
			ways.append(region.to_local((node as Node2D).global_position))
	for side in ["north", "south", "west", "east"]:
		var n := used.size.x if side in ["north", "south"] else used.size.y
		var run := []
		for i in n + 1:
			var on := false
			if i < n:
				var c := _edge_cell(used, side, i)
				on = ground.get_cell_source_id(c) >= 0 and ground.get_cell_atlas_coords(c).y in LINE
			if on:
				run.append(i)
			elif not run.is_empty():
				var a := Vector2(_edge_cell(used, side, run[0]) * 32) + Vector2(16, 16)
				var z := Vector2(_edge_cell(used, side, run[-1]) * 32) + Vector2(16, 16)
				var near := ways.any(func(w: Vector2) -> bool:
					return Geometry2D.get_closest_point_to_segment(w, a, z).distance_to(w) <= 160.0)
				check(near, "%s: the way off the %s edge at %s has a way out beside it" % [id, side, (a + z) / 2.0])
				run = []


func _edge_cell(used: Rect2i, side: String, i: int) -> Vector2i:
	match side:
		"north":
			return Vector2i(used.position.x + i, used.position.y)
		"south":
			return Vector2i(used.position.x + i, used.end.y - 1)
		"west":
			return Vector2i(used.position.x, used.position.y + i)
	return Vector2i(used.end.x - 1, used.position.y + i)


## The ways out of [param id] that lead to another area:
## {from, name, to, spawn, at, minutes, kind, label}.
func _ways(id: String) -> Array:
	var region := _region(id)
	var out: Array = []
	if region == null:
		return out
	for node in region.find_children("*", "", true, false):
		var at := region.to_local((node as Node2D).global_position) if node is Node2D else Vector2.ZERO
		if node is RegionExit:
			var e := node as RegionExit
			if e.target_region != "":
				out.append({"from": id, "name": str(e.name), "to": e.target_region, "spawn": e.target_spawn,
					"at": at, "minutes": e.minutes, "kind": "exit", "label": e.label})
			if e.stop_region != "":
				out.append({"from": id, "name": str(e.name), "to": e.stop_region, "spawn": e.stop_spawn,
					"at": at, "minutes": e.minutes, "kind": "stop", "label": e.label})
			if e.drive_to != "" and e.stop_region == "" and Park.get_hub(e.drive_to):
				# Drives on to a hub, landing where the road comes in (no spot of its own).
				var hub := Park.get_hub(e.drive_to)
				out.append({"from": id, "name": str(e.name), "to": hub.arrival_region if hub.arrival_region != "" else hub.id,
					"spawn": "", "at": at, "minutes": e.minutes, "kind": "drive", "label": e.label})
			if id in AREAS and e.target_region == "" and e.stop_region == "" and e.drive_to == "" and e.travel_to == "":
				check(str(e.name) in ENDS.get(id, []), "%s.%s ends there on purpose" % [id, e.name])
		elif node is RegionDoor:
			var d := node as RegionDoor
			if d.target_region != "" and not bool(TravelNet.graph().get(d.target_region, {}).get("indoors", false)):
				out.append({"from": id, "name": str(d.name), "to": d.target_region, "spawn": d.target_spawn,
					"at": at, "minutes": d.minutes, "kind": "door", "label": d.label})
	return out


func _region(id: String) -> Region:
	if _regions.has(id):
		return _regions[id]
	var hub := Park.get_hub(id)
	var path: String = hub.scene_path() if hub else "res://scenes/regions/%s.tscn" % id
	var region: Region = null
	if ResourceLoader.exists(path):
		region = (load(path) as PackedScene).instantiate()
		region.process_mode = Node.PROCESS_MODE_DISABLED
		region.visible = false
		add_child(region)
		StoryContent.attach(region)
	_regions[id] = region
	return region
