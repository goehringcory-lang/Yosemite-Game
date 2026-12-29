extends Node
## Headless test of the high country's winter: the Tuolumne winter rangers
## (WinterRangers: where they are by the day and the hour, one place at a
## time, and only in winter), the four huts you can sleep in (WinterHuts:
## doors that open in winter only, Glacier Point's one doorstep with a door
## for each part of the year, a night in a bunk that leaves your food alone),
## and the rangers' two quests, the snow survey and the round of huts.
## Run: godot --headless --path . res://tests/winter_huts_test.tscn
## Exit code is the number of failed checks.

const SURVEY := "pilewski_snow_survey"
const HUTS := "pilewski_hut_to_hut"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://winter_huts_test_save.json"
	SaveManager.delete_save()
	Engine.time_scale = 20.0
	test_rangers()
	test_rounds()
	test_survey_quest()
	test_hut_quest()
	test_ways()
	await test_world()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func new_game(season: int, day := 5, hour := 12) -> void:
	NewGame.reset()
	GameClock.season = season
	GameClock.day = day
	GameClock.minutes = hour * 60
	GameClock.paused = true


func test_rangers() -> void:
	print("-- the rangers")
	for id: String in [WinterRangers.LAURA, WinterRangers.ROB]:
		var who := QuestLog.get_character(id)
		check(who != null and who.works_here_today and not who.staff and not who.visitor and not who.sources.is_empty(),
			"%s is a real ranger at work today, with sources" % id)
		check(not who in QuestLog.CHARACTERS and not who in QuestLog.STAFF and CharacterSheet.has_poses(who.sprite_sheet),
			"%s is in neither the Register's cast nor the invented staff, and has every pose" % id)
		check(not HeartScenes.SCENES.has(id) and not Memorials.can_pass(id), "%s has no made-up private life and no gravestone" % id)


func test_rounds() -> void:
	print("-- their rounds")
	new_game(GameClock.Season.SUMMER)
	check(WinterRangers.region_now() == "", "no winter rangers in summer")
	var seen := {}
	for day in range(1, 5):
		new_game(GameClock.Season.WINTER, day, 12)
		seen[WinterRangers.region_now()] = true
	check(seen.size() == WinterRangers.ROUNDS.size(), "four days take them round all four snow courses (%s)" % [seen.keys()])
	for hour in [7, 16, 22]:
		new_game(GameClock.Season.WINTER, 2, hour)
		check(WinterRangers.region_now() == WinterRangers.CABIN, "at %d:00 they are home in the cabin" % hour)
	check(QuestTarget.region_of(WinterRangers.LAURA) == WinterRangers.CABIN, "and the map looks for them there")
	for spot: Dictionary in Stewardship.spots_for("snow_survey"):
		check(spot.region in WinterRangers.ROUNDS, "the course in %s is on their rounds" % spot.region)


func _open(quest_id: String) -> void:
	for id in QuestLog.get_quest(quest_id).requires:
		QuestLog.completed.append(id)


func test_survey_quest() -> void:
	print("-- What the Snow Weighs")
	new_game(GameClock.Season.WINTER)
	check(QuestLog.available_from(WinterRangers.LAURA) == null, "not offered before Nic Fiore has passed you on skis")
	_open(SURVEY)
	check(QuestLog.available_from(WinterRangers.LAURA) == QuestLog.get_quest(SURVEY), "offered in winter once you can ski in")
	QuestLog.talk_to(WinterRangers.LAURA)
	check(QuestLog.active.has(SURVEY) and Stewardship.is_wanted("snow_survey"), "taking it opens the four courses")
	for spot: Dictionary in Stewardship.spots_for("snow_survey"):
		check(Stewardship.finish(spot.id), "cored %s" % spot.id)
	check("Laura" in QuestLog.objective_text(QuestLog.get_quest(SURVEY)), "then it says to tell Laura")
	QuestLog.talk_to(WinterRangers.LAURA)
	check(QuestLog.is_completed(SURVEY), "and Laura takes the numbers")


