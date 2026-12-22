extends Node
## Headless test of Tie Sing's kitchen (TieSingKitchen): the U.S. Geological
## Survey's camp cook at Ostrander Lake and his three summer stories.
## Covers who he is (art, sources, Register page, no dialect), when the chain
## is offered (summer, camps open, after the Apron), each step played through
## (the Chief's letter, the store goods carried up, the plum pudding on the
## Survey's stove, the night at the Survey camp, lunch to Matthes on Taft
## Point), the payoffs (the pudding and the camp apple pie, the field sheet,
## the sourdough crock and the linen cloth at home, the stove that stays
## yours), that the new food sits inside the wall-food curve (a night's meal
## but less than an acorn cake), and the places in the world (the kitchen,
## the stove and Tie Sing on open ground at Ostrander; Matthes at his plane
## table only while lunch is on its way).
## Run: godot --headless --path . res://tests/tie_sing_test.tscn
## Exit code is the number of failed checks.

const CHAIN := ["tie_sing_survey_cook", "tie_sing_bread", "tie_sing_white_linen"]

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://tie_sing_test_save.json"
	SaveManager.delete_save()
	test_person()
	test_definitions()
	test_offered()
	test_food_curve()
	test_play_through()
	test_stove_after()
	test_save()
	await test_places()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


## A new game in high summer (every High Sierra Camp open), past the Apron and
## the first night out.
func new_game(season := GameClock.Season.SUMMER) -> void:
	NewGame.reset()
	GameClock.season = season
	GameClock.day = 16
	GameClock.minutes = 10 * 60
	for id in ["clark_register", "eichorn_apron", "hodges_first_night"]:
		QuestLog.completed.append(id)
	# Matthes's own stories come first; they aren't what's tested here
	for id in ["matthes_reading_ice", "matthes_glacial_erratic", "matthes_highest_camp"]:
		QuestLog.completed.append(id)


func _texts(lines: Array) -> String:
	return "\n".join(lines.map(func(l: Dictionary) -> String: return l.text))


func _talk(id: String) -> String:
	return _texts(QuestLog.talk_to(id, QuestLog.get_character(id).display_name))


func _all_lines() -> Array[String]:
	var out: Array[String] = []
	var sing := QuestLog.get_character("tie_sing")
	out.append_array(Array(sing.idle_lines))
	out.append_array(Array(sing.rare_lines))
	for id: String in CHAIN:
		var quest := QuestLog.get_quest(id)
		out.append_array(Array(quest.intro))
		out.append_array(Array(quest.outro))
		for step: Dictionary in quest.steps:
			out.append(str(step.get("reminder", "")))
			for line: String in step.get("done", []):
				out.append(line)
	return out


func test_person() -> void:
	var sing := QuestLog.get_character("tie_sing")
	check(sing != null and sing in QuestLog.CHARACTERS and not sing.staff and not sing.visitor, "Tie Sing is a historical person in the Register's cast")
	check(sing.sprite_sheet != null and sing.sprite_sheet.get_width() == CharacterSheet.COLUMNS * CharacterSheet.FRAME.x, "he has a walking sheet")
	check(Portraits.for_speaker("Tie Sing") != null, "and a portrait")
	check("Albright" in sing.sources and "1918" in sing.sources and "San Benito" in sing.sources and "1899" in sing.sources,
		"his sources say where the facts come from, and where he died (San Benito County, not the Sierra)")
	check(sing.legacy != "" and sing.legacy_year == 1915, "his part in making the park: the 1915 mountain party")
	check(SmallTalk.LINES.has("tie_sing") and HeartScenes.SCENES.has("tie_sing") and Friendship.LOVES.has("tie_sing"), "everyday talk, heart scenes and a gift he loves")
	check(Routines.regions_of("tie_sing") == ["ostrander_lake"], "his day is kept at Ostrander Lake")
	# no dialect or caricature: plain standard English, and none of the
	# undocumented "fortune cookie" story
	var bad := []
	for line: String in _all_lines():
		var lower := line.to_lower()
		for word: String in ["fortune cookie", "velly", "me cook", "you good man", "confucius", "chop chop"]:
			if word in lower:
				bad.append(line)
	check(bad.is_empty(), "his lines are plain English, no caricature %s" % [bad])
	var page := {}
	for p: Dictionary in RegisterPages.PAGES:
		if p.quest == "tie_sing_white_linen":
			page = p
	check(page.get("by", "") == "Tie Sing" and RegisterPages.HISTORY.has("tie_sing_white_linen"), "the last story writes his Register page, with a source note")
	var note: String = RegisterPages.HISTORY.get("tie_sing_white_linen", "")
	check("Dramatized" in note and "Wawona Road" in note and "Sequoia" not in page.get("text", ""), "the note says what's invented, and names the Chinese road crews")


