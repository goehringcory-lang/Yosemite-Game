extends Node
## Every ID in the data files points at something that exists: quests,
## items, gear, recipes, people, routes, shops, regions, festivals, finds,
## trail tales, walks, and the literal IDs written in scripts. Run it after
## adding or renaming any ID.
##
## It first builds a registry of every ID kind (where it's defined), then
## checks every use against it. cast_test.gd checks the quest basics and the
## story arc; this one covers everything else a typo could hide in.
## Run: godot --headless --path . res://tests/data_refs_test.tscn
## Exit code is the number of failed checks.

## Quest steps that name an ID, by step type, and what kind of ID it is.
## Ability names ("unlocked" steps and reward_unlocks) are free-form, so
## they're checked against everything that can hand one out instead.
const CHARACTER_DIRS := ["res://data/characters/", "res://data/characters/staff/", "res://data/characters/visitors/",
	"res://data/characters/rangers/", "res://data/characters/hikers/"]

var failures := 0
var regions := {}
var routes := {}
var characters := {}
var shops := {}
var quests := {}
var abilities := {}


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


## Checks [param problems] is empty, naming each one when it isn't.
func ok(problems: Array, what: String) -> void:
	check(problems.is_empty(), "%s %s" % [what, problems if not problems.is_empty() else ""])


func _ready() -> void:
	_build_registry()
	_check_quests()
	_check_unlinked_resources()
	_check_people_tables()
	_check_festivals()
	_check_shops()
	_check_recipes_and_food()
	_check_park_data()
	_check_trail_tales()
	_check_characters()
	_check_scene_references()
	_check_script_literals()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


# ---------------------------------------------------------------- registry

func _build_registry() -> void:
	for region: Dictionary in _json("res://data/park/regions.json").regions:
		regions[region.id] = region
	for route: RouteData in _load_dir("res://data/routes/"):
		routes[route.id] = route
	for dir: String in CHARACTER_DIRS:
		for character: CharacterData in _load_dir(dir):
			characters[character.id] = character
	for shop: ShopData in _load_dir("res://data/shops/"):
		shops[shop.resource_path.get_file().get_basename()] = shop
	for quest: QuestData in QuestLog.QUESTS:
		quests[quest.id] = quest
	check(regions.size() > 50 and routes.size() >= 10 and characters.size() > 50 and shops.size() >= 6 and quests.size() > 80,
		"the registry has regions (%d), routes (%d), people (%d), shops (%d) and quests (%d)" % [regions.size(), routes.size(), characters.size(), shops.size(), quests.size()])


func _known_item(id: String) -> bool:
	return ItemDB.get_item(id) != null


func _known_gear(id: String) -> bool:
	return Gear.get_gear(id) != null


## Gear or an item: shops, finds and keepsakes use both.
func _known_thing(id: String) -> bool:
	return _known_item(id) or _known_gear(id)


## A person, a shopkeeper's talk target, or a one-off hiker.
func _known_person(id: String) -> bool:
	if characters.has(id) or QuestLog.get_character(id) != null:
		return true
	for shop: ShopData in shops.values():
		if shop.talk_target == id:
			return true
	return false


# ------------------------------------------------------------------ quests

func _check_quests() -> void:
	# Every ability a quest can wait on has to be handed out somewhere.
	for quest: QuestData in QuestLog.QUESTS:
		for ability in quest.start_unlocks:
			abilities[ability] = true
		for ability in quest.reward_unlocks:
			abilities[ability] = true
		for s: Dictionary in quest.steps:
			if s.has("unlock"):
				abilities[s.unlock] = true
	var sources := _all_script_text()
	for quest: QuestData in QuestLog.QUESTS:
		var problems: Array[String] = []
		for id in quest.waiting_on:
			if not quests.has(id):
				problems.append("waiting_on " + id)
		for id in quest.start_items:
			if not _known_item(id):
				problems.append("start item " + id)
		for id in quest.reward_gear:
			if not _known_gear(id):
				problems.append("reward gear " + id)
		for s: Dictionary in quest.steps:
			problems.append_array(_step_problems(quest, s, sources))
		ok(problems, "%s: its steps point at things that exist" % quest.id)
	# Quest givers and ids written in the quest log's own tables.
	var seen := {}
	for quest: QuestData in QuestLog.QUESTS:
		check(not seen.has(quest.id), "quest id %s is listed once" % quest.id)
		seen[quest.id] = true
	for id: String in [QuestLog.LAST_PAGE_QUEST, QuestLog.FINALE_QUEST, QuestLog.GUARDIAN_YEAR_QUEST]:
		check(quests.has(id), "quest log constant %s is a quest" % id)
	for id: String in QuestLog.HIGH_COUNTRY_QUESTS:
		check(quests.has(id), "high-country quest %s is a quest" % id)


