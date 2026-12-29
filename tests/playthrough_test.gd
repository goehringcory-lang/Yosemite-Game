extends Node
## Plays the whole game's quest list from a new game, the way a player would
## meet it: walks the seasons, talks to everyone, and does whatever each
## quest's current step asks (carrying the items, pressing the plants,
## climbing the route with the gear the quests and shops have given by then).
## Every quest has to finish, in an order the requirements allow, and the
## save has to round-trip at every quest's end.
## Run: godot --headless --path . res://tests/playthrough_test.tscn
## Exit code is the number of failed checks.

const SHOP_DIR := "res://data/shops/"
## Abilities a quest step waits on that something in the world hands over
## (not another quest), with what does it, so the bot can stand in for it.
const WORLD_ABILITIES := {
	"guardian_found": "the mirror in the Guardian's cave",
	"talus_gap_seen": "finding the stacked-shut cave behind the Ahwahnee (GuardianGap)",
	"talus_gap_tried": "trying the stones of the cave behind the Ahwahnee while Clark has sent you to (GuardianGap)",
	"talus_gap_visited": "looking at the gap under the Royal Arches while Clark has asked you to (GuardianGap)",
	"guardian_rounds_walked": "a page from each High Sierra Camp's manager (GuardianRounds)",
	"first_rescue": "carrying the lost boy back to Jo (Rescues)",
	"star_program": "looking through a telescope at Dara Whitlow's night sky program (Stargazing)",
	"readings_shared": "coming onto the field during Dara's program with the readings done (SchoolField)",
	"slackline_gold": "a gold medal on a Camp 4 slackline",
	"skied_green": "skiing the green run at Badger Pass (SkiMinigame)",
	"skied_blue": "skiing the blue run at Badger Pass (SkiMinigame)",
	"skied_black": "skiing the black run at Badger Pass (SkiMinigame)",
	"skied_linked": "linking turns to a flow of x4 at Badger Pass (SkiMinigame)",
	"skied_slow_zone": "passing the ski school slowly at Badger Pass (SkiMinigame)",
	"skied_clean": "a run without a tumble at Badger Pass (SkiMinigame)",
	"skied_silver_blue": "a silver medal on the blue run at Badger Pass (SkiMinigame)",
	"skied_tuolumne": "skiing into Tuolumne Meadows with the road shut (SkiTouring)",
	"hut_to_hut": "a winter night in each of the four huts (WinterHuts)",
	"saw_ostrander_hut": "standing at the Ostrander ski hut (QuestSights)",
	"melt_round": "seeing the snowmelt at Happy Isles, Mirror Lake and El Capitan Meadow (QuestSights)",
	"first_walk_round": "walking the Mist Trail, Cook's Meadow and homestead signs (QuestSights)",
	"night_out": "a night at the backcountry camp (Backcountry)",
	"lnt_camp": "a night camped anywhere with the backpacking pack, leaving no trace (Backpacking)",
	"half_dome_cables": "climbing the Half Dome cables (Backcountry)",
	"diving_board_light": "the Diving Board in the afternoon (Backcountry)",
	"muir_cloud_sea": "on top of Half Dome before ten after a night at Little Yosemite (Backcountry)",
	"first_photograph": "the first picture taken with Ansel's camera (Photos)",
	"saw_moonbow": "watching the spring moonbow at Lower Yosemite Fall (Moonbow)",
	"saw_firefall": "watching the summer Firefall from Camp Curry (Firefall)",
	"saw_hetchy_dusk": "standing at Kolana Overlook above Hetch Hetchy at dusk (HetchyVigil)",
	"saw_dry_mirror_lake": "visiting Mirror Lake dried to a meadow in fall (World)",
	"saw_horsetail": "watching Horsetail Fall glow in late winter (HorsetailFall)",
	"hsc_mail_delivered": "carrying Kochakji's mail sack into Glen Aulin camp (HighSierraStory)",
	"hsc_stay_may_lake": "a night at May Lake High Sierra Camp (HighSierraCamps)",
	"hsc_dawn_sunrise": "dawn at Sunrise High Sierra Camp (HighSierraStory)",
	"hsc_merced_log_signed": "a night at Merced Lake camp with the patrol log (HighSierraStory)",
	"hsc_stay_vogelsang": "a night at Vogelsang High Sierra Camp (HighSierraCamps)",
	"hsc_loop": "a night at all five High Sierra Camps (HighSierraStory)",
	"blazes_army_map": "looking at the five government blazes on the Army's patrol map (Blazes)",
	"blazes_herder": "looking at the three herders' carvings in the upper Merced country (Blazes)",
	"blazes_gap": "looking at the three blazes past the end of the Army's map (Blazes)",
	"blazes_patrol_night": "a night out on the old patrol line with Where the Map Stops open (Blazes)",
	"hsc_sign_hung": "the Vogelsang sign hung over the Glen Aulin dining tent (SignRaid)",
	"hsc_megatron_cardboard": "six flattened boxes handed to Glen Aulin's manager (Festivals)",
	"hsc_prom_danced": "wearing the gown to Sunrise Prom (Festivals)",
	"hsc_scope_delivered": "the spotting scope handed to Vogelsang's manager (Festivals)",
	"hsc_ball_delivered": "the volleyball handed to Merced Lake's manager (Festivals)",
	"jmt_through_hike": "walking the John Muir Trail from Happy Isles to Donohue Pass (ThroughHike)",
	"saw_lost_arrow": "looking down on the Lost Arrow from Yosemite Point (QuestSights)",
	"maclure_line_sighted": "sighting along Muir's stake line on the Maclure Glacier, with ice axe and crampons (QuestSights)",
	"dana_letter_round": "the Gaylor Lakes trailhead and the Great Sierra Mine's stone cabin (QuestSights)",
	"wagon_road_round": "the wagon road at Tioga Pass, Mono Pass and White Wolf, and a night at May Lake (QuestSights)",
	"tuolumne_canyon_trip": "Waterwheel Falls, a night in the canyon, Pate Valley and out at White Wolf (QuestSights)",
	"saw_tuolumne_dammed": "standing on O'Shaughnessy Dam (QuestSights)",
	"high_lakes_round": "Ten Lakes, McGee Lake, Sunrise Lakes, Ostrander Lake and a night out (QuestSights)",
	"saw_frog_tarn": "the tarn under Sunrise Mountain (QuestSights)",
	"old_ice_round": "the kettle ponds in Dana Meadows, Upper Gaylor Lake and Mono Pass (QuestSights)",
	"tie_sing_night_ostrander": "a night at the Survey camp at Ostrander Lake with White Linen on the Rim open (TieSingKitchen)",
	"el_cap_line_sighted": "reading the Nose from the El Capitan sign in the meadow (QuestSights)",
	"north_rim_round": "Eagle Peak, North Dome and Indian Rock on the north rim (QuestSights)",
	"tenaya_polish_round": "Tenaya Canyon and the granite sheets and erratics at Tenaya Lake (QuestSights)",
}

