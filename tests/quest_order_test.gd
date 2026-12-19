extends "res://tests/playthrough_test.gd"
## Every quest has to be finishable whatever season the player starts in and
## whatever order they do things in, not only on playthrough_test's one path
## (spring start, everyone talked to in the same order, always at the same
## day of the season).
##
## This replays the quest list (with the same bot, so the same step handling:
## playthrough_test's _do_step, _climb, _buy) from a new game several ways:
##   - starting in each of the four seasons
##   - talking to people in reverse, in a shuffled order, or "serial": only
##     ever one story at a time, nothing new started until the last is done
##   - on several days of every season, so the High Sierra Camps are met
##     still shut, opening one by one, fully open, and closed again
## and fails, naming the quest, any that is still not done at the end (and why),
## plus anyone the story needs who isn't standing anywhere in the park then.
## It also checks the story people's conditions (only_on_step / away_on_step)
## name quest steps that exist, since a typo there hides a person for good.
## Run: godot --headless --path . res://tests/quest_order_test.tscn
## Exit code is the number of failed checks.

## Day of each season the bot visits everyone on.
const DAYS := [3, 10, 16, 24]
## Seasons to play at most (a 4-season year is 4): stops earlier once nothing
## moves for a year.
const MAX_SEASONS := 16
## [start season, order] for each scenario. Shuffled ones take a seed.
const SCENARIOS := [
	[0, "reverse", 0], [1, "reverse", 0], [2, "reverse", 0], [3, "reverse", 0],
	[1, "shuffled", 11], [2, "shuffled", 12], [3, "shuffled", 13], [0, "shuffled", 14],
	[0, "serial", 0], [1, "serial", 0], [2, "serial", 0], [3, "serial", 0],
]

var scenario := ""
var order_mode := "forward"
var rng := RandomNumberGenerator.new()
var passes := 0
var _order_hooked := false


func check(cond: bool, what: String) -> void:
	if cond:
		passes += 1
		return
	failures += 1
	print("FAIL  [%s] %s" % [scenario, what])


func _ready() -> void:
	await get_tree().process_frame
	_load_shops()
	_check_story_conditions()
	for entry: Array in SCENARIOS:
		_run(int(entry[0]), str(entry[1]), int(entry[2]))
	print("\n%s: %d check(s) passed, %d failure(s) over %d scenarios" % ["OK" if failures == 0 else "FAILED", passes, failures, SCENARIOS.size()])
	get_tree().quit(failures)


func _run(start_season: int, mode: String, seed_value: int) -> void:
	scenario = "%s start, %s order" % [GameClock.SEASON_NAMES[start_season], mode]
	order_mode = mode
	rng.seed = seed_value
	_flagged.clear()
	_bad_lines.clear()
	finished_order.clear()
	bought.clear()
	NewGame.reset()
	_new_game()
	GameClock.season = start_season
	if not _order_hooked:
		_order_hooked = true
		QuestLog.quest_completed.connect(func(q: QuestData) -> void: finished_order.append(q.id))
	var seasons := _play_scenario()
	var left := 0
	for quest: QuestData in QuestLog.QUESTS:
		if QuestLog.is_completed(quest.id):
			continue
		left += 1
		var why := ""
		if QuestLog.active.has(quest.id):
			why = "stuck on step %d: %s" % [QuestLog.active[quest.id], JSON.stringify(QuestLog.current_step(quest))]
		else:
			var unmet := Array(quest.requires).filter(func(r: String) -> bool: return not QuestLog.is_completed(r))
			why = "never offered (waiting on %s)" % ", ".join(unmet) if not unmet.is_empty() else "never offered by %s" % quest.giver
		check(false, "%s (%s) finishes: %s" % [quest.title, quest.id, why])
	print("[%s] %d of %d quests finished in %d seasons" % [scenario, QuestLog.completed.size(), QuestLog.QUESTS.size(), seasons])
	passes += 1 if left == 0 else 0


