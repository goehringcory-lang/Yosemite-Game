class_name QuestTarget
extends RefCounted
## Where the story's next step is, for the map (ParkMap): the region, its
## hub, and a place on the Valley's illustrated map to stick a flag in.
##
## The main story's next step comes first, then the press book's. A step
## that's a climb points at the route; one that sends you to someone points
## at them; anything else points at whoever gave the quest, since that's who
## you'll be turning it in to. The Lost Guardian points at the gap in the
## talus under the Royal Arches.
##
## Other steps point where they're done, as open-world games do, so the
## pin never sends you to a giver who'll only say "not yet": a thing to pick
## up points at the area it lies in (a StoryPickup in an overlay), a work
## job at its next spot not yet done (Stewardship.SPOTS), a named picture at
## where it's taken (Photos.SHOT_LIST "regions"), and any step can name its
## area outright with a "place" key (a region id), and a node there to
## stand by with "spot" (see Tracker._step_spot). A step done already, or
## one that can be done anywhere (food to carry, a count of plants), points
## back at the giver, who's who you'll turn it in to.
##
## Where people and routes are comes from the story overlays
## (scenes/story/content/<region>.tscn), read once. Someone who's only in a
## place while a quest is on one step (NPC.only_on_step), or away from it
## then (NPC.away_on_step), is looked for where they are on that step.

const CONTENT_DIR := "res://scenes/story/content/"

## Regions with no point of their own on the Valley's illustrated map, and
## the point they sit nearest.
const VALLEY_POINTS := {
	"the_ahwahnee": "ahwahnee", "ahwahnee_meadow": "ahwahnee", "ahwahnee_trail": "ahwahnee",
	"housekeeping_camp": "curry_village", "upper_pines": "curry_village", "leidig_meadow": "cooks_meadow",
	"four_mile_trailhead": "sentinel_rock", "bridalveil_fall": "bridalveil_fall", "guardian_cave": "royal_arches",
	"curry_mountain_shop": "curry_village",
}

## People who stand behind a shop's counter (a Vendor whose ShopData has a
## talk_target) rather than in a story overlay, and Dara Whitlow, who keeps
## the Welcome Center as a traveler (AstronomyProgram): character id -> region.
const COUNTER_PEOPLE := {"mountain_shop": "curry_mountain_shop", AstronomyProgram.LEADER: "yosemite_village"}

## character id -> Array of {"region", "stays", "only_on", "away_on"}
## (NPC.stays: 0 always, 1 early home, 2 later home; NPC.only_on_step and
## away_on_step); route id -> region id; story item id -> region id (a
## StoryPickup lying there).
static var _people: Dictionary = {}
static var _routes: Dictionary = {}
static var _pickups: Dictionary = {}
## FestivalStash id -> region id (the recycling cages among them).
static var _stashes: Dictionary = {}
static var _hubs: Dictionary = {}
static var _read := false


## The main story's next step, or the press book's when there's no main one:
## {"quest", "region", "hub", "point" (illustrated map point id, may be ""),
## "route" (may be ""), "what" ("main" or "press")}, or {}.
static func current() -> Dictionary:
	var main := QuestLog.main_objective()
	if not main.is_empty():
		var target := for_quest(main.quest)
		if not target.is_empty():
			target["what"] = "main"
			return target
	var press := QuestLog.press_objective()
	if not press.is_empty():
		var target := for_quest(press.quest)
		if not target.is_empty():
			target["what"] = "press"
			return target
	return {}


## Every target worth a flag: the main story's and the press book's, and
## the side story you're following on the map ("what": "side"), so its
## flag is there to see and to pick on the map too.
static func all() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var flagged := {}
	for objective: Dictionary in [QuestLog.main_objective(), QuestLog.press_objective()]:
		if objective.is_empty():
			continue
		var target := for_quest(objective.quest)
		if not target.is_empty():
			target["what"] = "main" if objective.quest.main_line else "press"
			out.append(target)
			flagged[objective.quest.id] = true
	if str(MapFog.tracked.get("kind", "")) == "quest" and not flagged.has(str(MapFog.tracked.get("id", ""))):
		var quest := QuestLog.get_quest(str(MapFog.tracked.id))
		if quest and QuestLog.active.has(quest.id):
			var target := for_quest(quest)
			if not target.is_empty():
				target["what"] = "main" if quest.main_line else "press" if quest.press_line else "side"
				out.append(target)
	return out


