extends Node
## Headless test of your calendar (Calendar, scripts/story/calendar.gd, and
## the Journal's Calendar chapter): it starts empty and fills only with what
## you hear of (a bulletin board's posted seasons and festival flyers, a
## closure, a festival's host, a quest waiting for its season, a quest or
## camp that tells of a camp's party, a sight you've seen, the ice), the
## dates match the game's own tables (spans over the new year too), the
## morning word about tomorrow and last days, and saving.
## Run: godot --headless --path . res://tests/calendar_test.tscn
## Exit code is the number of failed checks.

var failures := 0
var world: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://calendar_test_save.json"
	SaveManager.delete_save()
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await _frames(3)
	GameClock.paused = true
	GameClock.year = 1
	GameClock.season = GameClock.Season.SPRING
	GameClock.day = 2
	test_entries()
	test_board()
	test_hearing()
	test_reminders()
	await test_journal()
	test_save()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func test_entries() -> void:
	check(Calendar.known_entries().is_empty(), "a new game's calendar is empty")
	var prom := Calendar.get_entry("festival:sunrise_prom")
	check(not prom.is_empty() and prom.season == GameClock.Season.SUMMER and prom.day == 14 and prom.where.contains("Sunrise"), "Sunrise Prom is Summer 14 at Sunrise")
	var camps := Calendar.get_entry("hsc_season")
	check(camps.from == HighSierraCamps.first_opening() and camps.from == [GameClock.Season.SUMMER, 6] and camps.to == [GameClock.Season.FALL, HighSierraCamps.FALL_DAYS_OPEN], "the camps' season runs from the first camp's opening (Summer 6), as HighSierraCamps has it")
	var setup := Calendar.get_entry("hsc_setup")
	check(setup.from == [GameClock.Season.SUMMER, 4] and setup.to == [GameClock.Season.SUMMER, 13], "the setup crew is out from Summer 4 till the day before Vogelsang opens: %s" % str(setup))
	var opens := PackedStringArray()
	for camp: String in HighSierraCamps.all():
		var entry := Calendar.get_entry("hsc_open:" + camp)
		opens.append("%s %d" % [entry.name, entry.day])
	check(", ".join(opens) == "Glen Aulin camp opens 6, May Lake camp opens 8, Sunrise camp opens 10, Merced Lake camp opens 12, Vogelsang camp opens 14", "each camp's opening day is on it, one by one round the loop: %s" % ", ".join(opens))
	check(Calendar.get_entry("road:tioga_road").to == Park.SEASONAL.tioga_road.close, "the Tioga Road's dates come from Park.SEASONAL")
	var ice := Calendar.ice_span()
	check(ice.size() == 2 and ice[0][0] >= GameClock.Season.FALL and ice[1][0] <= GameClock.Season.SUMMER, "ice fishing runs from late in the year round into the next: %s" % str(ice))
	var ice_entry := Calendar.get_entry("ice_season")
	check(Calendar.covers(ice_entry, GameClock.Season.WINTER, 10) and not Calendar.covers(ice_entry, GameClock.Season.SUMMER, 20), "...so it covers mid-winter and not summer")
	check(Seasons.ice_cover(ice[0][0], ice[0][1], "tuolumne_meadows", "tuolumne_meadows") >= LakeIce.SOLID, "...from the first day the ice holds you")
	check(Calendar.covers(Calendar.get_entry("sky:moonbow"), GameClock.Season.SPRING, 14) and not Calendar.covers(Calendar.get_entry("sky:moonbow"), GameClock.Season.SPRING, 20), "the moonbow is on spring's full-moon nights")
	check(Calendar.when_short(Calendar.get_entry("ski_season")) == "all winter", "skiing is all winter, snow permitting")
	check(Calendar.get_entry("quest:solberg_kick_and_glide").seasons == [GameClock.Season.WINTER], "a seasonal quest knows its season")
	check(not Calendar.learn("no_such_thing"), "only real entries go on it")


