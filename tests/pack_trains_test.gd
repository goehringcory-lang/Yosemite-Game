extends Node
## The High Sierra Camps' mule strings and crews (PackTrains, CampCrews,
## MuleString): the packers' and crews' people are all there; a packer's
## days go round the camps (a day trip out and back, or an overnight to a
## far camp), only while the camps are open, and walk a timed trail out of
## sight; each camp's crew keeps the camp's day; and in the world the
## stables stand in Tuolumne Meadows with the packers there, mounted, five
## mules strung out behind, following where the packer walked.
## Run: godot --headless --path . res://tests/pack_trains_test.tscn
## Exit code is the number of failed checks.

const FIXTURE := "user://pack_trains_test_camps"
const LEAD := "tuolumne_packer_lead"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	SaveManager.save_path = "user://pack_trains_test_save.json"
	SaveManager.delete_save()
	test_people()
	test_timed_walk()
	test_rotation()
	test_crews()
	# the world with no camp built yet (the camps' own threads add them)
	HighSierraCamps.dir_path = FIXTURE + "_none"
	HighSierraCamps.reload()
	PackTrains.measuring = false
	Travelers.forget()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.paused = true
	Engine.time_scale = 4.0
	await test_world(world)
	Engine.time_scale = 1.0
	HighSierraCamps.dir_path = HighSierraCamps.DIR
	HighSierraCamps.reload()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_people() -> void:
	var missing := []
	var ids: Array = PackTrains.PACKERS.keys()
	for camp in HighSierraCamps.LOOP:
		for role in CampCrews.ROLES:
			ids.append("hsc_%s_%s" % [camp, role])
	for id: String in ids:
		var path := "res://data/characters/staff/%s.tres" % id
		var character: CharacterData = load(path) if ResourceLoader.exists(path) else null
		if character == null or character.sprite_sheet == null or character.idle_lines.size() < 2 \
				or not "not a historical figure" in character.bio or character.id != id:
			missing.append(id)
	check(missing.is_empty(), "every packer and crew member has a character, art and lines %s" % [missing])
	check(ResourceLoader.exists("res://assets/sprites/pack_string.png"), "the pack string has its art")


## A trail that takes time of its own is walked out of sight.
func test_timed_walk() -> void:
	Travelers.forget()
	Travelers._walks = {"links": {}, "timed": {"tuolumne_meadows": {"far_camp": ["FarTrail", "north", 120]}}}
	var a := {"region": "tuolumne_meadows", "spot": "meadow"}
	var b := {"region": "far_camp", "spot": "corral"}
	var walks := Travelers.walk_segments("x", a, b)
	check(walks.size() == 3 and walks[1].get("away", 0) == 120, "a timed trail is a stretch out of sight (%s)" % [walks])
	check(walks[0].get("b", "") == "exit:FarTrail" and walks[2].get("a", "") == "north", "walked to the trail and on from where it comes out")
	Travelers.forget()