## Where [param quest]'s next step happens.
static func for_quest(quest: QuestData) -> Dictionary:
	_read_overlays()
	var region := ""
	var route := ""
	if quest.id == QuestLog.FINALE_QUEST and QuestLog.active.has(quest.id):
		var finale := _target(quest, "the_ahwahnee", "", "royal_arches")
		finale["where"] = "step"
		return finale
	var step := QuestLog.current_step(quest)
	var where := "giver"
	if not step.is_empty() and not _step_done(quest, step):
		match step.get("type", ""):
			"climbed":
				route = step.route
				region = _routes.get(route, "")
			"talk":
				region = region_of(step.target)
			"unlocked":
				# the Guardian's rounds: the next High Sierra Camp still to visit
				if quest.id == GuardianRounds.QUEST:
					region = GuardianRounds.next_region()
				# the stacked-shut cave behind the Ahwahnee (GuardianGap)
				elif str(step.get("ability", "")) in GuardianGap.ABILITIES:
					var gap := _target(quest, "the_ahwahnee", "", "royal_arches")
					gap["where"] = "step"
					return gap
				else:
					region = ability_region(str(step.get("ability", "")))
			"have":
				region = _pickups.get(str(step.get("item", "")), "")
			"work":
				region = work_region(quest)
			"photographed":
				region = shot_region(step)
		if region == "" and str(step.get("place", "")) != "" and not QuestSights.waits_on_snow(str(step.get("ability", ""))):
			region = str(step.place)
		if region != "":
			where = "step"
	if region == "":
		region = region_of(quest.giver)
	if region == "":
		return {}
	var target := _target(quest, region, route)
	target["where"] = where
	return target


## True when [param step] needs nothing more out in the park: what's left is
## to turn it in. A run of work steps counts as one (Stewardship).
static func _step_done(quest: QuestData, step: Dictionary) -> bool:
	if str(step.get("type", "")) == "work":
		return Stewardship.next_work_step(quest).is_empty()
	return QuestLog.is_step_done(step)


## The area of the next job not yet done in [param quest]'s run of work
## steps, or "".
static func work_region(quest: QuestData) -> String:
	var step := Stewardship.next_work_step(quest)
	if step.is_empty():
		return ""
	if str(step.task) in Bikes.ERRANDS:
		return str(Bikes.errand_place(str(step.task)).get("region", ""))
	for spot: Dictionary in Stewardship.spots_for(str(step.task)):
		if not Stewardship.is_done(spot.id):
			return str(spot.region)
	return ""


## Where the first picture a "photographed" step names, and you haven't
## taken, is taken (its first SHOT_LIST region), or "". A step that only
## counts pictures from the list points nowhere: finding them is the game,
## and the Wilderness riddles keep their answers.
static func shot_region(step: Dictionary) -> String:
	for id: String in step.get("shots", []):
		if Photos.is_listed(id):
			continue
		var entry := Photos.get_entry(id)
		var regions: Array = entry.get("regions", [])
		if not regions.is_empty():
			return str(regions[0])
	return ""


static func _target(quest: QuestData, region: String, route: String, point := "") -> Dictionary:
	if point == "":
		point = VALLEY_POINTS.get(region, region)
	return {"quest": quest, "region": region, "hub": hub_of(region), "point": point, "route": route}


## The region someone stands in now, from the story overlays, or their
## gravestone does (Memorials).
static func region_of(character_id: String) -> String:
	if Memorials.is_gone(character_id):
		return Memorials.region_of(character_id)
	# out on their rounds by day, home in the cabin the rest of it
	if WinterRangers.is_ranger(character_id):
		var now := WinterRangers.region_now()
		return now if now != "" else WinterRangers.CABIN
	_read_overlays()
	var places: Array = _people.get(character_id, [])
	if places.is_empty():
		return COUNTER_PEOPLE.get(character_id, "")
	var character := QuestLog.get_character(character_id)
	var early := character != null and character.early_home != "" and character.at_early_home(QuestLog.is_completed)
	var fallback := ""
	for place: Dictionary in places:
		if str(place.get("only_on", "")) != "" and not NPC._on_step(str(place.only_on)):
			continue
		if str(place.get("away_on", "")) != "" and NPC._on_step(str(place.away_on)):
			continue
		if place.stays == 0 or (place.stays == 1 and early) or (place.stays == 2 and not early):
			# a place they're in only for one step beats their usual one
			if str(place.get("only_on", "")) != "":
				return place.region
			if fallback == "":
				fallback = place.region
	return fallback if fallback != "" else places[0].region