var failures := 0
var shops: Array[ShopData] = []
## Quest ids in the order they finished.
var finished_order: Array[String] = []
var bought: Array[String] = []
## Problems already reported, so each is said once.
var _flagged: Dictionary = {}


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	_load_shops()
	_new_game()
	QuestLog.quest_completed.connect(func(q: QuestData) -> void: finished_order.append(q.id))
	_play()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _load_shops() -> void:
	for file in DirAccess.get_files_at(SHOP_DIR):
		if file.ends_with(".tres"):
			shops.append(load(SHOP_DIR + file))


func _new_game() -> void:
	for node in get_tree().get_nodes_in_group("persist"):
		if node.has_method("start_new_game"):
			node.start_new_game()
	Inventory.start_new_game()
	Gear.start_new_game()
	Granary.start_new_game()
	Recipes.start_new_game()
	QuestLog.start_new_game()
	Herbarium.start_new_game()
	Stewardship.start_new_game()
	Restoration.start_new_game()
	Park.start_new_game()
	GameClock.paused = true
	GameClock.year = 1
	GameClock.season = GameClock.Season.SPRING
	GameClock.day = 3
	GameClock.minutes = 10 * 60


## The people placed in the story overlays (scenes/story/content), by
## character id, read once.
var _placed := {}
func _read_placed() -> void:
	const CONTENT_DIR := "res://scenes/story/content/"
	for file in DirAccess.get_files_at(CONTENT_DIR):
		if not file.ends_with(".tscn"):
			continue
		var overlay: Node = (load(CONTENT_DIR + file) as PackedScene).instantiate()
		var region_id := file.get_basename()
		for npc: NPC in overlay.find_children("*", "NPC", true, false):
			if npc.character == null:
				continue
			# the overlay stands in no region here, so the winter rangers' nodes
			# have to be told where they are (WinterRangers.region_now)
			npc._rounds_at = region_id
			if not _placed.has(npc.character.id):
				_placed[npc.character.id] = []
			_placed[npc.character.id].append({"overlay": overlay, "npc": npc})
	# A shop's clerk behind the counter (QuestTarget.COUNTER_PEOPLE) is always in.
	for id: String in QuestTarget.COUNTER_PEOPLE:
		_placed[id] = [{}]


