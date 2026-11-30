extends Node
## Headless test of the High Sierra Camps' festivals (Festivals.CAMP_FESTIVALS):
## Sunrise Prom, the Merced Lake Beach Party, Space Camp at Vogelsang and
## Megatron at Glen Aulin. Covers their dates (open season, no clashes),
## the boxes the camp crews hand out for Megatron (one each a day), each
## host's part (what you bring, the choice, the reward, once a year), the
## crew's lines on the day, talk points staying single, the calendar, saving,
## and how each camp is dressed (CampFestivalSite.state_for, and room for it
## by the dining tent).
## Run: godot --headless --path . res://tests/camp_festivals_test.tscn
## Exit code is the number of failed checks.

var failures := 0


## Stands in for the dialogue box: keeps what's said, picks [member pick].
class FakeBox extends DialogueBox:
	var said: Array = []
	var asked: Array = []
	var pick := 0

	func say(lines: Array) -> void:
		said.append_array(lines)

	func choose(prompt: String, options: Array, _speaker := "", _icons := [], _details := [], _cursor := 0) -> int:
		asked.append([prompt, options])
		return pick

	func text() -> String:
		return "\n".join(said.map(func(l: Dictionary) -> String: return l.text))


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://camp_festivals_test_save.json"
	SaveManager.delete_save()
	test_definitions()
	await test_boxes()
	await test_megatron()
	await test_prom()
	await test_beach_and_space()
	test_save()
	test_dressing()
	await test_room()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _on(id: String, hour := -1) -> Dictionary:
	var festival := Festivals.get_festival(id)
	GameClock.year = 1
	GameClock.season = festival.season
	GameClock.day = festival.day
	GameClock.minutes = (festival.hours[0] + 1 if hour < 0 else hour) * 60
	return festival


func _talk(id: String, pick := 0) -> FakeBox:
	var box := FakeBox.new()
	box.pick = pick
	await Festivals.camp_talk(box, id)
	return box


func test_definitions() -> void:
	var dates := {}
	for festival: Dictionary in Festivals.FESTIVALS:
		dates["%d-%d" % [festival.season, festival.day]] = festival.id
	check(Festivals.CAMP_FESTIVALS.size() == 4, "four camp festivals")
	for festival: Dictionary in Festivals.CAMP_FESTIVALS:
		var host := Festivals.host_of(festival)
		var ok: bool = HighSierraCamps.has_camp(festival.camp) and HighSierraCamps.is_built(festival.camp)
		ok = ok and host != null and festival.host == "hsc_%s_manager" % festival.camp
		ok = ok and HighSierraCamps.is_open_on(festival.season, festival.day) and festival.hours[0] < festival.hours[1]
		ok = ok and festival.hours[1] <= 21 and festival.reward.size() >= 3 and not festival.lines.is_empty()
		for id: String in festival.reward:
			ok = ok and ItemDB.get_item(id) != null
		for id: String in festival.get("needs", []):
			ok = ok and ItemDB.get_item(id) != null
		var key := "%d-%d" % [festival.season, festival.day]
		check(ok and not dates.has(key), "%s: a built camp, its manager hosts, open season, done by quiet hours, real items, its own day" % festival.name)
		dates[key] = festival.id
	check(Festivals.get_festival("megatron").season == GameClock.Season.FALL, "Megatron is the last, the night before the camps close")
	check(Festivals.all().size() == Festivals.FESTIVALS.size() + 4, "the calendar has the Valley's and the camps'")