func test_board() -> void:
	var text := Calendar.read_board("RouteBoard")
	check(Calendar.is_known("road:tioga_road") and Calendar.is_known("road:half_dome_cables") and text.contains("this year's dates for Tioga Road, Glacier Point Road"),
		"the Camp 4 board posts the park's seasons, and they go on your calendar")
	check(Calendar.heard("road:mist_trail") == "posted on the Camp 4 board", "...saying where you read it")
	check(Calendar.is_known("festival:wildflower_walk") and text.contains("A flyer: The Wildflower Walk"), "...and a flyer for the Wildflower Walk ten days off")
	check(not Calendar.is_known("festival:fourth_of_july") and not Calendar.is_known("festival:bracebridge"), "...but not festivals months away")
	check(not Calendar.is_known("hsc_season") and not Calendar.is_known("festival:sunrise_prom"), "...nor the camps' doings, which Tuolumne posts")
	Calendar.read_board("TuolumneBoard")
	check(Calendar.is_known("hsc_season") and Calendar.is_known("ice_season") and not Calendar.is_known("festival:sunrise_prom"), "Tuolumne's board posts the camps' season and the ice, not the camps' parties")
	check(Calendar.is_known("hsc_setup") and Calendar.is_known("hsc_open:vogelsang"), "...and with the camps' season come the setup crew's days and each camp's opening")
	check(not Calendar.is_known("festival:camp_christmas"), "...nor, in spring, High Camp Christmas")
	var was := [GameClock.season, GameClock.day]
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 10
	text = Calendar.read_board("TuolumneBoard")
	var christmas := Calendar.get_entry("festival:camp_christmas")
	check(Calendar.is_known("festival:camp_christmas") and text.contains("A flyer: High Camp Christmas") and christmas.date == "July 31" and christmas.day == 19 and christmas.where == "every High Sierra Camp",
		"in July its flyer's up in Tuolumne: July 31, every camp")
	Calendar.known.erase("festival:camp_christmas")
	GameClock.season = was[0]
	GameClock.day = was[1]
	check(Calendar.read_board("SomeOtherBoard") == "", "a board that posts nothing adds nothing")


func test_hearing() -> void:
	var why := Calendar.closure_text("glacier_point_road")
	check(Calendar.is_known("road:glacier_point_road") and why.begins_with(Park.SEASONAL.glacier_point_road.why), "a closure says why")
	Calendar.known.erase("road:glacier_point_road")
	why = Calendar.closure_text("glacier_point_road")
	check(why.ends_with("(Its dates are in your calendar now.)") and Calendar.heard("road:glacier_point_road") == "from a closure sign", "...and puts the road's dates on your calendar the first time")
	check(Calendar.closure_text("glacier_point_road") == Park.SEASONAL.glacier_point_road.why, "...only the first time")
	# a quest waiting for its season
	var solberg := QuestLog.get_quest("solberg_kick_and_glide")
	Calendar.waiting_quest(solberg)
	check(Calendar.is_known("quest:solberg_kick_and_glide") and Calendar.is_known("ski_season") and Calendar.heard("ski_season") == "from Marit Solberg",
		"Marit saying to come back in winter puts her, and the ski season, on the calendar")
	QuestLog.active[solberg.id] = 0
	check(Calendar.is_known("quest:solberg_kick_and_glide") and not Calendar.known_entries().any(func(e: Dictionary) -> bool: return e.id == "quest:solberg_kick_and_glide"),
		"once you're on her quest, it's no longer a date")
	QuestLog.active.erase(solberg.id)
	# a camp's party: its lead-up quest, or the camp's chalkboard
	QuestLog.active["greg_beach_ball"] = 0
	QuestLog.changed.emit()
	check(Calendar.is_known("festival:beach_party") and Calendar.heard("festival:beach_party") == "from Greg", "Greg's ball quest tells you of the Beach Party")
	QuestLog.active.erase("greg_beach_ball")
	QuestLog.unlocks.append("hsc_visit_vogelsang")
	QuestLog.changed.emit()
	check(Calendar.is_known("festival:space_camp") and Calendar.heard("festival:space_camp") == "on the camp's chalkboard", "visiting Vogelsang, its chalkboard has Space Camp")
	check(Calendar.heard("festival:camp_christmas") == "on the camp's chalkboard", "...and High Camp Christmas, as every camp's does")
	# seeing it
	QuestLog.unlocks.append("saw_horsetail")
	QuestLog.changed.emit()
	check(Calendar.is_known("sky:horsetail") and Calendar.heard("sky:horsetail") == "you saw it", "seeing Horsetail Fall glow puts it on the calendar")
	# the host of a Valley festival, a few weeks ahead (Spring 2: the Fourth is 30 days off)
	check(Calendar.talk_to("jennie_curry", "Jennie Curry").is_empty(), "Jennie doesn't bring up the Fourth a month ahead")
	GameClock.day = 10
	var said := Calendar.talk_to("jennie_curry", "Jennie Curry")
	check(said.size() == 1 and said[0].speaker == "Jennie Curry" and said[0].text.contains("Summer 4") and Calendar.is_known("festival:fourth_of_july"),
		"...but three weeks ahead she mentions it, and it's on")
	check(Calendar.talk_to("enid_michael", "Enid Michael").is_empty(), "a host whose festival you know says nothing more about it")
	check(Calendar.ice_text("x") == "x", "testing the ice when you know its season says nothing extra")
	Calendar.entered_region("badger_pass")
	check(Calendar.is_known("ski_season"), "Badger Pass tells you its season")