## True if someone talking as [param id] is standing in the park now, or
## their gravestone is (Memorials): a placed NPC who isn't away (NPC.is_here: moved house, off on a quest step).
func _standing_somewhere(id: String) -> bool:
	# someone who has passed away answers at their stone
	if Memorials.is_gone(id):
		return true
	if _placed.is_empty():
		_read_placed()
	for place: Dictionary in _placed.get(id, []):
		if place.is_empty() or (place.npc as NPC).is_here():
			return true
	return false


func _people() -> Array[String]:
	var ids: Array[String] = []
	for c: CharacterData in QuestLog.CHARACTERS + QuestLog.STAFF + QuestLog.RANGERS + QuestLog.ONE_OFF:
		ids.append(c.id)
	for shop in shops:
		if shop.talk_target != "" and not shop.talk_target in ids:
			ids.append(shop.talk_target)
	return ids


func _play() -> void:
	var people := _people()
	var idle_seasons := 0
	var seasons := 0
	while idle_seasons < 5 and seasons < 80:
		var before := QuestLog.completed.size()
		# a few rounds of talking in each season, at a couple of times of day
		for round in 12:
			var moved := false
			for hour in [10, 15, 21]:
				GameClock.minutes = hour * 60
				for id in people:
					moved = _work_on_steps() or moved
					var n_active := QuestLog.active.size()
					var n_done := QuestLog.completed.size()
					var steps := _step_signature()
					var here := _standing_somewhere(id)
					QuestLog.talk_to(id)
					var answered := n_active != QuestLog.active.size() or n_done != QuestLog.completed.size() or steps != _step_signature()
					if answered and not here and not _flagged.has("away:" + id):
						_flagged["away:" + id] = true
						check(false, "%s is somewhere in the park when the story needs them (active: %s)" % [id, JSON.stringify(QuestLog.active)])
					moved = moved or answered
				_check_journal()
				if QuestLog.final_entry_pending():
					QuestLog.write_final_entry(0)
					moved = true
			if not moved:
				break
		if QuestLog.completed.size() == before:
			idle_seasons += 1
		else:
			idle_seasons = 0
		_check_save_round_trip()
		_next_season()
		seasons += 1
	for id: String in Memorials.SITES:
		check(Memorials.is_gone(id), "%s passes away once every story is done" % id)
	Memorials.start_new_game()
	_check_cave_quest_order()
	print("Played %d seasons. Finished %d of %d quests:" % [seasons, QuestLog.completed.size(), QuestLog.QUESTS.size()])
	print("  " + ", ".join(finished_order))
	if not bought.is_empty():
		print("Gear from shops along the way: " + ", ".join(bought))
	for quest: QuestData in QuestLog.QUESTS:
		var why := ""
		if QuestLog.active.has(quest.id):
			why = "stuck on step %d: %s" % [QuestLog.active[quest.id], JSON.stringify(QuestLog.current_step(quest))]
		elif not QuestLog.is_completed(quest.id):
			var unmet := Array(quest.requires).filter(func(r: String) -> bool: return not QuestLog.is_completed(r))
			why = "never offered (waiting on %s)" % ", ".join(unmet) if not unmet.is_empty() else "never offered by %s" % quest.giver
		check(QuestLog.is_completed(quest.id), "%s (%s) finishes in a playthrough%s" % [quest.title, quest.id, "" if why == "" else ": " + why])