func _step_problems(quest: QuestData, s: Dictionary, sources: String) -> Array[String]:
	var problems: Array[String] = []
	for id in s.get("gear", {}):
		if not _known_gear(id):
			problems.append("%s step gear %s" % [s.type, id])
	for key in ["items", "take"]:
		for id in s.get(key, {}):
			if not _known_item(id):
				problems.append("%s step %s %s" % [s.type, key, id])
	match s.type:
		"have":
			if not _known_item(s.item):
				problems.append("have " + s.item)
		"talk":
			if not _known_person(s.target):
				problems.append("talk " + s.target)
		"climbed":
			if not routes.has(s.route):
				problems.append("route " + s.route)
		"made":
			if Recipes.get_recipe(s.recipe) == null:
				problems.append("recipe " + s.recipe)
		"pay":
			if s.has("shop") and not FileAccess.file_exists("res://data/shops/%s.tres" % s.shop):
				problems.append("pay shop " + str(s.shop))
		"pressed":
			for id in s.get("plants", []):
				if Herbarium.get_plant(id).is_empty():
					problems.append("plant " + id)
			if s.has("hub") and Herbarium.HUB_NAMES.get(s.hub) == null:
				problems.append("press hub " + str(s.hub))
		"work":
			if not Stewardship.TASKS.has(s.task):
				problems.append("work task " + str(s.task))
		"restored":
			if Restoration.get_site(str(s.get("site", ""))).is_empty():
				problems.append("restoration site " + str(s.get("site", "")))
			if Restoration.stage_index(str(s.get("stage", ""))) < 0:
				problems.append("restoration stage " + str(s.get("stage", "")))
		"photographed":
			for id in s.get("shots", []):
				if Photos.get_entry(id).is_empty():
					problems.append("shot " + id)
			if s.has("group") and not Photos.GROUPS.has(s.group):
				problems.append("photo group " + str(s.group))
		"logged":
			for id in s.get("animals", []):
				if FieldLog.get_animal(id).is_empty():
					problems.append("animal " + id)
			var zone_ids := Naturalist.ZONES.map(func(z: Dictionary) -> String: return z.id)
			if s.has("zone") and not zone_ids.has(s.zone):
				problems.append("life zone " + str(s.zone))
			for zone in s.get("zones", []):
				if not zone_ids.has(zone):
					problems.append("life zone " + str(zone))
		"unlocked":
			# Something has to hand the ability over: a quest, or world code.
			var ability: String = s.ability
			# A few are built from a prefix ("hsc_stay_" + camp).
			var prefix := ability.get_slice("_", 0) + "_" + ability.get_slice("_", 1) + "_"
			if not abilities.has(ability) and not sources.contains("\"%s\"" % ability) \
					and not sources.contains("\"%s\" +" % prefix) \
					and not ability.begins_with(SkiMinigame.SKIED):
				problems.append("ability nobody grants " + ability)
	return problems


# ----------------------------------------------- resources nothing lists

