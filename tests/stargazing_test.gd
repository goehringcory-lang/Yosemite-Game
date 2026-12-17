extends Node
## The night sky line (Stargazing, AstronomyProgram, SchoolField, PlayerLaser):
## - the program's season (spring 15 to fall 14) and hours (9 to 11 PM);
## - the walk: Dara and five stargazers gather at the Welcome Center, walk
##   to the Valley School field in Ahwahnee Meadow, and back after 11, every
##   walk measured; on the field they stand in the field, and walk as a group;
## - rain, snow and cloud cancel it (the board says so, Dara stays out front
##   a while to tell people, the stargazers stay in), and so does the season;
## - Dara is staff with art, a face, talk and both heart scenes;
## - the quests from start to finish: Look Up (attend a program through a
##   telescope; the red filter), Darker Than You Think (the meter, five
##   readings at their spots, the time step at the program; the laser);
## - the readings: the five sites in order from the lit Village to the dark
##   high country, believable values, the moon brightening them, and what
##   stops a reading (day, clouds, a bright moon);
## - the laser: needs the gear, won't come on indoors, holds you still while
##   on, aims only upward, bright at night and nearly invisible by day;
## - saving and loading what's kept.
## Run: godot --headless --path . res://tests/stargazing_test.tscn
## Exit code is the number of failed checks.

var failures := 0
var world: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://stargazing_test_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	test_season()
	test_cancelled()
	test_walk()
	test_people()
	test_readings_math()
	test_save()
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	for i in 3:
		await get_tree().process_frame
	GameClock.paused = true
	await test_quests()
	await test_laser()
	await test_field()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _set_clock(season: int, day: int, minutes: int) -> void:
	GameClock.season = season
	GameClock.day = day
	GameClock.minutes = minutes
	GameClock._elapsed = 0.0
	Travelers.forget()


## A clear (dry, thin-cloud) day of [param season] between days a and b.
func _clear_day(season: int, a: int, b: int) -> int:
	for d in range(a, b + 1):
		if Stargazing.cancelled_for(GameClock.year, season, d) == "":
			return d
	return -1


func test_season() -> void:
	check(not Stargazing.in_season(GameClock.Season.SPRING, 14) and Stargazing.in_season(GameClock.Season.SPRING, 15), "the program starts in mid-spring (day 15)")
	check(Stargazing.in_season(GameClock.Season.SPRING, 28), "and runs to the end of spring")
	var summer := true
	for d in range(1, 29):
		summer = summer and Stargazing.in_season(GameClock.Season.SUMMER, d)
	check(summer, "every day of summer")
	check(Stargazing.in_season(GameClock.Season.FALL, 14) and not Stargazing.in_season(GameClock.Season.FALL, 15), "and the first half of fall (to day 14)")
	var winter := false
	for d in range(1, 29):
		winter = winter or Stargazing.in_season(GameClock.Season.WINTER, d)
	check(not winter, "never in winter")
	var day := _clear_day(GameClock.Season.SUMMER, 1, 28)
	check(day > 0, "summer has clear nights (day %d)" % day)
	_set_clock(GameClock.Season.SUMMER, day, 20 * 60 + 59)
	check(not Stargazing.on_now(), "not on at 8:59")
	GameClock.minutes = 21 * 60
	check(Stargazing.on_now(), "on at 9 PM")
	GameClock.minutes = 22 * 60 + 59
	check(Stargazing.on_now(), "still on at 10:59")
	GameClock.minutes = 23 * 60
	check(not Stargazing.on_now(), "over at 11 PM")


