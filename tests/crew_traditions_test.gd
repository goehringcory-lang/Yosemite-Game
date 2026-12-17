extends Node
## Headless test of the High Sierra Camp crews' traditions (CrewTraditions):
## the after-party at each camp festival and the early morning it leads to;
## Pip's cross-country walk home through Echo Creek and Lupe's breakfast run
## down Fletcher Creek (landmarks, arriving, late, the trail instead); the
## sack-lunch line (SandwichLine); loading the closing string even
## (PackLoad); the Fletcher Creek Classic (UltimateGame, played by a bot);
## saving; and how each looks in camp (CrewTraditionsField.state_for, room
## for it, the people there) and that each game's screen opens and closes.
## Run: godot --headless --path . res://tests/crew_traditions_test.tscn
## Exit code is the number of failed checks.

var failures := 0


## Stands in for the dialogue box: keeps what's said, picks [member pick].
class FakeBox extends DialogueBox:
	var said: Array = []
	var pick := 0

	func say(lines: Array) -> void:
		said.append_array(lines)

	func choose(_prompt: String, _options: Array, _speaker := "", _icons := [], _details := [], _cursor := 0, _first_row := 0) -> int:
		return pick

	func text() -> String:
		return "\n".join(said.map(func(l: Dictionary) -> String: return l.text))


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://crew_traditions_test_save.json"
	SaveManager.delete_save()
	CrewTraditions.world_override = self
	test_definitions()
	await test_after_party()
	await test_cross_country()
	await test_breakfast_run()
	test_sandwiches()
	test_pack_out()
	test_classic()
	test_save()
	await test_sites()
	await test_screens()
	CrewTraditions.world_override = null
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _date(season: int, day: int, minutes: int) -> void:
	GameClock.year = 1
	GameClock.season = season
	GameClock.day = day
	GameClock.minutes = minutes


func _festival(id: String) -> Dictionary:
	return Festivals.get_festival(id)


func test_definitions() -> void:
	for id: String in CrewTraditions.AFTER_PARTIES:
		var festival := _festival(id)
		var party: Dictionary = CrewTraditions.AFTER_PARTIES[id]
		var ok: bool = not festival.is_empty() and festival.has("camp")
		ok = ok and HighSierraCamps.is_open_on(festival.season, festival.day + 1, festival.camp)
		ok = ok and HighSierraCamps.marker(festival.camp, party.wake) != ""
		ok = ok and int(party.start) < GameClock.DAY_START_HOUR * 60 + 1 and party.lines.size() >= 2
		for who: String in party.visitors:
			ok = ok and CrewTraditions.PEOPLE.has(who) and CrewTraditions.PEOPLE[who].camp != festival.camp
		check(ok, "%s: an after-party at an open camp, a morning after, friends from other camps" % festival.name)
	# one tradition a morning: no two need you at once
	var mornings := {}
	for id: String in CrewTraditions.WALKS:
		mornings[CrewTraditions.WALKS[id].festival] = true
	check(not mornings.has(CrewTraditions.SANDWICHES.festival) and not mornings.has(CrewTraditions.PACK_OUT.festival)
		and CrewTraditions.SANDWICHES.festival != CrewTraditions.PACK_OUT.festival, "a different festival's morning for each tradition")
	for who: String in CrewTraditions.PEOPLE:
		var sheet := CrewTraditions.sheet_of(who)
		var data := CrewTraditions.character_of(who)
		check(sheet != null and sheet.get_height() == 4 * 48 and data.visitor and data.display_name.begins_with(CrewTraditions.PEOPLE[who].name),
			"%s is painted and has a name" % CrewTraditions.PEOPLE[who].name)
	for id: String in CrewTraditions.WALKS:
		var w: Dictionary = CrewTraditions.WALKS[id]
		var ok: bool = HighSierraCamps.has_camp(w.from) and HighSierraCamps.has_camp(w.to) and CrewTraditions.PEOPLE[w.guide].camp == w.to
		for point: Array in w.points:
			var text := FileAccess.get_file_as_string("res://scenes/regions/%s.tscn" % point[0])
			ok = ok and text.find('[node name="%s"' % point[1]) >= 0 and str(point[1]).begins_with("wild_")
		for item: String in w.reward:
			ok = ok and ItemDB.get_item(item) != null
		check(ok, "%s: from %s to the guide's own camp, the napkin's marks are off-trail spots there" % [id, w.from])
	# the breakfast run can be made: the walk's minutes, with room to spare
	var run: Dictionary = CrewTraditions.WALKS.breakfast_run
	var walk := 0
	for region: String in ["vogelsang", "fletcher_creek"]:
		var text := FileAccess.get_file_as_string("res://scenes/regions/%s.tscn" % region)
		var at := text.find("walk_minutes = ")
		walk += int(text.substr(at + 15, 4).to_int()) if at >= 0 else 0
	check(walk > 0 and int(run.hours[1]) + walk + 30 <= int(run.by), "the breakfast run makes the bell with time to spare (%d min on the trail)" % walk)
	check(ItemDB.get_item("sack_lunch") != null and FoodDB.FOODS.has("sack_lunch"), "the sack lunch is food")


