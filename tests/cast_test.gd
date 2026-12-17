extends Node
## Checks the cast and the storyline: every person has art and sources,
## every quest points at people, items, gear, and routes that exist, the gear
## curve lets every climb happen in order, and everyone placed in a story
## overlay stands on open ground.
## Run: godot --headless --path . res://tests/cast_test.tscn
## Exit code is the number of failed checks.

const CONTENT_DIR := "res://scenes/story/content/"
const ROUTE_DIR := "res://data/routes/"
const VISITOR_DIR := "res://data/characters/visitors/"
## The Valley's ladder in order, from Clark's errand to the Nose and the ending.
const MAIN_ORDER := ["clark_register", "shop_guidebook", "shop_outfit", "partner_apron", "clark_cave", "leonard_belay", "eichorn_apron",
	"eichorn_spires", "salathe_steel", "robbins_clean", "johnson_astroman", "robbins_roof", "harding_summit", "clark_last_page"]
## The high country's side of the main line: Muir takes anyone who has been up
## the Spire, so the first summer is his, and the Nose (which waits on the
## fall's acorns) is the last tick before the last page.
const HIGH_ORDER := ["eichorn_spires", "muir_cathedral", "muir_glacier"]
const NATIVE_IDS := ["tenaya", "maggie_howard", "lucy_telles", "maria_lebrado", "carrie_bethel"]

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	# These checks are about the gated progression, not the open world.
	Park.open_world = false
	_check_characters()
	_check_visitors()
	_check_quest_references()
	_check_gear_curve()
	_check_placements()
	_check_main_line()
	_play_first_chapter()
	_play_the_nose()
	_check_hand_offs()
	_check_side_stories()
	_play_side_stories()
	_play_last_page()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _check_characters() -> void:
	var missing_art: Array[String] = []
	var missing_sources: Array[String] = []
	for character: CharacterData in QuestLog.CHARACTERS:
		var sheet := character.sprite_sheet
		if not _full_sheet(sheet):
			missing_art.append(character.id)
		if character.sources.strip_edges() == "":
			missing_sources.append(character.id)
		check(not character.visitor, "%s is a historical person, not a visitor" % character.id)
	for character: CharacterData in QuestLog.STAFF:
		var sheet := character.sprite_sheet
		check(character.staff and not character.visitor and _full_sheet(sheet),
			"%s is invented Mountain Shop staff, with art" % character.id)
		check(not QuestLog.CHARACTERS.has(character), "%s isn't in the Register's cast" % character.id)
	check(missing_art.is_empty(), "every character has a sprite sheet with every pose %s" % [missing_art])
	check(missing_sources.is_empty(), "every character lists sources %s" % [missing_sources])
	for id: String in NATIVE_IDS:
		var character := QuestLog.get_character(id)
		check(character != null and not character.needs_tribal_review, "%s has been through tribal review" % id)


## A sheet of 32x48 frames, four rows, with every pose (CharacterSheet).
static func _full_sheet(sheet: Texture2D) -> bool:
	return sheet != null and sheet.get_height() == CharacterSheet.FRAME.y * 4 and CharacterSheet.has_poses(sheet)


func _check_visitors() -> void:
	var visitors := _load_dir(VISITOR_DIR)
	check(visitors.size() >= 8, "there are visitors from several eras (%d)" % visitors.size())
	for visitor: CharacterData in visitors:
		check(visitor.visitor and visitor.idle_lines.size() >= 2 and visitor.sprite_sheet != null,
			"%s is a visitor with art and things to say" % visitor.id)
		check(QuestLog.get_character(visitor.id) == null, "%s isn't in the Register's cast" % visitor.id)
	for quest: QuestData in QuestLog.QUESTS:
		check(not quest.giver.begins_with("visitor_"), "%s isn't given by a visitor" % quest.id)