## Where an ability that's a long errand stands now: the next stretch of
## the John Muir Trail, the next High Sierra Camp you've not slept at, the
## Vogelsang sign or where it hangs, the cardboard for Megatron or Glen
## Aulin, the next sight of a round (QuestSights). "" for anything else
## (its step's "place" says where).
static func ability_region(ability: String) -> String:
	if ability == ThroughHike.DONE:
		var stage := ThroughHike.stage + 1 if ThroughHike.started() else 0
		return str(ThroughHike.STAGES[mini(stage, ThroughHike.STAGES.size() - 1)][0])
	if ability == HighSierraStory.LOOP:
		for camp: Dictionary in HighSierraStory.camps():
			if not HighSierraStory.has_stayed(str(camp.id)):
				return str(camp.region)
	elif Blazes.is_blaze_ability(ability):
		return Blazes.next_region(ability)
	elif ability == SignRaid.HUNG:
		return SignRaid.TO_CAMP if Inventory.count(SignRaid.ITEM) > 0 else SignRaid.FROM_CAMP
	elif ability == "hsc_megatron_cardboard":
		_read_overlays()
		if Festivals.wants_boxes():
			for cage: String in _stashes:
				if Festivals.cage_boxes(cage) > 0:
					return str(_stashes[cage])
		return "glen_aulin"
	elif WinterHuts.ability_region(ability) != "":
		return WinterHuts.ability_region(ability)
	# a round of things to go and see: the next one not yet seen
	var sight := QuestSights.next_in_round(ability)
	if not sight.is_empty() and not QuestSights.snowed_in(sight):
		return QuestSights.region_of(sight)
	return ""


## The area a story item lies in, waiting to be picked up (a StoryPickup in
## a story overlay), or "".
static func pickup_region(item_id: String) -> String:
	_read_overlays()
	return _pickups.get(item_id, "")


## The hub a region belongs to (its scene's hub_id).
static func hub_of(region_id: String) -> String:
	if _hubs.has(region_id):
		return _hubs[region_id]
	var hub := ""
	var path := "res://scenes/regions/%s.tscn" % region_id
	if FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		# hub_id sits on the root node, after the resources (which can run to
		# hundreds of lines) and before the first child node
		while not file.eof_reached():
			var line := file.get_line()
			if line.begins_with("[node ") and "parent=" in line:
				break
			if line.begins_with("hub_id = "):
				hub = line.trim_prefix("hub_id = ").trim_prefix("\"").trim_suffix("\"")
				break
	_hubs[region_id] = hub
	return hub


## Reads who and which climbs each story overlay puts in its region.
static func _read_overlays() -> void:
	if _read:
		return
	_read = true
	var dir := DirAccess.open(CONTENT_DIR)
	if dir == null:
		return
	var resource := RegEx.create_from_string('\\[ext_resource [^\\]]*path="res://data/(characters(?:/[a-z_]+)?|routes)/([a-z0-9_]+)\\.tres" id="([^"]+)"\\]')
	var uses := RegEx.create_from_string('^(character|route) = ExtResource\\("([^"]+)"\\)')
	var stays := RegEx.create_from_string('^stays = (\\d)')
	var on_step := RegEx.create_from_string('^(only_on_step|away_on_step) = "([^"]*)"')
	var item := RegEx.create_from_string('^item_id = "([a-z0-9_]+)"')
	var stash := RegEx.create_from_string('^stash_id = "([a-z0-9_]+)"')
	for file_name in dir.get_files():
		if not file_name.ends_with(".tscn"):
			continue
		var region := file_name.get_basename()
		var text := FileAccess.get_file_as_string(CONTENT_DIR + file_name)
		var ids := {}
		for found in resource.search_all(text):
			ids[found.get_string(3)] = found.get_string(2)
		# walk the nodes; a node's properties come in any order, so each
		# node gets its entry up front and a character line files it
		var node: Dictionary = {}
		for line in text.split("\n"):
			if line.begins_with("[node"):
				node = {"region": region, "stays": 0}
				continue
			var use := uses.search(line)
			if use:
				var id: String = ids.get(use.get_string(2), "")
				if id == "":
					continue
				if use.get_string(1) == "character":
					if not _people.has(id):
						_people[id] = []
					_people[id].append(node)
				elif not _routes.has(id):
					_routes[id] = region
				continue
			var stay := stays.search(line)
			if stay:
				node.stays = int(stay.get_string(1))
				continue
			var step := on_step.search(line)
			if step:
				node["only_on" if step.get_string(1) == "only_on_step" else "away_on"] = step.get_string(2)
				continue
			var found_stash := stash.search(line)
			if found_stash:
				_stashes[found_stash.get_string(1)] = region
				continue
			var found_item := item.search(line)
			if found_item and not _pickups.has(found_item.get_string(1)):
				_pickups[found_item.get_string(1)] = region
