extends Node
## Checks the days the main cast keep (Routines, data/park/routines.json):
## each is written for someone placed in that region, every stop of every
## day (the usual one, wet, snow, festival) is a spot there that can be
## walked to from their own spot, every day has a meal and ends in bed, on
## any day but a festival they're at their own spot through the middle of
## the day (so the Journal's "where to find them" holds and a quest is never
## held up), nobody leaves their region, and the Native characters keep to
## what was reviewed. Then that the right day is picked for the weather and
## the festivals, that a jump of the clock puts people where the new hour
## has them, and that Routines.where_now answers without the region loaded.
## Run: godot --headless --path . res://tests/routines_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://routines_test_save.json"
	SaveManager.delete_save()
	GameClock.paused = true
	test_data()
	var by_region := {}
	for id: String in Routines.data():
		if id.begins_with("_"):
			continue
		for region_id: String in Routines.regions_of(id):
			by_region[region_id] = by_region.get(region_id, []) + [id]
	for region_id: String in by_region:
		await test_region(region_id, by_region[region_id])
	await test_days()
	test_quest_card()
	SaveManager.delete_save()
	print("OK: %d failure(s)" % failures if failures == 0 else "FAILED: %d failure(s)" % failures)
	get_tree().quit(failures)


func test_data() -> void:
	var people := 0
	var festival_ids := []
	for festival: Dictionary in Festivals.all():
		festival_ids.append(festival.id)
	for id: String in Routines.data():
		if id.begins_with("_"):
			continue
		people += 1
		check(QuestLog.get_character(id) != null, "%s is one of the cast" % id)
		check(not IdleHabits.REVIEWED.has(id), "%s's day isn't one awaiting tribal review" % id)
		for region_id: String in Routines.regions_of(id):
			for kind: String in Routines.kinds(id, region_id):
				check(kind in ["day", "wet", "snow"] or festival_ids.has(kind), "%s in %s: '%s' is a kind of day" % [id, region_id, kind])
				var lines: Array = Routines.data()[id][region_id][kind]
				var stops := Routines.stops_of(id, region_id, kind)
				check(stops.size() == lines.size() and stops.size() >= 3, "%s in %s: every stop of the %s day reads (%d)" % [id, region_id, kind, stops.size()])
				var doing: Array = stops.map(func(s: Array) -> String: return s[2])
				check(doing.all(func(a: String) -> bool: return Routines.ACTIVITIES.has(a)), "%s in %s: the %s day's activities are known %s" % [id, region_id, kind, doing])
				check(doing.has("meal"), "%s in %s: the %s day has a meal" % [id, region_id, kind])
				check(doing[doing.size() - 1] == "bed" and doing.count("bed") == 1, "%s in %s: the %s day ends in bed" % [id, region_id, kind])
				check(stops[stops.size() - 1][0] >= 20 * 60, "%s in %s: bed no earlier than 8 PM on the %s day" % [id, region_id, kind])
				# On any day but a festival, they're at their own spot through
				# the middle of the day (their day's first stop).
				if not festival_ids.has(kind):
					var own: String = Routines.stops_of(id, region_id, "day")[0][1]
					for hour: int in Routines.MIDDAY_HOURS:
						var at: Array = stops[Routines.stop_at(stops, hour * 60)]
						check(at[1] == own, "%s in %s: at %s at %d:00 on the %s day" % [id, region_id, own, hour, kind])
	check(people >= 15, "the main cast keep a day (%d people)" % people)


func _npc(region: Region, character_id: String) -> NPC:
	for node in region.find_children("*", "NPC", true, false):
		var npc := node as NPC
		if npc.character and npc.character.id == character_id:
			return npc
	return null


