extends Node
## The high country east of Tuolumne Meadows (tools/hubs/build_tioga_pass.gd):
## Tioga Pass with Dana Meadows, the Gaylor Lakes with the Great Sierra Mine,
## and Mono Pass with the Golden Crown cabins. Each lies where it really
## does relative to the others, has what the real place has, and joins its
## neighbors both ways: the Tioga Road walks on from Tuolumne Meadows into
## Tioga Pass with no trip (a seam), and the two trails out of Tioga Pass are
## timed walks to spots the far ends have.
## Run: godot --headless --path . res://tests/tioga_pass_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	test_registries()
	test_tioga_pass()
	test_gaylor_lakes()
	test_mono_pass()
	test_links()
	await test_walk_in()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _load(id: String) -> Region:
	var region: Region = load("res://scenes/regions/%s.tscn" % id).instantiate()
	return region


func _at(region: Region, marker: String) -> Vector2:
	var node := region.get_node_or_null("Markers/" + marker) as Node2D
	check(node != null, "%s has a %s spot" % [region.region_id, marker])
	return node.position if node else Vector2.ZERO


func _door(region: Region, door_name: String) -> RegionDoor:
	return region.find_child(door_name, true, false) as RegionDoor


func test_registries() -> void:
	for id: String in ["tioga_pass", "gaylor_lakes", "mono_pass"]:
		check(HighCountry.is_high(id), "%s has the high country's air and weather" % id)
	check(Climate.elevation("tioga_pass") == 9700, "Tioga Pass and Dana Meadows are about 9,700 feet up")
	check(Climate.elevation("gaylor_lakes") > Climate.elevation("tioga_pass"), "the Gaylor Lakes are above the pass")
	check(Backcountry.is_backcountry("gaylor_lakes") and Backcountry.is_backcountry("mono_pass"), "a night at the Gaylor Lakes or Mono Pass is a night in the wilderness")


func test_tioga_pass() -> void:
	var r := _load("tioga_pass")
	check(r.hub_id == "tuolumne_meadows", "Tioga Pass counts under Tuolumne's hub")
	check(r.walk_minutes >= 60, "walking the road up from the Lodge takes the clock a while (%d min)" % r.walk_minutes)
	# east and north-east of Tuolumne Meadows
	var tm: Vector2 = load("res://scenes/regions/tuolumne_meadows.tscn").instantiate().geo_anchor
	check(r.geo_anchor.x > tm.x and r.geo_anchor.y > tm.y, "Tioga Pass is east and north of Tuolumne Meadows")
	var station := _at(r, "entrance_station")
	var meadows := _at(r, "dana_meadows")
	var mono := _at(r, "mono_pass_trailhead")
	var gaylor := _at(r, "gaylor_trailhead")
	var west := _at(r, "west")
	check(station.y < meadows.y and meadows.y < mono.y, "the gate is at the top of Dana Meadows; the Mono Pass trailhead below it")
	check(gaylor.y < mono.y and absf(gaylor.x - station.x) < 640.0, "the Gaylor Lakes trailhead is by the entrance station")
	check(gaylor.x < station.x, "...on the west side of the road")
	check(west.x < meadows.x and west.y > station.y, "the road climbs north-east from Tuolumne to the pass")
	var dana := r.get_node("Entities").get_node_or_null("MountDana") as Node2D
	var gibbs := r.get_node("Entities").get_node_or_null("MountGibbs") as Node2D
	var mammoth := r.get_node("Entities").get_node_or_null("MammothPeak") as Node2D
	check(dana != null and dana.position.x > meadows.x, "Mount Dana rises east of Dana Meadows")
	check(gibbs != null and dana != null and gibbs.position.y > dana.position.y, "Mount Gibbs is south of Dana")
	check(mammoth != null and mammoth.position.y > meadows.y, "Mammoth Peak and the Kuna Crest are south of the meadows")
	for node in ["EntranceStation", "Kiosk", "GatePierWest", "GatePierEast", "TiogaPassSign", "DanaMeadowsSign",
			"MonoPassTrailheadSign", "GaylorTrailheadSign", "DanaTrailSign", "DanaForkWater"]:
		check(r.get_node("Entities").get_node_or_null(node) != null, "Tioga Pass has its %s" % node)
	var out := r.get_node_or_null("Exits/TiogaRoadEast") as RegionExit
	check(out != null and out.target_region == "" and "outside the park" in out.message, "the road over the pass leaves the park")
	r.free()