## A data file that no registry lists never shows up in the game.
func _check_unlinked_resources() -> void:
	var listed := {}
	for quest: QuestData in QuestLog.QUESTS:
		listed[quest.resource_path] = true
	var orphans: Array[String] = []
	for path in _tres_in("res://data/quests/"):
		if not listed.has(path):
			orphans.append(path.get_file())
	ok(orphans, "every quest file is in QuestLog.QUESTS")
	listed.clear()
	for item: ItemData in ItemDB.ITEMS:
		listed[item.resource_path] = true
	orphans.clear()
	for dir: String in ["res://data/items/", "res://data/food/", "res://data/story_items/"]:
		for path in _tres_in(dir):
			if not listed.has(path):
				orphans.append(path.get_file())
	ok(orphans, "every item file is in ItemDB.ITEMS")
	listed.clear()
	for gear: GearData in Gear.GEAR:
		listed[gear.resource_path] = true
	orphans.clear()
	for path in _tres_in("res://data/gear/"):
		if not listed.has(path):
			orphans.append(path.get_file())
	ok(orphans, "every gear file is in Gear.GEAR")
	listed.clear()
	for recipe: RecipeData in Recipes.RECIPES:
		listed[recipe.resource_path] = true
	orphans.clear()
	for path in _tres_in("res://data/recipes/"):
		if not listed.has(path):
			orphans.append(path.get_file())
	ok(orphans, "every recipe file is in Recipes.RECIPES")
	var by_id := {}
	var dupes: Array[String] = []
	for item: ItemData in ItemDB.ITEMS:
		if by_id.has(item.id):
			dupes.append("item " + item.id)
		by_id[item.id] = true
	for gear: GearData in Gear.GEAR:
		if by_id.has("gear:" + gear.id):
			dupes.append("gear " + gear.id)
		by_id["gear:" + gear.id] = true
	ok(dupes, "no item or gear id is listed twice")
	var food_missing: Array[String] = []
	for id: String in FoodDB.FOODS:
		if not _known_item(id):
			food_missing.append(id)
	ok(food_missing, "every FoodDB food is an item")


# -------------------------------------------------------- people's tables

func _check_people_tables() -> void:
	var problems: Array[String] = []
	for id: String in Friendship.LOVES:
		if not _known_person(id):
			problems.append("loves: person " + id)
		for item in Friendship.LOVES[id]:
			if not _known_item(item):
				problems.append("loves: %s likes %s" % [id, item])
	ok(problems, "Friendship.LOVES names real people and items")
	problems.clear()
	for id: String in SmallTalk.LINES:
		if not _known_person(id):
			problems.append("small talk: " + id)
	for id: String in HeartScenes.SCENES:
		if not _known_person(id):
			problems.append("heart scene: " + id)
	for id: String in SmallTalk.AWAITING_REVIEW:
		if not _known_person(id):
			problems.append("awaiting review: " + id)
	for id: String in HeartScenes.SCENES:
		for level in HeartScenes.SCENES[id]:
			if not HeartScenes.LEVELS.has(level):
				problems.append("heart scene %s has level %s, not one of %s" % [id, level, HeartScenes.LEVELS])
	for id: String in SmallTalk.LINES:
		for key in SmallTalk.LINES[id]:
			if not SmallTalk.WEIGHTS.has(key) and not SmallTalk.SEASON_KEYS.has(key) and not ["after", "news", "loved"].has(key):
				problems.append("small talk %s has an unknown kind %s" % [id, key])
	ok(problems, "small talk and heart scenes are for real people")
	problems.clear()
	for entry: Array in GuardianFeast.LINES:
		if not _known_person(entry[0]):
			problems.append("feast: " + str(entry[0]))
	for id: String in GuardianFeast.LINES_AFTER:
		if not _known_person(id):
			problems.append("feast after: " + id)
		elif not quests.has(GuardianFeast.LINES_AFTER[id][0]):
			problems.append("feast after quest " + str(GuardianFeast.LINES_AFTER[id][0]))
	for id: String in GuardianMirror.SHORT:
		if not quests.has(id):
			problems.append("mirror short: quest " + id)
	ok(problems, "the Guardian's feast and mirror point at real people and quests")
	problems.clear()
	for id: String in GuardianRounds.PAGES:
		var page: Dictionary = GuardianRounds.PAGES[id]
		if not _known_item(page.item):
			problems.append("rounds page item " + str(page.item))
		if not HighSierraCamps.has_camp(id):
			problems.append("rounds camp " + id)
	check(quests.has(GuardianRounds.QUEST), "the Guardian's Rounds quest exists")
	ok(problems, "the Guardian's Rounds pages exist")
	check(quests.has(SignRaid.QUEST) and _known_item(SignRaid.ITEM), "the sign raid's quest and item exist")
	check(quests.has(Rescues.JOIN_QUEST) and quests.has(Rescues.FIRST_QUEST) and _known_person(Rescues.LEAD),
		"the rescue team's quests and lead exist")
	check(quests.has(Backpacking.QUEST) and _known_gear(Backpacking.PACK), "the backpacking quest and pack exist")
	check(quests.has(ThroughHike.QUEST), "the through-hike quest exists")
	for id in Rescues.REWARD:
		check(_known_item(id), "the rescue reward %s is an item" % id)
	for id: String in SignRaid.PACKERS:
		check(_known_person(id), "sign raid packer %s is a person" % id)


