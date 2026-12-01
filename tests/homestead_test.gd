extends Node
## Headless test of the homestead as the story's reward (Camp): most quests
## give something for your cabin, yard or gear tent rather than food; every
## such thing says who it's from and what it is; finishing a quest flags it
## new until you walk up to it; you climb a residency ladder (Resident needs
## a winter); the apple tree, garden, root cellar and bread box feed you on
## their own clocks without piling up; Lamon's note frames it all on day one;
## and it comes back with a saved game (an older save is told nothing twice).
## Run: godot --headless --path . res://tests/homestead_test.tscn
## Exit code is the number of failed checks.

var failures := 0

## Quests whose givers' lines wait on tribal review: their rewards stay as
## they are.
const UNTOUCHED_GIVERS := ["carrie_bethel", "lucy_telles", "maggie_howard", "tenaya", "maria_lebrado"]
## Food-only rewards are the exception: no more than this many quests may
## give nothing but food.
const MOST_FOOD_ONLY := 12


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	Park.open_world = false
	SaveManager.save_path = "user://homestead_test_save.json"
	SaveManager.delete_save()
	Engine.time_scale = 20.0
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child.call_deferred(world)
	await get_tree().process_frame
	await get_tree().process_frame

	test_definitions()
	test_rewards()
	test_residency()
	test_yields()
	await test_new_things(world)
	await test_note(world)
	test_save_and_load()

	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func new_game() -> void:
	NewGame.reset()
	GameClock.season = GameClock.Season.SPRING
	GameClock.year = 1
	GameClock.day = 3
	GameClock.minutes = 9 * 60


func finish(ids: Array) -> void:
	for id: String in ids:
		QuestLog.active.erase(id)
		if not QuestLog.is_completed(id):
			QuestLog.completed.append(id)
			QuestLog.quest_completed.emit(QuestLog.get_quest(id))
	QuestLog.changed.emit()


func test_definitions() -> void:
	var ids := {}
	for thing: Dictionary in Camp.home_things():
		check(not ids.has(thing.id), "%s is one thing, once" % thing.id)
		ids[thing.id] = true
		check(QuestLog.get_quest(thing.quest) != null, "%s comes from a real quest (%s)" % [thing.id, thing.quest])
		check(QuestLog.get_character(thing.from) != null, "%s says who it's from (%s)" % [thing.id, thing.from])
		check((str(thing.got) != "" or thing.id == "keepsake_shelf") and str(thing.text).length() > 40, "%s has a reward line and something to read" % thing.id)
		if thing.has("yield"):
			check(ItemDB.get_item(thing["yield"].item) != null, "%s grows a real item" % thing.id)
	check(Camp.home_things().size() >= 70, "seventy-odd things to build a homestead from (%d)" % Camp.home_things().size())
	check(Camp.GEAR_TENT.size() >= 10, "the gear tent has a dozen fittings to earn (%d)" % Camp.GEAR_TENT.size())
	for i in range(1, Camp.RESIDENCY.size()):
		check(int(Camp.RESIDENCY[i].need) > int(Camp.RESIDENCY[i - 1].need), "%s takes more than %s" % [Camp.RESIDENCY[i].name, Camp.RESIDENCY[i - 1].name])
	check(int(Camp.RESIDENCY[-1].need) < Camp.home_things().size(), "you can be an old-timer without every last thing")


## Most quests bring something home; only a few give nothing but food.
func test_rewards() -> void:
	var food_only := PackedStringArray()
	for quest: QuestData in QuestLog.QUESTS:
		if quest.giver in UNTOUCHED_GIVERS:
			continue
		var only_food := not quest.reward_items.is_empty()
		for id: String in quest.reward_items:
			only_food = only_food and FoodDB.is_food(id)
		if only_food and quest.reward_gear.is_empty() and quest.reward_recipes.is_empty() and quest.reward_unlocks.is_empty() and Camp.reward_line(quest.id) == "":
			food_only.append(quest.id)
	check(food_only.size() <= MOST_FOOD_ONLY, "food-only rewards are the exception (%d: %s)" % [food_only.size(), ", ".join(food_only)])
	new_game()
	var quest := QuestLog.get_quest("anderson_cables")
	QuestLog.completed.append(quest.id)
	var line := QuestLog._give_rewards(quest)
	check(line.contains("For your homestead: ") and line.contains("gear tent"), "Anderson's cables floor your gear tent, and say so (%s)" % line)
	check(not line.contains("Received"), "and give no food (%s)" % line)
	check(Camp.reward_line("partner_apron").contains("pitch a gear tent"), "Wren helps pitch the gear tent after the first climb")