## The journal's lines must always read as words: no ids, no empty
## objectives, no unfilled format codes.
var _bad_lines: Dictionary = {}
func _check_journal() -> void:
	var lines: Array[String] = []
	for obj: Dictionary in [QuestLog.main_objective(), QuestLog.press_objective(), QuestLog.guardian_objective()]:
		if not obj.is_empty():
			lines.append("%s: %s" % [obj.quest.id, obj.objective])
	for line in QuestLog.objectives():
		lines.append(line)
	var id_like := RegEx.create_from_string("\\b[a-z]+_[a-z_]+\\b|%[sd]|\\(\\)|: $")
	for line in lines:
		var text := line.substr(line.find(":") + 1) if line.find(":") >= 0 else line
		if id_like.search(text) != null and not _bad_lines.has(line):
			_bad_lines[line] = true
			check(false, "the journal reads as words: %s" % line)


func _step_signature() -> String:
	return JSON.stringify(QuestLog.active)


## A season of nights goes by, in which people whose stories are done pass
## away (Memorials), and everything left must still be playable.
func _next_season() -> void:
	if GuardianFeast.is_pending():
		QuestLog.unlocks.append(GuardianFeast.FEAST_DONE)
	for night in GameClock.DAYS_PER_SEASON:
		Memorials._on_night()
	GameClock.season = (GameClock.season + 1) % 4
	if GameClock.season == GameClock.Season.SPRING:
		GameClock.year += 1


## Does what each active quest's current step asks. Returns true if anything
## changed.
func _work_on_steps() -> bool:
	var did := false
	for quest: QuestData in QuestLog.QUESTS:
		if not QuestLog.active.has(quest.id):
			continue
		var step := QuestLog.current_step(quest)
		if QuestLog.is_step_done(step):
			continue
		did = _do_step(quest, step) or did
	return did