func test_boxes() -> void:
	NewGame.reset()
	GameClock.season = GameClock.Season.SPRING
	GameClock.day = 20
	check(not Festivals.has_camp_talk("hsc_may_lake_cook"), "no boxes while the camps are shut")
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 6
	GameClock.minutes = 12 * 60
	check(Festivals.has_camp_talk("hsc_may_lake_cook") and Festivals.has_camp_talk("hsc_glen_aulin_housekeeper"), "cooks and housekeepers have a box for Megatron")
	check(not Festivals.has_camp_talk("hsc_may_lake_manager") and not Festivals.has_camp_talk("galen_clark"), "...managers and the cast don't")
	var box := await _talk("hsc_may_lake_cook")
	check(Inventory.count(Festivals.BOX) == 1 and box.text().contains("Received a Flattened Box"), "a cook hands you a flattened box")
	check(not Festivals.has_camp_talk("hsc_may_lake_cook"), "...one a day")
	await _talk("hsc_may_lake_housekeeper")
	check(Inventory.count(Festivals.BOX) == 2, "the housekeeper has one too")
	GameClock.day = 7
	check(Festivals.has_camp_talk("hsc_may_lake_cook"), "the next day there's another")
	Inventory.add(Festivals.BOX, 3)
	check(not Festivals.has_camp_talk("hsc_may_lake_cook"), "with five in your pack, nobody gives you more")


func test_megatron() -> void:
	NewGame.reset()
	var festival := _on("megatron")
	Inventory.add(Festivals.BOX, 3)
	check(Festivals.has_camp_talk("hsc_glen_aulin_manager"), "Megatron's on: the Glen Aulin manager hosts")
	var box := await _talk("hsc_glen_aulin_manager")
	check(box.text().contains("Flattened boxes: 3 of 5") and not Festivals.went_this_year("megatron"), "with three boxes she asks for five")
	Inventory.add(Festivals.BOX, 2)
	box = await _talk("hsc_glen_aulin_manager")
	check(Festivals.went_this_year("megatron") and Inventory.count(Festivals.BOX) == 0 and Inventory.count("megatron_ear") == 1,
		"five boxes finish him: the boxes go, Megatron's Ear comes")
	check(box.text().contains("Pack it in, pack it out"), "he rides out on the string tomorrow")
	check(not Festivals.has_camp_talk("hsc_glen_aulin_manager"), "once a year")
	check(Festivals.has_camp_talk("hsc_glen_aulin_cook") and not Festivals.wants_boxes(), "the crew still has a word, but no more boxes")
	check(Festivals.talk_points(10) == 10, "a camp festival doesn't double talk round the park")
	GameClock.minutes = (festival.hours[1]) * 60
	Festivals.attended.erase("megatron")
	check(not Festivals.has_camp_talk("hsc_glen_aulin_manager") and not Festivals.wants_boxes(), "after the night, no party and no boxes")


func test_prom() -> void:
	NewGame.reset()
	_on("sunrise_prom")
	var box := await _talk("hsc_sunrise_manager")
	check(box.text().contains("corsage") and not Festivals.went_this_year("sunrise_prom"), "no corsage, no prom")
	box = await _talk("hsc_sunrise_housekeeper")
	check(Inventory.count(Festivals.CORSAGE) == 1, "the housekeeper pins a paper corsage on you")
	box = await _talk("hsc_sunrise_manager", 1)
	var partner := Festivals.host_of({"host": "hsc_sunrise_cook"}).display_name
	check(box.asked.size() == 1 and box.asked[0][1].size() == 4 and box.text().contains("slow-dance with %s" % partner),
		"you choose a partner from the crew (%s)" % partner)
	check(Inventory.count("tinfoil_crown") == 1 and Inventory.count(Festivals.CORSAGE) == 0 and Festivals.went_this_year("sunrise_prom"),
		"...and get crowned in tinfoil")
	GameClock.minutes = 12 * 60
	Festivals.attended.erase("sunrise_prom")
	check(not Festivals.has_camp_talk("hsc_sunrise_manager") and Festivals.today().id == "sunrise_prom", "before the hours, the day's on but the party isn't")