func test_cancelled() -> void:
	var found := {}
	for year in range(1, 12):
		for season in [GameClock.Season.SPRING, GameClock.Season.FALL]:
			for d in range(1, 29):
				if not Stargazing.in_season(season, d):
					continue
				var why := Stargazing.cancelled_for(year, season, d)
				if why != "" and not found.has(why):
					found[why] = [year, season, d]
	check(found.has("rain") and found.has("clouds"), "some program nights are rained or clouded out (%s)" % [found.keys()])
	for why: String in found:
		var w := Weather.on_day(found[why][0], found[why][1], found[why][2])
		check((why == "rain" and float(w.rain) > 0.0) or (why == "clouds" and float(w.clouds) > Stargazing.CLOUD_LIMIT and float(w.rain) == 0.0),
			"%s means the weather says so" % why)
	check(Stargazing.cancelled_for(1, GameClock.Season.WINTER, 5) == "season", "out of season is its own reason")
	# a rainy night: nobody walks, Dara stays out front until just after nine
	if found.has("rain"):
		GameClock.year = found.rain[0]
		_set_clock(found.rain[1], found.rain[2], 21 * 60)
		check(not Stargazing.runs_tonight() and "CANCELLED" in Stargazing.board_text() and "rain" in Stargazing.board_text(), "the board says it's cancelled for rain")
		var dara := Travelers.today(AstronomyProgram.LEADER)
		check(dara.size() == 1 and dara[0].get("rest", false) and dara[0].region == "yosemite_village"
			and Travelers.segment_at(dara, 21 * 60 + 10).size() > 0 and Travelers.segment_at(dara, 22 * 60).is_empty(),
			"Dara waits at the Welcome Center to tell people, then goes in")
		check(Travelers.today("stargazer_mom").is_empty(), "the stargazers stay in")
		check(AstronomyProgram.tonight_line() == Stargazing.OFF_LINES.rain, "and she says why")
		GameClock.year = 1
	_set_clock(GameClock.Season.WINTER, 5, 14 * 60)
	var winter := Travelers.today(AstronomyProgram.LEADER)
	check(winter.size() == 1 and Travelers.segment_at(winter, 14 * 60).size() > 0 and Travelers.segment_at(winter, 18 * 60).is_empty(),
		"in winter Dara keeps the Welcome Center by day only")
	check("mid-spring" in Stargazing.board_text(), "and the board says when it starts again")


func test_walk() -> void:
	var day := _clear_day(GameClock.Season.SUMMER, 1, 28)
	_set_clock(GameClock.Season.SUMMER, day, 21 * 60)
	for id: String in [AstronomyProgram.LEADER] + AstronomyProgram.STARGAZERS:
		var segs := Travelers.today(id)
		var at := func(m: int) -> Dictionary: return Travelers.segment_at(segs, m)
		var gather: Dictionary = at.call(20 * 60 + 58)
		check(not gather.is_empty() and gather.region == "yosemite_village" and gather.get("spot", "") == "welcome_center",
			"%s is at the Welcome Center before nine (%s)" % [id, gather.get("spot", gather.get("kind", ""))])
		var going: Dictionary = at.call(21 * 60 + 10)
		check(not going.is_empty() and going.kind == "walk", "%s is walking over at 9:10" % id)
		var field: Dictionary = at.call(22 * 60)
		check(not field.is_empty() and field.kind == "stop" and field.region == "ahwahnee_meadow" and field.spot == "school",
			"%s is on the field at 10" % id)
		var stand := Travelers.spot_point("ahwahnee_meadow", field.get("point", ""))
		check(SchoolField.RECT.has_point(stand), "%s stands on the field (%s)" % [id, stand])
		var home: Dictionary = at.call(23 * 60 + 15)
		check(not home.is_empty() and home.kind == "walk", "%s walks back after eleven" % id)
		check(at.call(23 * 60 + 59).is_empty(), "%s has gone in by midnight" % id)
		for seg: Dictionary in segs:
			if seg.kind == "walk":
				check(Travelers.route(seg.region, seg.a, seg.b).size() >= 2, "%s's walk %s -> %s in %s is measured" % [id, seg.a, seg.b, seg.region])
		var arrive := -1.0
		for seg: Dictionary in segs:
			if seg.kind == "stop" and seg.region == "ahwahnee_meadow":
				arrive = seg.from
		check(arrive > 0 and arrive <= 21 * 60 + 45, "%s is on the field by 9:45 (%d:%02d)" % [id, int(arrive) / 60, int(arrive) % 60])
	# a stargazer sets off a minute behind Dara
	var dara := Travelers.today(AstronomyProgram.LEADER)
	var kid := Travelers.today("stargazer_kid")
	var dara_off := 0.0
	var kid_off := 0.0
	for seg: Dictionary in dara:
		if seg.kind == "walk" and dara_off == 0.0 and seg.from >= 21 * 60:
			dara_off = seg.from
	for seg: Dictionary in kid:
		if seg.kind == "walk" and kid_off == 0.0 and seg.from >= 21 * 60:
			kid_off = seg.from
	check(kid_off > dara_off and kid_off - dara_off <= 3.0, "the group follows Dara out")


