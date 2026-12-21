extends Node
## Headless test of the Guardian's Rounds (GuardianRounds): Galen Clark's
## main-line quest that sends you round the five High Sierra Camps for the
## pages the missing Guardian left, which the cave then waits on. Covers the
## quest's place in the story, the managers handing over pages (only theirs,
## only once, only while the quest is on), the Quests card's count, the map
## flag moving camp to camp, Clark taking the pages, the keepsake, the
## sighting and Jennie Curry's beat, the camp stories' Guardian lines, and
## saving.
## Run: godot --headless --path . res://tests/guardian_rounds_test.tscn
## Exit code is the number of failed checks.

const CAMPS := ["glen_aulin", "may_lake", "sunrise", "merced_lake", "vogelsang"]

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://guardian_rounds_test_save.json"
	SaveManager.delete_save()
	test_definitions()
	test_offered()
	test_pages()
	test_turn_in()
	test_late_arrival()
	test_save()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func new_game(season := GameClock.Season.SUMMER) -> void:
	NewGame.reset()
	GameClock.season = season
	# every camp's open (they open one by one, the last on Summer 14)
	GameClock.day = 16
	GameClock.minutes = 10 * 60


func _texts(lines: Array) -> String:
	return "\n".join(lines.map(func(l: Dictionary) -> String: return l.text))


## Finish every quest before the rounds in the story's order, then talk to
## Clark until he offers them (he may have news to tell first).
func _ready_for_rounds() -> void:
	for id in _before_rounds():
		if not QuestLog.is_completed(id):
			QuestLog.completed.append(id)
	for i in 6:
		if QuestLog.active.has(GuardianRounds.QUEST):
			return
		QuestLog.talk_to("galen_clark")


func _before_rounds() -> Array:
	var out := []
	for quest: QuestData in QuestLog.QUESTS:
		if quest.id == GuardianRounds.QUEST:
			break
		out.append(quest.id)
	return out


func test_definitions() -> void:
	var quest := QuestLog.get_quest(GuardianRounds.QUEST)
	check(quest != null and quest.main_line and quest.giver == "galen_clark", "the rounds are Galen Clark's, on the main line")
	check(quest != null and "muir_cathedral" in quest.requires and quest.offered_in == 6, "offered in summer and fall (the camps open till Fall 10), once you've been up to Tuolumne")
	var season := GameClock.season
	var day := GameClock.day
	GameClock.season = GameClock.Season.FALL
	GameClock.day = 5
	var early_fall := QuestLog.offered_now(quest)
	GameClock.day = HighSierraCamps.FALL_DAYS_OPEN + 1
	var late_fall := QuestLog.offered_now(quest)
	check(GuardianRounds.closing_warning() == "", "no closing warning once the camps are down")
	GameClock.day = 5
	check("come down after Fall 10" in GuardianRounds.progress_text(), "in early fall the step says when the camps come down: %s" % GuardianRounds.progress_text())
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 16
	check(GuardianRounds.closing_warning() == "", "no closing warning in summer")
	GameClock.season = GameClock.Season.FALL
	GameClock.season = season
	GameClock.day = day
	check(quest != null and quest.camps_open and early_fall and not late_fall, "Clark hands them over in early fall too, but not once the crews have gone down")
	check(GuardianRounds.QUEST in QuestLog.get_quest(QuestLog.FINALE_QUEST).requires, "the cave waits on the rounds")
	check(GuardianRounds.QUEST in QuestLog.HIGH_COUNTRY_QUESTS, "the tent can sleep you through to the thaw for them")
	var ids := HighSierraStory.camps().map(func(c: Dictionary) -> String: return c.id)
	check(GuardianRounds.ORDER == ids, "a page for each camp, in loop order")
	var hands := {}
	for camp: String in GuardianRounds.PAGES:
		var page: Dictionary = GuardianRounds.PAGES[camp]
		var item := ItemDB.get_item(page.item)
		check(item != null and item.icon != null, "%s's page is an item, with an icon" % camp)
		check(not "Guardian" in page.text and not "signed" in page.text, "%s's page is unsigned and never names the Guardian" % camp)
		hands[page.hand] = true
		var manager := "hsc_%s_manager" % camp
		check(GuardianRounds.manager_camp(manager) == camp, "%s's manager keeps its page" % camp)
	check(hands.size() == 5, "five pages in five different hands")
	check(GuardianRounds.manager_camp("hsc_glen_aulin_cook") == "", "the cook doesn't keep the page")
	check(Camp.KEEPSAKES.any(func(k: Dictionary) -> bool: return k.quest == GuardianRounds.QUEST), "the pages go on the keepsake shelf")
	check(GuardianSearch.SIGHTINGS.any(func(s: Dictionary) -> bool: return s.quest == GuardianRounds.QUEST), "the rounds turn up a sighting")
	check(RegisterPages.HISTORY.has(GuardianRounds.QUEST), "and a Register page with its note")
	for id in ["kochakji_camp_mail", "curry_marys_lake", "ansel_sunrise", "hodges_patrol_log", "matthes_highest_camp"]:
		var side := QuestLog.get_quest(id)
		check(side != null and "Guardian" in " ".join(side.outro), "the camp story %s hears about the Guardian up there" % id)


func test_offered() -> void:
	new_game(GameClock.Season.WINTER)
	QuestLog.completed.append_array(_before_rounds())
	check(QuestLog.available_from("galen_clark") == null or QuestLog.available_from("galen_clark").id != GuardianRounds.QUEST, "not offered in winter")
	new_game()
	_ready_for_rounds()
	check(QuestLog.active.has(GuardianRounds.QUEST), "in summer Clark sends you on the rounds")