# --------------------------------------------------------------- festivals

func _check_festivals() -> void:
	var problems: Array[String] = []
	for festival: Dictionary in Festivals.FESTIVALS + Festivals.CAMP_FESTIVALS:
		var who: String = festival.id
		if not _known_person(festival.host):
			problems.append("%s host %s" % [who, festival.host])
		for id in festival.get("reward", {}):
			if not _known_thing(id):
				problems.append("%s reward %s" % [who, id])
		if festival.has("quest") and not quests.has(festival.quest):
			problems.append("%s quest %s" % [who, festival.quest])
		if festival.has("ready_item") and not _known_item(festival.ready_item):
			problems.append("%s ready item %s" % [who, festival.ready_item])
		if festival.has("camp") and not HighSierraCamps.has_camp(festival.camp):
			problems.append("%s camp %s" % [who, festival.camp])
		if festival.has("region") and not regions.has(festival.region):
			problems.append("%s region %s" % [who, festival.region])
	ok(problems, "festivals point at real hosts, quests, items, camps")


# ------------------------------------------------------------------- shops

func _check_shops() -> void:
	for key: String in shops:
		var shop: ShopData = shops[key]
		var problems: Array[String] = []
		for offer: ShopOffer in shop.offers:
			var known := _known_gear(offer.id) if offer.kind == "gear" else _known_item(offer.id)
			if not known:
				problems.append("%s %s" % [offer.kind, offer.id])
			for id in offer.trade:
				if not _known_item(id):
					problems.append("%s trade %s" % [offer.id, id])
			for id in offer.requires:
				if not _known_thing(id):
					problems.append("%s requires %s" % [offer.id, id])
			if offer.requires_quest != "" and not quests.has(offer.requires_quest):
				problems.append("%s needs quest %s" % [offer.id, offer.requires_quest])
		for id in shop.buys_gear:
			if not _known_gear(id):
				problems.append("buys gear " + id)
		for id in shop.pays_with:
			if not _known_item(id):
				problems.append("pays with " + id)
		for id in shop.wants:
			if not _known_thing(id):
				problems.append("wants " + id)
		ok(problems, "shop %s: everything it sells, buys and asks for exists" % key)
	var listed := {}
	for path: String in TradeValues.SHOPS:
		listed[path] = true
		check(ResourceLoader.exists(path), "TradeValues lists shop %s" % path.get_file())


# --------------------------------------------------------------- recipes

func _check_recipes_and_food() -> void:
	for recipe: RecipeData in Recipes.RECIPES:
		var problems: Array[String] = []
		for id in recipe.inputs:
			if not _known_item(id) and not Cooking.INGREDIENTS.has(id):
				problems.append("input " + id)
		if not _known_item(recipe.output_id):
			problems.append("output " + recipe.output_id)
		ok(problems, "recipe %s: inputs and output exist" % recipe.id)
	var problems: Array[String] = []
	for fish: Dictionary in Fishing.FISH:
		if fish.keep != "" and not _known_item(fish.keep):
			problems.append("kept fish " + str(fish.keep))
	ok(problems, "the fish you can keep are items")
	problems.clear()
	for id: String in TradeValues.SET_VALUES:
		if not _known_thing(id):
			problems.append("trade value for " + id)
	ok(problems, "TradeValues.SET_VALUES names real items")


# --------------------------------------------------------------- park data

