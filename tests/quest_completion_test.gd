extends Node
## Headless test that quests finish when the player has done what they ask,
## by the ways a player really does it (not by setting the unlock directly,
## as playthrough_test does for things done out in the world).
##
## Ranger Hodges's patrol log (hodges_patrol_log) once went unsigned after a
## night at Merced Lake: only a camp bed counted, and a night in your own
## tent beside the camp didn't, though a camp that isn't open yet (they open
## one by one since the camp setup crews, Merced Lake on Summer 12) has no
## bed to give you, and the quest was handed out once any camp was open.
## This covers:
##   - a camp bed's night signs the log
##   - a night camped beside a camp (a morning that starts there) counts as a
##     night at the camp, open or not, and isn't counted twice after a bed
##   - camp errands are only handed out once their own camp is open
##   - Hodges's first night says why it didn't count without the canister
##   - every "unlocked" step waits on something the game can set
## Run: godot --headless --path . res://tests/quest_completion_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://quest_completion_test_save.json"
	SaveManager.delete_save()
	test_bed_signal()
	test_camped_beside()
	test_bed_then_morning()
	test_offered_when_camp_open()
	test_night_out_hint()
	test_unlocks_are_set_somewhere()
	HighSierraStory.world_override = null
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func new_game(day := 16) -> void:
	NewGame.reset()
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = day
	GameClock.minutes = 10 * 60
	for id in ["harding_summit", "partner_apron", "kochakji_general_delivery"]:
		QuestLog.completed.append(id)


## Starts [param quest_id] by talking to its giver, clearing their earlier stories.
func start(quest_id: String) -> void:
	var giver := QuestLog.get_quest(quest_id).giver
	for i in 20:
		if QuestLog.active.has(quest_id):
			return
		var offered := QuestLog.available_from(giver)
		if offered == null:
			return
		if offered.id != quest_id:
			QuestLog.completed.append(offered.id)
		else:
			QuestLog.talk_to(giver)


## A stand-in World standing in [param region_id].
func world_in(region_id: String) -> Node:
	var region_script := GDScript.new()
	region_script.source_code = "extends Node\nvar region_id := \"\"\n"
	region_script.reload()
	var region := Node.new()
	region.set_script(region_script)
	region.region_id = region_id
	var world_script := GDScript.new()
	world_script.source_code = "extends Node\nvar region: Node\n"
	world_script.reload()
	var world := Node.new()
	world.set_script(world_script)
	world.add_child(region)
	world.region = region
	add_child(world)
	HighSierraStory.world_override = world
	return world


func test_bed_signal() -> void:
	new_game()
	start("hodges_patrol_log")
	check(QuestLog.active.has("hodges_patrol_log") and Inventory.count("hsc_patrol_log") == 1, "Hodges hands you the patrol log")
	check(HighSierraStory.registry() != null, "HighSierraCamps is in the game")
	# what a Merced Lake tent cabin's bed does (HighSierraCamps.stay)
	HighSierraCamps.camp_stayed.emit("merced_lake")
	check(QuestLog.is_unlocked(HighSierraStory.LOG_SIGNED) and Inventory.count("hsc_patrol_log") == 0,
		"a night in a Merced Lake bed signs the log")
	QuestLog.talk_to("clare_hodges")
	check(QuestLog.is_completed("hodges_patrol_log"), "and Hodges finishes the quest when you tell her")


func test_camped_beside() -> void:
	# Summer 9: Merced Lake's crew is still setting up (it opens Summer 12),
	# so its beds aren't made, but you can pitch your own tent there
	new_game(16)
	start("hodges_patrol_log")
	GameClock.day = 9
	check(not HighSierraCamps.is_open("merced_lake"), "Merced Lake isn't open on Summer 9")
	var world := world_in("merced_lake")
	GameClock.start_new_day()
	check(HighSierraStory.has_stayed("merced_lake"), "a morning that starts at Merced Lake is a night there")
	check(QuestLog.is_unlocked(HighSierraStory.LOG_SIGNED), "and the patrol log is signed, the camp open or not")
	QuestLog.talk_to("clare_hodges")
	check(QuestLog.is_completed("hodges_patrol_log"), "Hodges finishes the quest")
	world.free()
	# the same for Jennie's and Matthes's nights, and Ansel's dawn
	for pair in [["curry_marys_lake", "may_lake"], ["matthes_highest_camp", "vogelsang"]]:
		new_game()
		start(pair[0])
		world = world_in(pair[1])
		GameClock.start_new_day()
		var giver := QuestLog.get_quest(pair[0]).giver
		QuestLog.talk_to(giver)
		check(QuestLog.is_completed(pair[0]), "%s: a night camped at %s counts" % [pair[0], pair[1]])
		world.free()
	new_game()
	start("ansel_sunrise")
	world = world_in("sunrise_camp")
	GameClock.start_new_day()
	QuestLog.talk_to("ansel_adams")
	check(QuestLog.is_completed("ansel_sunrise"), "ansel_sunrise: a night camped at Sunrise is a dawn there")
	world.free()
	# a morning somewhere else is no night at a camp
	new_game()
	world = world_in("tuolumne_meadows")
	GameClock.start_new_day()
	check(HighSierraStory.stayed_count() == 0, "a morning at Tuolumne is no camp night")
	world.free()