func test_definitions() -> void:
	var givers := {"tie_sing_survey_cook": "francois_matthes", "tie_sing_bread": "tie_sing", "tie_sing_white_linen": "tie_sing"}
	for id: String in CHAIN:
		var quest := QuestLog.get_quest(id)
		check(quest != null and quest.giver == givers[id] and quest.offered_in == 6 and quest.camps_open, "%s is a summer story from %s, offered while the camps are open (into early fall)" % [id, givers[id]])
		check(StoryTree.branch_of(id) == "backcountry" or StoryTree.branch_of(id) == "", "%s sits with the side stories (%s)" % [id, StoryTree.branch_of(id)])
		check(quest.intro.size() <= 4, "%s's intro is four lines at most" % id)
	check("hodges_first_night" in QuestLog.get_quest("tie_sing_white_linen").requires, "the night out comes after the first permit")


func test_offered() -> void:
	new_game(GameClock.Season.WINTER)
	check(QuestLog.available_from("francois_matthes") == null, "nothing offered in winter")
	check(QuestLog.waiting_for_season("francois_matthes") != null, "Matthes has it waiting for the summer")
	new_game()
	QuestLog.completed.erase("eichorn_apron")
	check(QuestLog.available_from("francois_matthes") == null, "not before the Apron opens the rim")
	new_game()
	var offer := QuestLog.available_from("francois_matthes")
	check(offer != null and offer.id == "tie_sing_survey_cook", "summer, past the Apron: Matthes offers The Survey's Cook")


func test_food_curve() -> void:
	var cake := FoodDB.energy("acorn_cake")
	var pudding := FoodDB.energy("plum_pudding")
	check(pudding >= ClimbState.BIVY_MEAL_ENERGY and pudding < cake, "the pudding is a night's meal on a wall, but less of one than an acorn cake (%d < %d)" % [pudding, cake])
	check(FoodDB.shelf_life("plum_pudding") > FoodDB.shelf_life("acorn_cake"), "and it keeps longer, so summer cooking reaches the fall")
	check(FoodDB.energy("camp_apple_pie") >= ClimbState.BIVY_MEAL_ENERGY and FoodDB.shelf_life("camp_apple_pie") < FoodDB.shelf_life("acorn_cake"), "the pie is a night's meal that doesn't keep")
	check(FoodDB.energy("survey_rolls") < ClimbState.BIVY_MEAL_ENERGY, "the rolls are day food, not a night's meal")
	var pud := Recipes.get_recipe("plum_pudding")
	var spent := 0
	for id: String in pud.inputs:
		spent += FoodDB.energy(id) * int(pud.inputs[id])
	var made := FoodDB.energy("plum_pudding") * pud.output_count
	check(pud.station == "stove" and made > spent and made < spent * 1.5, "the pudding is worth cooking, not a money machine (%d from %d)" % [made, spent])
	check(Recipes.get_recipe("camp_apple_pie").station == "campfire", "the pie bakes at any campfire")
	for id: String in ["plum_pudding", "camp_apple_pie", "survey_rolls", "survey_letter", "survey_lunch"]:
		check(ItemDB.get_item(id) != null and ItemDB.get_item(id).icon != null, "%s has an item and an icon" % id)


