extends Node
## Headless test of the smaller things people notice (Noticed): falls,
## backing off, clean repeats, summit registers, passing out, favors and
## clothes; the bigger news and Echoes come first; nothing from or about the
## Native characters; and every line is well formed.
## Run: godot --headless --path . res://tests/noticed_test.tscn
## Exit code is the number of failed checks. Uses its own save file.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://noticed_test_save.json"
	SaveManager.delete_save()
	GameClock.paused = true
	await get_tree().process_frame
	test_lines()
	test_news()
	test_climbs()
	test_favors()
	test_clothes()
	SaveManager.delete_save()
	print("noticed_test: %d failure(s)" % failures)
	get_tree().quit(failures)


func _fresh() -> void:
	NewGame.reset()
	GameClock.year = 1
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 5
	GameClock.minutes = 12 * 60


func _talk(id: String) -> String:
	var character := QuestLog.get_character(id)
	var out := PackedStringArray()
	for line: Dictionary in SmallTalk.talk(character, character.display_name):
		out.append(str(line.text))
	return "\n".join(out)


func test_lines() -> void:
	var bad := PackedStringArray()
	var digits := RegEx.create_from_string("[0-9]")
	var all := []
	for id: String in Noticed.NEWS:
		for kind: String in Noticed.NEWS[id]:
			var text: String = Noticed.NEWS[id][kind]
			all.append([id, text])
			if not kind in Noticed.MINOR or text.count("%s") != (1 if kind in Noticed.NAMED else 0) or text.count("%") != text.count("%s"):
				bad.append("%s %s" % [id, kind])
	for id: String in Noticed.WEARING:
		for item: String in Noticed.WEARING[id]:
			all.append([id, Noticed.WEARING[id][item]])
			if not Wardrobe.is_wearable(item):
				bad.append("%s: no such thing to wear: %s" % [id, item])
	for item: String in Noticed.PASSER:
		all.append(["", Noticed.PASSER[item]])
		if not Wardrobe.is_wearable(item):
			bad.append("no such thing to wear: %s" % item)
	for entry: Array in all:
		var id: String = entry[0]
		var text: String = entry[1]
		if id != "" and (QuestLog.get_character(id) == null or id in SmallTalk.AWAITING_REVIEW):
			bad.append("%s can't have lines" % id)
		if text.length() > DialogueBox.PAGE_CHARS or "—" in text or "–" in text or digits.search(text):
			bad.append("style: %s" % text)
	for id: String in Noticed.SUMMIT_REGISTERS:
		if Challenges.kind_of(id) != "register":
			bad.append("no register %s" % id)
	check(bad.is_empty(), "every line is well formed (%s)" % [bad])


func test_news() -> void:
	_fresh()
	Friendship.note_news("fall", "the Nose")
	Friendship.note_news("climb", "Snake Dike")
	check("Snake Dike" in _talk("royal_robbins"), "a first ascent is told ahead of a fall")
	_fresh()
	Friendship.note_news("fall", "the Nose")
	check("You fell on the Nose" in _talk("royal_robbins"), "a fall is noticed")
	check(not "You fell on" in _talk("royal_robbins"), "and only once")
	_fresh()
	Friendship.note_news("passout", "late")
	check("driven home asleep" in _talk("jo_tolliver"), "passing out is noticed")
	_fresh()
	var register := {"id": "register_tuolumne_meadows"}
	Noticed.register_signed(register)
	check("Lembert Dome" in _talk("clare_hodges"), "a summit register is noticed")
	Noticed.register_signed({"id": "register_hetch_hetchy"})
	check(Friendship.news.size() == 1, "a benchmark by the dam isn't a summit")
	_fresh()
	Friendship.note_news("help", "Jennie Curry", "jennie_curry")
	check(Friendship.news_for("jennie_curry", Noticed.kinds("jennie_curry")).is_empty(), "whoever you helped doesn't tell you about it")
	Friendship.load_data(JSON.parse_string(JSON.stringify(Friendship.save_data())))
	check(Friendship.news_for("jennie_curry", Noticed.kinds("jennie_curry")).is_empty() and "Jennie Curry" in _talk("james_lamon"), "after a save and load too")


func _state(falls: int, moves: int, success: bool) -> V2Result:
	var result := V2Result.new()
	result.falls = falls
	result.moves = moves
	result.success = success
	return result


func test_climbs() -> void:
	_fresh()
	var route: RouteData = null
	for r: RouteData in Guidebook.routes():
		if not r.boulder:
			route = r
			break
	var kind := func() -> String: return "" if Friendship.news.is_empty() else str(Friendship.news.back().kind)
	Noticed.after_climb(route, false, _state(0, 1, false), false, Achievements.NO_MEDAL)
	check(kind.call() == "", "walking straight off isn't backing off")
	Noticed.after_climb(route, false, _state(0, 9, false), false, Achievements.NO_MEDAL)
	check(kind.call() == "backoff", "coming down from partway is")
	Noticed.after_climb(route, false, _state(2, 9, false), false, Achievements.NO_MEDAL)
	check(kind.call() == "fall", "and so is falling off")
	_fresh()
	Noticed.after_climb(route, true, _state(1, 20, true), false, Achievements.BRONZE)
	check(kind.call() == "", "one fall on the way up isn't talked about")
	var clean := _state(0, 20, true)
	clean.route = route
	Noticed.after_climb(route, true, clean, false, Achievements.BRONZE)
	check(kind.call() == "clean", "going back and doing it clean is")


func test_favors() -> void:
	_fresh()
	var side: QuestData = null
	for quest: QuestData in QuestLog.QUESTS:
		if quest.giver == "enid_michael" and not quest.main_line and not quest.press_line and not Echoes.DEEDS.has(quest.id):
			side = quest
			break
	QuestLog.completed.append(side.id)
	QuestLog.quest_completed.emit(side)
	check(not Friendship.news.is_empty() and Friendship.news.back().kind == "help", "finishing a side story is a favor people hear of")
	check("Enid Michael" in _talk("james_lamon"), "and pass on by name")


func test_clothes() -> void:
	_fresh()
	Inventory.add("golden_slippers", 1)
	Wardrobe.wear("golden_slippers")
	var said := Noticed.wearing("warren_harding")
	check(said.size() == 1 and "Golden shoes" in said[0], "people remark on what you've got on")
	check(Noticed.passer_line("a", 0.0) != "" and Noticed.passer_line("a", 0.0) == "", "a hiker does too, once a day")
	Wardrobe.take_off("golden_slippers")
	check(Noticed.wearing("warren_harding").is_empty(), "not once it's off")