func test_after_party() -> void:
	NewGame.reset()
	var prom := _festival("sunrise_prom")
	_date(prom.season, prom.day, 20 * 60)
	check(CrewTraditions.after_party_at("sunrise") == "", "no after-party while the prom's still on")
	GameClock.minutes = 22 * 60
	check(CrewTraditions.after_party_at("sunrise") == "sunrise_prom" and CrewTraditions.after_party_at("vogelsang") == "",
		"after quiet hours the crew keeps going, at the prom's camp only")
	GameClock.minutes = 25 * 60 + 30
	check(CrewTraditions.after_party_at("sunrise") == "sunrise_prom", "...till you'd pass out")
	_date(prom.season, prom.day + 1, 22 * 60)
	check(CrewTraditions.after_party_at("sunrise") == "", "...and not the night after")
	_date(prom.season, prom.day, 22 * 60)
	var people := CrewTraditions.after_party_people("sunrise_prom")
	check(people.has("hsc_sunrise_manager") and people.has("pip"), "the camp's own crew and Pip from Merced Lake")
	var box := FakeBox.new()
	box.pick = 1
	var stayed := await CrewTraditions.after_party_talk(box, "sunrise_prom", "pip", "Pip")
	check(not stayed and CrewTraditions.take_morning().is_empty(), "heading to bed is fine")
	box = FakeBox.new()
	stayed = await CrewTraditions.after_party_talk(box, "sunrise_prom", "hsc_sunrise_cook", "Cook")
	check(stayed and box.text().contains("Pip"), "staying up: the night goes by")
	CrewTraditions.stay_up("sunrise_prom")
	var morning := CrewTraditions.take_morning()
	check(morning.get("start", -1) == 6 * 60 and str(morning.text).contains("Pip") and CrewTraditions.did_this_year("after:sunrise_prom"),
		"...and you wake at the camp, with Pip waiting")
	check(CrewTraditions.take_morning().is_empty(), "...once")
	CrewTraditions.stay_up("space_camp")
	check(int(CrewTraditions.take_morning().start) == 2 * 60 + 15, "after Space Camp, a quarter past two: Lupe's on breakfast")
	box.free()


func test_cross_country() -> void:
	NewGame.reset()
	var prom := _festival("sunrise_prom")
	_date(prom.season, prom.day + 1, 5 * 60)
	check(CrewTraditions.walk_starting_at("sunrise") == "", "Pip's not up before six")
	GameClock.minutes = 7 * 60
	check(CrewTraditions.walk_starting_at("sunrise") == "cross_country", "the morning after the prom, Pip's going home the back way")
	var box := FakeBox.new()
	box.pick = 1
	await CrewTraditions.walk_talk(box, "cross_country", "Pip")
	check(not CrewTraditions.walk_on(), "you can say not today")
	box.free()
	box = FakeBox.new()
	await CrewTraditions.walk_talk(box, "cross_country", "Pip")
	check(CrewTraditions.walk_on() and box.text().contains("No ducks") and box.text().contains("log"),
		"take the napkin: no cairns, and the route's in the camp log")
	check(CrewTraditions.walk_starting_at("sunrise") == "", "...and Pip's not waiting to start it again")
	var points: Array = CrewTraditions.WALKS.cross_country.points
	var notes := 0
	while not CrewTraditions.next_point().is_empty():
		if CrewTraditions.reach_point() != "":
			notes += 1
	check(notes == points.size(), "each mark on the napkin says something when you get there")
	check(CrewTraditions.walk_ending_at("merced_lake") == "cross_country" and CrewTraditions.walk_ending_at("sunrise") == "",
		"Pip's at Merced Lake to meet you")
	var mix := Inventory.count("trail_mix")
	check(CrewTraditions.arrive() == "made" and Inventory.count("trail_mix") == mix and QuestLog.is_unlocked("hsc_back_way"),
		"arriving with every mark: made it (the reward comes with Pip's words)")
	var lines := CrewTraditions.arrival_lines("Pip")
	check(lines.size() >= 3 and Inventory.count("trail_mix") == mix + 2 and CrewTraditions.did_this_year("cross_country"), "...and Pip's thanks, and a snack")
	check(not CrewTraditions.walk_on() and CrewTraditions.after_walk_line() != "", "the walk's over; Pip has a word after")
	# next year, straight down the trail instead
	GameClock.year = 2
	check(CrewTraditions.walk_starting_at("sunrise") == "cross_country", "next summer, again")
	await CrewTraditions.walk_talk(box, "cross_country", "Pip")
	check(CrewTraditions.arrive() == "trail" and CrewTraditions.arrival_lines("Pip")[0].text.contains("trail"), "skip the napkin and Pip laughs")
	# a walk not finished lapses overnight
	GameClock.year = 3
	await CrewTraditions.walk_talk(box, "cross_country", "Pip")
	GameClock.start_new_day()
	check(CrewTraditions.walk.is_empty() and not CrewTraditions.walk_on(), "a walk not finished is over by morning")
	box.free()


