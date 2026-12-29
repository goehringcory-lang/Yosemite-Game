extends Node
## Every quest step's map pin (QuestTarget.for_quest) goes somewhere real
## and useful, the way an open-world game's objective marker does:
##   - every step points at an area the map and the travel graph know
##   - a "talk" step points at the area the person is in on that step
##     (someone who's only somewhere for one step, NPC.only_on_step, or away
##     then, NPC.away_on_step, is looked for where they really are)
##   - a thing to pick up points where it lies (a StoryPickup in an overlay)
##   - a step that happens somewhere ("unlocked": a night at a camp, the
##     moonbow, the Diving Board) points there, not back at the giver, unless
##     it can be done anywhere (ANYWHERE)
##   - a step's "place" is a real area, and its "spot" a node in that area
##   - from the Valley there's an open way to every step's area in every
##     season (TravelNet over Park's closures), so the pin never leads to a
##     shut road with nothing else to say
## It also checks the words around the pin: the objective card under the
## clock (ObjectiveLine) names the followed quest's step, people give the
## way in words (Directions), and a followed side story gets its own flag
## on the map (QuestTarget.all) without upsetting the Quests tab's [E] cycle.
## Run: godot --headless --path . res://tests/quest_guidance_test.tscn
## Exit code is the number of failed checks.

## Abilities you earn wherever you are: the pin stays on the giver.
const ANYWHERE := ["first_photograph", "lnt_camp"]

var failures := 0
var passes := 0


func check(cond: bool, what: String) -> void:
	if cond:
		passes += 1
		return
	failures += 1
	print("FAIL  " + what)


func _ready() -> void:
	await get_tree().process_frame
	TravelNet.warm()
	TravelNet.settle(true)
	for quest: QuestData in QuestLog.QUESTS:
		for i in quest.steps.size():
			_check_step(quest, i)
	_check_reach()
	_check_objective_line()
	_check_directions()
	_check_side_flag()
	print("\n%s: %d check(s) passed, %d failure(s)" % ["OK" if failures == 0 else "FAILED", passes, failures])
	get_tree().quit(failures)


## The story as it stands when [param quest] is on step [param index]:
## everything it needs is done, nothing is carried.
func _set_up(quest: QuestData, index: int) -> void:
	NewGame.reset()
	var done: Array[String] = []
	_needs(quest, done)
	QuestLog.completed = done
	QuestLog.active = {quest.id: index}


func _needs(quest: QuestData, into: Array[String]) -> void:
	for id: String in quest.requires:
		if not id in into:
			_needs(QuestLog.get_quest(id), into)
			into.append(id)


func _check_step(quest: QuestData, index: int) -> void:
	_set_up(quest, index)
	var step: Dictionary = quest.steps[index]
	var name := "%s:%d (%s)" % [quest.id, index, step.get("type", "")]
	var target := QuestTarget.for_quest(quest)
	check(not target.is_empty(), "%s has a place on the map" % name)
	if target.is_empty():
		return
	var region := str(target.region)
	check(MapFog.region_lonlat(region) != Vector2.INF and TravelNet.has_region(region), "%s points at a known area (%s)" % [name, region])
	var type := str(step.get("type", ""))
	if type == "talk":
		check(target.where == "step", "%s points at %s, not the giver" % [name, step.target])
		check(_person_here(str(step.target), region), "%s: %s is really in %s on that step" % [name, step.target, region])
	elif str(target.where) == "giver":
		check(_person_here(quest.giver, region), "%s: the giver %s is really in %s" % [name, quest.giver, region])
	if type == "have":
		var lies := QuestTarget.pickup_region(str(step.item))
		if lies != "":
			check(region == lies, "%s points where the %s lies (%s), not %s" % [name, step.item, lies, region])
	if type == "unlocked" and not str(step.ability) in ANYWHERE:
		check(target.where == "step", "%s (%s) points where it happens, not at the giver" % [name, step.ability])
	if step.has("place"):
		check(MapFog.region_lonlat(str(step.place)) != Vector2.INF, "%s's place %s is a real area" % [name, step.place])
	if step.has("spot"):
		check(_has_node(str(step.place), str(step.spot)), "%s's spot %s is a node in %s" % [name, step.spot, step.place])


## True if one of [param character_id]'s nodes in [param region]'s story
## overlay stands there as the story is now. Read from the scene itself
## (SceneState), not the way QuestTarget reads it, so the two can disagree.
func _person_here(character_id: String, region: String) -> bool:
	if QuestTarget.COUNTER_PEOPLE.get(character_id, "") == region:
		return true
	var path := "res://scenes/story/content/%s.tscn" % region
	if not ResourceLoader.exists(path):
		return false
	var state := (load(path) as PackedScene).get_state()
	var character := QuestLog.get_character(character_id)
	var early := character != null and character.early_home != "" and character.at_early_home(QuestLog.is_completed)
	for i in state.get_node_count():
		var props := {}
		for p in state.get_node_property_count(i):
			props[state.get_node_property_name(i, p)] = state.get_node_property_value(i, p)
		var who = props.get("character")
		if not (who is CharacterData) or (who as CharacterData).id != character_id:
			continue
		var only_on := str(props.get("only_on_step", ""))
		var away_on := str(props.get("away_on_step", ""))
		if only_on != "" and not NPC._on_step(only_on):
			continue
		if away_on != "" and NPC._on_step(away_on):
			continue
		var stays := int(props.get("stays", 0))
		if stays == 0 or (stays == 1 and early) or (stays == 2 and not early):
			return true
	return false