func _check_quest_references() -> void:
	var routes := {}
	for route: RouteData in _load_dir(ROUTE_DIR):
		routes[route.id] = route
	var obtainable := _obtainable_items()
	var ids := {}
	for quest: QuestData in QuestLog.QUESTS:
		check(not ids.has(quest.id), "quest id %s is unique" % quest.id)
		ids[quest.id] = true
	for quest: QuestData in QuestLog.QUESTS:
		var problems: Array[String] = []
		if QuestLog.get_character(quest.giver) == null:
			problems.append("giver " + quest.giver)
		for req in quest.requires:
			if not ids.has(req):
				problems.append("requires " + req)
		for s: Dictionary in quest.steps:
			match s.type:
				"talk":
					if QuestLog.get_character(s.target) == null and not _shop_targets().has(s.target) \
							and not QuestLog.ONE_OFF.any(func(c: CharacterData) -> bool: return c.id == s.target):
						problems.append("talk " + s.target)
				"have":
					if ItemDB.get_item(s.item) == null or not obtainable.has(s.item):
						problems.append("item " + s.item)
				"climbed":
					if not routes.has(s.route):
						problems.append("route " + s.route)
				"made":
					if Recipes.get_recipe(s.recipe) == null:
						problems.append("recipe " + s.recipe)
			for key in ["objective", "reminder"]:
				if str(s.get(key, "")) == "":
					problems.append("%s step has no %s" % [s.type, key])
		for id in quest.reward_gear:
			if Gear.get_gear(id) == null:
				problems.append("gear " + id)
		for id in quest.reward_items:
			if ItemDB.get_item(id) == null:
				problems.append("reward item " + id)
		for id in quest.reward_recipes:
			if Recipes.get_recipe(id) == null:
				problems.append("recipe " + id)
		for ability in quest.reward_unlocks:
			if ability.begins_with("hub:") and Park.get_hub(ability.trim_prefix("hub:")) == null:
				problems.append(ability)
		check(problems.is_empty(), "%s: everything it refers to exists %s" % [quest.id, problems])


## Items the player can actually get: forage, cooking, quest rewards, and
## one-off pickups in the story overlays.
func _obtainable_items() -> Dictionary:
	var result := {}
	for item in ItemDB.forage_items():
		result[item.id] = true
	for recipe: RecipeData in Recipes.RECIPES:
		result[recipe.output_id] = true
	for quest: QuestData in QuestLog.QUESTS:
		for id in quest.reward_items:
			result[id] = true
		# handed over when it starts, or by someone along the way
		for id in quest.start_items:
			result[id] = true
		for s: Dictionary in quest.steps:
			for id in s.get("items", {}):
				result[id] = true
	# things the shops and stores sell (Cobble's whiskey, the King Cobra)
	for path: String in TradeValues.SHOPS:
		for offer: ShopOffer in (load(path) as ShopData).offers:
			if offer.kind == "item":
				result[offer.id] = true
	# fish you keep, caught on a fly rod
	for fish: Dictionary in Fishing.FISH:
		if fish.keep != "":
			result[fish.keep] = true
	for overlay in _overlays():
		for pickup in overlay.find_children("*", "StoryPickup", true, false):
			result[pickup.item_id] = true
		# the Bracebridge costume trunk's gown (FestivalStash)
		for stash in overlay.find_children("*", "FestivalStash", true, false):
			if stash.kind == "trunk":
				result[FestivalStash.GOWN] = true
		overlay.free()
	return result


## Walks the quests in order, the way a player could, and checks that each
## climb's gear is in hand by the time a quest asks for it. Side quests count
## as soon as their own requirements are met.
func _check_gear_curve() -> void:
	var routes := {}
	for route: RouteData in _load_dir(ROUTE_DIR):
		routes[route.id] = route
	var done := {}
	var gear := Gear.STARTING_GEAR.duplicate()
	var progressed := true
	while progressed:
		progressed = false
		for quest: QuestData in QuestLog.QUESTS:
			if done.has(quest.id) or not Array(quest.requires).all(func(r): return done.has(r)):
				continue
			var climbs_ok := true
			var gifts := {}
			var have := gear.duplicate()
			for s: Dictionary in quest.steps:
				# Gear a step hands over counts for the steps after it.
				for id in s.get("gear", {}):
					have[id] = have.get(id, 0) + int(s.gear[id])
				if s.type == "climbed" and not _has_gear(have, routes[s.route].required_gear):
					climbs_ok = false
			if not climbs_ok:
				continue
			for s: Dictionary in quest.steps:
				for id in s.get("gear", {}):
					gear[id] = gear.get(id, 0) + int(s.gear[id])
			done[quest.id] = true
			for id in quest.reward_gear:
				gear[id] = gear.get(id, 0) + int(quest.reward_gear[id])
			progressed = true
	var stuck := QuestLog.QUESTS.filter(func(q: QuestData) -> bool: return not done.has(q.id)).map(func(q): return q.id)
	check(stuck.is_empty(), "every quest can be finished in some order %s" % [stuck])
	for id in routes:
		check(_has_gear(gear, routes[id].required_gear), "the story hands out enough gear for %s" % id)
	check(done.has("clark_last_page"), "the story reaches The Last Page")