func test_breakfast_run() -> void:
	NewGame.reset()
	var space := _festival("space_camp")
	_date(space.season, space.day + 1, 2 * 60 + 20)
	check(CrewTraditions.walk_starting_at("vogelsang") == "breakfast_run", "half past two after Space Camp: Lupe's leaving")
	GameClock.minutes = 6 * 60
	check(CrewTraditions.walk_starting_at("vogelsang") == "", "...and long gone by six")
	GameClock.minutes = 2 * 60 + 20
	var box := FakeBox.new()
	await CrewTraditions.walk_talk(box, "breakfast_run", "Lupe")
	check(CrewTraditions.walk_on() and CrewTraditions.next_point().is_empty() and box.text().contains("7:30"), "on the trail, by headlamp, for the 7:30 bell")
	GameClock.minutes = 7 * 60 + 10
	check(CrewTraditions.arrive() == "made" and QuestLog.is_unlocked("hsc_breakfast_run"), "at the dining tent before the bell: made it")
	CrewTraditions.arrival_lines("Lupe")
	GameClock.year = 2
	GameClock.minutes = 2 * 60 + 20
	await CrewTraditions.walk_talk(box, "breakfast_run", "Lupe")
	GameClock.minutes = 8 * 60
	check(CrewTraditions.arrive() == "late" and CrewTraditions.arrival_lines("Lupe")[0].text.contains("bell"), "after the bell: Lupe got there first")
	box.free()


func test_sandwiches() -> void:
	NewGame.reset()
	var beach := _festival("beach_party")
	_date(beach.season, beach.day + 1, 5 * 60)
	check(CrewTraditions.sandwiches_at("merced_lake") and not CrewTraditions.sandwiches_at("vogelsang"), "dawn after the Beach Party: the lunch line at Merced Lake")
	GameClock.minutes = 8 * 60
	check(not CrewTraditions.sandwiches_at("merced_lake"), "...done by the bell")
	var line := SandwichLine.new(60.0, 3)
	check(line.tickets.size() == SandwichLine.WANTED, "a rail of tickets")
	for t: Dictionary in line.tickets:
		if t.filling == "pbj" and t.extra != "":
			check(false, "no mustard on PB&J")
	# a wrong thing on the bread goes to the crew, and the ticket starts over
	line.cursor = SandwichLine.bin_index("bag")
	check(not line.press() and line.mistakes == 1 and line.stack.is_empty(), "bagging an empty board is a mistake")
	# a bot that knows the recipes, half a second a press
	var presses := 0
	while not line.is_over():
		var want := SandwichLine.bin_index(line.wants_next())
		line.move(signi(want - line.cursor))
		if line.cursor == want:
			line.press()
			presses += 1
		line.step(0.25)
	check(line.made == SandwichLine.WANTED, "a steady hand bags every lunch before the bell (%d presses)" % presses)
	var slow := SandwichLine.new(4.0, 3)
	while not slow.is_over():
		slow.step(0.5)
	check(slow.made == 0 and slow.is_over(), "the bell rings on its own")
	var text := CrewTraditions.finish_sandwiches(line.made, SandwichLine.WANTED)
	check(Inventory.count("sack_lunch") == 2 and text.contains("Every lunch") and QuestLog.is_unlocked("hsc_sandwich_line"),
		"every lunch bagged: two sack lunches of your own")
	CrewTraditions.finish_sandwiches(3, SandwichLine.WANTED)
	check(Inventory.count("sack_lunch") == 2 and CrewTraditions.best_lunches == SandwichLine.WANTED, "...once a year; your best morning kept")