func test_pages() -> void:
	new_game()
	check(not GuardianRounds.has_crew_talk("hsc_glen_aulin_manager"), "no page before Clark asks")
	_ready_for_rounds()
	check(GuardianRounds.next_region() == HighSierraStory.camp("glen_aulin").region, "the flag starts at Glen Aulin")
	var target := QuestTarget.for_quest(QuestLog.get_quest(GuardianRounds.QUEST))
	check(target.get("region") == HighSierraStory.camp("glen_aulin").region, "and the map's flag is on it (%s)" % str(target))
	check("0 of 5" in QuestLog.objective_text(QuestLog.get_quest(GuardianRounds.QUEST)), "the Quests card counts the pages")
	var lines := GuardianRounds.crew_talk("hsc_may_lake_manager", "Manager")
	check(Inventory.count("rounds_page_may_lake") == 1 and "Hoffmann" in _texts(lines), "the May Lake manager hands over May Lake's page")
	check(_texts(lines).contains("line of your own"), "and you write your line at its foot")
	check(GuardianRounds.crew_talk("hsc_may_lake_manager", "Manager").is_empty(), "only once")
	check(GuardianRounds.crew_talk("hsc_may_lake_cook", "Cook").is_empty(), "the cook has no page")
	check(GuardianRounds.next_region() == HighSierraStory.camp("glen_aulin").region, "the flag still waits at Glen Aulin")
	for camp: String in ["glen_aulin", "sunrise", "merced_lake"]:
		GuardianRounds.crew_talk("hsc_%s_manager" % camp, "Manager")
	check(GuardianRounds.next_region() == HighSierraStory.camp("vogelsang").region, "then moves on to Vogelsang")
	check(not QuestLog.is_unlocked(GuardianRounds.WALKED), "four pages isn't the rounds")
	GameClock.season = GameClock.Season.FALL
	GameClock.day = 15
	check("winter" in QuestLog.objective_text(QuestLog.get_quest(GuardianRounds.QUEST)), "late in fall, the card says the crews have gone down")
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 16
	lines = GuardianRounds.crew_talk("hsc_vogelsang_manager", "Manager")
	check(QuestLog.is_unlocked(GuardianRounds.WALKED) and "all five" in _texts(lines), "the fifth page finishes the rounds")
	check(GuardianRounds.next_region() == "", "and the flag goes home to Clark")


func test_turn_in() -> void:
	# carry on from test_pages: all five in hand
	var said := _texts(QuestLog.talk_to("galen_clark"))
	check(QuestLog.is_completed(GuardianRounds.QUEST), "Clark takes the pages (%s)" % said.left(80))
	check("Five hands" in said, "and counts the hands")
	check(CAMPS.all(func(c: String) -> bool: return Inventory.count("rounds_page_" + c) == 0), "the pages leave your pack for the shelf")
	check(Camp.keepsakes().any(func(k: Dictionary) -> bool: return k.quest == GuardianRounds.QUEST), "and are on it")
	check(GuardianSearch.sightings().any(func(s: Dictionary) -> bool: return "rounds" in s.text), "the case board has the rounds")
	var beat := QuestLog.get_character("jennie_curry").latest_beat(func(q: String) -> bool: return q == GuardianRounds.QUEST)
	check(not beat.is_empty() and "Guardian" in " ".join(beat.lines), "Jennie Curry has a letter from Mary about it")


## Arriving after the manager has turned in (9:30 PM): the card says so,
## and a night in a tent cabin brings the page at breakfast.
func test_late_arrival() -> void:
	new_game()
	_ready_for_rounds()
	GameClock.minutes = 22 * 60
	check(not GuardianRounds.managers_up(), "the managers have turned in at 10 PM")
	var card := QuestLog.objective_text(QuestLog.get_quest(GuardianRounds.QUEST))
	check("breakfast" in card, "the card says the page will keep till breakfast (%s)" % card)
	GameClock.minutes = 6 * 60
	check(not GuardianRounds.managers_up(), "and aren't up yet at 6 AM")
	GameClock.minutes = 10 * 60
	check(GuardianRounds.managers_up() and not "breakfast" in QuestLog.objective_text(QuestLog.get_quest(GuardianRounds.QUEST)), "by day the card just counts")
	GuardianRounds.stayed_at("sunrise")
	var lines := GuardianRounds.breakfast_talk()
	check(Inventory.count("rounds_page_sunrise") == 1 and "breakfast" in _texts(lines) and "Long Meadow" in _texts(lines), "a night at Sunrise brings its page at breakfast")
	check(lines.size() > 1 and lines[1].speaker == GuardianRounds.manager_name("sunrise") and lines[1].speaker != "The manager", "from the manager, by name (%s)" % (lines[1].speaker if lines.size() > 1 else ""))
	check(GuardianRounds.breakfast_talk().is_empty(), "only that once")
	GuardianRounds.stayed_at("sunrise")
	check(GuardianRounds.breakfast_talk().is_empty(), "a second night there brings nothing new")
	GuardianRounds.stayed_at("glen_aulin")
	QuestLog.active.erase(GuardianRounds.QUEST)
	check(GuardianRounds.breakfast_talk().is_empty() and Inventory.count("rounds_page_glen_aulin") == 0, "nothing at breakfast once the rounds aren't on")


func test_save() -> void:
	new_game()
	_ready_for_rounds()
	GuardianRounds.crew_talk("hsc_sunrise_manager", "Manager")
	SaveManager.save_game()
	new_game()
	check(GuardianRounds.pages_count() == 0, "a new game has no pages")
	SaveManager.load_game()
	check(GuardianRounds.has_page("sunrise") and Inventory.count("rounds_page_sunrise") == 1 and QuestLog.active.has(GuardianRounds.QUEST),
		"pages picked up are kept in the save")