func _do_step(quest: QuestData, step: Dictionary) -> bool:
	match step.get("type", ""):
		"have":
			var item: String = step.item
			check(ItemDB.get_item(item) != null or FoodDB.is_food(item), "%s asks for an item that exists: %s" % [quest.id, item])
			Inventory.add(item, int(step.get("count", 1)) - Inventory.count(item))
		"have_food", "pay":
			Inventory.add("black_oak_acorn", int(step.energy) / maxi(1, FoodDB.energy("black_oak_acorn")) + 4)
		"chuckah":
			while Granary.chuckahs_built < int(step.get("count", 1)):
				Granary.build_chuckah()
		"stored":
			while Granary.capacity < int(step.count):
				Granary.build_chuckah()
			Granary.acorns = int(step.count)
		"made":
			var recipe: String = step.recipe
			check(Recipes.get_recipe(recipe) != null, "%s asks for a recipe that exists: %s" % [quest.id, recipe])
			if not Recipes.knows(recipe):
				if not _flagged.has(quest.id + ":recipe"):
					_flagged[quest.id + ":recipe"] = true
					check(false, "%s asks you to make %s before you know the recipe" % [quest.id, recipe])
				return false
			Recipes.times_made[recipe] = int(step.get("count", 1))
		"climbed":
			return _climb(quest, step.route)
		"time":
			GameClock.minutes = int(step.from) * 60 + 30
		"pressed":
			for id: String in step.get("plants", []):
				check(not Herbarium.get_plant(id).is_empty(), "%s asks for a plant that exists: %s" % [quest.id, id])
				Herbarium.press(id, "playthrough")
			var hub: String = step.get("hub", "")
			for plant: Dictionary in Herbarium.PLANTS:
				if Herbarium.count(hub) >= int(step.get("count", 0)):
					break
				if hub == "" or hub in Herbarium.hubs_of(plant):
					Herbarium.press(plant.id, "playthrough")
			# The life-zone extras (Naturalist): plants from a zone, or from every
			# zone named, and nights at High Sierra Camps.
			var zones: Array = step.get("zones", [])
			if step.has("zone"):
				zones = zones + [step.zone]
			for zone_id: String in zones:
				var need: int = maxi(int(step.get("per_zone", 1)), int(step.get("zone_count", 1)) if zone_id == step.get("zone", "") else 0)
				for plant: Dictionary in Herbarium.PLANTS:
					if Naturalist.plants_in(zone_id)[0] >= need:
						break
					if Naturalist.zone_of(plant.id) == zone_id:
						Herbarium.press(plant.id, "playthrough")
			for camp_id: String in step.get("stayed", []):
				QuestLog.mark_event("hsc_stay_" + camp_id)
			check(Herbarium.has_press(), "%s asks for pressed plants once you have the press" % quest.id)
		"logged":
			# Joseph Grinnell's field log: named animals, a zone's worth or a
			# count in all, an animal from each zone named, nights at camps.
			for id: String in step.get("animals", []):
				check(not FieldLog.get_animal(id).is_empty(), "%s asks for an animal that exists: %s" % [quest.id, id])
				FieldLog.spot(id, true)
			for zone_id: String in step.get("zones", []):
				for animal: Dictionary in FieldLog.ANIMALS:
					if Naturalist.animals_in(zone_id)[0] >= 1:
						break
					if Naturalist.zone_of(animal.id) == zone_id:
						FieldLog.spot(animal.id, true)
			var in_zone: String = step.get("zone", "")
			for animal: Dictionary in FieldLog.ANIMALS:
				var have: int = Naturalist.animals_in(in_zone)[0] if in_zone != "" else FieldLog.count()
				if have >= int(step.get("count", 0)):
					break
				if in_zone == "" or Naturalist.zone_of(animal.id) == in_zone:
					FieldLog.spot(animal.id, true)
			for camp_id: String in step.get("stayed", []):
				QuestLog.mark_event("hsc_stay_" + camp_id)
		"unlocked":
			var ability: String = step.ability
			if ability in [GuardianGap.SEEN, GuardianGap.TRIED]:
				return _press_the_gap(quest, ability)
			if ability == GuardianRounds.WALKED:
				return _walk_the_rounds(quest)
			if ability in WORLD_ABILITIES:
				if ability == QuestLog.GUARDIAN_FOUND:
					QuestLog.find_guardian()
				else:
					QuestLog.unlocks.append(ability)
			else:
				# Unlocked by an earlier quest or step; if nothing gives it the
				# quest can't go on.
				var giver := _gives_ability(ability)
				if giver == "" and not _flagged.has(quest.id + ":" + ability):
					_flagged[quest.id + ":" + ability] = true
					check(false, "%s waits on ability %s, which nothing hands over" % [quest.id, ability])
				return false
		"photographed":
			# A picture for each line of Ansel's list, the asked-for ones first.
			check(Photos.has_camera(), "%s asks for photographs once you have the camera" % quest.id)
			var shots: Array = step.get("shots", [])
			for id: String in shots:
				check(not Photos.get_entry(id).is_empty(), "%s asks for a picture on the list: %s" % [quest.id, id])
				Photos.listed[id] = {"day": Friendship.today(), "title": "playthrough"}
			var group: String = step.get("group", "")
			var have := func() -> int: return Photos.listed_in(group) if group != "" else Photos.listed_count()
			for entry: Dictionary in Photos.SHOT_LIST:
				if have.call() >= int(step.get("count", 0)):
					break
				if group == "" or entry.group == group:
					Photos.listed[entry.id] = {"day": Friendship.today(), "title": "playthrough"}
			check(have.call() >= int(step.get("count", 0)), "%s asks for no more pictures than the list holds" % quest.id)
		"work":
			var work := Stewardship.next_work_step(quest)
			var task: String = work.get("task", step.task)
			check(not Stewardship.spots_for(task).is_empty(), "%s has work spots for %s" % [quest.id, task])
			for spot in Stewardship.spots_for(task):
				Stewardship.finish(spot.id)
		"restored":
			# seasons have to pass: let them (Restoration)
			check(not Restoration.get_site(str(step.site)).is_empty(), "%s waits on a restoration site that exists" % quest.id)
			if not Restoration.has_reached(str(step.site), str(step.stage)):
				Restoration.age_to(str(step.site), str(step.stage))
		"talk", "return":
			return false
		_:
			check(false, "%s has a step type the bot knows: %s" % [quest.id, step.get("type", "")])
			return false
	return true


