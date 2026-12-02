extends Node
## Headless test of word getting around (Echoes): a big deed is news the
## day after in its own hub and two days after elsewhere, each person tells
## it once, no more than a few in a hub, one a day, never the person who gave
## it and never the Native characters; the big ones come back as remembered
## lines, a week apart; festivals you went to and Megatron lit by your hand
## count; a save from before counts what's done as long ago; strangers on
## the road know you once you've settled in; and the Camp 4 board keeps
## clippings. All its lines follow the house style (numbers spelled out,
## but Camp 4 is a name).
## Run: godot --headless --path . res://tests/echoes_test.tscn
## Exit code is the number of failed checks. Uses its own save file.

const VALLEY := ["yosemite_village"]
const HIGH := ["tuolumne_meadows"]

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://echoes_test_save.json"
	SaveManager.delete_save()
	GameClock.paused = true
	await get_tree().process_frame
	test_lines()
	test_spread()
	test_caps()
	test_remembered()
	test_festivals()
	test_veiled()
	test_old_save()
	test_strangers()
	test_clippings()
	test_save_load()
	SaveManager.delete_save()
	print("echoes_test: %d failure(s)" % failures)
	get_tree().quit(failures)


func _fresh() -> void:
	NewGame.reset()
	GameClock.year = 1
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 5
	GameClock.minutes = 12 * 60


func _talk(id: String, places: Array) -> String:
	var character := QuestLog.get_character(id)
	var out := PackedStringArray()
	for line: Dictionary in SmallTalk.talk(character, character.display_name, PackedStringArray(places)):
		out.append(str(line.text))
	return "\n".join(out)


func _complete(quest_id: String) -> void:
	QuestLog.completed.append(quest_id)
	QuestLog.quest_completed.emit(QuestLog.get_quest(quest_id))


func test_lines() -> void:
	check(QuestTarget.hub_of(VALLEY[0]) == "yosemite_valley" and QuestTarget.hub_of(HIGH[0]) == "tuolumne_meadows", "the test's places are in the hubs it thinks")
	var bad := PackedStringArray()
	var digits := RegEx.create_from_string("[0-9]")
	for id: String in Echoes.DEEDS:
		var deed: Dictionary = Echoes.DEEDS[id]
		match deed.kind:
			"quest":
				if QuestLog.get_quest(id) == null:
					bad.append("%s: no such quest" % id)
			"festival":
				if not Festivals.all().any(func(f: Dictionary) -> bool: return f.id == id):
					bad.append("%s: no such festival" % id)
		if deed.get("lines", []).is_empty():
			bad.append("%s: no lines" % id)
		if deed.tier == "a" and not deed.has("remembered"):
			bad.append("%s: big but not remembered" % id)
		var texts: Array = deed.get("lines", []).duplicate()
		for key in ["remembered", "stranger", "clip"]:
			if deed.has(key):
				texts.append(deed[key])
		var voiced: Dictionary = deed.get("voiced", {}).duplicate()
		if deed.has("veiled"):
			texts.append_array(deed.veiled.lines)
			texts.append(deed.veiled.clip)
			voiced.merge(deed.veiled.get("voiced", {}))
			if not GuardianSearch.SIGHTINGS.any(func(s: Dictionary) -> bool: return s.quest == id):
				bad.append("%s: veiled but not a sighting" % id)
		for who: String in voiced:
			texts.append(voiced[who])
			if Echoes.keeps_quiet(who) or QuestLog.get_character(who) == null:
				bad.append("%s: %s can't say it" % [id, who])
		for text: String in texts:
			if "—" in text or "–" in text or digits.search(text.replace("Camp 4", "")) or " round " in text or "valley" in text:
				bad.append("%s: %s" % [id, text])
	check(bad.is_empty(), "every deed is real, has its lines, and they follow the house style %s" % [bad])