func test_pack_out() -> void:
	NewGame.reset()
	var megatron := _festival("megatron")
	_date(megatron.season, megatron.day + 1, 7 * 60)
	check(CrewTraditions.pack_out_at("glen_aulin") and HighSierraCamps.is_open("glen_aulin"), "the morning after Megatron, the closing string at Glen Aulin")
	check(CrewTraditions.pack_out_packer("glen_aulin") != "", "...brought by a packer")
	for seed in [1, 2, 7]:
		var load := PackLoad.new(seed)
		var heap := load.pile().size()
		check(heap >= 10 and heap <= 20 and not load.is_done(), "seed %d: a pile of %d pieces to load" % [seed, heap])
		# all on one mule's left: it leans, and it's too heavy
		while load.held >= 0:
			load.cursor = 0
			load.press()
		check(load.trouble(0) != "" and load.weight(0) > PackLoad.MAX_MULE and load.trouble(1) == "empty" and not load.is_done(), "...pile it all on Tule and she can't go")
		# lift it all back off, then load it as it was dealt
		load.cursor = 0
		while not load.on_side(0).is_empty():
			load.press()
			load.pieces[load.held].at = -1
			load.held = -1
		load.held = load.first_in_pile()
		while load.held >= 0:
			load.cursor = load.home_side()
			load.press()
		check(load.is_done(), "...loaded right, every mule rides even")
	var text := CrewTraditions.finish_pack_out()
	check(text.contains("even") and Inventory.count("beef_jerky") == 2 and QuestLog.is_unlocked("hsc_pack_out"), "the packer's thanks")


func test_classic() -> void:
	NewGame.reset()
	_date(CrewTraditions.CLASSIC.season, CrewTraditions.CLASSIC.day, 11 * 60)
	check(not CrewTraditions.classic_on("merced_lake"), "no Classic in the morning")
	GameClock.minutes = 13 * 60
	check(CrewTraditions.classic_on("merced_lake") and not CrewTraditions.classic_on("vogelsang"), "the afternoon of the Beach Party, on the sand flat at Merced Lake")
	var wins := 0
	var finished := 0
	var points := 0
	for seed in 6:
		var game := UltimateGame.new(seed)
		var t := 0.0
		while not game.is_over() and t < 900.0:
			var input := game.bot_input()
			game.stick = input.stick
			if input.press:
				game.press()
			game.step(1.0 / 30.0)
			t += 1.0 / 30.0
		if game.is_over():
			finished += 1
			points += game.points_played
		if game.is_over() and game.won():
			wins += 1
	check(finished == 6, "six games played to the end (%d points)" % points)
	check(wins >= 1 and wins <= 5, "the bot wins some and loses some (%d of 6)" % wins)
	check(CrewTraditions.classic_winner() == "", "no winner before it's played")
	var text := CrewTraditions.finish_classic("vogelsang", true)
	check(CrewTraditions.classic_winner() == "vogelsang" and text.contains("Highlanders") and text.contains("Ladle") and QuestLog.is_unlocked("hsc_classic_won"),
		"win for Vogelsang: the Golden Ladle goes up the hill")
	check(not CrewTraditions.classic_on("merced_lake"), "...once a year")
	GameClock.year = 2
	GameClock.day += 1
	check(CrewTraditions.classic_winner() != "", "a year you missed still has a winner")


func test_save() -> void:
	NewGame.reset()
	CrewTraditions.done = {"cross_country": 1, "sandwiches": 2}
	CrewTraditions.classic_winners = {"1": "merced_lake"}
	CrewTraditions.best_lunches = 9
	CrewTraditions.walk = {"id": "breakfast_run", "date": "1-1-28", "next": 0, "result": ""}
	var data := JSON.parse_string(JSON.stringify(CrewTraditions.save_data())) as Dictionary
	CrewTraditions.start_new_game()
	CrewTraditions.load_data(data)
	check(CrewTraditions.done.get("sandwiches") == 2 and CrewTraditions.classic_winners.get("1") == "merced_lake"
		and CrewTraditions.best_lunches == 9 and CrewTraditions.walk.get("next") == 0 and CrewTraditions.count_done() == 2, "saved and loaded")