func _check_park_data() -> void:
	var problems: Array[String] = []
	var walks := _json("res://data/park/walks.json")
	for link_kind: String in ["links", "timed"]:
		for a: String in walks[link_kind]:
			if not regions.has(a):
				problems.append("%s: region %s" % [link_kind, a])
			for b: String in walks[link_kind][a]:
				if not regions.has(b):
					problems.append("%s: %s to %s" % [link_kind, a, b])
	for kind: String in ["routes", "spots"]:
		for a: String in walks[kind]:
			if not regions.has(a):
				problems.append("%s: region %s" % [kind, a])
	ok(problems, "walks.json names real regions")
	problems.clear()
	for entry: Dictionary in _json("res://data/park/trailheads.json").points:
		if not regions.has(entry.region):
			problems.append("trailhead %s region %s" % [entry.id, entry.region])
	for entry: Dictionary in _json("res://data/park/vistas.json").vistas:
		if not regions.has(entry.region):
			problems.append("vista %s region %s" % [entry.id, entry.region])
	for entry: Dictionary in _json("res://data/park/rock_notes.json").notes:
		if not regions.has(entry.region):
			problems.append("rock note %s region %s" % [entry.id, entry.region])
	for entry: Dictionary in _json("res://data/park/places.json").places:
		if not regions.has(entry.region):
			problems.append("place %s region %s" % [entry.key, entry.region])
	for entry: Dictionary in _json("res://data/park/landmarks.json").landmarks:
		for region in entry.get("visit", []):
			if not regions.has(region):
				problems.append("landmark %s region %s" % [entry.id, region])
	var challenges := _json("res://data/park/challenges.json")
	for kind: String in ["registers", "sketches"]:
		for entry: Dictionary in challenges[kind]:
			if not regions.has(entry.region):
				problems.append("%s %s region %s" % [kind, entry.id, entry.region])
	ok(problems, "trailheads, vistas, rock notes, places, landmarks and challenges name real regions")
	problems.clear()
	var roads := _json("res://data/park/roads.json")
	for road: Dictionary in roads.roads:
		for side: String in ["a", "b"]:
			var node: String = road[side]
			var spawn: String = road.get("spawn_" + side, "")
			if not roads.nodes.has(node) and not regions.has(node):
				problems.append("road %s-%s: %s is neither a junction nor a region" % [road.a, road.b, node])
			elif spawn != "" and not _scene_has_node(node, spawn):
				problems.append("road %s-%s: %s has no spawn %s" % [road.a, road.b, node, spawn])
	for route: Dictionary in _json("res://data/park/routes.json").routes:
		for side: String in ["a", "b"]:
			if Park.get_hub(route[side]) == null:
				problems.append("hub route %s: hub %s" % [route.id, route[side]])
		for closure in route.get("closures", []):
			if not Park.SEASONAL.has(closure):
				problems.append("hub route %s: closure %s" % [route.id, closure])
	for entry: Dictionary in _json("res://data/park/trailheads.json").points:
		if entry.get("spawn", "") != "" and not _scene_has_node(entry.region, entry.spawn):
			problems.append("trailhead %s: %s has no spawn %s" % [entry.id, entry.region, entry.spawn])
	for region_id: String in walks.spots:
		for key: String in walks.spots[region_id]:
			var who: String = key.get_slice("@", 1) if "@" in key else ""
			if who != "" and not characters.has(who):
				problems.append("walks spot %s/%s: nobody called %s" % [region_id, key, who])
	ok(problems, "roads, hub routes, trailheads and walk spots point at real places and people")
	problems.clear()
	var finds := {}
	for entry: Dictionary in _json("res://data/park/finds.json").finds:
		if finds.has(entry.id):
			problems.append("find id twice " + entry.id)
		finds[entry.id] = true
		if not regions.has(entry.region):
			problems.append("find %s region %s" % [entry.id, entry.region])
		for id in entry.get("reward", {}):
			if not _known_thing(id):
				problems.append("find %s reward %s" % [entry.id, id])
	ok(problems, "every find sits in a real region and pays out real things")
	problems.clear()
	for region_id: String in regions:
		var region: Dictionary = regions[region_id]
		for exit: String in region.get("exits", []):
			if not regions.has(exit):
				problems.append("%s exit to %s" % [region_id, exit])
		if region.has("hub") and Park.get_hub(region.hub) == null:
			problems.append("%s hub %s" % [region_id, region.hub])
		if not FileAccess.file_exists("res://scenes/regions/%s.tscn" % region_id) \
				and not FileAccess.file_exists("res://scenes/regions/generated/%s.tscn" % region_id):
			problems.append("%s has no scene" % region_id)
	ok(problems, "every region's exits, hub and scene exist")