## Walks up to the stacked-shut gap behind the Ahwahnee (the GuardianGap in
## the_ahwahnee's story overlay) and presses interact, the way a player does,
## so Something Behind the Ahwahnee moves on through the real gap rather
## than a stand-in.
var _gap: GuardianGap = null
func _press_the_gap(quest: QuestData, ability: String) -> bool:
	if _gap == null:
		var overlay: Node = (load("res://scenes/story/content/the_ahwahnee.tscn") as PackedScene).instantiate()
		for gap: GuardianGap in overlay.find_children("*", "GuardianGap", true, false):
			_gap = gap
		check(_gap != null, "the Ahwahnee's story overlay has the stacked-shut gap")
		if _gap == null:
			overlay.free()
			return false
		_gap.get_parent().remove_child(_gap)
		_gap.owner = null
		add_child(_gap)
		overlay.free()
	check(not _gap.is_unlocked(), "%s: the gap is still stacked shut" % quest.id)
	check(_gap.get_prompt() != "", "%s: the gap offers something to press" % quest.id)
	_gap.interact(null)
	var got := QuestLog.is_unlocked(ability)
	if not _flagged.has("gap:" + ability):
		_flagged["gap:" + ability] = true
		check(got, "%s: pressing the gap behind the Ahwahnee does %s" % [quest.id, ability])
	return got


## The Guardian's Rounds: talks to each High Sierra Camp's manager in turn
## (GuardianRounds.crew_talk, what Traveler.interact runs), while the camps
## are open, instead of standing in for the five pages.
func _walk_the_rounds(quest: QuestData) -> bool:
	if not GuardianRounds.camps_open():
		return false
	for camp: String in GuardianRounds.ORDER:
		var manager := "hsc_%s_manager" % camp
		if GuardianRounds.has_page(camp):
			continue
		check(CampCrews.plans().has(manager), "%s: %s's manager is out walking the camp to ask for the page" % [quest.id, camp])
		var lines := GuardianRounds.crew_talk(manager, "Manager")
		check(not lines.is_empty() and GuardianRounds.has_page(camp), "%s: %s's manager hands over the page" % [quest.id, camp])
		check(Inventory.count(GuardianRounds.PAGES[camp].item) > 0, "%s: the %s page is in the pack" % [quest.id, camp])
	check(QuestLog.is_unlocked(GuardianRounds.WALKED), "%s: all five pages in hand" % quest.id)
	return QuestLog.is_unlocked(GuardianRounds.WALKED)


