extends Node
## Headless test of the High Sierra Camps stories (HighSierraStory): five
## quests, one a camp, offered in summer once the Tioga Road is open, then
## Jennie Curry's "Six Days Without a Pack" round all five. Covers the mail
## sack handed over at Glen Aulin, the dawn at Sunrise, the patrol log signed
## at Merced Lake, the loop (and the unbroken loop), Mary's map for the
## cabin, the Logbook's list, saving, and a morning that starts in a camp's
## region being a night there (a tent beside the camp counts, not only its
## beds).
## Run: godot --headless --path . res://tests/high_sierra_story_test.tscn
## Exit code is the number of failed checks.

const QUESTS := {
	"kochakji_camp_mail": "michael_kochakji",
	"curry_marys_lake": "jennie_curry",
	"ansel_sunrise": "ansel_adams",
	"hodges_patrol_log": "clare_hodges",
	"matthes_highest_camp": "francois_matthes",
	"curry_six_days": "jennie_curry",
}
## Camp quests offered only in summer (the rest run into the fall).
const SUMMER_ONLY := ["ansel_sunrise", "curry_six_days"]
const CAMPS := ["glen_aulin", "may_lake", "sunrise", "merced_lake", "vogelsang"]

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://high_sierra_story_test_save.json"
	SaveManager.delete_save()
	test_definitions()
	test_offered()
	test_mail()
	test_stays()
	test_loop()
	test_unbroken()
	test_save()
	await test_morning_in_camp()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func new_game(season := GameClock.Season.SUMMER) -> void:
	NewGame.reset()
	GameClock.season = season
	# every camp's open (they open one by one, the last on Summer 14)
	GameClock.day = 16
	GameClock.minutes = 10 * 60
	QuestLog.completed.append("harding_summit")
	QuestLog.completed.append("partner_apron")
	QuestLog.completed.append("kochakji_general_delivery")


func _texts(lines: Array) -> String:
	return "\n".join(lines.map(func(l: Dictionary) -> String: return l.text))


func _talk(id: String) -> String:
	return _texts(QuestLog.talk_to(id, QuestLog.get_character(id).display_name))


func _start(quest_id: String) -> void:
	# a giver with an earlier side story waiting offers that first: clear the way
	var giver: String = QUESTS[quest_id]
	var guard := 0
	while not QuestLog.active.has(quest_id) and guard < 20:
		var offered := QuestLog.available_from(giver)
		if offered == null:
			break
		if offered.id != quest_id:
			QuestLog.completed.append(offered.id)
		else:
			_talk(giver)
		guard += 1


func test_definitions() -> void:
	for id: String in QUESTS:
		var quest := QuestLog.get_quest(id)
		# offered while the camps are open: summer, and for the ones that aren't
		# a summer-only errand, fall too (the camps stay open till Fall 10)
		var seasons := 2 if id in SUMMER_ONLY else 6
		check(quest != null and quest.giver == QUESTS[id] and quest.offered_in == seasons, "%s is a camp-season quest from %s" % [id, QUESTS[id]])
	check(Array(QuestLog.get_quest("curry_six_days").requires).size() == 5, "the loop waits on all five camp stories")
	for id in ["hsc_mail_sack", "hsc_patrol_log"]:
		check(ItemDB.get_item(id) != null and ItemDB.get_item(id).icon != null, "%s is an item, with an icon" % id)
	var ids := HighSierraStory.camps().map(func(c: Dictionary) -> String: return c.id)
	check(ids == CAMPS, "five camps in loop order from Tuolumne (%s)" % [ids])
	check(HighSierraStory.camp("vogelsang").elevation_ft == 10300 and HighSierraStory.camp("merced_lake").elevation_ft == 7150,
		"Vogelsang is the highest camp and Merced Lake the lowest")
	check(HighSierraStory.camp_in("glen_aulin") == "glen_aulin", "Glen Aulin's region is its camp")
	var map := Camp.CABIN.filter(func(p: Dictionary) -> bool: return p.id == "loop_map")
	check(map.size() == 1 and map[0].quest == "curry_six_days" and map[0].from == "jennie_curry", "Mary's map goes on the cabin wall")


func test_offered() -> void:
	new_game(GameClock.Season.WINTER)
	check(QuestLog.waiting_for_season("francois_matthes") != null or QuestLog.available_from("francois_matthes") == null,
		"not offered in winter")
	new_game()
	QuestLog.completed.erase("harding_summit")
	QuestLog.completed.erase("partner_apron")
	var quest := QuestLog.available_from("francois_matthes")
	check(quest == null or quest.id != "matthes_highest_camp", "not before your first climb")