func test_people() -> void:
	var dara := QuestLog.get_character(AstronomyProgram.LEADER)
	check(dara != null and dara.staff and dara in QuestLog.STAFF and CharacterSheet.has_poses(dara.sprite_sheet), "Dara is invented staff with every pose")
	check(Portraits.for_speaker("Dara Whitlow") != null and Friendship.LOVES.has(AstronomyProgram.LEADER), "with a face and things she loves")
	check(SmallTalk.LINES.has(AstronomyProgram.LEADER) and HeartScenes.SCENES.has(AstronomyProgram.LEADER), "and talk and heart scenes")
	check("Conservancy" in dara.affiliation and "not a historical figure" in dara.bio, "a Yosemite Conservancy naturalist, invented")
	for id: String in AstronomyProgram.STARGAZERS:
		var c: CharacterData = load(Travelers.CHARACTER_DIR % id)
		check(c != null and c.visitor and c.sprite_sheet != null and Portraits.for_speaker(c.display_name) != null, "%s is a visitor with art" % id)
	var all := ""
	for key: String in Stargazing.LORE:
		var v = Stargazing.LORE[key]
		all += " ".join(v) if v is Array else str(v)
	check(not ("Dark Sky Park" in all) and "thirty-seven" in all and "twenty-five" in all, "lore is checked and spelled out")


func test_readings_math() -> void:
	var order := ["sky_village", "sky_glacier_point", "sky_ostrander", "sky_tuolumne", "sky_vogelsang"]
	var last := 0.0
	var ok := true
	for site: String in order:
		var v := Stargazing.reading_value(site, 0.0, 22.0, 1)
		ok = ok and v > last
		last = v
		check(v > 20.0 and v < 22.05, "%s reads %.2f on a moonless night" % [site, v])
	check(ok, "the Village is brightest and Vogelsang darkest")
	check(Stewardship.spots_for("sky_readings").size() == 5, "five reading spots")
	var full := Stargazing.reading_value("sky_vogelsang", 0.5, 22.0, 1)
	check(full > 17.6 and full < 18.4, "a full moon brings the darkest site to about 18 (%.2f)" % full)
	var quarter := Stargazing.reading_value("sky_vogelsang", 0.25, 20.0, 1)
	check(quarter > 19.3 and quarter < 20.5, "a quarter moon to about 20 (%.2f)" % quarter)
	check(Stargazing.reading_value("sky_vogelsang", 0.25, 2.0, 1) > 21.7, "a first-quarter moon has set by 2 AM")
	check(Stargazing.moon_up(0.5, 22.0) and not Stargazing.moon_up(0.0, 22.0), "the full moon is up at night, the new moon isn't")
	check(Stargazing.moon_washing(0.5, 22.0) and not Stargazing.moon_washing(0.07, 22.0), "a bright moon washes a reading out, a thin one doesn't")


func test_save() -> void:
	Stargazing.start_new_game()
	Stargazing.readings["sky_tuolumne"] = {"mag": 21.71, "moon": 0.1, "season": 1, "day": 3, "year": 1}
	Stargazing.attended = 2
	Stargazing.last_attended = [1, 1, 3]
	Stargazing.lore_heard = ["a line"]
	var data: Dictionary = JSON.parse_string(JSON.stringify(Stargazing.save_data()))
	Stargazing.start_new_game()
	Stargazing.load_data(data)
	check(Stargazing.attended == 2 and Stargazing.lore_heard == ["a line"] and is_equal_approx(float(Stargazing.readings.sky_tuolumne.mag), 21.71),
		"programs, lore and readings survive a save")
	_set_clock(1, 3, 22 * 60)
	GameClock.year = 1
	check(Stargazing.attended_tonight(), "and tonight's attendance, after JSON")
	check(Stargazing.load_data.get_argument_count() == 1, "load takes the saved dictionary")
	Stargazing.load_data({})
	check(Stargazing.attended == 0 and Stargazing.readings.is_empty(), "an old save without it loads empty")