func _has_gear(have: Dictionary, need: Dictionary) -> bool:
	for id in need:
		if have.get(id, 0) < int(need[id]):
			return false
	return true


## Every person and climb in an overlay is placed on open ground, and every
## quest giver and talk target is placed somewhere.
func _check_placements() -> void:
	var placed := {}
	for file in DirAccess.get_files_at(CONTENT_DIR):
		if not file.ends_with(".tscn"):
			continue
		var region_id := file.get_basename()
		var hub := Park.get_hub(region_id)
		var path := hub.scene_path() if hub else "res://scenes/regions/%s.tscn" % region_id
		check(ResourceLoader.exists(path), "%s's overlay has a region" % region_id)
		if not ResourceLoader.exists(path):
			continue
		var region: Region = (load(path) as PackedScene).instantiate()
		add_child(region)
		StoryContent.attach(region)
		# Generated hubs keep collision in Map/Blocker, hand-made hubs in Blocker.
		# The homestead has neither (its tiles collide themselves).
		var blocker: TileMapLayer = region.get_node_or_null("Map/Blocker")
		if blocker == null:
			blocker = region.get_node_or_null("Blocker")
		var blocked: Array[String] = []
		for node in region.entities.get_children():
			if not (node is NPC or node is ClimbStart or node is StoryPickup or node is RegionDoor or node is WorkSpot):
				continue
			if node is NPC and node.character:
				placed[node.character.id] = true
			if node is NPC and node.spot != "" and region.get_spawn(node.spot) == null:
				blocked.append("%s (no spot %s)" % [node.name, node.spot])
			elif blocker and blocker.get_cell_source_id(blocker.local_to_map(blocker.to_local(node.global_position))) != -1:
				blocked.append(node.name)
		check(blocked.is_empty(), "%s: everyone stands on open ground %s" % [region_id, blocked])
		region.free()
	# people the Travelers walk (Dara Whitlow's night sky program) are about
	# the park as travelers, not from an overlay
	for id: String in Travelers.plans():
		var plan: Dictionary = Travelers.plans()[id]
		if plan.has("character"):
			placed[(load(plan.character) as CharacterData).id] = true
	var unplaced: Array[String] = []
	for quest: QuestData in QuestLog.QUESTS:
		# A shopkeeper's quests are given across the counter (ShopData.talk_target).
		if not placed.has(quest.giver) and not _shop_targets().has(quest.giver):
			unplaced.append(quest.giver)
		for s: Dictionary in quest.steps:
			if s.type == "talk" and not placed.has(s.target) and not _shop_targets().has(s.target):
				unplaced.append(s.target)
	check(unplaced.is_empty(), "every quest giver and talk target is placed in the park %s" % [unplaced])


## The main storyline: every route in the guidebook is reachable, and every
## main-line quest (but the ending) finishes on a climb.
func _check_main_line() -> void:
	var main: Array[QuestData] = QuestLog.QUESTS.filter(func(q: QuestData) -> bool: return q.main_line)
	check(main.size() >= 10, "the main line has its quests (%d)" % main.size())
	for quest in main:
		if StoryTree.is_trunk(quest.id) or quest.id in ["shop_guidebook", "shop_outfit"]:
			continue # the errands for the guidebook and the first kit, the last page, and the finale in the cave
		check(quest.steps.back().type == "climbed", "%s finishes on a tick in the guidebook" % quest.id)
	for route in Guidebook.routes():
		var side_climb := QuestLog.QUESTS.any(func(q: QuestData) -> bool:
			return not q.main_line and q.steps.any(func(st): return st.get("route") == route.id))
		check(Guidebook.main_quest_for(route.id) != null or side_climb, "%s is on the main line or a side story" % route.id)
		check(route.guide_chapter != "" and route.guide_tip != "", "%s has a guidebook chapter and tip" % route.id)
	var first := QuestLog.get_quest("clark_register")
	check(first.giver == "galen_clark" and first.steps[0].target == "mountain_shop",
		"the first quest sends you to the Mountain Shop")
	var book := QuestLog.get_quest("shop_guidebook")
	check(book.giver == "mountain_shop" and book.steps.any(func(st): return st.get("unlock") == "guidebook" and st.type == "pay"),
		"the guidebook is traded for at the Mountain Shop")
	# The chain runs in one line from the guidebook to the Nose, with the
	# high country branching off after the Spire; the last page waits on both.
	for order: Array in [MAIN_ORDER.slice(0, MAIN_ORDER.size() - 1), HIGH_ORDER]:
		for i in range(1, order.size()):
			var quest := QuestLog.get_quest(order[i])
			check(quest != null and quest.main_line and order[i - 1] in quest.requires, "%s follows %s" % [order[i], order[i - 1]])
	var last_page := QuestLog.get_quest("clark_last_page")
	check("harding_summit" in last_page.requires and "muir_glacier" in last_page.requires, "the last page waits on the Nose and on the ice")
	var all_quests := QuestLog.QUESTS.map(func(q: QuestData) -> String: return q.id)
	check(all_quests.find("muir_glacier") < all_quests.find("harding_summit"), "the journal leads you to the high country before the Nose")
	_check_grade_ladder()