func test_bed_then_morning() -> void:
	new_game(16)
	var world := world_in("glen_aulin")
	var evening := Friendship.today()
	HighSierraCamps.camp_stayed.emit("glen_aulin")
	GameClock.start_new_day()
	check(HighSierraStory.trip == ["glen_aulin"] and int(HighSierraStory.stay_days.glen_aulin) == evening,
		"a bed's night isn't counted again in the morning")
	# next night camped beside May Lake: the same trip
	world.region.region_id = "may_lake"
	GameClock.start_new_day()
	check(HighSierraStory.trip == ["glen_aulin", "may_lake"], "a tent the next night carries on the same trip round")
	world.free()


func test_offered_when_camp_open() -> void:
	# Summer 7: Glen Aulin is open, Merced Lake, May Lake and Vogelsang aren't
	new_game(7)
	check(HighSierraCamps.is_open("glen_aulin") and not HighSierraCamps.is_open("merced_lake"), "Summer 7: only Glen Aulin is open")
	for pair in [["hodges_patrol_log", "merced_lake"], ["curry_marys_lake", "may_lake"], ["matthes_highest_camp", "vogelsang"], ["kochakji_camp_mail", "glen_aulin"]]:
		var quest := QuestLog.get_quest(pair[0])
		check(quest.camps_open and quest.camp == pair[1], "%s waits on %s being open" % [pair[0], pair[1]])
		check(QuestLog.offered_now(quest) == HighSierraCamps.is_open(pair[1]), "%s is offered on Summer 7 only if %s is open" % [pair[0], pair[1]])
	GameClock.day = 16
	for id in ["hodges_patrol_log", "curry_marys_lake", "matthes_highest_camp"]:
		check(QuestLog.offered_now(QuestLog.get_quest(id)), "%s is offered once every camp is open" % id)
	# any camp story that asks for a night at one camp names it
	for quest: QuestData in QuestLog.QUESTS:
		if not quest.camps_open:
			continue
		if quest.camp != "":
			check(quest.camp in HighSierraCamps.all(), "%s names a real camp (%s)" % [quest.id, quest.camp])
		for step: Dictionary in quest.steps:
			var ability := str(step.get("ability", ""))
			if ability.begins_with("hsc_stay_"):
				check(quest.camp == ability.trim_prefix("hsc_stay_"), "%s is offered when its camp is open" % quest.id)


func test_night_out_hint() -> void:
	new_game()
	QuestLog.active["hodges_first_night"] = 1
	Gear.owned.erase(Backcountry.CANISTER)
	var text := Backcountry.night_out()
	check(not QuestLog.is_unlocked(Backcountry.NIGHT_OUT) and "canister" in text,
		"a night out without the canister says why it doesn't count for Hodges")
	Gear.add(Backcountry.CANISTER)
	text = Backcountry.night_out()
	check(QuestLog.is_unlocked(Backcountry.NIGHT_OUT), "with it, the night counts")


func test_unlocks_are_set_somewhere() -> void:
	# every ability an "unlocked" step waits on is named in a script that can
	# set it (a typo there would leave the quest open for good)
	var sources := ""
	for path in _scripts("res://scripts"):
		if path.ends_with("quest_log.gd"):
			# QuestLog only reads them, except the Guardian's mirror
			sources += "\"%s\"" % QuestLog.GUARDIAN_FOUND
			continue
		sources += FileAccess.get_file_as_string(path)
	var given := {}
	for quest: QuestData in QuestLog.QUESTS:
		for ability: String in quest.start_unlocks:
			given[ability] = true
		for step: Dictionary in quest.steps:
			if step.has("unlock"):
				given[str(step.unlock)] = true
	for quest: QuestData in QuestLog.QUESTS:
		for step: Dictionary in quest.steps:
			if step.get("type") != "unlocked":
				continue
			var ability := str(step.ability)
			var named := given.has(ability) or sources.find("\"%s\"" % ability) >= 0
			# set from a prefix and an id: "hsc_stay_" + camp, "skied_" + run
			for prefix in ["hsc_stay_", "skied_"]:
				if ability.begins_with(prefix) and sources.find("\"%s\"" % prefix) >= 0:
					named = true
			check(named, "%s waits on %s, which the game sets" % [quest.id, ability])


func _scripts(dir_path: String) -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	for file in dir.get_files():
		if file.ends_with(".gd"):
			out.append(dir_path.path_join(file))
	for sub in dir.get_directories():
		out.append_array(_scripts(dir_path.path_join(sub)))
	return out
