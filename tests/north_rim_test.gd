extends Node
## Tests the Valley's north rim: the Yosemite Falls Trail from Camp 4, the
## top of the falls (Yosemite Point), Eagle Peak and El Capitan, and North
## Dome. Their links walk edge to edge (seams), the trail post behind Camp 4
## leads up, each lookout has a scenic viewer with a view, and each area
## knows its height.
## Run: godot --headless --path . res://tests/north_rim_test.tscn
## Exit code is the number of failed checks.

const REGIONS := ["yosemite_falls_trail", "yosemite_point", "eagle_peak", "north_dome"]
## [region, exit, target region, target spawn]: the walking links.
const SEAMS := [
	["yosemite_falls_trail", "ToYosemitePoint", "yosemite_point", "south"],
	["yosemite_point", "ToFallsTrail", "yosemite_falls_trail", "north"],
	["yosemite_point", "ToEaglePeak", "eagle_peak", "east"],
	["eagle_peak", "ToYosemitePoint", "yosemite_point", "west"],
	["yosemite_point", "ToNorthDome", "north_dome", "west"],
	["north_dome", "ToYosemitePoint", "yosemite_point", "east"],
]
## [region, viewer node, view].
const VIEWERS := [
	["yosemite_falls_trail", "ColumbiaRockViewer", "columbia_rock"],
	["yosemite_point", "YosemitePointViewer", "yosemite_point"],
	["eagle_peak", "EaglePeakViewer", "eagle_peak"],
	["eagle_peak", "ElCapitanViewer", "el_capitan_summit"],
	["north_dome", "NorthDomeViewer", "north_dome"],
]

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://north_rim_test_save.json"
	SaveManager.delete_save()
	Engine.time_scale = 20.0
	_check_scenes()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child.call_deferred(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.paused = true
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 9 * 60
	await _check_camp_four(world)
	await _check_walk_up(world)
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _check_scenes() -> void:
	for id: String in REGIONS:
		var scene := load("res://scenes/regions/%s.tscn" % id) as PackedScene
		check(scene != null, "%s has a scene" % id)
		if scene == null:
			continue
		var region := scene.instantiate() as Region
		check(region.region_id == id, "%s's region id is its own" % id)
		check(region.hub_id == "yosemite_valley", "%s counts under the Valley" % id)
		check(region.walk_minutes > 0, "%s costs time to walk (%d min)" % [id, region.walk_minutes])
		check(Climate.ELEVATION.has(id) and Climate.ELEVATION[id] >= 4500, "%s has the rim's height for its weather" % id)
		region.free()
	for seam: Array in SEAMS:
		var region := (load("res://scenes/regions/%s.tscn" % seam[0]) as PackedScene).instantiate() as Region
		var exit := region.find_child(seam[1], true, false) as RegionExit
		check(exit != null and exit.target_region == seam[2] and exit.target_spawn == seam[3] and exit.minutes == 0,
			"%s's %s walks on into %s" % seam.slice(0, 3))
		region.free()
	var links := WorldStream.check_links(REGIONS)
	for link: Dictionary in links:
		check(link.ok, "%s's %s meets %s edge to edge%s" % [link.region, link.exit, link.target, "" if link.ok else ": " + str(link.why)])
	for v: Array in VIEWERS:
		check(BinocularView.VIEWS.has(v[2]), "the '%s' view exists" % v[2])
		var region := (load("res://scenes/regions/%s.tscn" % v[0]) as PackedScene).instantiate() as Region
		var viewer := region.find_child(v[1], true, false)
		check(viewer is ScenicViewer and viewer.get("view") == v[2], "%s has %s looking at '%s'" % v)
		region.free()
	# the pack trail between North Dome and Snow Creek, both ways
	for pair: Array in [["north_dome", "SnowCreekTrail", "snow_creek", "north_dome_trail"],
			["snow_creek", "NorthDomeTrail", "north_dome", "snow_creek_trail"]]:
		var path := "res://scenes/regions/%s.tscn" % pair[0]
		if not ResourceLoader.exists(path):
			continue
		var region := (load(path) as PackedScene).instantiate() as Region
		var door := region.find_child(pair[1], true, false) as RegionDoor
		check(door != null and door.target_region == pair[2] and door.target_spawn == pair[3] and door.minutes == 75,
			"%s's %s leads to %s" % pair.slice(0, 3))
		region.free()
		var target := (load("res://scenes/regions/%s.tscn" % pair[2]) as PackedScene).instantiate() as Region
		check(target.get_spawn(pair[3]) != null, "%s has the %s spawn" % [pair[2], pair[3]])
		target.free()
	# The trails the rim's signs point to on the Tioga Road, both ways: the
	# Porcupine Creek Trail from North Dome and the El Capitan Trail from
	# Eagle Peak (their Tioga Road ends are laid over those areas' scenes).
	for pair: Array in [["north_dome", "PorcupineCreekTrail", "yosemite_creek", "porcupine_trail"],
			["yosemite_creek", "PorcupineCreekTrail", "north_dome", "porcupine_trail"],
			["eagle_peak", "ElCapitanTrail", "crane_flat", "el_capitan_trail"],
			["crane_flat", "ElCapitanTrail", "eagle_peak", "el_capitan_trail"]]:
		var from := _with_story(pair[0])
		var door := from.find_child(pair[1], true, false) as RegionDoor
		check(door != null and door.target_region == pair[2] and door.target_spawn == pair[3] and door.minutes > 0,
			"%s's %s leads to %s" % pair.slice(0, 3))
		from.queue_free()
		var to := _with_story(pair[2])
		check(to.get_spawn(pair[3]) != null, "%s has the %s spawn" % [pair[2], pair[3]])
		to.queue_free()
	check("yosemite_point" in Discoveries.VIEWPOINTS and "eagle_peak" in Discoveries.VIEWPOINTS,
		"Yosemite Point and Eagle Peak look over the whole Valley")


## The trail post behind Camp 4 leads up the Yosemite Falls Trail, and the
## post at the trail's foot leads back.
func _check_camp_four(world: Node) -> void:
	await world.go_to_region("yosemite_village", "falls_trailhead")
	await _settle(world)
	check(world.region.region_id == "yosemite_village", "arrives behind Camp 4")
	var door := world.region.find_child("YosemiteFallsTrail", true, false) as RegionDoor
	check(door != null and door.target_region == "yosemite_falls_trail" and door.target_spawn == "trailhead",
		"Camp 4 has the trail post up the Yosemite Falls Trail")
	if door == null:
		return
	check(world.player.global_position.distance_to(door.global_position) < 96.0, "the spawn is beside the trail post")
	door.interact(world.player)
	await _wait_region(world, "yosemite_falls_trail")
	check(world.region.region_id == "yosemite_falls_trail", "the trail post goes up the Yosemite Falls Trail")
	var down := world.region.find_child("CampFourTrail", true, false) as RegionDoor
	check(down != null and down.target_region == "yosemite_village" and down.target_spawn == "falls_trailhead",
		"the foot of the trail leads back to Camp 4")
	check(world.region.get_node_or_null("UpperYosemiteFall") is AnimatedSprite2D, "Upper Yosemite Fall pours down beside the trail")


## Each area arrives where it should, and its features are there.
func _check_walk_up(world: Node) -> void:
	for step: Array in [["yosemite_point", "south", "FallsTopSign"], ["eagle_peak", "east", "ElCapitanSign"],
			["north_dome", "west", "IndianRockArch"], ["yosemite_falls_trail", "north", "ColumbiaRockSign"]]:
		await world.go_to_region(step[0], step[1])
		await _settle(world)
		check(world.region.region_id == step[0], "arrives at %s/%s" % [step[0], step[1]])
		check(world.region.find_child(step[2], true, false) != null, "%s has its %s" % [step[0], step[2]])


func _settle(world: Node) -> void:
	await get_tree().process_frame
	while world._busy:
		await get_tree().process_frame


func _wait_region(world: Node, expected: String) -> void:
	for _i in 600:
		await get_tree().process_frame
		if not world._busy and world.region and world.region.region_id == expected:
			break


## Region [param id] with its story overlays laid over it, as the world sets
## it up (some trail doors and their spots live in the overlays).
func _with_story(id: String) -> Region:
	var region := (load("res://scenes/regions/%s.tscn" % id) as PackedScene).instantiate() as Region
	add_child(region)
	StoryContent.attach(region)
	remove_child(region)
	return region