## The main line climbs the Yosemite Decimal System one grade at a time,
## from 5.5 on Firefall Slab to 5.13 on the Nose, in the order of the Valley's
## climbing history (ClimbHistory). History puts one climb out of grade order:
## Nutcracker (1967), a 5.8 after the 5.10 on Sentinel, climbed a new way.
func _check_grade_ladder() -> void:
	var grades: Array[float] = []
	var routes: Array[String] = []
	for id in MAIN_ORDER:
		var quest := QuestLog.get_quest(id)
		for st: Dictionary in quest.steps:
			if st.type == "climbed":
				var route: RouteData = load(ROUTE_DIR + st.route + ".tres")
				if route.id == "the_nose" or grades.is_empty() or grades.back() < 13.0:
					grades.append(Guidebook.yds(route.grade))
					routes.append(route.id)
	check(routes.front() == "firefall_slab" and is_equal_approx(grades.front(), 5.0), "the ladder starts at 5.5 on Firefall Slab (%s)" % [grades])
	check(routes.back() == "the_nose" and floori(grades.back()) == 13, "the ladder tops out at 5.13 on the Nose")
	var whole := grades.map(func(g: float) -> int: return floori(g))
	var sorted: Array = whole.duplicate()
	sorted.sort()
	check(sorted == [5, 6, 7, 8, 9, 10, 11, 12, 13], "one main-line climb per grade from 5.5 to 5.13 %s" % [routes])
	var hardest := 0.0
	for i in grades.size():
		if routes[i] == "nutcracker":
			check(grades[i] < hardest, "Nutcracker is the one step down the scale, after Sentinel")
		else:
			check(grades[i] > hardest, "%s is harder than everything before it" % routes[i])
			hardest = grades[i]
	# The climbs come in history's order, an era at a time.
	var last_era := -1
	for route_id in routes:
		var era: Dictionary = ClimbHistory.era_of(route_id)
		if era.is_empty():
			check(route_id == ClimbHistory.SCHOOL_ROUTE, "%s belongs to an era of climbing history" % route_id)
			continue
		var at: int = ClimbHistory.ERAS.find(era)
		check(at >= last_era, "%s (%s) comes after the climbs before it in history" % [route_id, era.title])
		last_era = at
	check(Guidebook.yds("5.10b") > Guidebook.yds("5.9") and Guidebook.yds("5.13+") > Guidebook.yds("5.13a"), "decimal grades sort as numbers, not text")


func _shop_targets() -> Dictionary:
	var result := {}
	for shop: ShopData in _load_dir("res://data/shops/"):
		if shop.talk_target != "":
			result[shop.talk_target] = true
	return result