func _write_fixture(overnight: bool) -> void:
	DirAccess.make_dir_recursive_absolute(FIXTURE)
	var camp := {
		"name": "Glen Aulin High Sierra Camp", "short": "Glen Aulin", "region": "glen_aulin",
		"elevation_ft": 7800, "lonlat": [-119.42, 37.91], "miles": 7.6, "order": 1,
		"markers": {"camp": "camp", "dining_tent": "pool", "kitchen": "white_cascade", "corral": "tuolumne_falls"},
	}
	if overnight:
		camp.mule_overnight = true
	var file := FileAccess.open(FIXTURE + "/glen_aulin.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(camp))
	file.close()
	HighSierraCamps.dir_path = FIXTURE
	HighSierraCamps.reload()
	Travelers.forget()


func test_rotation() -> void:
	# no camps: the packers keep to the stables
	HighSierraCamps.dir_path = FIXTURE + "_none"
	HighSierraCamps.reload()
	Travelers.forget()
	var plan: Dictionary = Travelers.plans().get(LEAD, {})
	check(plan.get("rotation", []).size() == 1 and plan.rotation[0].size() == 1, "with no camp to pack for, a packer's day is at the stables")
	check(plan.get("string", 0) == 5, "with a string of five mules")

	PackTrains.measuring = true
	_write_fixture(false)
	plan = Travelers.plans().get(LEAD, {})
	check(plan.get("rotation", []).size() == 2, "one camp: a trip, and a day at the stables")
	check(Travelers.plans()["tuolumne_packer"].rotation[0].size() == 1, "the two strings go out on different days")
	var trip: Array = plan.get("rotation", [[]])[0]
	check(trip.size() == 3 and trip[1].region == "glen_aulin" and trip[1].spot == "tuolumne_falls",
		"a day trip: stables, the camp's corral, back (%s)" % [trip.map(func(s): return s.spot)])
	var day := Travelers.day_of(LEAD, GameClock.Season.SUMMER, false, 5, 0)
	var regions := day.map(func(s: Dictionary) -> String: return s.region)
	check("glen_aulin" in regions and regions[0] == "tuolumne_meadows" and regions[-1] == "tuolumne_meadows",
		"they walk from the stables to the camp and home again (%s)" % [regions])
	check(Travelers.day_of(LEAD, GameClock.Season.SUMMER, true, 5, 0).size() == day.size(), "rain or shine")
	var fall_late := Travelers.day_of(LEAD, GameClock.Season.FALL, false, 20, 0)
	check(fall_late.size() == 1 and fall_late[0].get("rest", false) and fall_late[0].region == "tuolumne_meadows",
		"once the camps close, the packers stay at the stables")
	check(Travelers.day_of(LEAD, GameClock.Season.WINTER, false, 5, 0).is_empty(), "and in winter they're gone")
	check(Travelers.day_of(LEAD, GameClock.Season.FALL, false, 3, 0).size() == day.size(), "but early in fall the strings still run")

	_write_fixture(true)
	plan = Travelers.plans().get(LEAD, {})
	check(plan.get("rotation", []).size() == 3, "a far camp is two days (and the day at the stables)")
	var out: Array = Travelers.day_of(LEAD, GameClock.Season.SUMMER, false, 5, 0)
	var back: Array = Travelers.day_of(LEAD, GameClock.Season.SUMMER, false, 5, 1)
	check(out[-1].region == "glen_aulin" and back[0].region == "glen_aulin" and back[-1].region == "tuolumne_meadows",
		"out one day, the night at the camp, home the next")


func test_crews() -> void:
	_write_fixture(false)
	var plans := Travelers.plans()
	for role in CampCrews.ROLES:
		var id := "hsc_glen_aulin_%s" % role
		check(plans.has(id), "the %s works at Glen Aulin" % role)
	var cook: Dictionary = plans.get("hsc_glen_aulin_cook", {})
	check(not cook.is_empty() and cook.stops[0].spot == "white_cascade" and cook.stops[0].at == "5:00", "the cook's in the kitchen at five")
	var helper: Dictionary = plans.get("hsc_glen_aulin_housekeeper", {})
	check(helper.stops.any(func(s: Dictionary) -> bool: return s.spot == "tuolumne_falls"), "the housekeeper helps unload at the corral")
	check(Travelers.day_of("hsc_glen_aulin_manager", GameClock.Season.WINTER, false, 1, 0).is_empty(), "nobody's at camp in winter")
	check(not Travelers.day_of("hsc_glen_aulin_manager", GameClock.Season.SUMMER, false, 1, 0).is_empty(), "everyone's there in summer")
	check(not plans.has("hsc_may_lake_cook"), "no crew for a camp with no area")
	# the first crew member you talk to at a camp offers a ladle shot, once
	check(CampCrews.crew_of("hsc_merced_lake_housekeeper") == {"camp": "merced_lake", "role": "housekeeper"}, "a crew id names its camp and job")
	check(CampCrews.crew_of(LEAD).is_empty(), "a packer isn't camp crew")
	QuestLog.unlocks.erase("hsc_ladle_glen_aulin")
	check(CampCrews.offers_ladle("hsc_glen_aulin_cook") and CampCrews.offers_ladle("hsc_glen_aulin_manager"), "anyone at a new camp offers a ladle shot")
	QuestLog.mark_event("hsc_ladle_glen_aulin")
	check(not CampCrews.offers_ladle("hsc_glen_aulin_manager"), "and once that camp has asked, nobody there asks again")
	check(CampCrews.offers_ladle("hsc_vogelsang_cook"), "while the next camp still will")
	for role: String in CampCrews.ROLES:
		check(CampCrews.LADLE_OFFER.has(role), "the %s has a way of asking" % role)
	# May Lake is run by a couple, Brian and Jenn Shoor, with lines of their own
	check((load("res://data/characters/staff/hsc_may_lake_manager.tres") as CharacterData).display_name == "Brian Shoor", "Brian Shoor manages May Lake")
	check((load("res://data/characters/staff/hsc_may_lake_cook.tres") as CharacterData).display_name == "Jenn Shoor", "Jenn Shoor cooks at May Lake")
	for id: String in CampCrews.CREW_LINES:
		check(CampCrews.crew_of(id) != {} and ResourceLoader.exists("res://data/characters/staff/%s.tres" % id), "%s's own lines belong to real crew" % id)
	PackTrains.measuring = false
	Travelers.forget()


func _walker(world: Node, id: String) -> Traveler:
	for node in world.get_children():
		if node is Travelers:
			for walker: Traveler in node.walkers():
				if is_instance_valid(walker) and walker.plan_id == id:
					return walker
	return null


func test_world(world: Node) -> void:
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 4
	await world.go_to_region("tuolumne_meadows", PackTrains.STABLES_SPOT)
	GameClock.paused = true
	GameClock.minutes = 7 * 60
	GameClock._elapsed = 0.0
	Travelers.forget()
	for i in 20:
		await get_tree().physics_frame
	var region: Region = world.region
	check(region.entities.has_node("TuolumneStables"), "the stables stand in Tuolumne Meadows")
	check(region.get_spawn(PackTrains.STABLES_SPOT) != null, "with the spot the strings leave from")
	var packer := _walker(world, LEAD)
	check(packer != null, "the lead packer is at the stables")
	if packer == null:
		return
	var string := packer.get_node_or_null("MuleString") as MuleString
	check(string != null and string._mules.size() == 5, "with five mules")
	check(packer._sprite == null or not packer._sprite.visible, "riding, not walking")
	# walk the packer along and the mules follow in line
	var start := packer.global_position
	for i in 60:
		packer.global_position = start + Vector2(i * 3.0, 0)
		await get_tree().physics_frame
	var first: Vector2 = string._mules[0].global_position
	var last: Vector2 = string._mules[4].global_position
	check(absf(packer.global_position.x - first.x - MuleString.FIRST) < 6.0, "the first mule follows a length behind (%s)" % (packer.global_position.x - first.x))
	check(absf(first.x - last.x - MuleString.SPACING * 4) < 6.0 and absf(last.y - start.y) < 2.0, "and the rest in line where the packer walked")
	check(not string._mules[0].flip_h, "facing the way they go")
	packer.global_position = start
	var line := packer.line_now()
	check(line in PackTrains.RESTING or line in packer.character.idle_lines, "with no camps yet, the packer has the day off (%s)" % line)
	await _test_player_near(world, packer, string)


## Standing about, the packer turns to look at you as you come near (NPC's
## _notice_player). The string stays put: the mules don't swing from one
## side of the horse to the other as you walk round them.
func _test_player_near(world: Node, packer: Traveler, string: MuleString) -> void:
	var player: Node2D = world.player
	var here := packer.global_position
	for i in 10:
		await get_tree().physics_frame
	var side := signf(string._mules[0].global_position.x - here.x)
	var horse_flip := string._horse.flip_h
	var swings := 0
	var flips := 0
	for at: Vector2 in [Vector2(40, 0), Vector2(-40, 0), Vector2(0, 40), Vector2(40, -10), Vector2(-40, 10)]:
		player.global_position = here + at
		for i in 12:
			await get_tree().physics_frame
			if signf(string._mules[0].global_position.x - here.x) != side:
				swings += 1
			if string._horse.flip_h != horse_flip:
				flips += 1
	check(swings == 0, "the mules stay on their side as you walk round the packer (%d ticks swung)" % swings)
	check(flips == 0, "and the horse keeps facing the same way (%d ticks flipped)" % flips)
	player.global_position = here + Vector2(0, 300)