func _talk(id: String) -> Array:
	return QuestLog.talk_to(id, "Dara Whitlow")


func test_quests() -> void:
	NewGame.reset()
	GameClock.paused = true
	var day := _clear_day(GameClock.Season.SUMMER, 1, 6)
	_set_clock(GameClock.Season.SUMMER, day, 14 * 60)
	var lines := _talk(AstronomyProgram.LEADER)
	check(QuestLog.active.has("dara_star_party"), "Dara offers Look Up")
	check(lines.size() >= 3 and "nine" in lines[0].text, "and says when and where")
	check(not QuestLog.is_step_done(QuestLog.current_step(QuestLog.get_quest("dara_star_party"))), "it isn't done before a program")
	# attending happens through a telescope on the field (test_field); here
	# the world's mark stands in
	_set_clock(GameClock.Season.SUMMER, day, 22 * 60)
	var lore := Stargazing.attend()
	check(lore != "" and Stargazing.attended == 1 and QuestLog.is_unlocked("star_program"), "attending a program counts, with a line of lore")
	check(Stargazing.attend() == "" and Stargazing.attended == 1, "once a night")
	_talk(AstronomyProgram.LEADER)
	check(QuestLog.is_completed("dara_star_party") and Gear.count("red_lens") == 1, "Look Up is done: the red filter")
	_set_clock(GameClock.Season.SUMMER, day, 14 * 60)
	_talk(AstronomyProgram.LEADER)
	check(QuestLog.active.has("dara_dark_sky") and Inventory.count("sky_quality_meter") == 1, "Darker Than You Think starts, with the meter")
	var quest := QuestLog.get_quest("dara_dark_sky")
	check("dark sky park" in " ".join(quest.intro).to_lower() and "isn't" in quest.intro[0], "Dara says Yosemite isn't a certified dark sky park yet")
	# readings: by day, no; on a clear night with a thin moon, yes
	_set_clock(GameClock.Season.SUMMER, 2, 13 * 60)
	world._enter_region("glacier_point", "amphitheater")
	for i in 6:
		await get_tree().process_frame
	GameClock.paused = true
	_set_clock(GameClock.Season.SUMMER, 2, 13 * 60)
	var spot := world.region.find_child("Work_sky_glacier_point", true, false) as WorkSpot
	check(spot != null and spot.visible and spot.is_usable(), "the reading stake stands at Glacier Point while the step is on")
	await _frames(4)
	check(Stargazing.reading_blocked(get_tree()) == "day", "no readings by day (%s)" % Stargazing.reading_blocked(get_tree()))
	spot.interact(world.player)
	await _frames(4)
	check(not Stewardship.is_done("sky_glacier_point"), "so nothing's read")
	_set_clock(GameClock.Season.SUMMER, 2, 22 * 60 + 30)
	await _frames(30)
	var blocked := Stargazing.reading_blocked(get_tree())
	if Weather.clouds_now() > Stargazing.CLOUD_LIMIT:
		check(blocked == "clouds", "clouds stop a reading")
	else:
		check(blocked == "", "a dark, clear night with a thin moon is fine (%s)" % blocked)
		spot.interact(world.player)
		for i in 3000:
			await get_tree().process_frame
			if Stewardship.is_done("sky_glacier_point"):
				break
		check(Stewardship.is_done("sky_glacier_point") and Stargazing.readings.has("sky_glacier_point"), "a reading at Glacier Point is taken")
		var v := float(Stargazing.readings.get("sky_glacier_point", {}).get("mag", 0.0))
		check(v > 21.0 and v < 21.5, "and reads about 21.3 (%.2f)" % v)
		check(world.player.can_act, "and you're free again")
	# a full moon washes it out
	_set_clock(GameClock.Season.SUMMER, 14, 22 * 60 + 30)
	check(Stargazing.moon_washing(), "the full moon is up and bright")
	# the rest, done the quick way
	for s: Dictionary in Stewardship.spots_for("sky_readings"):
		if not Stewardship.is_done(s.id):
			var node := WorkSpot.make(s)
			add_child(node)
			Stargazing.take_reading(s.id)
			node.finish_work("Read.")
			node.queue_free()
	check(Stargazing.readings.size() == 5 and Stargazing.journal_lines().size() == 5, "five readings, all in the journal")
	_set_clock(GameClock.Season.SUMMER, 3, 14 * 60)
	_talk(AstronomyProgram.LEADER)
	check(QuestLog.active.get("dara_dark_sky", -1) == 1, "then she wants them at a program")
	_talk(AstronomyProgram.LEADER)
	check(not QuestLog.is_completed("dara_dark_sky"), "not in the afternoon")
	_set_clock(GameClock.Season.SUMMER, 3, 21 * 60 + 40)
	_talk(AstronomyProgram.LEADER)
	check(not QuestLog.is_completed("dara_dark_sky"), "nor at the Welcome Center: it's for the group on the field")
	QuestLog.mark_event("readings_shared") # the field gives it (test_field)
	_talk(AstronomyProgram.LEADER)
	check(QuestLog.is_completed("dara_dark_sky") and Gear.count("green_laser") == 1 and Inventory.count("star_chart") == 1,
		"at the program: the green laser and the planisphere")
	check(QuestLog.get_quest("dara_dark_sky").reward_items.keys().all(func(k: String) -> bool: return not FoodDB.FOODS.has(k)) if "FOODS" in FoodDB else true,
		"the rewards aren't food")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func test_laser() -> void:
	var player: Player = world.player
	var laser: PlayerLaser = player.laser
	check(laser != null, "the player has a laser holder")
	Gear.remove("green_laser", 9)
	check(laser.blocked() == "none", "no laser, no beam")
	Gear.add("green_laser")
	# night, outdoors
	_set_clock(GameClock.Season.SUMMER, 2, 22 * 60 + 30)
	world._enter_region("ahwahnee_meadow", "school")
	await _frames(6)
	GameClock.paused = true
	_set_clock(GameClock.Season.SUMMER, 2, 22 * 60 + 30)
	await _frames(20)
	player.can_act = true
	check(laser.blocked() == "", "outdoors with the laser, it can come on")
	var press := InputEventAction.new()
	press.action = "laser"
	press.pressed = true
	Input.parse_input_event(press)
	await _frames(3)
	check(laser.on and not player.can_act, "the laser key switches it on and holds you still")
	var release := InputEventAction.new()
	release.action = "laser"
	release.pressed = false
	Input.parse_input_event(release)
	await _frames(30)
	check(laser.on, "a quick tap leaves it on")
	check(laser.beam.level > 0.8, "bright at night (%.2f)" % laser.beam.level)
	var from := laser.angle
	Input.action_press("move_right")
	await _frames(40)
	Input.action_release("move_right")
	check(laser.angle > from, "the walk keys sweep it")
	Input.action_press("move_right")
	await _frames(400)
	Input.action_release("move_right")
	check(laser.angle <= -PI / 2.0 + PlayerLaser.LEAN + 0.001 and sin(laser.angle) < -0.2, "but it only ever points up (%.2f)" % laser.angle)
	check(player.velocity == Vector2.ZERO, "you don't walk off while aiming")
	Input.parse_input_event(press)
	await _frames(3)
	check(not laser.on and player.can_act, "the key again switches it off")
	Input.parse_input_event(release)
	await _frames(3)
	# by day it's all but invisible
	_set_clock(GameClock.Season.SUMMER, 2, 13 * 60)
	await _frames(20)
	check(LaserBeam.night_level(get_tree()) < 0.1, "by day the beam is a faint trace (%.2f)" % LaserBeam.night_level(get_tree()))
	laser.switch_on()
	await _frames(20)
	check(laser.beam.level < 0.1, "and so it shows by day")
	laser.switch_off()
	# indoors it won't come on
	world._enter_region("welcome_center", "")
	await _frames(10)
	check(laser.blocked() == "indoors", "not indoors")
	_set_clock(GameClock.Season.SUMMER, 2, 22 * 60)