## The whole opening: Clark sends you to the Mountain Shop, the guidebook is
## the first thing in your pack, and only a tick finishes each quest after it.
func _play_first_chapter() -> void:
	QuestLog.start_new_game()
	Gear.start_new_game()
	check(not Guidebook.has_book(), "you start without a guidebook")
	var lines := QuestLog.talk_to("galen_clark")
	check(QuestLog.active.has("clark_register") and QuestLog.main_objective().objective.contains("Mountain Shop"), "Galen Clark sends you to the Mountain Shop")
	check(QuestLog.talk_to("dick_leonard").size() > 0 and not QuestLog.active.has("leonard_belay"), "no lessons before the guidebook")
	var firefall: RouteData = load("res://data/routes/firefall_slab.tres")
	lines = QuestLog.talk_to("mountain_shop", "Marty Kessler")
	check(QuestLog.is_completed("clark_register") and QuestLog.active.has("shop_guidebook"), "the clerk sets you an errand for the guidebook")
	check(lines[0].speaker == "Marty Kessler", "the clerk is the one speaking")
	check(not Guidebook.has_book(), "no guidebook yet: it's a trade")
	QuestLog.talk_to("jennie_curry")
	check(QuestLog.current_step(QuestLog.get_quest("shop_guidebook")).type == "return", "Jennie Curry hands over the box of guidebooks")
	QuestLog.talk_to("mountain_shop", "Marty Kessler")
	check(not Guidebook.has_book(), "no guidebook without food to trade")
	Inventory.add("wild_strawberry", 3)
	lines = QuestLog.talk_to("mountain_shop", "Marty Kessler")
	check(Guidebook.has_book() and QuestLog.is_completed("shop_guidebook"), "food buys the guidebook")
	check(Inventory.count("wild_strawberry") == 0, "the trade takes goods worth 20 to Marty (3 spring strawberries)")
	check("guidebook" in lines.filter(func(l): return l.text.begins_with("Received"))[0].text, "the pickup is announced")
	check(QuestLog.main_objective().objective.contains("Marty Kessler"), "the journal points you back to the clerk")
	QuestLog.talk_to("mountain_shop", "Marty Kessler")
	check(QuestLog.active.has("shop_outfit"), "the clerk offers to fit you out")
	check(QuestLog.talk_to("wren_alvarez").size() > 0 and not QuestLog.active.has("partner_apron"), "Wren isn't looking for you until you have a kit")
	Inventory.add("trail_mix", 3)
	QuestLog.talk_to("mountain_shop", "Marty Kessler")
	check(not QuestLog.is_completed("shop_outfit") and Gear.count("harness") == 0, "the kit waits on the rental shoes")
	Inventory.add("rental_shoes")
	lines = QuestLog.talk_to("mountain_shop", "Marty Kessler")
	check(QuestLog.is_completed("shop_outfit") and Inventory.count("rental_shoes") == 0, "returning the shoes and trading food finishes the fitting")
	check(Gear.has_all(firefall.required_gear), "the kit is exactly what Firefall Slab takes (%s)" % [Gear.missing(firefall.required_gear)])
	check(not Gear.has_all(load("res://data/routes/glacier_point_apron.tres").required_gear), "the shop kit doesn't open the cam routes")
	check(lines.any(func(l): return "Wren" in l.text), "the clerk points you to Wren")
	QuestLog.talk_to("wren_alvarez")
	check(QuestLog.active.has("partner_apron"), "Wren asks you to be their partner")
	QuestLog.talk_to("wren_alvarez")
	check(QuestLog.current_step(QuestLog.get_quest("partner_apron")).type == "climbed", "with food in your pack, only the climb is left")
	QuestLog.talk_to("wren_alvarez")
	check(not QuestLog.is_completed("partner_apron"), "talking isn't climbing")
	QuestLog.record_climb("firefall_slab")
	check(QuestLog.tick_report("firefall_slab").size() == 2, "the tick report says Wren is waiting")
	QuestLog.talk_to("wren_alvarez")
	check(QuestLog.is_completed("partner_apron") and QuestLog.has_climbed("firefall_slab"), "the tick finishes Wren's quest")
	# Clark's cave behind the Ahwahnee comes first (Something Behind the Ahwahnee).
	check(QuestLog.main_objective().objective.contains("Galen Clark"), "the journal points you to Galen Clark next")
	QuestLog.talk_to("galen_clark")
	QuestLog.mark_event(GuardianGap.SEEN)
	QuestLog.talk_to("galen_clark")
	QuestLog.mark_event(GuardianGap.TRIED)
	QuestLog.talk_to("galen_clark")
	check(QuestLog.is_completed(QuestLog.CAVE_QUEST), "you find the cave behind the Ahwahnee, and it won't let you in")
	check(QuestLog.main_objective().objective.contains("Dick Leonard"), "the journal points you to Dick Leonard next")
	QuestLog.talk_to("dick_leonard")
	Inventory.add("lamon_apple", 3)
	QuestLog.talk_to("dick_leonard")
	check(not QuestLog.is_completed("leonard_belay"), "food alone doesn't finish the quest")
	QuestLog.talk_to("dick_leonard")
	check(not QuestLog.is_completed("leonard_belay"), "you have to climb Swan Slab first")
	QuestLog.record_climb("swan_slab")
	QuestLog.talk_to("dick_leonard")
	check(QuestLog.is_completed("leonard_belay") and Gear.count("rope") == 1 and Gear.count("cam") == 2, "the tick finishes Leonard's quest and pays out the rack")
	check(Gear.has_all(load("res://data/routes/glacier_point_apron.tres").required_gear), "the shop's harness and Leonard's rope and cams open the Apron")
	QuestLog.talk_to("jules_eichorn")
	check(QuestLog.active.has("eichorn_apron"), "Jules Eichorn sets the Apron")
	check(Guidebook.entries().filter(func(e): return e.ticked).size() == 2, "two routes are ticked")
	# Side stories still work: Degnan's delivery round.
	QuestLog.talk_to("bridget_degnan")
	QuestLog.talk_to("dick_leonard")
	QuestLog.talk_to("jennie_curry")
	check(QuestLog.current_step(QuestLog.get_quest("degnan_bread")).get("type") == "return", "after both deliveries, Degnan's quest waits for you to come back")
	QuestLog.talk_to("bridget_degnan")
	check(QuestLog.is_completed("degnan_bread") and Inventory.count("sourdough_starter") == 1 and Inventory.count("degnan_loaf") >= 3,
		"coming back to Bridget pays out bread and her starter")
	QuestLog.talk_to("jennie_curry")
	QuestLog.talk_to("jennie_curry")
	check(QuestLog.is_completed("curry_starter") and Inventory.count("sourdough_starter") == 0 and Inventory.count("lamon_apple") >= 6,
		"Jennie Curry trades Lamon apples for the starter")