## Something Behind the Ahwahnee has to be the next thing Clark asks for
## after the first climb (before Dick Leonard's belay lesson), and a save from
## before it was added has to come out right: one already past it counts it
## done, one just past the Apron gets it from Clark.
func _check_cave_quest_order() -> void:
	var at := finished_order.find(QuestLog.CAVE_QUEST)
	check(at > finished_order.find("partner_apron") and finished_order.find("partner_apron") >= 0, "the cave quest comes after the first climb")
	var leonard := finished_order.find("leonard_belay")
	check(at >= 0 and (leonard < 0 or at < leonard), "the cave quest finishes before Dick Leonard's lesson")
	var keep: Dictionary = QuestLog.save_data().duplicate(true)
	# an old save, past the Apron and on Leonard's lesson, no cave quest
	var old := {"active": {"leonard_belay": 0}, "completed": ["clark_register", "partner_apron"], "unlocks": []}
	QuestLog.load_data(old)
	check(QuestLog.is_completed(QuestLog.CAVE_QUEST), "an old save past the Apron counts the cave quest done")
	# an old save just after the Apron: Clark offers the cave quest
	QuestLog.load_data({"active": {}, "completed": ["clark_register", "partner_apron"], "unlocks": []})
	var offered := QuestLog.available_from("galen_clark")
	check(offered != null and offered.id == QuestLog.CAVE_QUEST, "an old save just past the Apron gets the cave quest from Clark (got %s)" % (offered.id if offered else "nothing"))
	# Wren sends you on to Dick Leonard too; until the cave quest is done he
	# sends you back to Clark rather than only passing the time of day
	var said := JSON.stringify(QuestLog.talk_to("dick_leonard"))
	check(said.contains("Clark"), "Dick Leonard sends you to Clark before the cave quest: %s" % said)
	QuestLog.load_data(keep)


func _gives_ability(ability: String) -> String:
	for quest: QuestData in QuestLog.QUESTS:
		if ability in quest.reward_unlocks or ability in quest.start_unlocks:
			return quest.id
		for step: Dictionary in quest.steps:
			if step.get("unlock", "") == ability:
				return quest.id
	return ""


## Climbs [param route_id] if the player could: they have the guidebook, a
## partner if the route needs one, and the gear (buying what shops sell).
func _climb(quest: QuestData, route_id: String) -> bool:
	var route: RouteData = null
	for r in Guidebook.routes():
		if r.id == route_id:
			route = r
	if route == null:
		check(false, "%s sends you up a route in the guidebook: %s" % [quest.id, route_id])
		return false
	if not Guidebook.has_book():
		return false
	if route.partner_quest != "" and not (QuestLog.active.has(route.partner_quest) or QuestLog.is_completed(route.partner_quest)):
		return false
	for id: String in _missing_ids(route.required_gear):
		_buy(id, int(route.required_gear[id]))
	if not Gear.has_all(route.required_gear):
		return false
	# packing at the gear rack gets it all into the bag (Gear.BAG_ROOM)
	if not Gear.packed_all(route.required_gear) and not Gear.pack_for(route.required_gear):
		check(false, "the kit for %s fits in the gear bag: %s" % [route.id, ", ".join(Gear.missing_packed(route.required_gear))])
	QuestLog.record_climb(route.id)
	if route.destination_hub != "":
		Park.unlock_hub(route.destination_hub)
	return true


func _missing_ids(required: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id: String in required:
		if Gear.count(id) < int(required[id]):
			out.append(id)
	return out


## Trades for [param id] at any shop whose offer the player can see now.
func _buy(id: String, need: int) -> void:
	for shop in shops:
		for offer in shop.offers:
			if offer.kind != "gear" or offer.id != id or not Gear.has_all(offer.requires):
				continue
			while Gear.count(id) < need and (offer.max_owned == 0 or Gear.count(id) < offer.max_owned):
				Gear.add(id, offer.amount)
				bought.append(id)


## Saves everything and loads it back; the quest log must come back the same.
func _check_save_round_trip() -> void:
	var before := JSON.stringify(QuestLog.save_data())
	var data := QuestLog.save_data()
	var copy: Dictionary = JSON.parse_string(JSON.stringify(data))
	QuestLog.load_data(copy)
	var after := JSON.stringify(QuestLog.save_data())
	if before != after:
		check(false, "the quest log round-trips through a save in %s year %d" % [GameClock.SEASON_NAMES[GameClock.season], GameClock.year])