func test_residency() -> void:
	new_game()
	check(Camp.residency() == 0 and Camp.residency_name() == "Passing through", "a new arrival is passing through")
	check(Camp.residency_news() == "", "with nothing to announce")
	finish(["clark_register", "lamon_orchard"])
	check(Camp.home_count() >= 3 and Camp.residency_name() == "Camper", "Lamon's roof, bed and chest make you a camper (%d)" % Camp.home_count())
	var news := Camp.residency_news()
	check(news.contains("camper"), "and it's said once (%s)" % news)
	check(Camp.residency_news() == "", "only once")
	# everything but a winter
	var all: Array = []
	for quest: QuestData in QuestLog.QUESTS:
		all.append(quest.id)
	finish(all)
	check(Camp.home_count() >= int(Camp.RESIDENCY[-1].need), "the whole story is enough for old-timer (%d)" % Camp.home_count())
	check(Camp.residency_name() == "Local", "but without a winter in the Valley you're still a local (%s)" % Camp.residency_name())
	check(Camp.residency_line().contains("a winter in the Valley"), "and the line says what's missing (%s)" % Camp.residency_line())
	GameClock.season = GameClock.Season.WINTER
	check(Camp.residency_name() == "Old-timer", "winter over and you're an old-timer")
	check(Camp.residency_news().contains("old-timer"), "and you hear it")
	var hud_line := QuestLog._give_rewards(QuestLog.get_quest("lamon_orchard"))
	check(not hud_line.contains("old-timer"), "a step is only announced once (%s)" % hud_line)


func test_yields() -> void:
	new_game()
	check(not Camp.can_harvest("apple_tree"), "no apples before you have the tree")
	finish(["lamon_winter", "enid_cooks_meadow", "degnan_snowbound", "degnan_bread"])
	check(not Camp.can_harvest("apple_tree"), "and none in spring")
	GameClock.season = GameClock.Season.FALL
	var before := Inventory.count("lamon_apple")
	check(Camp.harvest("apple_tree") != "" and Inventory.count("lamon_apple") == before + 2, "in fall the tree gives two apples")
	check(not Camp.can_harvest("apple_tree") and Camp.harvest("apple_tree") == "", "then it's picked over")
	GameClock.day += 2
	check(not Camp.can_harvest("apple_tree"), "for three days")
	GameClock.day += 30
	check(Camp.can_harvest("apple_tree"), "and a month away doesn't pile it up")
	Camp.harvest("apple_tree")
	check(not Camp.can_harvest("apple_tree"), "(one picking for the whole month)")
	check(not Camp.can_harvest("kitchen_garden"), "the garden's done by fall")
	check(Camp.can_harvest("root_cellar") and Camp.harvest("root_cellar").contains("Dried"), "the root cellar has dried apples any time")
	check(Camp.can_harvest("table"), "and Bridget's bread box a loaf")
	var gave := 0
	for thing: Dictionary in Camp.home_things():
		gave += 1 if thing.has("yield") else 0
	check(gave >= 3 and gave <= 5, "only a handful of things feed you (%d)" % gave)


func test_new_things(world: Node) -> void:
	new_game()
	world._enter_region(Camp.REGION, "")
	await get_tree().process_frame
	finish(["clark_register", "enid_cooks_meadow"])
	check(Camp.is_new("kitchen_garden"), "a new garden is flagged new")
	check(Camp.unseen_names().has("Kitchen garden"), "and named for the map and journal")
	var garden: CampPiece = world.region.entities.get_node_or_null(CampPiece.node_name("kitchen_garden"))
	check(garden != null and garden.visible, "it stands at the homestead")
	world.player.global_position = garden.global_position + Vector2(0, 30)
	for i in 4:
		await get_tree().physics_frame
		await get_tree().process_frame
	check(not Camp.is_new("kitchen_garden"), "walking up to it counts as seeing it")
	finish(["anderson_summit"])
	var hooks: CampPiece = world.region.entities.get_node_or_null(CampPiece.node_name("rope_hooks"))
	check(hooks != null and hooks.position == GearTent.POS + Camp.get_piece("rope_hooks").at, "the gear tent's hooks stand by the tent")
	check(Camp.is_new("rope_hooks"), "and are new until you go and look")
	hooks.interact(world.player)
	check(not Camp.is_new("rope_hooks"), "looking at them counts too")


func test_note(world: Node) -> void:
	new_game()
	check(not Camp.note_read, "a new game hasn't read Lamon's note")
	world._enter_region(Cabin.ROOM_REGION, "door")
	await get_tree().process_frame
	await get_tree().process_frame
	check(Camp.note_read, "stepping into the cabin opens it")
	var note: CabinPiece = world.region.entities.get_node_or_null(CabinPiece.NAME_PREFIX + "lamon_note")
	check(note != null and note.visible, "and it's on the wall to read again")
	check(Camp.LAMON_NOTE_TEXT.contains("resident") and Camp.LAMON_NOTE_TEXT.contains("yours"), "it says the cabin is yours, and how you come to belong")
	var lamon := QuestLog.get_quest("lamon_orchard")
	check(" ".join(lamon.intro).contains("You live here"), "Lamon says it again when you meet him")


func test_save_and_load() -> void:
	new_game()
	finish(["clark_register", "lamon_orchard", "lamon_winter"])
	GameClock.season = GameClock.Season.FALL
	Camp.harvest("apple_tree")
	Camp.residency_news()
	Camp.note_read = true
	var data := Camp.save_data()
	Camp.start_new_game()
	Camp.load_data(data)
	check(Camp.is_new("apple_tree"), "what's new is still new after a load")
	check(not Camp.can_harvest("apple_tree"), "a picked tree stays picked")
	check(Camp.note_read and Camp.residency_told == Camp.residency(), "and the note and the ladder are remembered")
	# a save from before any of this
	Camp.load_data({"chest": {}})
	check(Camp.unseen.is_empty(), "an older save has nothing flagged")
	check(Camp.note_read, "has read the note")
	check(Camp.residency_news() == "", "and isn't told about steps it already took")