## Topping out on the Nose finishes Harding's quest. (The way to Tuolumne
## comes earlier, with the Spire.)
func _play_the_nose() -> void:
	QuestLog.start_new_game()
	Inventory.items.clear()
	Gear.start_new_game()
	Gear.add("rope")
	Gear.add("harness")
	Gear.add("chalk_bag")
	Gear.add("belay_device")
	Gear.add("cam", 8)
	Gear.add("quickdraw", 6)
	QuestLog.completed.append_array(MAIN_ORDER.slice(0, MAIN_ORDER.find("johnson_astroman")))
	QuestLog.completed.append("tabuce_chuckah")
	var nose: RouteData = load("res://data/routes/the_nose.tres")
	check(Array(QuestLog.get_quest("eichorn_spires").reward_unlocks).has("hub:tuolumne_meadows"), "the Spire opens the way to Tuolumne, for the first summer")
	# 5.11: Beverly Johnson and Astroman.
	check(QuestLog.talk_to("warren_harding").size() > 0 and not QuestLog.active.has("harding_summit"), "Harding won't take you up the Nose before 5.12")
	QuestLog.talk_to("beverly_johnson")
	check(QuestLog.active.has("johnson_astroman"), "Beverly Johnson sets Astroman, 5.11")
	Inventory.add("degnan_loaf", 2)
	QuestLog.talk_to("beverly_johnson")
	QuestLog.record_climb("astroman")
	QuestLog.talk_to("beverly_johnson")
	check(QuestLog.is_completed("johnson_astroman") and Gear.count("ascenders") == 2 and Gear.count("portaledge") == 1,
		"Astroman earns Beverly Johnson's wall kit")
	# 5.12: Beverly Johnson again, and Separate Reality (1978).
	QuestLog.talk_to("beverly_johnson")
	check(QuestLog.active.has("robbins_roof"), "Beverly Johnson sets Separate Reality, 5.12")
	QuestLog.record_climb("separate_reality")
	QuestLog.talk_to("beverly_johnson")
	check(QuestLog.is_completed("robbins_roof") and Gear.count("cam") == 10, "the roof crack earns the last two cams")
	# 5.13: the Nose.
	QuestLog.talk_to("warren_harding")
	check(QuestLog.active.has("harding_summit"), "Harding starts The Nose")
	check(not Gear.has_all(nose.required_gear), "the Nose needs the big-wall kit")
	Recipes.times_made["acorn_cake"] = 4
	QuestLog.talk_to("warren_harding")
	check(Gear.count("aiders") == 2, "four batches of acorn cakes earn the aiders")
	Inventory.add("acorn_cake", 4)
	Granary.acorns = 30
	QuestLog.talk_to("warren_harding")
	check(Gear.count("haul_bag") == 1, "enough food earns the haul bag")
	check(Gear.has_all(nose.required_gear), "the rack is complete for the Nose")
	check(not QuestLog.is_completed("harding_summit") and QuestLog.current_step(QuestLog.get_quest("harding_summit")).type == "climbed",
		"only the climb is left")
	QuestLog.talk_to("warren_harding")
	QuestLog.record_climb("the_nose")
	check("hardest grade yet" in QuestLog.tick_report("the_nose")[0].text, "the tick report calls the Nose your hardest grade")
	var lines := QuestLog.talk_to("warren_harding")
	check(QuestLog.is_completed("harding_summit") and lines.size() > 0, "climbing the Nose finishes Harding's quest")
	check(Guidebook.hardest_tick().id == "the_nose", "the Nose is the hardest tick")