## Does the region's scene have a node by that name (a spawn point)?
func _scene_has_node(region_id: String, node_name: String) -> bool:
	for path: String in ["res://scenes/regions/%s.tscn" % region_id, "res://scenes/regions/generated/%s.tscn" % region_id]:
		if FileAccess.file_exists(path):
			return FileAccess.get_file_as_string(path).contains("name=\"%s\"" % node_name)
	return false


func _check_trail_tales() -> void:
	var problems: Array[String] = []
	var tales := _json("res://data/park/trail_tales.json")
	var sources := {}
	for tale: Dictionary in tales.tales:
		if not characters.has(tale.look):
			problems.append("tale %s look %s" % [tale.id, tale.look])
		if tale.get("keepsake", "") != "" and not _known_thing(tale.keepsake):
			problems.append("tale %s keepsake %s" % [tale.id, tale.keepsake])
		for chapter: Dictionary in tale.chapters:
			if not regions.has(chapter.region):
				problems.append("tale %s region %s" % [tale.id, chapter.region])
	for meeting: Dictionary in tales.meetings:
		if not characters.has(meeting.look):
			problems.append("meeting %s look %s" % [meeting.id, meeting.look])
	var finds := {}
	for entry: Dictionary in _json("res://data/park/finds.json").finds:
		finds[entry.id] = true
	for id: String in tales.find_tips:
		if not id.begins_with("_") and not finds.has(id):
			problems.append("find tip for missing find " + id)
	var rocks := {}
	for entry: Dictionary in _json("res://data/park/rock_notes.json").notes:
		rocks[entry.id] = true
	for id: String in tales.rock_tips:
		if not id.begins_with("_") and not rocks.has(id):
			problems.append("rock tip for missing note " + id)
	ok(problems, "trail tales, meetings and tips point at real people, items, regions and finds")


func _check_characters() -> void:
	var problems: Array[String] = []
	for id: String in characters:
		var character: CharacterData = characters[id]
		if character.rare_after_quest != "" and not quests.has(character.rare_after_quest):
			problems.append("%s rare_after_quest %s" % [id, character.rare_after_quest])
		if character.early_until != "" and not quests.has(character.early_until):
			problems.append("%s early_until %s" % [id, character.early_until])
	ok(problems, "characters' quest gates exist")


# ---------------------------------------------------------------- scenes

## IDs set on nodes in the scenes: story overlays and the region scenes.
func _check_scene_references() -> void:
	var step_rx := RegEx.create_from_string("^(only_on_step|away_on_step|while_quest|needs_quest|item_id|closure|hub_id|needs_hub|travel_to|drive_to|camp_id|stop_region|target_region|station) = \"([^\"]*)\"")
	var problems: Array[String] = []
	var scanned := 0
	for path in _scene_files("res://scenes/"):
		scanned += 1
		var short := path.trim_prefix("res://scenes/")
		var line_no := 0
		for line in FileAccess.get_file_as_string(path).split("\n"):
			line_no += 1
			var m := step_rx.search(line)
			if m == null:
				continue
			var key := m.get_string(1)
			var value := m.get_string(2)
			if value == "":
				continue
			var bad := ""
			match key:
				"only_on_step", "away_on_step":
					for entry in value.split(",", false):
						entry = entry.strip_edges()
						var quest_id := entry.get_slice(":", 0)
						var index := int(entry.get_slice(":", 1)) if ":" in entry else 0
						if not quests.has(quest_id):
							bad = "quest " + quest_id
							break
						elif index >= (quests[quest_id] as QuestData).steps.size():
							bad = "step %d of %s" % [index, quest_id]
							break
				"while_quest", "needs_quest":
					if not quests.has(value):
						bad = "quest " + value
				"item_id":
					if not _known_item(value):
						bad = "item " + value
				"closure":
					if not Park.SEASONAL.has(value):
						bad = "closure " + value
				"hub_id", "needs_hub", "travel_to", "drive_to":
					if Park.get_hub(value) == null:
						bad = "hub " + value
				"camp_id":
					if not HighSierraCamps.has_camp(value):
						bad = "camp " + value
				"stop_region", "target_region":
					if not regions.has(value):
						bad = "region " + value
				"station":
					if not ["campfire", "mortar", "leaching", "stove"].has(value):
						bad = "station " + value
			if bad != "":
				problems.append("%s:%d %s %s" % [short, line_no, key, bad])
	check(scanned > 100, "scanned %d scenes" % scanned)
	ok(problems, "scene nodes point at real quests, items, hubs, camps, regions and closures")