func test_region(region_id: String, ids: Array) -> void:
	var hub := Park.get_hub(region_id)
	var path: String = hub.scene_path() if hub else "res://scenes/regions/%s.tscn" % region_id
	var region: Region = (load(path) as PackedScene).instantiate()
	add_child(region)
	StoryContent.attach(region)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var grid := WalkGrid.of(region)
	for id: String in ids:
		var npc := _npc(region, id)
		check(npc != null, "%s: %s is placed there" % [region_id, id])
		if npc == null:
			continue
		check(npc._routine_region == region_id, "%s: %s keeps their routine there" % [region_id, id])
		var day := Routines.stops_of(id, region_id, "day")
		check(day[0][1] == npc.spot, "%s: %s's day starts at their spot (%s)" % [region_id, id, npc.spot])
		var own := region.get_spawn(npc.spot)
		if own == null:
			check(false, "%s: %s's spot '%s' is there" % [region_id, id, npc.spot])
			continue
		var from := grid.nearest_open(own.global_position + npc.offset)
		var missing := []
		var cut_off := []
		for kind: String in Routines.kinds(id, region_id):
			for stop: Array in Routines.stops_of(id, region_id, kind):
				var marker := region.get_spawn(stop[1])
				if marker == null:
					missing.append("%s (%s)" % [stop[1], kind])
					continue
				var to := grid.nearest_open(marker.global_position)
				var route := grid.route(from, to)
				if to.distance_to(marker.global_position) > 64.0 or route.is_empty() or route[route.size() - 1].distance_to(to) > 64.0:
					if not cut_off.has(stop[1]):
						cut_off.append(stop[1])
		check(missing.is_empty(), "%s: every stop of %s's days is a spot there %s" % [region_id, id, missing])
		check(cut_off.is_empty(), "%s: every stop of %s's days can be walked to from their spot %s" % [region_id, id, cut_off])
	remove_child(region)
	region.free()


## A date whose weather in [param region_id] passes [param test].
func _find_day(region_id: String, test: Callable) -> Array:
	for season in 4:
		for day in range(1, 29):
			GameClock.season = season
			GameClock.day = day
			if Festivals.today().is_empty() and test.call(Weather.at(region_id)):
				return [season, day]
	return []