## Every main-line quest tells you who to see next, so the story never
## stalls with nobody to talk to.
func _check_hand_offs() -> void:
	for order: Array in [MAIN_ORDER, HIGH_ORDER]:
		for i in range(order.size() - 1):
			var quest := QuestLog.get_quest(order[i])
			var next := QuestLog.get_quest(order[i + 1])
			if quest.giver == next.giver or quest.steps.back().get("target") == next.giver:
				continue # the same person, or the last step already takes you there
			var surname: String = QuestLog.get_character(next.giver).display_name.split(" ")[-1]
			check(surname in " ".join(quest.outro), "%s's ending points you to %s" % [quest.id, surname])
	check("Muir" in " ".join(QuestLog.get_quest("robbins_roof").outro), "the roof's ending says the summer is for the high country")
	check("Clark" in " ".join(QuestLog.get_quest("muir_glacier").outro), "Muir sends you back down to Clark")


## Side stories come in every chapter, not just the first.
func _check_side_stories() -> void:
	var side: Array = QuestLog.QUESTS.filter(func(q: QuestData) -> bool: return not q.main_line)
	check(side.size() >= 18, "there are plenty of side stories (%d)" % side.size())
	# The main-line quest each chapter opens with: side stories that unlock there.
	for gate in ["clark_register", "leonard_belay", "eichorn_apron", "robbins_clean", "harding_summit"]:
		var opened := side.filter(func(q: QuestData) -> bool: return gate in q.requires)
		check(opened.size() >= 2, "at least two side stories open after %s (%d)" % [gate, opened.size()])
	for quest: QuestData in side:
		var gives := not (quest.reward_gear.is_empty() and quest.reward_items.is_empty() and quest.reward_recipes.is_empty() and quest.reward_unlocks.is_empty())
		# some give a thing for your camp instead (Camp.PIECES)
		gives = gives or Camp.reward_line(quest.id) != ""
		check(gives or quest.giver in ["tenaya", "maria_lebrado"], "%s gives something back" % quest.id)


## Wren's promise of the rest of the Apron, and Anderson's eyebolt going to
## Robbins and Harding.
func _play_side_stories() -> void:
	QuestLog.start_new_game()
	Inventory.items.clear()
	QuestLog.completed.append_array(["clark_register", "shop_guidebook", "shop_outfit", "partner_apron", "leonard_belay"])
	QuestLog.talk_to("wren_alvarez")
	check(QuestLog.active.has("wren_apron"), "Wren asks you back for the rest of the Apron")
	QuestLog.talk_to("jules_eichorn")
	Inventory.add("lamon_apple", 3)
	QuestLog.talk_to("wren_alvarez")
	QuestLog.record_climb("glacier_point_apron")
	check(QuestLog.tick_report("glacier_point_apron").size() == 3, "one Apron tick finishes both Eichorn's and Wren's quests")
	QuestLog.talk_to("wren_alvarez")
	check(QuestLog.is_completed("wren_apron") and Camp.has("hammock"), "Wren hangs a hammock at your camp")

	QuestLog.completed.append_array(["eichorn_apron", "robbins_clean"])
	Inventory.items.clear()
	check(QuestLog.available_from("royal_robbins") == null, "Robbins has nothing to say about iron until you have some")
	QuestLog.completed.append("anderson_half_dome")
	Inventory.add("anderson_eyebolt")
	QuestLog.talk_to("royal_robbins")
	QuestLog.talk_to("royal_robbins")
	check(QuestLog.current_step(QuestLog.get_quest("robbins_eyebolt")).get("target") == "warren_harding", "Robbins sends you to Harding about bolts")
	QuestLog.talk_to("warren_harding")
	QuestLog.talk_to("royal_robbins")
	check(QuestLog.is_completed("robbins_eyebolt") and Inventory.count("anderson_eyebolt") == 1, "both views are heard, and you keep the eyebolt")

	# The journal names the side story that's holding up the main line.
	QuestLog.start_new_game()
	QuestLog.completed.append_array(MAIN_ORDER.slice(0, MAIN_ORDER.find("harding_summit")))
	QuestLog.completed.append_array(HIGH_ORDER)
	var hint: String = QuestLog.main_objective().objective
	check("Tabuce" in hint and not "last page" in hint, "before the Nose, the journal sends you to Tabuce (%s)" % hint)