func test_spread() -> void:
	_fresh()
	_complete("harding_summit")
	check(Echoes.days_since("harding_summit") == 0, "finishing the Nose is a deed")
	check(not "Nose" in _talk("dick_leonard", VALLEY), "nobody's heard the same day")
	GameClock.day += 1
	var leonard := _talk("dick_leonard", VALLEY)
	check("Nose" in leonard, "the next day the Valley has (%s)" % leonard)
	check(not "Nose" in _talk("dick_leonard", VALLEY), "and each person tells it once")
	check(not "Nose" in _talk("warren_harding", VALLEY), "not the one who sent you up it")
	check(not "Nose" in _talk("tenaya", VALLEY), "and never the Native characters, whose lines wait on review")
	check(Echoes.fresh_for(QuestLog.get_character("john_muir"), PackedStringArray(HIGH)).is_empty(), "the high country hasn't heard yet")
	GameClock.day += 1
	check("Nose" in _talk("john_muir", HIGH), "it has the day after")
	var wren := _talk("wren_alvarez", VALLEY)
	check("Guardian" in wren and "headlamp" in wren, "Wren says it in her own words, and like everyone she thinks it was the Guardian (%s)" % wren)
	check(not "Nose" in _talk("mountain_shop", VALLEY), "the sighting's own witness leaves it to their story")
	GameClock.day += Echoes.FRESH_DAYS
	check(Echoes.fresh_for(QuestLog.get_character("greg"), PackedStringArray(VALLEY)).is_empty(), "after %d days it isn't fresh any more" % Echoes.FRESH_DAYS)


func test_caps() -> void:
	_fresh()
	_complete("anderson_summit")
	GameClock.day += 1
	var told := 0
	for id: String in ["dick_leonard", "bridget_degnan", "james_lamon", "jennie_curry", "jules_eichorn"]:
		var said := _talk(id, VALLEY)
		if "Half Dome" in said or "the Dome" in said:
			told += 1
	check(told == Echoes.HUB_SPEAKERS, "only %d people in a hub tell the same deed (%d did)" % [Echoes.HUB_SPEAKERS, told])
	_fresh()
	_complete("anderson_summit")
	GameClock.day += 1
	_complete("johnson_solo")
	GameClock.day += 1
	var first := _talk("greg", VALLEY)
	var second := _talk("greg", VALLEY)
	check("alone" in first.to_lower() or "Ten days" in first, "the newest deed first (%s)" % first)
	check(not "Dome" in second, "one deed a day from any one person")
	GameClock.day += 1
	check("Dome" in _talk("greg", VALLEY), "and the other the next day")


func test_remembered() -> void:
	_fresh()
	_complete("lost_guardian")
	var lamon := QuestLog.get_character("james_lamon")
	check(Echoes.remembered_for(lamon) == "", "not remembered while it's still news")
	GameClock.day += Echoes.REMEMBER_AFTER
	var line := Echoes.remembered_for(lamon)
	check(line == Echoes.DEEDS.lost_guardian.remembered, "a while after, it's remembered (%s)" % line)
	check(SmallTalk.choices(lamon, PackedStringArray(VALLEY)).any(func(c: Array) -> bool: return c[0] == line), "as one of their everyday lines")
	check(Echoes.remembered_for(QuestLog.get_character("galen_clark")) == "", "not by the one who gave it")
	Echoes.remembered_for(lamon)
	Echoes.note_said("james_lamon", line)
	check(Echoes.remembered_for(lamon) == "", "said once, not again that week")
	GameClock.day += Echoes.REMEMBER_EVERY
	check(Echoes.remembered_for(lamon) != "", "but the next week, maybe")
	_complete("hodges_rescue_team")
	GameClock.day += 20
	check(not Echoes.remembered_for(lamon).contains("rescue"), "small deeds aren't remembered")


func test_festivals() -> void:
	_fresh()
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 4
	Festivals.attended["fourth_of_july"] = GameClock.year
	Festivals.changed.emit()
	check(Echoes.days_since("fourth_of_july") == 0, "a festival you went to is a deed")
	GameClock.day += 1
	check("Fourth" in _talk("bridget_degnan", VALLEY), "people talk about the Fourth after")
	check(not "Fourth" in _talk("jennie_curry", VALLEY), "but not the host")
	GameClock.day += Echoes.FESTIVAL_DAYS
	check(Echoes.fresh_for(QuestLog.get_character("greg"), PackedStringArray(VALLEY)).is_empty(), "festival talk fades in %d days" % Echoes.FESTIVAL_DAYS)
	_fresh()
	GameClock.season = GameClock.Season.FALL
	GameClock.day = 9
	QuestLog.unlocks.append(Festivals.LIT_BY_YOU)
	Festivals.attended["megatron"] = GameClock.year
	Festivals.changed.emit()
	check(Echoes.days_since("lit_megatron") == 0 and Echoes.days_since("megatron") == -1, "lighting Megatron yourself is the bigger deed")


