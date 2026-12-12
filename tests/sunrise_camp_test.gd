extends Node
## Sunrise High Sierra Camp (scenes/regions/sunrise_camp.tscn): the camp
## stands where it should and has what the real one has, it is hike-in only
## (every way out is a long trail on foot, none a road or a seam), the trails
## join the regions they really join (Cathedral Lakes over Cathedral Pass,
## the Clouds Rest junction by the Sunrise Lakes, Little Yosemite Valley down Sunrise
## Creek) both ways, its camp file names markers the map has, and walking
## the John Muir Trail in from Cathedral Lakes arrives at the top of Long
## Meadow.
## Run: godot --headless --path . res://tests/sunrise_camp_test.tscn
## Exit code is the number of failed checks.

const REGION := "res://scenes/regions/sunrise_camp.tscn"
const CAMP_FILE := "res://data/park/high_sierra_camps/sunrise.json"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	var region: Region = load(REGION).instantiate()
	add_child(region)
	await get_tree().process_frame
	test_place(region)
	test_camp(region)
	test_trails(region)
	test_camp_file(region)
	test_neighbors()
	region.queue_free()
	await test_walk_in()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_place(region: Region) -> void:
	check(region.region_id == "sunrise_camp" and region.hub_id == "tuolumne_meadows", "Sunrise counts under Tuolumne's hub")
	check(region.geo_anchor.distance_to(Vector2(-119.4327, 37.7952)) < 0.002, "the camp is at 37.795 N, 119.433 W")
	check(Climate.elevation("sunrise_camp") == 9400, "the camp is at 9,400 feet")
	check(HighCountry.is_high("sunrise_camp"), "Sunrise has the high country's air and weather")
	check(Backcountry.is_backcountry("sunrise_camp"), "a night out at Sunrise is a night in the wilderness")


func test_camp(region: Region) -> void:
	var cabins := 0
	for child in region.entities.get_children():
		var sprite := child.get_node_or_null("Sprite") as Sprite2D
		if sprite and sprite.texture and "sunrise_tent_cabin_" in sprite.texture.resource_path:
			cabins += 1
	check(cabins == 9, "nine tent cabins (%d)" % cabins)
	var beds := 0
	for child in region.entities.get_children():
		if child is HscBed and child.camp_id == "sunrise":
			beds += 1
	check(beds == 9, "a guest's bed at every cabin door (%d)" % beds)
	for node in ["Cookhouse", "BathHouse", "CampSign", "CobbleStair", "CampFire", "Corral", "HitchRail",
			"SpringBox", "SunriseBackpackersCamp", "DinnerTriangle", "SunriseDomeWest", "SunriseDomeSouth"]:
		check(region.entities.get_node_or_null(node) != null, "the camp has its %s" % node)
	check(region.entities.get_node_or_null("SunriseBackpackersCamp") is BackcountryCamp, "backpackers can camp by the bear lockers")
	var lockers := 0
	for child in region.entities.get_children():
		if child.name.begins_with("BearLocker"):
			lockers += 1
	check(lockers >= 2, "steel bear lockers for the backpackers' food")
	# The cookhouse stands at the north end of the bench and the camp is
	# south-west of the meadow.
	var cook := region.entities.get_node("Cookhouse") as Node2D
	var camp := region.get_node("Markers/camp") as Node2D
	var meadow := region.get_node("Markers/meadow") as Node2D
	check(cook.position.y < camp.position.y, "the cookhouse is at the north end of the bench")
	check(camp.position.x < meadow.position.x and camp.position.y > meadow.position.y, "the camp is south-west of Long Meadow")
	var corral := region.get_node("Markers/corral") as Node2D
	check(corral.position.x > camp.position.x and corral.position.y < camp.position.y, "the corral is north-east of camp")