func test_play_through() -> void:
	new_game()
	# 1. The Survey's Cook: the Chief's letter up to Ostrander
	_talk("francois_matthes")
	check(QuestLog.active.has("tie_sing_survey_cook") and Inventory.count("survey_letter") == 1, "Matthes hands over the Chief's letter")
	check(QuestLog.marker_for("tie_sing") == "!", "Tie Sing waits for it")
	var said := _talk("tie_sing")
	check(QuestLog.is_completed("tie_sing_survey_cook") and Inventory.count("survey_letter") == 0 and "Baking powder" in said, "Tie Sing takes the letter and the tin")
	check(Camp.has("rim_field_sheet"), "Matthes's field sheet of the south rim goes on the cabin wall")
	# 2. Bread at Eight Thousand Feet
	check(QuestLog.active.has("tie_sing_bread") and "short of what bakes" in said, "then, over the coffee, Tie Sing asks for store goods from the Valley")
	check(TieSingKitchen.stove_open(), "you may cook on his stove while his story's under way")
	_talk("tie_sing")
	check(QuestLog.active.get("tie_sing_bread") == 0 and not Recipes.knows("plum_pudding"), "nothing yet with empty hands")
	Inventory.add("dried_apples", 2)
	Inventory.add("dried_apricots", 1)
	Inventory.add("pilot_bread", 1)
	_talk("tie_sing")
	check(QuestLog.active.get("tie_sing_bread") == 3 and Recipes.knows("plum_pudding"), "carried up, he teaches the plum pudding")
	check(Recipes.known_for("stove").has(Recipes.get_recipe("plum_pudding")) and not Recipes.known_for("campfire").has(Recipes.get_recipe("plum_pudding")),
		"the pudding is made on a stove, not a campfire")
	check(Recipes.make(Recipes.get_recipe("plum_pudding")) and Inventory.count("plum_pudding") == 2, "two puddings off the stove")
	_talk("tie_sing")
	check(QuestLog.is_completed("tie_sing_bread") and Camp.has("sourdough_crock"), "done: a sourdough crock for your kitchen")
	check(Camp.can_harvest("sourdough_crock"), "the crock has rolls in it")
	Camp.harvest("sourdough_crock")
	check(Inventory.count("survey_rolls") == 2 and not Camp.can_harvest("sourdough_crock"), "two rolls every other morning")
	check(not TieSingKitchen.stove_open(), "between his stories the stove is his")
	# 3. White Linen on the Rim
	_talk("tie_sing")
	check(QuestLog.active.get("tie_sing_white_linen") == 0, "he asks you to stay the night")
	check(not TieSingKitchen.morning_in("bridalveil_creek"), "a morning anywhere else isn't the night")
	check(TieSingKitchen.morning_in("ostrander_lake") and QuestLog.is_unlocked(TieSingKitchen.NIGHT), "a morning at Ostrander Lake is the night at the Survey camp")
	_talk("tie_sing")
	check(QuestLog.active.get("tie_sing_white_linen") == 1 and Inventory.count("survey_lunch") == 1, "at first light he ties up the lunch")
	check(NPC._on_step("tie_sing_white_linen:1"), "now Matthes is out at his plane table")
	said = _talk("francois_matthes")
	check(QuestLog.active.get("tie_sing_white_linen") == 2 and Inventory.count("survey_lunch") == 0 and "linen" in said, "Matthes eats off the linen on Taft Point")
	said = _talk("tie_sing")
	check(QuestLog.is_completed("tie_sing_white_linen"), "back at Ostrander, the story's done")
	check("Giant Forest" in said and "Chinese and in English" in said and "Guardian" in said, "he tells of the 1915 party plainly, and the crews' Guardian talk")
	check(Recipes.knows("camp_apple_pie") and Camp.has("linen_cloth"), "the camp apple pie, and a linen cloth for your table")
	check(Camp.reward_line("tie_sing_white_linen") != "", "the cloth is named in the reward")
	for id: String in CHAIN:
		check(QuestLog.is_completed(id), "%s finished" % id)


func test_stove_after() -> void:
	# after the chain the kitchen stays yours: summer and fall, not winter
	check(TieSingKitchen.stove_open(), "after the chain the stove is yours")
	GameClock.season = GameClock.Season.FALL
	GameClock.day = 20
	check(TieSingKitchen.stove_open() and not HighSierraCamps.is_open(), "in the fall, with the Survey gone down, it's still standing for you")
	GameClock.season = GameClock.Season.WINTER
	check(not TieSingKitchen.stove_open() and "winter" in TieSingKitchen.stove_refusal(), "struck for the winter")
	GameClock.season = GameClock.Season.SUMMER
	new_game()
	check(not TieSingKitchen.stove_open() and "Survey" in TieSingKitchen.stove_refusal(), "in a new game it's Tie Sing's stove")