func _has_node(region: String, node_name: String) -> bool:
	var needle := '[node name="%s"' % node_name
	for path in ["res://scenes/regions/%s.tscn" % region, "res://scenes/story/content/%s.tscn" % region]:
		if FileAccess.file_exists(path) and needle in FileAccess.get_file_as_string(path):
			return true
	return false


## From the Valley, every step's area can be reached in every season: on foot,
## but for the high country while the snow has it shut, and all of it with
## cross-country skis (SkiTouring).
func _check_reach() -> void:
	var areas := {}
	for quest: QuestData in QuestLog.QUESTS:
		for i in quest.steps.size():
			_set_up(quest, i)
			var target := QuestTarget.for_quest(quest)
			if not target.is_empty():
				areas[str(target.region)] = "%s:%d" % [quest.id, i]
	for season in 4:
		for day in [1, 20]:
			GameClock.season = season
			GameClock.day = day
			for skis in [false, true]:
				Gear.start_new_game()
				if skis:
					Gear.add(SkiTouring.SKIS)
				Tracker._routes.clear()
				for region: String in areas:
					if region == "yosemite_village":
						continue
					var trip := Tracker.route("yosemite_village", region)
					var snowed_in: bool = not skis and not Park.is_open(SkiTouring.CLOSURE) \
							and (HighCountry.is_high(region) or region == "tuolumne_store")
					check(trip.is_empty() == snowed_in, "%s %d%s: %s from the Valley to %s (for %s)" % [GameClock.SEASON_NAMES[season], day, " on skis" if skis else "", "no way through the snow" if snowed_in else "a way", region, areas[region]])
	Gear.start_new_game()


func _check_objective_line() -> void:
	NewGame.reset()
	var none := ObjectiveLine.content()
	check(not none.is_empty() and str(none.line).begins_with("Talk to Galen Clark"), "on a new game the card names the main story's first step (%s)" % none)
	var quest := QuestLog.get_quest("wren_slackline")
	_set_up(quest, 0)
	MapFog.track({"kind": "quest", "id": quest.id, "label": quest.title, "lonlat": MapFog.region_lonlat("yosemite_village"), "region": "yosemite_village"})
	var now := ObjectiveLine.content()
	check(now.get("title", "") == quest.title and str(now.get("line", "")).contains("slackline"), "the card shows the followed quest and its step (%s)" % now)
	check(now.get("color") == ObjectiveLine.SIDE, "a side story's title is sky blue")
	MapFog.untrack()


func _check_directions() -> void:
	NewGame.reset()
	check(Directions.compass(Vector2(-119.6, 37.7), Vector2(-119.6, 37.8)) == "north", "compass: north is up")
	check(Directions.compass(Vector2(-119.6, 37.7), Vector2(-119.5, 37.7)) == "east", "compass: east is right")
	check(Directions.spoken_time(20) == "20 minutes" and Directions.spoken_time(90) == "an hour and a half" and Directions.spoken_time(660) == "11 hours", "spoken times read naturally")
	Tracker._routes.clear()
	var shut := Directions.way_text("yosemite_village", "vogelsang")
	check(shut.contains("until the Tioga Road opens") and shut.contains("Nic Fiore"), "in the snow, the way to Vogelsang says when it opens and who has skis: %s" % shut)
	# (just earned, they count at once, not when the remembered way runs out)
	Gear.add(SkiTouring.SKIS)
	var far := Directions.way_text("yosemite_village", "vogelsang")
	check(far.begins_with("Vogelsang? From here it's ") and far.contains("Allow about"), "the way to Vogelsang in words: %s" % far)
	# Ansel reminds you of the Diving Board: he tells you the way to Half Dome
	var quest := QuestLog.get_quest("ansel_diving_board")
	_set_up(quest, 0)
	var said := Directions.after_talk("ansel_adams", "Ansel Adams", Directions.snapshot(), "yosemite_village")
	check(said.size() == 1 and str(said[0].text).begins_with("Half Dome?"), "a reminder comes with the way to the step: %s" % [said])
	# a step at the giver's own door needs no directions
	_set_up(QuestLog.get_quest("anderson_half_dome"), 0)
	said = Directions.after_talk("george_anderson", "George Anderson", Directions.snapshot(), "happy_isles")
	check(said.is_empty(), "nothing to add when the step is done where you stand")
	# someone with nothing of their own tells you the way to what you follow, once a day
	_set_up(quest, 0)
	MapFog.track({"kind": "quest", "id": quest.id, "label": quest.title, "lonlat": MapFog.region_lonlat("half_dome"), "region": "half_dome"})
	Directions._told.clear()
	said = Directions.after_talk("bridget_degnan", "Bridget Degnan", Directions.snapshot(), "yosemite_village")
	check(said.size() == 1 and str(said[0].text).begins_with("Looking for Half Dome?"), "a chat gives the way to the followed quest: %s" % [said])
	said = Directions.after_talk("bridget_degnan", "Bridget Degnan", Directions.snapshot(), "yosemite_village")
	check(said.is_empty(), "and only once a day")
	MapFog.untrack()


func _check_side_flag() -> void:
	NewGame.reset()
	var side := QuestLog.get_quest("wren_slackline")
	var other := QuestLog.get_quest("greg_beach_ball")
	_set_up(side, 0)
	QuestLog.active[other.id] = 0
	MapFog.track({"kind": "quest", "id": side.id, "label": side.title, "lonlat": MapFog.region_lonlat("yosemite_village"), "region": "yosemite_village"})
	var flags := QuestTarget.all().filter(func(t: Dictionary) -> bool: return t.what == "side")
	check(flags.size() == 1 and flags[0].quest == side, "the followed side story has a flag on the map")
	MapFog.untrack()
	check(QuestTarget.all().filter(func(t: Dictionary) -> bool: return t.what == "side").is_empty(), "and none once you stop following it")