## Every way out is a long walk: no roads, no gates. North up Long Meadow,
## east down Echo Creek and west past the Sunrise Lakes are walked on (seams
## into Upper Long Meadow, Echo Creek and the Sunrise Lakes); the rest are
## long trail doors.
func test_trails(region: Region) -> void:
	var seams := {"JMTNorth": ["upper_long_meadow", "south"], "MercedLakeTrail": ["echo_creek", "west"], "SunriseLakesTrail": ["sunrise_lakes", "east"]}
	for exit in region.get_node("Exits").get_children():
		check(seams.has(exit.name) and [exit.target_region, exit.target_spawn] == seams.get(exit.name),
			"the only walk-off-the-edge exits are the JMT north up Long Meadow, the trail east to Echo Creek and the trail west past the Sunrise Lakes (%s)" % exit.name)
	check(region.get_node_or_null("Exits/JMTNorth") != null, "the John Muir Trail walks on north up Long Meadow")
	check(region.get_node_or_null("Exits/MercedLakeTrail") != null, "the Merced Lake trail walks on east to Echo Creek")
	check(region.get_node_or_null("Exits/SunriseLakesTrail") != null, "the Sunrise Lakes Trail walks on west past the lakes")
	var doors := {}
	for child in region.entities.get_children():
		if child is RegionDoor:
			doors[child.name] = child
			check(child.minutes >= 60, "%s is a long trail on foot (%d min)" % [child.name, child.minutes])
	var want := {
		"JMTSouth": ["little_yosemite_valley", "half_dome_trail"],
		"ForsythTrail": ["clouds_rest", "forsyth_trail"],
	}
	for door_name in want:
		var door: RegionDoor = doors.get(door_name)
		check(door != null and door.target_region == want[door_name][0] and door.target_spawn == want[door_name][1],
			"%s goes to %s" % [door_name, want[door_name][0]])
	for spawn in ["arrival", "north", "sunrise_lakes_trail", "jmt_south", "merced_lake_trail", "camp", "backpackers"]:
		check(region.get_node_or_null("Markers/" + spawn) != null, "Sunrise has a %s spot" % spawn)


func test_camp_file(region: Region) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CAMP_FILE))
	check(data.get("region") == "sunrise_camp" and int(data.get("elevation_ft", 0)) == 9400, "the camp file names the area and its height")
	for role in ["camp", "dining_tent", "kitchen", "corral"]:
		var marker_name: String = data.get("markers", {}).get(role, "")
		check(marker_name != "" and region.get_node_or_null("Markers/" + marker_name) != null, "the camp file's %s marker is on the map" % role)


## The neighbors' trails lead back to Sunrise, to spots it has.
func test_neighbors() -> void:
	var sunrise: Region = load(REGION).instantiate()
	for pair: Array in [["clouds_rest", "ForsythTrail"], ["little_yosemite_valley", "JMTSunriseCreek"]]:
		var door := _find_door(pair[0], pair[1])
		check(door != null and door.target_region == "sunrise_camp", "%s's %s leads to Sunrise" % pair)
		if door:
			check(sunrise.get_node_or_null("Markers/" + door.target_spawn) != null, "...arriving at %s" % door.target_spawn)
			check(door.minutes >= 60, "...a long walk (%d min)" % door.minutes)
	sunrise.free()


func _find_door(region_id: String, door_name: String) -> RegionDoor:
	for path in ["res://scenes/regions/%s.tscn", "res://scenes/story/content/%s.tscn"]:
		var scene: Node = load(path % region_id).instantiate()
		var door := scene.find_child(door_name, true, false) as RegionDoor
		if door:
			var copy := RegionDoor.new()
			copy.target_region = door.target_region
			copy.target_spawn = door.target_spawn
			copy.minutes = door.minutes
			scene.free()
			return copy
		scene.free()
	return null


func test_walk_in() -> void:
	SaveManager.save_path = "user://sunrise_camp_test_save.json"
	SaveManager.delete_save()
	# Not too fast: at 10x a slow machine takes big steps per frame.
	Engine.time_scale = 4.0
	var world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	GameClock.paused = true
	Settings.tips = false
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 8 * 60
	await world.go_to_region("upper_long_meadow", "south")
	for i in 60:
		await get_tree().process_frame
	# Arriving starts the clock again; hold it, so a slow walk can't run the
	# day out (and pass out at home) before it gets there.
	GameClock.paused = true
	GameClock.minutes = 8 * 60
	check(world.region.get_node_or_null("Exits/ToSunriseCamp") != null, "Upper Long Meadow has the John Muir Trail on down to Sunrise")
	Input.action_press("move_down")
	for i in 2400:
		await get_tree().process_frame
		GameClock.paused = true
		if world.region.region_id == "sunrise_camp" and not world._busy:
			break
	Input.action_release("move_down")
	check(world.region.region_id == "sunrise_camp", "walking the JMT down Long Meadow arrives at Sunrise, with no trip (in %s at %s, %s)"
			% [world.region.region_id, world.region.to_local(world.player.global_position), GameClock.time_string() if GameClock.has_method("time_string") else str(GameClock.minutes)])
	if world.region.region_id != "sunrise_camp":
		Engine.time_scale = 1.0
		world.queue_free()
		return
	var north := world.region.get_node("Markers/north") as Node2D
	check(world.region.to_local(world.player.global_position).y < 600.0, "...at the top of the camp's map")
	check(world.region.get_node_or_null("SunriseCampStory/SunriseSkyline") != null or world.region.find_child("SunriseSkyline", true, false) != null,
		"the peaks north up Long Meadow hang over the map")
	Engine.time_scale = 1.0
	world.queue_free()
	SaveManager.delete_save()