func test_days() -> void:
	GameClock.year = 1
	# Rain in the Valley: Ansel stays in the darkroom and skips the fire.
	var wet := _find_day("yosemite_village", func(w: Dictionary) -> bool: return float(w.rain) > 0.5)
	check(not wet.is_empty(), "a rainy day in the Valley to try")
	check(Routines.day_kind("ansel_adams", "yosemite_village") == "wet", "on a rainy day Ansel Adams keeps his wet day")
	GameClock.minutes = 20 * 60
	var evening := Routines.where_now("ansel_adams")
	check(evening.spot == "bests_studio" and evening.activity == "porch", "and at 8 PM he's under cover at Best's Studio, not the fire (%s)" % evening)
	# Snow: out at dawn for the snow on the trees.
	var snowy := _find_day("yosemite_village", func(w: Dictionary) -> bool: return float(w.snow) > 0.5)
	check(not snowy.is_empty(), "a snowy day in the Valley to try")
	check(Routines.day_kind("ansel_adams", "yosemite_village") == "snow", "on a snowy day he keeps his snow day")
	GameClock.minutes = 7 * 60
	check(Routines.where_now("ansel_adams").spot == "cooks_meadow", "and is out in Cook's Meadow at 7 AM")
	# Festivals: the Fourth at Camp Curry draws Jules to the plaza.
	var fourth := Festivals.get_festival("fourth_of_july")
	GameClock.season = fourth.season
	GameClock.day = fourth.day
	check(Routines.day_kind("jules_eichorn", "curry_village") == "fourth_of_july", "on the Fourth Jules Eichorn keeps the festival's day")
	GameClock.minutes = 18 * 60
	var jules := Routines.where_now("jules_eichorn")
	check(jules.region == "curry_village" and jules.spot == "plaza" and jules.activity == "festival", "and is at the plaza at 6 PM (%s)" % jules)
	check(Routines.day_kind("ansel_adams", "yosemite_village") == "day", "someone with no festival day keeps their usual one")
	# The usual day: a meal at noon and bed at night, by the data alone.
	var dry := _find_day("yosemite_village", func(w: Dictionary) -> bool: return float(w.rain) == 0.0 and float(w.snow) == 0.0)
	check(not dry.is_empty(), "a dry day to try")
	GameClock.minutes = 12 * 60 + 15
	var noon := Routines.where_now("ansel_adams")
	check(noon.spot == "degnans_bakery" and noon.activity == "meal" and noon.label == "Degnan's Bakery", "at noon Ansel eats at Degnan's (%s)" % noon)
	GameClock.minutes = 2 * 60
	var night := Routines.where_now("ansel_adams")
	check(night.spot == "bests_studio" and night.activity == "bed", "at 2 AM he's turned in at Best's Studio (%s)" % night)
	check(Routines.where_now("enid_michael", "glacier_point").region == "glacier_point", "with a node in two places, where_now answers for the one asked")
	check(Routines.where_now("tenaya").is_empty(), "someone with no routine has no where_now")
	# In the world: today's day is picked, and a jump of the clock puts
	# people at the new hour's stop.
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.paused = true
	GameClock.minutes = 10 * 60
	await world.go_to_region("lamon_homestead", "gate")
	GameClock.paused = true
	GameClock.season = dry[0]
	GameClock.day = dry[1]
	GameClock.minutes = 10 * 60
	for i in 30:
		await get_tree().physics_frame
	var galen := _npc(world.region, "galen_clark")
	check(galen != null and galen._routine_region == "lamon_homestead", "Galen Clark keeps his day at the homestead")
	if galen == null:
		return
	galen._routine_check = 0.0
	galen._process(0.016)
	check(galen._day_kind == "day", "on a dry day he keeps his usual one")
	# The homestead fits on the screen, so he walks over to the fire.
	galen.travel_speed = 480.0
	GameClock.minutes = 19 * 60
	galen._routine_check = 0.0
	galen._process(0.016)
	await _until(func() -> bool: return not galen.is_travelling(), 20.0)
	var fire: Vector2 = world.region.get_spawn("galen_fire").global_position
	check(galen.global_position.distance_to(fire) < 64.0, "at 7 PM Galen is at the campfire (%d px away)" % galen.global_position.distance_to(fire))
	check(galen.activity() == "fire" and galen.roam_radius() == 0.0, "sitting by it, not strolling off")
	check(galen.visible and galen.is_here(), "and still there to talk to")
	GameClock.minutes = 22 * 60
	galen._routine_check = 0.0
	galen._process(0.016)
	await _until(func() -> bool: return not galen.is_travelling(), 20.0)
	check(galen.activity() == "bed" and galen.visible, "at 10 PM he's turned in by the fire, still talkable")
	galen.travel_speed = NPC.TRAVEL_SPEED
	# Out of sight, a jump of the clock puts someone straight at the new
	# hour's stop: Muir, across Tuolumne Meadows from you.
	GameClock.minutes = 10 * 60
	await world.go_to_region("tuolumne_meadows", "arrival")
	GameClock.paused = true
	GameClock.minutes = 10 * 60
	for i in 30:
		await get_tree().physics_frame
	var muir := _npc(world.region, "john_muir")
	check(muir != null, "John Muir is at Tuolumne")
	if muir == null:
		return
	muir._routine_check = 0.0
	muir._process(0.016)
	world.player.global_position = world.region.get_spawn("tuolumne_lodge").global_position
	for i in 10:
		await get_tree().process_frame
	check(not muir._on_screen(), "(you're off at the lodge, out of his sight)")
	GameClock.minutes = 19 * 60
	muir._routine_check = 0.0
	muir._process(0.016)
	var springs: Vector2 = world.region.get_spawn("soda_springs").global_position
	check(not muir.is_travelling() and muir.global_position.distance_to(springs) < 64.0, "after a jump to 7 PM, out of sight, Muir is at Soda Springs at once (%d px away)" % muir.global_position.distance_to(springs))
	GameClock.minutes = 12 * 60


func _until(done: Callable, seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not done.call():
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()


## The main story's card names where a person is this hour when their day
## has taken them off their own spot (Routines.away_text), so a late talk
## with Clark doesn't send you to an empty gate.
func test_quest_card() -> void:
	NewGame.reset()
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 9
	GameClock.minutes = 11 * 60
	check(Routines.away_text("galen_clark") == "", "at midday Clark is at his own spot: nothing to add")
	GameClock.minutes = 18 * 60
	var away := Routines.away_text("galen_clark")
	check("campfire" in away and "just now" in away, "at 6 PM he's at the campfire (%s)" % away)
	GameClock.minutes = 23 * 60
	away = Routines.away_text("galen_clark")
	check("turned in" in away, "late at night he's turned in (%s)" % away)
	var objective: String = QuestLog.main_objective().get("objective", "")
	check("Galen Clark" in objective and "turned in" in objective, "the main story's card says so (%s)" % objective)
	check(Routines.away_text("nobody_at_all") == "", "no routine, nothing to add")