func test_hut_quest() -> void:
	print("-- Hut to Hut")
	new_game(GameClock.Season.WINTER)
	_open(HUTS)
	QuestLog.talk_to(WinterRangers.ROB)
	check(QuestLog.active.has(HUTS), "Rob sends you round the huts")
	var ids: Array = WinterHuts.HUTS.keys()
	for i in ids.size():
		check(WinterHuts.ability_region(WinterHuts.ALL) == WinterHuts.HUTS[ids[i]].of, "next on the map: %s" % ids[i])
		check("%d of 4" % i in QuestLog.objective_text(QuestLog.get_quest(HUTS)), "%d nights so far" % i)
		WinterHuts.stay(ids[i])
	check(QuestLog.is_unlocked(WinterHuts.ALL), "a night in all four is the round")
	QuestLog.talk_to(WinterRangers.ROB)
	check(QuestLog.is_completed(HUTS), "and Rob hears about it")


## On Nic Fiore's skis, everywhere the rangers and the huts are can be reached
## from the Valley all winter; without them the high ones can't.
func test_ways() -> void:
	new_game(GameClock.Season.WINTER, 14)
	var places: Array[String] = WinterRangers.ROUNDS.duplicate()
	for id: String in WinterHuts.HUTS:
		if not WinterHuts.HUTS[id].of in places:
			places.append(WinterHuts.HUTS[id].of)
	for region: String in WinterRangers.ROUNDS:
		Tracker._routes.clear()
		check(Tracker.route("yosemite_village", region).is_empty(), "no way to %s without the skis" % region)
	Gear.add(SkiTouring.SKIS)
	for region in places:
		Tracker._routes.clear()
		check(not Tracker.route("yosemite_village", region).is_empty(), "a way to %s on skis" % region)
	Tracker._routes.clear()


## Glacier Point in winter: the road shut, no cars, nobody about, and the ski
## hut standing where the gift shop does (WinterRim). All back in spring.
func test_rim(world: Node) -> void:
	for season in [GameClock.Season.SUMMER, GameClock.Season.WINTER, GameClock.Season.SPRING]:
		var winter: bool = season == GameClock.Season.WINTER
		var name_of: String = GameClock.SEASON_NAMES[season]
		GameClock.season = season
		GameClock.day = 9
		GameClock.minutes = 12 * 60
		GameClock.day_started.emit(9, season, 1)
		world._enter_region("glacier_point", "arrival")
		await _settle(world)
		var things: Array[Node] = world.region.entities.get_children()
		var cars := things.filter(func(n: Node) -> bool: return str(n.name).begins_with("Car"))
		check(cars.size() > 10 and cars.all(func(n: Node) -> bool: return n.visible != winter and (n.collision_layer == 0) == winter),
			"%s: %s cars at Glacier Point" % [name_of, "no" if winter else "the"])
		check(world.region.find_child("SkiHut", true, false).visible == winter and world.region.find_child("SnackStand", true, false).visible != winter,
			"%s: %s" % [name_of, "the ski hut" if winter else "the gift shop"])
		var about: Array = world.region.find_children("*", "NPC", true, false).filter(func(n: Node) -> bool: return n.is_visible_in_tree() and n.character != null)
		check(about.is_empty() == winter, "%s: %s at the rim (%s)" % [name_of, "nobody" if winter else "people", about.map(func(n: Node) -> String: return n.character.id)])
		check(Park.is_open(WinterRim.ROAD) != winter and Park.best_leg("yosemite_valley", "glacier_point").open != winter,
			"%s: the road is %s" % [name_of, "shut" if winter else "open"])
		check((QuestTarget.region_of("james_mccauley") == "curry_village") == winter, "%s: McCauley is %s" % [name_of, "down in the Valley" if winter else "at the rim"])
	check(Chongo.HAUNTS.has("glacier_point") and TrailPassers.kind_of("glacier_point") == "busy", "and it's busy again")
	GameClock.season = GameClock.Season.WINTER
	for day in range(1, 29):
		GameClock.day = day
		for hour in [9, 14]:
			GameClock.minutes = hour * 60
			if Chongo.where_now() == "glacier_point":
				check(false, "Chongo keeps off the rim in winter (day %d)" % day)


func _settle(world: Node) -> void:
	for i in 240:
		await get_tree().process_frame
		if not world._busy:
			break
	await get_tree().physics_frame
	await get_tree().physics_frame


func _reach(node: Node) -> int:
	return (node.get_node("Hitbox") as Area2D).collision_layer