func test_mail() -> void:
	new_game()
	_start("kochakji_camp_mail")
	check(QuestLog.active.has("kochakji_camp_mail") and Inventory.count("hsc_mail_sack") == 1, "Kochakji hands you the mail sack")
	HighSierraStory._on_visited("may_lake")
	check(Inventory.count("hsc_mail_sack") == 1, "the May Lake crew doesn't take Glen Aulin's mail")
	HighSierraStory._on_visited("glen_aulin")
	check(Inventory.count("hsc_mail_sack") == 0 and QuestLog.is_unlocked(HighSierraStory.MAIL_DELIVERED), "the Glen Aulin crew takes it")
	check(HighSierraStory.has_visited("glen_aulin") and not HighSierraStory.has_stayed("glen_aulin"), "walking in is a visit, not a night")
	check(QuestLog.marker_for("michael_kochakji") == "?", "Kochakji is waiting to hear")
	var said := _talk("michael_kochakji")
	check(QuestLog.is_completed("kochakji_camp_mail") and "letter" in said, "and the quest is done")


func test_stays() -> void:
	new_game()
	_start("ansel_sunrise")
	_start("hodges_patrol_log")
	check(Inventory.count("hsc_patrol_log") == 1, "Hodges hands you the patrol log")
	HighSierraStory._on_stayed("sunrise")
	check(QuestLog.is_unlocked(HighSierraStory.SUNRISE_DAWN), "a night at Sunrise is a dawn at Sunrise")
	_talk("ansel_adams")
	check(QuestLog.is_completed("ansel_sunrise"), "Ansel hears about the dawn")
	HighSierraStory._on_stayed("merced_lake")
	check(Inventory.count("hsc_patrol_log") == 0 and QuestLog.is_unlocked(HighSierraStory.LOG_SIGNED), "the log is signed and left on its shelf")
	_talk("clare_hodges")
	check(QuestLog.is_completed("hodges_patrol_log"), "Hodges hears it's home")
	# a night at Merced Lake without the log signs nothing
	new_game()
	HighSierraStory._on_stayed("merced_lake")
	check(not QuestLog.is_unlocked(HighSierraStory.LOG_SIGNED), "no log, nothing signed")


func test_loop() -> void:
	new_game()
	for id: String in QUESTS:
		if id != "curry_six_days":
			QuestLog.completed.append(id)
	_start("curry_six_days")
	check(QuestLog.active.has("curry_six_days"), "Jennie shows you Mary's map once all five stories are done")
	# in pieces: a week between each night
	for i in CAMPS.size():
		check(not QuestLog.is_unlocked(HighSierraStory.LOOP), "not all five yet (%d)" % i)
		GameClock.day += 7
		HighSierraStory._on_stayed(CAMPS[i])
	check(QuestLog.is_unlocked(HighSierraStory.LOOP) and not HighSierraStory.walked_unbroken(), "all five in pieces is the loop, but not in one go")
	var said := _talk("jennie_curry")
	check(QuestLog.is_completed("curry_six_days") and "Mary" in said, "Jennie hears about it")
	check(Camp.has("loop_map"), "and Mary's map is yours for the cabin")


func test_unbroken() -> void:
	new_game()
	GameClock.day = 15
	for id in CAMPS:
		GameClock.day += 1
		HighSierraStory._on_stayed(id)
	check(HighSierraStory.walked_unbroken(), "five nights in a row is the loop in one go")
	new_game()
	GameClock.day = 15
	for i in CAMPS.size():
		GameClock.day += 3 if i == 3 else 1
		HighSierraStory._on_stayed(CAMPS[i])
	check(not HighSierraStory.walked_unbroken(), "two days off the trail starts a new trip")


func test_save() -> void:
	new_game()
	HighSierraStory._on_stayed("vogelsang")
	var data := HighSierraStory.save_data()
	HighSierraStory.start_new_game()
	check(HighSierraStory.stay_days.is_empty(), "a new game forgets the nights")
	HighSierraStory.load_data(JSON.parse_string(JSON.stringify(data)))
	check(HighSierraStory.stay_days.has("vogelsang") and HighSierraStory.trip == ["vogelsang"], "and a save brings them back")


func test_morning_in_camp() -> void:
	# a morning in a camp's area is a night there, in its beds or not (your
	# own tent pitched beside it)
	new_game()
	var world_script := GDScript.new()
	world_script.source_code = "extends Node\nvar region: Node\n"
	world_script.reload()
	var world := Node.new()
	world.set_script(world_script)
	add_child(world)
	var glen: Region = (load("res://scenes/regions/glen_aulin.tscn") as PackedScene).instantiate()
	add_child(glen)
	world.region = glen
	HighSierraStory.world_override = world
	await get_tree().create_timer(0.7).timeout
	if HighSierraStory.registry() != null:
		# HighSierraCamps marks arrivals from the real World, not the stand-in
		HighSierraCamps.visit("glen_aulin")
	check(HighSierraStory.has_visited("glen_aulin") and not HighSierraStory.has_stayed("glen_aulin"), "standing in Glen Aulin is a visit")
	GameClock.start_new_day()
	check(HighSierraStory.has_stayed("glen_aulin"), "a morning that starts in Glen Aulin is a night there")
	HighSierraStory.world_override = null
	world.queue_free()
	glen.queue_free()
	await get_tree().process_frame