func test_reminders() -> void:
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 13
	var words := Calendar.reminders()
	check(words.is_empty() or not words[0].contains("Sunrise Prom"), "no word of Sunrise Prom till you've heard of it")
	Calendar.learn("festival:sunrise_prom", "test", true)
	words = Calendar.reminders()
	check(words.size() >= 1 and words[0].begins_with("Tomorrow: Sunrise Prom, 6 PM to 9 PM, at Sunrise"), "the morning before, a word about tomorrow's prom: %s" % str(words))
	GameClock.season = GameClock.Season.FALL
	GameClock.day = HighSierraCamps.FALL_DAYS_OPEN
	words = Calendar.reminders()
	check(words.has("Last day: The High Sierra Camps are open through tonight."), "the camps' last day gets a word: %s" % str(words))
	GameClock.day = HighSierraCamps.FALL_DAYS_OPEN - 1
	words = Calendar.reminders()
	check(words.has("Tomorrow is the last day for the High Sierra Camps."), "...and so does the day before")
	check(words.size() <= 2, "never more than two lines")
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 7
	Calendar.learn("hsc_season", "test", true)
	words = Calendar.reminders()
	check(words.has("Tomorrow: May Lake camp opens, at May Lake High Sierra Camp."), "the day before a camp opens gets a word: %s" % str(words))
	GameClock.day = 8
	check(Calendar.reminders().has("May Lake camp opens today."), "...and its opening day")
	GameClock.season = GameClock.Season.WINTER
	GameClock.day = 17
	check(Calendar.reminders().has("Tonight: Horsetail Fall glows, 5:20 PM."), "the first evening of Horsetail Fall")
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 2
	var next := Calendar.next_up()
	check(not next.is_empty() and next.entry.id == "festival:fourth_of_july" and next.days == 2, "next up from Summer 2 is the Fourth, two days off")


func test_journal() -> void:
	var journal: Journal = get_tree().get_first_node_in_group("journal")
	journal.open_at(Journal.Tab.JOURNAL, "Calendar")
	await _frames(2)
	check(journal.chapter_name(journal.chapter()) == "Calendar", "the Journal has a Calendar chapter")
	var shown := PackedStringArray()
	var grids: Array = []
	var start := journal._chapter_starts[journal.chapter()]
	for i in range(start, journal._body.get_child_count()):
		var node := journal._body.get_child(i)
		if node is Label:
			shown.append((node as Label).text)
		elif node is CalendarGrid:
			grids.append(node)
	var text := "\n".join(shown)
	check(grids.size() == 4 and text.contains("Summer, Year 1 (now)") and text.contains("Spring, Year 2"), "a grid for each season, this one first, round to next spring")
	check(text.contains("Next: The Fourth at Camp Curry, in 2 days."), "it says what's next")
	check(text.contains("4 · The Fourth at Camp Curry, 5 PM to 10 PM") and text.contains("14 · Sunrise Prom, 6 PM to 9 PM"), "summer's festivals you've heard of are listed")
	check(text.contains("6 · The High Sierra Camps open (till Fall 10)") and text.contains("10 · Last day: The High Sierra Camps"), "the camps' opening and last day")
	check(text.contains("4 · High Sierra Camp setup begins (till Summer 13)") and text.contains("8 · May Lake camp opens") and text.contains("14 · Vogelsang camp opens"), "the setup crew's days and each camp's opening")
	check(text.contains("All winter · Skiing at Badger Pass, 9 AM to 4 PM"), "skiing all winter")
	check(text.contains("17 to 28 · Horsetail Fall glows, 5:20 PM"), "Horsetail Fall's evenings")
	check(not text.contains("Merced Lake Beach Party") or Calendar.is_known("festival:beach_party"), "only what you've heard of")
	check(not text.contains("Megatron") and not text.contains("Bracebridge"), "nothing you haven't heard of shows")
	var summer: CalendarGrid = grids[0]
	check(summer.today == 2 and summer.days[13].marks.size() == 2 and summer.days[3].marks.size() == 1 and summer.days[20].marks.size() == 1, "the summer grid marks the Fourth, the prom and the beach party, and rings today")
	check(summer.days[0].bars.size() >= 2, "...and the camps and the Tioga Road open")
	var winter: CalendarGrid = grids[2]
	check(winter.today == 0 and winter.days[18].tint.a > 0.0 and winter.days[5].tint.a == 0.0, "the winter grid tints Horsetail's days")
	journal.show_chapter(0)
	await _frames(2)
	var row := journal._overview_entries().filter(func(r: Dictionary) -> bool: return r.name == "Calendar")
	check(row.size() == 1 and str(row[0].hint).begins_with("Next: The Fourth at Camp Curry"), "the Overview has a Calendar row saying what's next")
	journal.close()


func test_save() -> void:
	var count := Calendar.known.size()
	SaveManager.save_game()
	Calendar.start_new_game()
	check(Calendar.known.is_empty(), "a new game forgets it")
	SaveManager.load_game()
	check(Calendar.known.size() == count and Calendar.heard("road:mist_trail") == "posted on the Camp 4 board", "the calendar survives a save")