func test_veiled() -> void:
	_fresh()
	_complete("harding_summit")
	GameClock.day += 1
	var said := _talk("greg", VALLEY)
	check("Guardian" in said and not "you" in said.to_lower().replace("your", ""), "before the cave, the Nose is talk of the Guardian, not of you (%s)" % said)
	check("is the Guardian back?" in Echoes.clippings(), "and so is the clipping")
	GameClock.day += Echoes.REMEMBER_AFTER
	check(Echoes.remembered_for(QuestLog.get_character("greg")) == "", "nobody remembers it as yours yet")
	_complete("johnson_solo")
	_complete("anderson_summit")
	check(not "Nose" in Echoes.stranger_line("traveler:veil", 1.0), "and strangers don't know you by it")
	_complete("lost_guardian")
	check(Echoes.veil("harding_summit").is_empty() and "The Valley has a Guardian again" in Echoes.clippings(), "after the cave the veil comes off, and the news is yours")
	GameClock.day += Echoes.REMEMBER_EVERY
	var lamon := QuestLog.get_character("james_lamon")
	check(Echoes.DEEDS.harding_summit.remembered in [Echoes.remembered_for(lamon), Echoes.DEEDS.lost_guardian.remembered]
		and Echoes.line_of("dick_leonard", "harding_summit") in Echoes.DEEDS.harding_summit.lines, "and people talk of it as yours")


func test_old_save() -> void:
	_fresh()
	QuestLog.completed.append("anderson_summit")
	GameClock.day += 1
	check(Echoes.fresh_for(QuestLog.get_character("greg"), PackedStringArray(VALLEY)).is_empty(), "a deed from an older save isn't fresh news")
	check(Echoes.deeds.get("anderson_summit", 0) == Echoes.LONG_AGO, "it's long ago")
	check(Echoes.remembered_for(QuestLog.get_character("greg")) != "", "but it's remembered")


func test_strangers() -> void:
	_fresh()
	check(not Echoes.known_to_strangers(), "strangers don't know a newcomer")
	check(Echoes.stranger_line("traveler:test", 1.0) == "", "so they say nothing")
	_complete("harding_summit")
	_complete("johnson_solo")
	check(Echoes.known_to_strangers(), "two big deeds and they do")
	var line := Echoes.stranger_line("traveler:test", 1.0)
	check(line == Echoes.DEEDS.johnson_solo.stranger, "a stranger brings up the one that isn't still a Guardian sighting (%s)" % line)
	check(Echoes.stranger_line("traveler:test", 1.0) == "", "once a day")
	check(Echoes.stranger_line("traveler:other", 0.0) == "", "and only now and then")
	check(Echoes.stranger_line("traveler:native", 1.0, "tenaya") == "", "never from a Native character")


func test_clippings() -> void:
	_fresh()
	check(Echoes.clippings() == "", "no clippings before anything's happened")
	_complete("harding_summit")
	GameClock.day += 1
	_complete("ansel_exhibition")
	var text := Echoes.clippings()
	check("Headlamp on the Nose" in text and "(Summer 5)" in text and Echoes.date_text(6) == "Spring 6" and Echoes.date_text(6 + 4 * GameClock.DAYS_PER_SEASON) == "Spring 6, Year 2", "the board keeps a dated clipping (%s)" % text)
	check(text.find("Best's Studio") < text.find("the Nose"), "newest first")
	check(BoardRequests.read().ends_with(text), "reading the board shows them")


func test_save_load() -> void:
	_fresh()
	_complete("harding_summit")
	GameClock.day += 1
	_talk("dick_leonard", VALLEY)
	var saved := JSON.parse_string(JSON.stringify(Echoes.save_data())) as Dictionary
	Echoes.start_new_game()
	check(Echoes.deeds.is_empty(), "a new game starts with nothing said")
	Echoes.load_data(saved)
	check(Echoes.days_since("harding_summit") == 1 and Echoes.told.get("dick_leonard", {}).has("harding_summit"), "deeds and who told them survive a save")
	check(not "Nose" in _talk("dick_leonard", VALLEY), "so nobody repeats themselves after loading")