## Each tradition has room at its camp, and its people stand there.
func test_sites() -> void:
	NewGame.reset()
	var cases := [
		["sunrise", "sunrise_prom", 0, 22 * 60, "after:sunrise_prom"],
		["merced_lake", "beach_party", 0, 22 * 60, "after:beach_party"],
		["vogelsang", "space_camp", 0, 22 * 60, "after:space_camp"],
		["glen_aulin", "megatron", 0, 22 * 60, "after:megatron"],
		["merced_lake", "beach_party", 0, 13 * 60, "classic"],
		["merced_lake", "beach_party", 1, 5 * 60, "sandwiches"],
		["glen_aulin", "megatron", 1, 7 * 60, "pack_out"],
		["sunrise", "sunrise_prom", 1, 7 * 60, "walk_start:cross_country"],
		["vogelsang", "space_camp", 1, 2 * 60 + 30, "walk_start:breakfast_run"],
	]
	for c: Array in cases:
		var festival := _festival(c[1])
		_date(festival.season, festival.day + int(c[2]), int(c[3]))
		var state := CrewTraditionsField.state_for(c[0])
		check(state.begins_with(c[4]), "%s at %s: %s" % [c[4], c[0], state])
		if state == "":
			continue
		var region: Region = load("res://scenes/regions/%s.tscn" % HighSierraCamps.region_of(c[0])).instantiate()
		add_child(region)
		for i in 3:
			await get_tree().physics_frame
		var key := CrewTraditionsField.spot_key(state)
		var at := CampFestivalField.spot(region, c[0], key)
		var foot: Rect2 = CampFestivalField.FOOTPRINTS.get(key, Rect2(-48, -16, 96, 64))
		check(at != Vector2.INF and CampFestivalField._room(WalkGrid.of(region), at, foot), "...with room for it")
		if c[0] == "merced_lake":
			var court: Rect2 = CampFestivalField.KEEP_CLEAR_AT.merced_lake
			check(not court.intersects(Rect2(region.to_local(at) + foot.position, foot.size)), "...clear of the volleyball court")
		var site := CrewTraditionSite.new()
		region.entities.add_child(site)
		site.setup(region, region.to_local(at), state, c[0])
		var want: int = CrewTraditionSite.LAYOUTS[state.get_slice(":", 0)].size()
		if state.begins_with("after:"):
			want = 3 + (CrewTraditions.AFTER_PARTIES[c[1]].visitors as Array).size()
		check(site.hands.size() == want, "...%d people there" % site.hands.size())
		region.queue_free()
		await get_tree().process_frame


## Each game's screen opens, draws, and closes with its result.
func test_screens() -> void:
	var sandwich: SandwichScreen = load("res://scripts/traditions/sandwich_screen.gd").new()
	sandwich.setup(5 * 60, 7 * 60 + 30, 1)
	add_child(sandwich)
	for i in 3:
		await get_tree().process_frame
	var made := [-1]
	sandwich.finished.connect(func(m: int, _w: int) -> void: made[0] = m)
	sandwich.leave()
	check(made[0] == 0 and sandwich.minutes() >= 5, "the lunch line's screen opens and closes")
	var pack: PackScreen = load("res://scripts/traditions/pack_screen.gd").new()
	pack.setup(4)
	add_child(pack)
	for i in 3:
		await get_tree().process_frame
	var done := [true]
	pack.finished.connect(func(d: bool) -> void: done[0] = d)
	pack.leave()
	check(not done[0], "the loading screen opens and closes (not loaded)")
	var classic: UltimateScreen = load("res://scripts/traditions/ultimate_screen.gd").new()
	classic.setup("merced_lake", 2)
	add_child(classic)
	for i in 3:
		await get_tree().process_frame
	check(classic.people.size() == UltimateGame.PLAYERS, "the Classic: eight on the sand")
	var won := [true]
	classic.finished.connect(func(w: bool) -> void: won[0] = w)
	classic.leave()
	check(not won[0], "...and leaving early gives it to the other side")
	await get_tree().process_frame
