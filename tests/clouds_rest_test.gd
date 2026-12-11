extends Node
## Clouds Rest (scenes/regions/clouds_rest.tscn): the Sunrise Trail, the
## Forsyth Trail and the Clouds Rest Trail as they really run. The Sunrise
## Lakes junction is at the north, where the trail from Tenaya Lake arrives;
## the Clouds Rest junction is south of it; the knife-edge runs north-east to
## the summit at its south-west end, with Tenaya Canyon (the drop) on its
## north-west side. Every way out is a long trail on foot, the neighbors'
## trails lead back to spots it has, the summit is a vista you can walk up
## to, and hiking up from Little Yosemite Valley arrives at the south edge.
## Run: godot --headless --path . res://tests/clouds_rest_test.tscn
## Exit code is the number of failed checks.

const Terrain = preload("res://scripts/world/terrain.gd")
const REGION := "res://scenes/regions/clouds_rest.tscn"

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
	test_layout(region)
	test_trails(region)
	test_neighbors()
	test_vista(region)
	region.queue_free()
	await test_hike_up()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _marker(region: Region, marker_name: String) -> Vector2:
	var m := region.get_node_or_null("Markers/" + marker_name) as Node2D
	check(m != null, "Clouds Rest has a %s spot" % marker_name)
	return m.position if m else Vector2.ZERO


func test_place(region: Region) -> void:
	check(region.region_id == "clouds_rest" and region.hub_id == "tuolumne_meadows", "Clouds Rest counts under Tuolumne's hub (the Tioga Road side)")
	check(region.geo_anchor.distance_to(Vector2(-119.4897, 37.7676)) < 0.002, "Clouds Rest is at 37.768 N, 119.490 W")
	check(HighCountry.is_high("clouds_rest"), "Clouds Rest has the high country's air and weather")
	check(Backcountry.is_backcountry("clouds_rest"), "a night out at the Clouds Rest junction is a night in the wilderness")


func test_layout(region: Region) -> void:
	var north := _marker(region, "north")
	var junction := _marker(region, "junction")
	var ridge := _marker(region, "ridge")
	var summit := _marker(region, "summit")
	var south := _marker(region, "south")
	check(junction.y > north.y and absf(junction.x - north.x) < 400.0, "the Clouds Rest junction is south of the Sunrise Lakes junction, nearly due south")
	check(ridge.x < junction.x and summit.x < ridge.x and summit.y > ridge.y, "the ridge runs north-east to south-west, the summit at its south-west end")
	check(south.y > summit.y, "the trail down the south face leaves below the summit")
	# Tenaya Canyon: the drop is north-west of the ridge and the summit, and
	# none of it near the Forsyth Trail's woods.
	var view := region.find_child("CloudsRestView", true, false) as Sprite2D
	check(view != null and view.material is ShaderMaterial, "the drop past the rim shows the painted view west")
	var cliff := _terrain_at(region, summit + Vector2(-96, -128))
	check(cliff == Terrain.CLIFF, "Tenaya Canyon falls away north-west of the summit")
	check(_terrain_at(region, summit) != Terrain.CLIFF, "the summit itself is solid ground")
	check(_terrain_at(region, ridge + Vector2(-128, -160)) == Terrain.CLIFF, "the knife-edge drops into the canyon on its north-west side")
	check(_terrain_at(region, junction + Vector2(-480, 0)) != Terrain.CLIFF, "no canyon in sight of the Forsyth woods")
	for node in ["SunriseJunctionSign", "CloudsRestJunctionSign", "KnifeEdgeSign", "CloudsRestCamp"]:
		check(region.entities.get_node_or_null(node) != null, "Clouds Rest has its %s" % node)
	check(region.entities.get_node_or_null("CloudsRestCamp") is BackcountryCamp, "backpackers can camp at the Clouds Rest junction")


func _terrain_at(region: Region, p: Vector2) -> int:
	var ground := region.get_node("Ground") as TileMapLayer
	var cell := ground.local_to_map(ground.to_local(region.to_global(p)))
	return ground.get_cell_atlas_coords(cell).y