## The order the bot talks to people in this scenario, new each round.
func _ordered(people: Array[String]) -> Array[String]:
	var out: Array[String] = people.duplicate()
	match order_mode:
		"reverse":
			out.reverse()
		"shuffled":
			for i in range(out.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var keep: String = out[i]
				out[i] = out[j]
				out[j] = keep
	return out


## True if [param id] is who an active quest wants you to see right now: its
## giver, or the person its current step sends you to.
func _wanted(id: String) -> bool:
	for quest: QuestData in QuestLog.QUESTS:
		if not QuestLog.active.has(quest.id):
			continue
		if quest.giver == id or QuestLog.current_step(quest).get("target", "") == id:
			return true
	return false


func _play_scenario() -> int:
	var people := _people()
	var idle_seasons := 0
	var seasons := 0
	while idle_seasons < 4 and seasons < MAX_SEASONS:
		var before := QuestLog.completed.size()
		for day: int in DAYS:
			GameClock.day = day
			for round in 6:
				var moved := false
				for hour in [10, 15, 21]:
					GameClock.minutes = hour * 60
					if order_mode == "serial":
						moved = _serial_visit(people) or moved
					else:
						for id in _ordered(people):
							moved = _visit(id) or moved
					if QuestLog.final_entry_pending():
						QuestLog.write_final_entry(0)
						moved = true
				if not moved:
					break
		if QuestLog.completed.size() == before:
			idle_seasons += 1
		else:
			idle_seasons = 0
		_next_season()
		seasons += 1
	return seasons


## Does what the active steps ask, then talks to [param id]. True if the
## story moved (a quest started, moved on or finished).
func _visit(id: String) -> bool:
	var moved := _work_on_steps()
	var n_active := QuestLog.active.size()
	var n_done := QuestLog.completed.size()
	var steps := _step_signature()
	var here := _standing_somewhere(id)
	QuestLog.talk_to(id)
	var answered := n_active != QuestLog.active.size() or n_done != QuestLog.completed.size() or steps != _step_signature()
	if answered and not here and not _flagged.has("away:" + id):
		_flagged["away:" + id] = true
		check(false, "%s is somewhere in the park when the story needs them (active: %s)" % [id, JSON.stringify(QuestLog.active)])
	return moved or answered


## One story at a time: sees only the people the active quests want while
## they can move; a new story is started only once every active one is held
## up (waiting on a season, a camp, a person, gear another quest gives).
func _serial_visit(people: Array[String]) -> bool:
	var moved := false
	var progressed := true
	while progressed:
		progressed = false
		for id in people:
			if _wanted(id):
				progressed = _visit(id) or progressed
		moved = moved or progressed
	for id in people:
		if _wanted(id):
			continue
		var before := QuestLog.active.size()
		var done := QuestLog.completed.size()
		moved = _visit(id) or moved
		if QuestLog.active.size() > before or QuestLog.completed.size() > done:
			# whatever they started is the next story to follow
			return true
	return moved


## The people the story hides and shows by quest step must name steps that
## exist (a typo hides them for good), and each quest is offered in a season
## its camp (if any) is ever open in.
func _check_story_conditions() -> void:
	scenario = "story conditions"
	if _placed.is_empty():
		_read_placed()
	for id: String in _placed:
		for place: Dictionary in _placed[id]:
			if place.is_empty():
				continue
			var npc: NPC = place.npc
			for pair: Array in [["only_on_step", npc.only_on_step], ["away_on_step", npc.away_on_step]]:
				var spec: String = pair[1]
				if spec == "":
					continue
				for entry in spec.split(",", false):
					var parts := entry.strip_edges().split(":")
					var quest := QuestLog.get_quest(parts[0]) if parts.size() == 2 else null
					check(quest != null and int(parts[1]) < quest.steps.size(),
						"%s's %s \"%s\" names a quest step that exists" % [id, pair[0], entry])
	_check_item_sources()
	for quest: QuestData in QuestLog.QUESTS:
		for r in quest.requires:
			check(QuestLog.get_quest(r) != null, "%s requires a quest that exists: %s" % [quest.id, r])
		for r in quest.waiting_on:
			check(QuestLog.get_quest(r) != null, "%s waits on a quest that exists: %s" % [quest.id, r])
		if quest.camps_open:
			# the camps are open in summer and early fall only
			check(quest.offered_in == 0 or quest.is_offered_in(GameClock.Season.SUMMER) or quest.is_offered_in(GameClock.Season.FALL),
				"%s needs the camps open but is only offered in seasons they're shut" % quest.id)
		check(QuestLog.get_character(quest.giver) != null, "%s's giver exists: %s" % [quest.id, quest.giver])


## The bot just hands itself whatever a "have" step asks for, so check each
## item can really turn up somewhere: foraged in some season, lying placed in a
## story overlay (and not tied to a quest that can't have started by then),
## given or made by another quest, cooked, caught, or sold in a shop.
func _check_item_sources() -> void:
	var placed := {}
	const CONTENT_DIR := "res://scenes/story/content/"
	for file in DirAccess.get_files_at(CONTENT_DIR):
		if not file.ends_with(".tscn"):
			continue
		var overlay: Node = (load(CONTENT_DIR + file) as PackedScene).instantiate()
		for pickup: StoryPickup in overlay.find_children("*", "StoryPickup", true, false):
			placed[pickup.item_id] = pickup.while_quest
		overlay.free()
	var given := {}
	for quest: QuestData in QuestLog.QUESTS:
		for id: String in quest.reward_items:
			given[id] = quest.id
		for id: String in quest.start_items:
			given[id] = quest.id
		for step: Dictionary in quest.steps:
			for id: String in step.get("items", {}):
				given[id] = quest.id
	var cooked := {}
	for recipe: RecipeData in Recipes.RECIPES:
		cooked[recipe.output_id] = true
	var sold := {}
	for shop in shops:
		for offer in shop.offers:
			sold[offer.id] = true
	var fish := {}
	for entry: Dictionary in Fishing.FISH:
		fish[str(entry.get("item", entry.get("id", "")))] = true
	for quest: QuestData in QuestLog.QUESTS:
		for step: Dictionary in quest.steps:
			if step.get("type") not in ["have", "pay"] or not step.has("item"):
				continue
			var id := str(step.item)
			var source := false
			var renewable := false
			for any_id in QuestLog.have_items(step) if step.type == "have" else [id]:
				var item := ItemDB.get_item(any_id)
				var foraged := false
				for season in 4:
					foraged = foraged or (item != null and item.is_forageable_in(season))
				renewable = renewable or foraged or cooked.has(any_id) or sold.has(any_id) or fish.has(any_id)
				# the Ahwahnee's costume trunk hands over the gown (FestivalStash)
				source = source or renewable or any_id == FestivalStash.GOWN or placed.has(any_id) or given.has(any_id)
			check(source, "%s asks for %s, which turns up somewhere (forage, pickup, reward, recipe, fish, shop)" % [quest.id, id])
			# Food can be eaten, cooked, traded or spoil before the quest asks
			# for it, so a one-off gift isn't enough: it has to turn up again
			# (Beverly Johnson's pine nuts once came only from two quests).
			if FoodDB.is_food(id):
				check(renewable, "%s asks for %s, a food that can be eaten or spoil, and it turns up again (forage, recipe, fish, shop)" % [quest.id, id])
			# a pickup that only appears for a quest must name one that exists
			if placed.has(id) and placed[id] != "":
				check(QuestLog.get_quest(placed[id]) != null, "%s's %s pickup waits on a quest that exists: %s" % [quest.id, id, placed[id]])