func test_world() -> void:
	print("-- in the park")
	new_game(GameClock.Season.WINTER, 1, 12)
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await _settle(world)
	GameClock.paused = true
	# the rangers, each in one place at a time
	for hour in [12, 18]:
		for day in [1, 2, 3, 4]:
			GameClock.day = day
			GameClock.minutes = hour * 60
			GameClock.time_changed.emit(hour, 0)
			var there := PackedStringArray()
			for region_id: String in WinterRangers.ROUNDS + [WinterRangers.CABIN]:
				world._enter_region(region_id, "")
				await get_tree().physics_frame
				for who in ["LauraPilewski", "RobPilewski"]:
					var npc := world.region.find_child(who, true, false) as NPC
					if npc.is_here():
						await get_tree().create_timer(1.0).timeout
						check(npc.visible, "%s is there to see in %s" % [who, region_id])
						there.append(region_id)
						check(not npc.can_receive_gift(), "%s takes no gifts" % who)
						if hour == 12:
							check(not npc.test_move(npc.global_transform, Vector2.ZERO), "%s stands on open ground in %s" % [who, region_id])
			var want := WinterRangers.region_now()
			check(there == PackedStringArray([want, want]), "day %d at %d:00, both in %s (%s)" % [day, hour, want, there])
	# home time while you're looking: they set off, and come back in the morning
	GameClock.day = 1
	GameClock.minutes = 12 * 60
	world._enter_region("tuolumne_meadows", "")
	await get_tree().physics_frame
	var laura := world.region.find_child("LauraPilewski", true, false) as NPC
	GameClock.minutes = 16 * 60
	GameClock.time_changed.emit(16, 0)
	await get_tree().create_timer(4.0).timeout
	check(not laura.visible, "at four they have gone home")
	# the doors
	for id: String in WinterHuts.HUTS:
		var hut: Dictionary = WinterHuts.HUTS[id]
		var name_of := "DoorTo" + str(hut.room).to_pascal_case()
		GameClock.season = GameClock.Season.SUMMER
		GameClock.day_started.emit(1, 1, 1)
		world._enter_region(hut.of, "")
		await get_tree().physics_frame
		check(_reach(world.region.find_child(name_of, true, false)) == 0, "%s: no way in in summer" % id)
		if id == "glacier_point":
			check(_reach(world.region.find_child("DoorToGlacierSnackStand", true, false)) != 0, "Glacier Point: the snack stand is open instead")
		GameClock.season = GameClock.Season.WINTER
		GameClock.day_started.emit(1, 3, 1)
		await get_tree().physics_frame
		await get_tree().physics_frame
		check(_reach(world.region.find_child(name_of, true, false)) != 0, "%s: open the first morning of winter" % id)
		if id == "glacier_point":
			check(_reach(world.region.find_child("DoorToGlacierSnackStand", true, false)) == 0, "Glacier Point: and the snack stand isn't")
	# a night in each, with food in your pack and no canister
	for id: String in WinterHuts.HUTS:
		GameClock.season = GameClock.Season.WINTER
		GameClock.day = 6
		GameClock.minutes = 20 * 60
		var room: String = WinterHuts.HUTS[id].room
		world._enter_region(room, "door")
		await _settle(world)
		var bunk := world.region.find_child("SleepBunk1", true, false) as HutBunk
		var wake: Marker2D = world.region.get_spawn("bunk")
		check(bunk != null and bunk.hut == id and bunk.get_prompt().begins_with("Sleep"), "%s: there's a bunk" % id)
		world.player.global_position = wake.global_position
		check(not world.player.test_move(world.player.global_transform, Vector2.ZERO), "%s: room to stand by it" % id)
		var had := Inventory.count("trail_mix")
		Inventory.add("trail_mix", 6)
		WinterHuts.stay(id)
		await _settle(world)
		check(world.region.region_id == room and GameClock.day == 7 and world.player.global_position.distance_to(wake.global_position) < 40.0,
			"%s: you wake by your bunk the next morning (%s, day %d)" % [id, world.region.region_id, GameClock.day])
		check(Inventory.count("trail_mix") == had + 6, "%s: and nothing got at your food" % id)
	await test_rim(world)
	world.free()