func test_save() -> void:
	new_game()
	QuestLog.completed.append_array(CHAIN)
	Recipes.learn("plum_pudding")
	Camp.harvest("sourdough_crock")
	SaveManager.save_game()
	NewGame.reset()
	SaveManager.load_game()
	check(QuestLog.is_completed("tie_sing_white_linen") and Recipes.knows("plum_pudding") and Camp.has("linen_cloth") and not Camp.can_harvest("sourdough_crock"),
		"the chain, the recipe, the cloth and the crock's last harvest survive a save")


func _region(id: String) -> Region:
	var hub := Park.get_hub(id)
	var path: String = hub.scene_path() if hub else "res://scenes/regions/%s.tscn" % id
	var region: Region = (load(path) as PackedScene).instantiate()
	add_child(region)
	StoryContent.attach(region)
	return region


func _find(region: Region, cls: String) -> Array[Node]:
	var out: Array[Node] = []
	for node in region.find_children("*", "", true, false):
		if node.get_script() and node.get_script().get_global_name() == cls:
			out.append(node)
	return out


func test_places() -> void:
	new_game()
	var region := _region("ostrander_lake")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var stoves := _find(region, "SurveyStove")
	check(stoves.size() == 1 and (stoves[0] as Station).station == "stove", "the Survey's stove stands at Ostrander Lake")
	check(_find(region, "SurveyKitchen").size() == 1, "under the cook fly, with the table and the kitchen boxes")
	var sing: NPC = null
	for node in region.find_children("*", "NPC", true, false):
		if (node as NPC).character and (node as NPC).character.id == "tie_sing":
			sing = node
	check(sing != null and sing.is_here(), "Tie Sing is in camp in the summer")
	var grid := WalkGrid.of(region)
	for name in ["survey_kitchen", "survey_fire", "survey_tent"]:
		var at := region.get_spawn(name)
		check(at != null and grid.nearest_open(at.global_position).distance_to(at.global_position) < 24.0, "%s is on open ground" % name)
	var arrival := grid.nearest_open(region.get_spawn("arrival").global_position)
	check(not grid.route(arrival, grid.nearest_open(region.get_spawn("survey_kitchen").global_position)).is_empty(), "the kitchen can be walked to from the trail")
	GameClock.season = GameClock.Season.WINTER
	check(not sing.is_here(), "and gone down for the winter")
	GameClock.season = GameClock.Season.SUMMER
	remove_child(region)
	region.free()
	# Matthes at his plane table on Taft Point only while lunch is on its way
	region = _region("taft_point")
	await get_tree().physics_frame
	var rim: NPC = null
	for node in region.find_children("*", "NPC", true, false):
		if (node as NPC).character and (node as NPC).character.id == "francois_matthes":
			rim = node
	check(rim != null and not rim.is_here(), "Matthes isn't on Taft Point most days")
	QuestLog.completed.append_array(["tie_sing_survey_cook", "tie_sing_bread"])
	QuestLog.active["tie_sing_white_linen"] = 1
	check(rim.is_here(), "he's at his plane table while lunch is on its way")
	var table := _find(region, "PlaneTable")
	check(table.size() == 1, "with his plane table set up on the rim")
	grid = WalkGrid.of(region)
	var at := region.get_spawn("plane_table")
	check(at != null and grid.nearest_open(at.global_position).distance_to(at.global_position) < 24.0, "on open ground")
	remove_child(region)
	region.free()
	region = _region("geology_hut")
	await get_tree().physics_frame
	var hut: NPC = null
	for node in region.find_children("*", "NPC", true, false):
		if (node as NPC).character and (node as NPC).character.id == "francois_matthes":
			hut = node
	check(hut != null and not hut.is_here(), "and not at the Geology Hut meanwhile")
	QuestLog.active.erase("tie_sing_white_linen")
	check(hut.is_here(), "back at the hut afterwards")
	remove_child(region)
	region.free()