func test_gaylor_lakes() -> void:
	var r := _load("gaylor_lakes")
	var middle := _at(r, "middle_gaylor")
	var upper := _at(r, "upper_gaylor")
	var mine := _at(r, "great_sierra_mine")
	var saddle := _at(r, "saddle")
	var arrival := _at(r, "trailhead")
	check(saddle.x < arrival.x and saddle.y < arrival.y, "the trail climbs north-west from the pass to the saddle")
	check(middle.x < saddle.x, "Middle Gaylor Lake lies west, below the saddle")
	check(upper.y < middle.y, "Upper Gaylor Lake is north of Middle Gaylor")
	check(mine.y < upper.y, "the Great Sierra Mine is north, above Upper Gaylor")
	var peak := r.get_node("Entities").get_node_or_null("GaylorPeak") as Node2D
	check(peak != null and peak.position.x > upper.x and peak.position.y < saddle.y, "Gaylor Peak is above the saddle, east of Upper Gaylor")
	var cabin := r.get_node("Entities").get_node_or_null("GreatSierraCabin")
	check(cabin != null and "stone" in String(cabin.get("text")), "the mine's cabin is of stone")
	check(r.get_node("Entities").get_node_or_null("MiddleGaylorWater") is FishingWater, "you can fish Middle Gaylor Lake")
	r.free()


func test_mono_pass() -> void:
	var r := _load("mono_pass")
	var north := _at(r, "north")
	var spill := _at(r, "spillway_junction")
	var parker := _at(r, "parker_junction")
	var pass_at := _at(r, "mono_pass")
	var crown := _at(r, "golden_crown")
	check(north.y < spill.y and spill.y < parker.y, "the trail climbs south up Parker Pass Creek past the Spillway Lake junction to the Parker Pass junction")
	check(pass_at.x > parker.x, "then east to Mono Pass")
	check(crown.y > pass_at.y and absf(crown.x - pass_at.x) < 400.0, "the Golden Crown cabins are just south of the pass")
	var gibbs := r.get_node("Entities").get_node_or_null("MountGibbs") as Node2D
	var lewis := r.get_node("Entities").get_node_or_null("MountLewis") as Node2D
	check(gibbs != null and gibbs.position.y < pass_at.y, "Mount Gibbs is north of the pass")
	check(lewis != null and lewis.position.y > pass_at.y, "Mount Lewis is south of the pass")
	var cabin := r.get_node("Entities").get_node_or_null("GoldenCrownCabin0")
	check(cabin != null and "log" in String(cabin.get("text")), "the Golden Crown cabins are of logs")
	var out := r.get_node_or_null("Exits/BloodyCanyon") as RegionExit
	check(out != null and out.target_region == "", "Bloody Canyon drops away out of the park")
	r.free()


func test_links() -> void:
	# Tuolumne Meadows and Tioga Pass lie side by side at the Tioga Road.
	var tm := _load("tuolumne_meadows")
	var east := tm.get_node_or_null("Exits/TiogaRoadEast") as RegionExit
	check(east != null and east.target_region == "tioga_pass" and east.target_spawn == "west" and east.minutes == 0,
		"Tuolumne's Tioga Road walks on east into Tioga Pass")
	check(tm.get_node_or_null("Markers/east") != null, "Tuolumne has a spot at its east edge to come back to")
	tm.free()
	for row: Dictionary in WorldStream.check_links(["tioga_pass", "tuolumne_meadows"]):
		if row.target in ["tioga_pass", "tuolumne_meadows"]:
			check(row.ok, "%s %s meets %s edge to edge %s" % [row.region, row.exit, row.target, row.why])
	# The trails out of Tioga Pass and back.
	var tp := _load("tioga_pass")
	var gl := _load("gaylor_lakes")
	var mp := _load("mono_pass")
	for link: Array in [[tp, "GaylorLakesTrail", gl], [gl, "TrailToTiogaPass", tp], [tp, "MonoPassTrail", mp], [mp, "TrailToDanaMeadows", tp]]:
		var from: Region = link[0]
		var to: Region = link[2]
		var door := _door(from, link[1])
		check(door != null and door.target_region == to.region_id, "%s's %s goes to %s" % [from.region_id, link[1], to.region_id])
		if door:
			check(to.get_node_or_null("Markers/" + door.target_spawn) != null, "...arriving at %s" % door.target_spawn)
			check(door.minutes >= 20 and door.closure == "tioga_road", "...a walk that waits for the road to open (%d min)" % door.minutes)
	tp.free()
	gl.free()
	mp.free()


func test_walk_in() -> void:
	SaveManager.save_path = "user://tioga_pass_test_save.json"
	SaveManager.delete_save()
	Engine.time_scale = 10.0
	var world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	GameClock.paused = true
	Settings.tips = false
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 8 * 60
	await world.go_to_region("tioga_pass", "west")
	for i in 60:
		await get_tree().process_frame
	check(world.region.region_id == "tioga_pass", "the road comes in at Tioga Pass's west edge")
	for i in 300:
		if world.seam and world.seam.neighbor.region_id == "tuolumne_meadows":
			break
		await get_tree().process_frame
	check(world.seam != null and world.seam.neighbor.region_id == "tuolumne_meadows", "Tuolumne Meadows lies beside the road's west end")
	Engine.time_scale = 4.0
	Input.action_press("move_left")
	for i in 1200:
		await get_tree().process_frame
		if world.region.region_id == "tuolumne_meadows":
			break
	Input.action_release("move_left")
	check(world.region.region_id == "tuolumne_meadows", "walking west down the road arrives in Tuolumne Meadows, no trip")
	Engine.time_scale = 1.0
	world.queue_free()
	SaveManager.delete_save()