func test_field() -> void:
	var day := _clear_day(GameClock.Season.SUMMER, 1, 6)
	Stargazing.last_attended = []
	_set_clock(GameClock.Season.SUMMER, day, 22 * 60)
	world._enter_region("ahwahnee_meadow", "school")
	await _frames(6)
	GameClock.paused = true
	_set_clock(GameClock.Season.SUMMER, day, 22 * 60)
	await _frames(60)
	var field := world.region.find_child("SchoolField", true, false) as SchoolField
	check(field != null, "the Valley School field is in Ahwahnee Meadow")
	var dara := AstronomyProgram.leader_node(get_tree())
	check(dara != null and dara.region_id() == "ahwahnee_meadow" and dara.at_post(), "Dara is on the field at 10")
	check(AstronomyProgram.on_field(get_tree()), "the program is on")
	var scopes := field._scopes.filter(func(s: Telescope) -> bool: return s.is_out())
	check(scopes.size() == 3, "three telescopes are set up")
	var walkers := get_tree().get_nodes_in_group("travelers").filter(func(t: Node) -> bool:
		return t is Traveler and AstronomyProgram.is_member(t.plan_id) and is_instance_valid(t))
	check(walkers.size() == 6, "the whole group is out there (%d)" % walkers.size())
	check(walkers.all(func(t: Traveler) -> bool: return t.has_node("RedFlashlight") or t.get_children().any(func(c: Node) -> bool: return c is RedFlashlight)),
		"with red flashlights")
	# she switches it off now and then while she talks: wait for it
	for i in 1200:
		await get_tree().process_frame
		if field._laser != null and field._laser.level > 0.0:
			break
	check(field._laser != null and field._laser.level > 0.0, "Dara's green laser is up")
	# look through a scope: attended, with a line of lore
	world.player.global_position = scopes[0].global_position + Vector2(0, 16)
	scopes[0].interact(world.player)
	var box: DialogueBox = null
	for i in 400:
		await get_tree().process_frame
		var boxes := get_tree().get_nodes_in_group("dialogue_box")
		if not boxes.is_empty():
			box = boxes[0]
			if box.has_method("press"):
				box.reveal_all()
				box.press(false)
		if Stargazing.attended_tonight() and get_tree().get_nodes_in_group("dialogue_box").is_empty():
			break
	check(Stargazing.attended_tonight(), "looking through a telescope during the program counts")
	check(not Stargazing.lore_heard.is_empty(), "and the lore is kept for the journal")
	# with the readings done, coming onto the field lets Dara share them
	var was_done := QuestLog.is_completed("dara_dark_sky")
	QuestLog.completed.erase("dara_dark_sky")
	QuestLog.active["dara_dark_sky"] = 1
	QuestLog.unlocks.erase("readings_shared")
	world.player.global_position = field.to_global(SchoolField.HOME + Vector2(60, 40))
	await _frames(10)
	check(QuestLog.is_unlocked("readings_shared"), "on the field during the program, Dara wants your readings")
	QuestLog.active.erase("dara_dark_sky")
	if was_done:
		QuestLog.completed.append("dara_dark_sky")
	# talking to Dara on the field: the ordinary talk (quests, hearts, small
	# talk) through her Traveler node, and she goes back to her post
	dara.interact(world.player)
	for i in 400:
		await get_tree().process_frame
		var boxes := get_tree().get_nodes_in_group("dialogue_box")
		if boxes.is_empty() and not dara.busy():
			break
		for b in boxes:
			(b as DialogueBox).reveal_all()
			(b as DialogueBox).press(false)
	check(not dara.busy() and world.player.can_act, "talking to Dara on the field ends cleanly")
	# the headlamp goes red on the field with the filter
	Gear.add("red_lens")
	check(Stargazing.headlamp_courtesy(world.player) == "red", "with Dara's filter your headlamp glows red on the field")
	Gear.remove("red_lens", 9)
	check(Stargazing.headlamp_courtesy(world.player) == "off", "without it, it goes off")
	_set_clock(GameClock.Season.SUMMER, day, 11 * 60)
	await _frames(10)
	check(scopes.all(func(s: Telescope) -> bool: return not s.is_out()), "by day the scopes are put away")