## Clark's last page: the player writes their own entry, and it's saved.
func _play_last_page() -> void:
	QuestLog.start_new_game()
	QuestLog.completed.append_array(MAIN_ORDER.slice(0, MAIN_ORDER.find("clark_last_page")))
	QuestLog.completed.append_array(HIGH_ORDER)
	QuestLog.completed.append_array(["lebrado_villages", "lucy_basket"])
	QuestLog.completed.append("clark_big_trees") # his side story would have come up long before the end
	check(QuestLog.main_objective().objective.contains("Galen Clark"), "the journal sends you back to Clark at the end")
	QuestLog.talk_to("galen_clark")
	QuestLog.talk_to("maggie_howard")
	QuestLog.talk_to("maria_lebrado")
	check(not QuestLog.final_entry_pending(), "no last page until Clark has the book back")
	QuestLog.talk_to("galen_clark")
	check(QuestLog.is_completed("clark_last_page") and QuestLog.final_entry_pending(), "The Last Page leaves you the last page to write")
	var lines := QuestLog.write_final_entry(1)
	check(QuestLog.final_entry == 1 and not QuestLog.final_entry_pending() and lines.size() >= 5 + QuestLog.EPILOGUE.size(), "you write your entry, and the season turns")
	check(lines.any(func(l: Dictionary) -> bool: return l.text.begins_with("Clark turns back through the book")), "Clark leafs back through the Register")
	var after_epilogue := lines.map(func(l: Dictionary) -> String: return l.text).find(QuestLog.AFTER_EPILOGUE)
	check(after_epilogue >= 0 and lines.slice(after_epilogue + 1).all(func(l: Dictionary) -> bool: return l.text.begins_with("Still waiting: ")),
		"the Register is finished, and the lost Guardian is still to find, with what the cave waits on (%s)" % lines.back().text)
	check(QuestLog.write_final_entry(0).is_empty() and QuestLog.final_entry == 1, "the last page is written once")
	# The Guardian's Rounds still wait for summer, and Clark says so before
	# anything about the book (a quest you can still do comes first).
	var rounds := QuestLog.waiting_for_season("galen_clark")
	var waiting := QuestLog.talk_to("galen_clark")
	check(rounds != null and waiting.size() >= 1 and waiting[0].text == rounds.out_of_season[0],
		"after the last page, Clark still says when the Rounds can start")
	# with nothing left waiting on him, he talks about the book
	QuestLog.completed.append(rounds.id)
	var after := QuestLog.talk_to("galen_clark")
	check(after.size() == 2 and after[0].text == QuestLog.AFTER_LAST_PAGE[0], "Clark talks about the finished book")
	QuestLog.completed.erase(rounds.id)
	QuestLog.completed.append("tenaya_ahwahnee") # skipped by this shortcut through the story
	var pages := RegisterPages.written()
	check(pages.size() > 10 and pages[0].by == "Tenaya", "the Register is full, Tenaya's page at the front")
	check(pages.any(func(p: Dictionary) -> bool: return p.by == "Galen Clark" and p.notes.size() == 2 and not p.notes[1].begins_with("Register note")),
		"Clark's own page carries his corrections, and no source note")
	check(pages.all(func(p: Dictionary) -> bool: return p.history != "" or p.by in ["Maria Lebrado (Totuya)", "Tabuce (Maggie Howard)"]),
		"every page has a source note (the second blank page shares the first's)")
	var saved := QuestLog.save_data()
	QuestLog.start_new_game()
	QuestLog.load_data(saved)
	check(QuestLog.final_entry == 1, "the last page is saved")


func _overlays() -> Array[Node]:
	var result: Array[Node] = []
	for file in DirAccess.get_files_at(CONTENT_DIR):
		if file.ends_with(".tscn"):
			result.append(load(CONTENT_DIR + file).instantiate())
	return result


func _load_dir(dir: String) -> Array:
	var result := []
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".tres"):
			result.append(load(dir + file))
	return result
