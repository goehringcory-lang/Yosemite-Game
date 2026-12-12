extends Node
## Headless test of the western Tioga Road country (tools/hubs/build_white_wolf.gd):
## White Wolf with Lukens and Harden Lakes, the Yosemite Creek / Ten Lakes
## trailhead, and the Ten Lakes basin. Checks the places are where the real
## ones are (all north of the road, Lukens east of the lodge, Harden north-
## west), the trail posts both ways with their times, the winter closure on
## the way back down, and the registries that know the new areas.
## Run: godot --headless --path . res://tests/white_wolf_test.tscn

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://white_wolf_test_save.json"
	SaveManager.delete_save()
	Engine.time_scale = 20.0
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child.call_deferred(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.paused = true
	NewGame.reset()
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 10
	GameClock.minutes = 8 * 60

	await test_layout(world)
	await test_trails(world)
	test_registries()

	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _spot(world: Node, name: String) -> Vector2:
	var s: Node2D = world.region.get_spawn(name)
	return s.position if s else Vector2(-1, -1)


func test_layout(world: Node) -> void:
	await world.go_to_region("white_wolf", "arrival")
	check(world.region.region_id == "white_wolf" and world.region.hub_id == "tuolumne_meadows", "White Wolf is a region in the high country's hub")
	var road_y: float = (world.region.get_node("Exits/TiogaRoadWest") as Node2D).position.y
	var lodge := _spot(world, "lodge")
	for spot in ["lodge", "campground", "lukens_lake", "harden_lake", "pate_valley_trail"]:
		check(_spot(world, spot).y < road_y - 300.0, "%s lies north of the Tioga Road" % spot)
	check(_spot(world, "lukens_lake").x > lodge.x + 1500.0, "Lukens Lake is east of the lodge")
	check(_spot(world, "harden_lake").x < lodge.x and _spot(world, "harden_lake").y < lodge.y, "Harden Lake is north-west of the lodge")
	check(_spot(world, "lukens_meadow").x > _spot(world, "lukens_lake").x, "the Lukens meadow is at the lake's east end")
	check(world.region.entities.get_node_or_null("WhiteWolfLodge") != null, "the lodge stands on the meadow")
	await world.go_to_region("ten_lakes", "arrival")
	check(_spot(world, "grant_lakes").y > _spot(world, "pass").y and _spot(world, "lakes").x > _spot(world, "pass").x,
		"from the pass, the Grant Lakes lie south and the Ten Lakes east")


func _door(world: Node, name: String) -> RegionDoor:
	return world.region.entities.get_node_or_null(name) as RegionDoor


func _wait_region(world: Node, id: String) -> void:
	for i in 900:
		if world.region.region_id == id and not world._busy:
			return
		await get_tree().process_frame


func test_trails(world: Node) -> void:
	# White Wolf east past Lukens Lake to Ten Lakes, and back to Yosemite Creek.
	await world.go_to_region("white_wolf", "ten_lakes_trail")
	var door := _door(world, "TenLakesTrail")
	check(door != null and door.target_region == "ten_lakes" and door.target_spawn == "white_wolf_trail" and door.minutes == 190,
		"White Wolf has the trail on east to Ten Lakes (190 min)")
	var before := GameClock.minutes
	door.interact(world.player)
	await _wait_region(world, "ten_lakes")
	check(world.region.region_id == "ten_lakes" and GameClock.minutes - before >= 190, "walking it reaches the Ten Lakes basin (%d min)" % (GameClock.minutes - before))
	var down := _door(world, "YosemiteCreekTrail")
	check(down != null and down.target_region == "yosemite_creek" and down.closure == "tioga_road", "the trail down to the Tioga Road at Yosemite Creek")
	# Caught up here by the first snow, the way down still goes (the snow
	# keeps people out, never in: HighCountry.snow_lets_out)...
	GameClock.season = GameClock.Season.WINTER
	GameClock.minutes = 8 * 60
	down.interact(world.player)
	await _wait_region(world, "yosemite_creek")
	check(world.region.region_id == "yosemite_creek", "it comes down to the Ten Lakes trailhead, even once the snow has shut the road")
	var up := _door(world, "TenLakesTrail")
	check(up != null and up.target_region == "ten_lakes" and up.target_spawn == "yosemite_creek_trail" and up.minutes == 130 and up.closure == "tioga_road",
		"the trailhead's trail climbs to Ten Lakes (130 min, shut with the road)")
	# ...but the way up into the backcountry doesn't
	up.interact(world.player)
	await get_tree().process_frame
	check(world.region.region_id == "yosemite_creek", "and in winter it won't take you up into the snow")
	GameClock.season = GameClock.Season.SUMMER
	var falls := _door(world, "YosemiteCreekTrail")
	check(falls != null and falls.target_region == "yosemite_point" and falls.target_spawn == "yosemite_creek_trail" and falls.minutes == 200,
		"the Yosemite Creek trail leaves south for the top of the falls (200 min)")
	GameClock.minutes = 8 * 60
	falls.interact(world.player)
	await _wait_region(world, "yosemite_point")
	check(world.region.region_id == "yosemite_point", "walking it reaches the top of Yosemite Falls")
	var creek := _door(world, "YosemiteCreekTrail")
	check(creek != null and creek.target_region == "yosemite_creek" and creek.target_spawn == "falls_trail" and creek.closure == "tioga_road",
		"and the trail up the creek climbs back to the Tioga Road (shut with the road)")
	GameClock.minutes = 8 * 60
	creek.interact(world.player)
	await _wait_region(world, "yosemite_creek")
	check(world.region.region_id == "yosemite_creek", "back up at the Ten Lakes trailhead")
	# North-west off the rim from White Wolf down to Pate Valley, and back up.
	GameClock.minutes = 8 * 60
	await world.go_to_region("white_wolf", "pate_valley_trail")
	var pate := _door(world, "PateValleyTrail")
	check(pate != null and pate.target_region == "pate_valley" and pate.target_spawn == "white_wolf_trail" and pate.minutes == 270,
		"White Wolf has the trail down to Pate Valley (270 min)")
	pate.interact(world.player)
	await _wait_region(world, "pate_valley")
	check(world.region.region_id == "pate_valley", "walking it reaches Pate Valley")
	var rim := _door(world, "WhiteWolfTrail")
	check(rim != null and rim.target_region == "white_wolf" and rim.target_spawn == "pate_valley_trail" and rim.minutes == 360 and rim.closure == "tioga_road",
		"Pate Valley's trail climbs back to White Wolf (360 min, shut with the road)")
	GameClock.minutes = 8 * 60
	rim.interact(world.player)
	await _wait_region(world, "white_wolf")
	check(world.region.region_id == "white_wolf", "and it comes back up to White Wolf")


func test_registries() -> void:
	for id in ["white_wolf", "yosemite_creek", "ten_lakes"]:
		check(HighCountry.is_high(id), "%s has the high country's air" % id)
		check(Climate.ELEVATION.has(id), "%s has its elevation" % id)
	check("ten_lakes" in Backcountry.REGIONS and not "white_wolf" in Backcountry.REGIONS, "Ten Lakes is wilderness; White Wolf is not")
	var ids := []
	for p: Dictionary in Trailheads.all():
		ids.append(p.id)
	for id in ["white_wolf", "lukens_lake_trailhead", "ten_lakes_trailhead", "ten_lakes"]:
		check(id in ids, "fast travel knows %s" % id)