## Every way out is a long walk: no roads. The Sunrise Lakes Trail walks on
## east over a seam into the Sunrise Lakes section; the rest are trail doors.
func test_trails(region: Region) -> void:
	for exit in region.get_node("Exits").get_children():
		check(exit.name == "SunriseLakesTrail" and exit.target_region == "sunrise_lakes" and exit.target_spawn == "west",
			"the only walk-off-the-edge exit is the Sunrise Lakes Trail east into the Sunrise Lakes (%s)" % exit.name)
	check(region.get_node_or_null("Exits/SunriseLakesTrail") != null, "the Sunrise Lakes Trail walks on east past the lakes")
	var doors := {}
	for child in region.entities.get_children():
		if child is RegionDoor:
			doors[child.name] = child
			check(child.minutes >= 60, "%s is a long trail on foot (%d min)" % [child.name, child.minutes])
			check(child.closure == "tioga_road", "%s is snowed shut with the Tioga Road" % child.name)
	var want := {
		"SunriseTrailNorth": ["tenaya_lake", "sunrise_trailhead"],
		"ForsythTrail": ["sunrise_camp", "jmt_south"],
		"CloudsRestTrailSouth": ["little_yosemite_valley", "half_dome_trail"],
	}
	for door_name in want:
		var door: RegionDoor = doors.get(door_name)
		check(door != null and door.target_region == want[door_name][0] and door.target_spawn == want[door_name][1],
			"%s goes to %s" % [door_name, want[door_name][0]])


## The neighbors' trails lead here, to spots it has.
func test_neighbors() -> void:
	var here: Region = load(REGION).instantiate()
	for pair: Array in [["tenaya_lake", "SunriseLakesTrail"], ["sunrise_camp", "ForsythTrail"], ["little_yosemite_valley", "SunriseTrailUp"]]:
		var door := _find_door(pair[0], pair[1])
		check(door != null and door.target_region == "clouds_rest", "%s's %s leads to Clouds Rest" % pair)
		if door:
			check(here.get_node_or_null("Markers/" + door.target_spawn) != null, "...arriving at %s" % door.target_spawn)
			check(door.minutes >= 60, "...a long walk (%d min)" % door.minutes)
	check(_find_door("tenaya_lake", "SunriseTrailDown") == null, "Tenaya Lake no longer skips straight past Clouds Rest to Little Yosemite Valley")
	here.free()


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


func test_vista(region: Region) -> void:
	var vista: Dictionary = Vistas.get_vista("clouds_rest")
	check(not vista.is_empty() and vista.get("region") == "clouds_rest", "the summit is a vista")
	if vista.is_empty():
		return
	var pos := Vector2(vista.pos[0], vista.pos[1])
	check(pos.distance_to(region.get_node("Markers/summit").position) < 96.0, "...standing on the summit")
	check(_terrain_at(region, pos) != Terrain.CLIFF, "...on ground you can stand on")
	var ids: Array = []
	for t: Dictionary in vista.panorama.targets:
		ids.append(t.id)
	for id in ["half_dome", "mt_watkins", "tenaya_peak", "mt_hoffmann"]:
		check(id in ids, "the view from the top names %s" % id)
	var half_dome: Dictionary = vista.panorama.targets[ids.find("half_dome")]
	check(absf(float(half_dome.bearing) - 238.0) < 5.0, "Half Dome is south-west, across the head of Tenaya Canyon")


## Hiking up from Little Yosemite Valley arrives at the south edge.
func test_hike_up() -> void:
	SaveManager.save_path = "user://clouds_rest_test_save.json"
	SaveManager.delete_save()
	Engine.time_scale = 10.0
	var world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	GameClock.paused = true
	Settings.tips = false
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 8 * 60
	await world.go_to_region("little_yosemite_valley", "half_dome_trail")
	for i in 60:
		await get_tree().process_frame
	var up: RegionDoor = world.region.entities.get_node_or_null("SunriseTrailUp")
	check(up != null, "Little Yosemite Valley has the trail up Clouds Rest")
	if up:
		up.interact(world.player)
		for i in 600:
			await get_tree().process_frame
			if world.region.region_id == "clouds_rest" and not world._busy:
				break
	check(world.region.region_id == "clouds_rest", "hiking up from Little Yosemite Valley arrives on Clouds Rest")
	var south := world.region.get_node("Markers/south") as Node2D
	check(world.player.position.distance_to(south.position) < 200.0, "...at the bottom of the south face")
	Engine.time_scale = 1.0
	world.queue_free()
	SaveManager.delete_save()