func test_beach_and_space() -> void:
	NewGame.reset()
	_on("beach_party")
	var box := await _talk("hsc_merced_lake_manager", 1)
	check(box.text().contains("Crew wins") and Inventory.count("golden_spatula") == 1, "the Beach Party's volleyball final, for the crew, wins the Golden Spatula")
	_on("space_camp")
	box = await _talk("hsc_vogelsang_manager", 2)
	check(box.text().contains("satellite") and Inventory.count("space_camp_patch") == 1, "Space Camp: spot a satellite, earn the patch")
	box = await _talk("hsc_vogelsang_cook")
	check(box.text().contains("freeze-dried"), "the cook has a line for the night")
	check(not Festivals.has_camp_talk("hsc_may_lake_manager"), "May Lake has no party tonight")


func test_save() -> void:
	NewGame.reset()
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 6
	Festivals.boxes_given["hsc_may_lake_cook"] = "1-1-6"
	Festivals.attended["sunrise_prom"] = 1
	var saved := Festivals.save_data()
	Festivals.start_new_game()
	Festivals.load_data(saved)
	check(Festivals.went_this_year("sunrise_prom") and not Festivals.has_camp_talk("hsc_may_lake_cook"), "the prom and today's box survive a save")


func test_dressing() -> void:
	NewGame.reset()
	GameClock.season = GameClock.Season.FALL
	GameClock.day = 4
	GameClock.minutes = 12 * 60
	check(CampFestivalSite.state_for("glen_aulin") == "megatron:building", "early fall, Megatron is going up")
	_on("megatron", 12)
	check(CampFestivalSite.state_for("glen_aulin") == "megatron:headless", "on the day he waits for his head")
	_on("megatron")
	Festivals.attended["megatron"] = 1
	check(CampFestivalSite.state_for("glen_aulin") == "megatron:done:on", "after you bring it, he's finished, and the party's on")
	GameClock.day = 10
	check(CampFestivalSite.state_for("glen_aulin") == "", "the next day he's gone out on the mules")
	_on("sunrise_prom", 10)
	check(CampFestivalSite.state_for("sunrise") == "sunrise_prom:day" and CampFestivalSite.state_for("vogelsang") == "", "the prom banner's up all day, only at Sunrise")
	_on("space_camp")
	check(CampFestivalSite.state_for("vogelsang") == "space_camp:day:on", "Space Camp is on at night")


## Each camp has open ground by its dining tent for its festival.
func test_room() -> void:
	for festival: Dictionary in Festivals.CAMP_FESTIVALS:
		var region: Region = load("res://scenes/regions/%s.tscn" % HighSierraCamps.region_of(festival.camp)).instantiate()
		add_child(region)
		for i in 3:
			await get_tree().physics_frame
		var at := CampFestivalField.spot(region, festival.camp, festival.id)
		var room := at != Vector2.INF and CampFestivalField._room(WalkGrid.of(region), at, CampFestivalField.FOOTPRINTS[festival.id])
		check(room, "%s has room at %s" % [festival.name, HighSierraCamps.info(festival.camp).short])
		if festival.camp == "merced_lake":
			var court: Rect2 = CampFestivalField.KEEP_CLEAR_AT.merced_lake
			var foot: Rect2 = CampFestivalField.FOOTPRINTS[festival.id]
			check(not court.intersects(Rect2(region.to_local(at) + foot.position, foot.size)), "...clear of the volleyball court")
		if festival.id == "space_camp" or festival.id == "megatron":
			var state := "%s:day:on" % festival.id if festival.id != "megatron" else "megatron:done:on"
			var site := CampFestivalSite.new()
			region.entities.add_child(site)
			site.setup(region, region.to_local(at), state)
			check(site.guests.size() == CampFestivalSite.LAYOUTS[festival.id].guests.size() and site.get_node_or_null("Megatron" if festival.id == "megatron" else "Rocket") != null,
				"%s is dressed: the big piece and its guests" % festival.name)
		region.queue_free()
		await get_tree().process_frame