func _scene_files(dir: String) -> Array[String]:
	var out: Array[String] = []
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_scene_files(dir + sub + "/"))
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".tscn"):
			out.append(dir + file)
	return out


# ----------------------------------------------------------- script literals

## Literal IDs in code ("QuestLog.is_completed("typo")") that no data defines.
func _check_script_literals() -> void:
	var rules := [
		["quest", "QuestLog\\.(?:is_completed|get_quest)\\(\\s*\"([^\"]+)\"", func(id: String) -> bool: return quests.has(id)],
		["person", "QuestLog\\.get_character\\(\\s*\"([^\"]+)\"", func(id: String) -> bool: return _known_person(id)],
		["route", "QuestLog\\.has_climbed\\(\\s*\"([^\"]+)\"", func(id: String) -> bool: return routes.has(id)],
		["item", "Inventory\\.(?:count|add|remove)\\(\\s*\"([^\"]+)\"", _known_item],
		["item", "ItemDB\\.get_item\\(\\s*\"([^\"]+)\"", _known_item],
		["gear", "Gear\\.(?:count|have|add|remove|get_gear|pack|unpack)\\(\\s*\"([^\"]+)\"", _known_gear],
		["recipe", "Recipes\\.get_recipe\\(\\s*\"([^\"]+)\"", func(id: String) -> bool: return Recipes.get_recipe(id) != null],
	]
	# Tests that try an unknown ID on purpose.
	var on_purpose := {"tests/fishing_test.gd": ["rainbow_trout"], "tests/valley_life_test.gd": ["rainbow_trout"],
		"tests/cooking_test.gd": ["meal.bad"], "tests/guardian_rounds_test.gd": ["rounds_page_"],
		"tests/data_refs_test.gd": ["typo"], "tests/inventory_food_test.gd": ["not_a_thing"]}
	var problems: Array[String] = []
	for path in _gd_files("res://"):
		var text := FileAccess.get_file_as_string(path)
		var short := path.trim_prefix("res://")
		for rule: Array in rules:
			var rx := RegEx.create_from_string(rule[1])
			for m in rx.search_all(text):
				var id := m.get_string(1)
				if not (rule[2] as Callable).call(id) and not on_purpose.get(short, []).has(id):
					problems.append("%s: %s %s" % [short, rule[0], id])
	ok(problems, "IDs written in scripts exist")


# ------------------------------------------------------------------ helpers

func _json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _tres_in(dir: String) -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".tres"):
			out.append(dir + file)
	return out


func _load_dir(dir: String) -> Array:
	var out := []
	for path in _tres_in(dir):
		out.append(load(path))
	return out


func _gd_files(dir: String) -> Array[String]:
	var out: Array[String] = []
	for sub in DirAccess.get_directories_at(dir):
		if sub.begins_with(".") or sub in ["assets", "docs"]:
			continue
		out.append_array(_gd_files(dir + sub + "/"))
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			out.append(dir + file)
	return out


## All script and scene text, so an ability name can be found where the world
## hands it over.
func _all_script_text() -> String:
	var text := ""
	for path in _gd_files("res://"):
		if not path.begins_with("res://tests/") and not path.begins_with("res://tools/"):
			text += FileAccess.get_file_as_string(path)
	return text
