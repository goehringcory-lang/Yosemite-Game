extends Node
## Headless test of the three summer High Sierra chains: Michael Kochakji's
## dead letter and the 1883 wagon road to the Tioga mines, John Muir's walk
## down the Grand Canyon of the Tuolumne to the dam, and Greg's high lakes
## with Joseph Grinnell's frogs. It plays each chain start to finish through
## the real conversations, stands at every sight in the real World, sleeps
## a real night at a backcountry camp for each trip (QuestSights.night, from
## World.sleep), and checks the map target, the count on the quest card, the
## rewards (wall food toward the Nose), the Register pages and house style.
## Run: godot --headless --path . res://tests/summer_high_sierra_test.tscn
## Exit code is the number of failed checks.

const CHAIN := ["kochakji_dead_letter", "kochakji_wagon_road", "muir_tuolumne_canyon", "greg_high_lakes", "grinnell_silent_shore"]
const PAGE_CHARS := 220
const BASE := ["clark_register", "shop_guidebook", "shop_outfit", "partner_apron", "clark_cave", "leonard_belay", "eichorn_apron",
	"eichorn_spires", "hodges_patrol", "hodges_first_night", "kochakji_general_delivery", "kochakji_camp_mail", "kochakji_sign_raid",
	"greg_first_rod", "greg_beach_ball", "enid_press", "grinnell_field_notes", "muir_cathedral", "muir_glacier", "muir_soda_springs",
	"muir_valley_under_water", "muir_cassiope", "muir_south_dome", "anderson_half_dome", "anderson_cables", "grinnell_life_zones",
	"hodges_herbarium", "hodges_canyon", "enid_rim", "grinnell_century", "clark_guardian_rounds"]

var failures := 0
var world: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://summer_high_sierra_test_save.json"
	SaveManager.delete_save()
	Engine.time_scale = 20.0
	world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child.call_deferred(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.paused = true
	Settings.tips = false

	test_data()
	test_writing()
	test_food()
	await test_mines()
	await test_canyon()
	await test_frogs()
	test_home()

	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func fresh(extra: Array = []) -> void:
	NewGame.reset()
	GameClock.paused = true
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 16
	GameClock.minutes = 10 * 60
	QuestLog.completed.append_array(BASE)
	QuestLog.completed.append_array(extra)
	# nobody has main-line news to tell first
	for who: CharacterData in QuestLog.CHARACTERS + QuestLog.STAFF:
		for beat: Dictionary in who.story_beats:
			QuestLog.heard_beats.append("%s:%s" % [who.id, beat.after])
	Park.unlock_hub("tuolumne_meadows")
	Gear.add(Backcountry.CANISTER)
	Inventory.add(Backcountry.PERMIT)
	QuestLog.changed.emit()


func texts(lines: Array[Dictionary]) -> String:
	return "\n".join(lines.map(func(l: Dictionary) -> String: return str(l.text)))


func go(region_id: String, spawn := "arrival") -> void:
	if world.region and world.region.region_id == region_id:
		return
	world._enter_region(region_id, spawn)
	for _i in 600:
		await get_tree().process_frame
		if not world._busy and world.region and world.region.region_id == region_id:
			break


## Stands by the node a sight is seen from until the watcher marks it.
func see(event: String) -> void:
	var sight: Dictionary = QuestSights.SIGHTS.filter(func(s: Dictionary) -> bool: return s.event == event)[0]
	await go(str(sight.region))
	var node := world.region.find_child(str(sight.node), true, false) as Node2D
	check(node != null, "%s has %s to stand by" % [sight.region, sight.node])
	if node == null:
		return
	world.player.global_position = node.global_position + Vector2(0, 28)
	for _i in 240:
		await get_tree().process_frame
		if QuestLog.is_unlocked(event):
			break
	check(QuestLog.is_unlocked(event), "standing by %s in %s counts (%s)" % [sight.node, sight.region, event])


func target(quest_id: String) -> String:
	return str(QuestTarget.for_quest(QuestLog.get_quest(quest_id)).get("region", ""))


func test_data() -> void:
	for id: String in CHAIN:
		var quest := QuestLog.get_quest(id)
		check(quest != null and quest.offered_in == 2 and not quest.out_of_season.is_empty(), "%s is offered in summer, and says so out of season" % id)
		check(quest != null and not quest.main_line and quest.intro.size() == 3, "%s is a side story with a three-line intro" % id)
	for id: String in ["kochakji_wagon_road", "muir_tuolumne_canyon", "greg_high_lakes"]:
		check("hodges_first_night" in QuestLog.get_quest(id).requires, "%s waits for your wilderness permit and bear canister" % id)
	check("muir_valley_under_water" in QuestLog.get_quest("muir_tuolumne_canyon").requires, "the canyon trip follows Muir's Hetch Hetchy story")
	# every sight stands by a real node, or is a night in real backcountry
	var nights := 0
	for sight: Dictionary in QuestSights.SIGHTS:
		if not str(sight.quest) in CHAIN:
			continue
		if sight.get("night", false):
			nights += 1
			for region: String in sight.regions:
				check(Backcountry.is_backcountry(region) and FileAccess.get_file_as_string("res://scenes/regions/%s.tscn" % region).contains("backcountry_camp.tscn"),
					"%s: %s is backcountry with a camp to sleep at" % [sight.event, region])
			continue
		var scene := FileAccess.get_file_as_string("res://scenes/regions/%s.tscn" % sight.region)
		check(scene.contains("[node name=\"%s\"" % sight.node), "%s is seen from %s in %s" % [sight.event, sight.node, sight.region])
	check(nights == 3, "each chain has a night out (%d)" % nights)
	# no night is asked for where camping isn't allowed (the Dana Fork, Parker Pass Creek and Gaylor Creek watersheds)
	for sight: Dictionary in QuestSights.SIGHTS:
		for region: String in sight.get("regions", []):
			check(not region in ["gaylor_lakes", "mono_pass", "tioga_pass"], "%s asks for no night in %s" % [sight.event, region])
	for round_id: String in ["wagon_road_round", "tuolumne_canyon_trip", "high_lakes_round"]:
		check(QuestSights.round_sights(round_id).size() >= 4 and QuestSights.ROUNDS.has(round_id), "%s is a trip of several stops" % round_id)
	# areas these chains give a reason to visit
	var reached := {}
	for sight: Dictionary in QuestSights.SIGHTS:
		if str(sight.quest) in CHAIN:
			for region in [sight.get("region", "")] + sight.get("regions", []):
				reached[region] = true
	for region: String in ["gaylor_lakes", "mono_pass", "tioga_pass", "white_wolf", "may_lake", "grand_canyon_tuolumne", "pate_valley",
			"hetch_hetchy", "ten_lakes", "mcgee_lake", "sunrise_lakes", "ostrander_lake"]:
		check(reached.has(region), "a summer chain sends you to %s" % region)


func test_writing() -> void:
	for id: String in CHAIN:
		var quest := QuestLog.get_quest(id)
		var spoken: Array[String] = []
		spoken.append_array(Array(quest.intro))
		spoken.append_array(Array(quest.outro))
		spoken.append_array(Array(quest.out_of_season))
		for step: Dictionary in quest.steps:
			check(str(step.objective).length() <= 80, "%s: objective fits (%d): %s" % [id, str(step.objective).length(), step.objective])
			spoken.append(str(step.reminder))
			for line in step.get("done", []):
				spoken.append(str(line))
		var long := spoken.filter(func(t: String) -> bool: return t.length() > PAGE_CHARS)
		check(long.is_empty(), "%s: no line is longer than the dialogue box (%s)" % [id, long])
		check(spoken.all(func(t: String) -> bool: return not t.contains("—") and not t.contains("–")), "%s: no em or en dashes" % id)
		# the Mono Trail's older history is not written here
		check(spoken.all(func(t: String) -> bool: return not t.contains("Paiute") and not t.contains("Miwok") and not t.contains("trade route")), "%s: stays on its own subject" % id)
	for sight: Dictionary in QuestSights.SIGHTS:
		check(not str(sight.note).contains("—") and str(sight.note).length() <= 260, "%s's note is one HUD message" % sight.event)


## Smoked trout: wall food that keeps into fall, toward the Nose.
func test_food() -> void:
	check(ItemDB.get_item("smoked_trout") != null and FoodDB.is_food("smoked_trout"), "smoked trout is a food")
	check(FoodDB.energy("smoked_trout") >= 20 and int(FoodDB.FOODS.smoked_trout.shelf_life) >= 28, "it feeds a climber and keeps a season's last month")
	for id: String in ["smoked_trout", "smoked_brown_trout"]:
		var recipe := Recipes.get_recipe(id)
		check(recipe != null and recipe.station == "campfire" and recipe.output_id == "smoked_trout", "%s is made at a campfire" % id)
	check(TradeValues.base("smoked_trout") > TradeValues.base("brook_trout"), "smoking a trout adds a little to what it's worth")
	var nose := QuestLog.get_quest("harding_summit")
	var need := 0
	for step: Dictionary in nose.steps:
		if step.get("type") == "have_food":
			need = int(step.energy)
	var summer := 3 * FoodDB.energy("smoked_trout") + 6 * FoodDB.energy("dry_crusts") + 3 * FoodDB.energy("pilot_bread") + 2 * FoodDB.energy("beef_jerky")
	check(need > 0 and summer >= need, "the three chains' food covers what Harding asks you to carry (%d of %d)" % [summer, need])


func test_mines() -> void:
	fresh()
	check(QuestLog.available_from("michael_kochakji").id == "kochakji_dead_letter", "Kochakji offers No Such Address in summer")
	var draws := Gear.have("quickdraw")
	QuestLog.talk_to("michael_kochakji")
	check(QuestLog.active.get("kochakji_dead_letter") == 0 and target("kochakji_dead_letter") == "tioga_pass", "it starts, and the map points at the trailhead at Tioga Pass")
	await see("saw_gaylor_trailhead")
	check(target("kochakji_dead_letter") == "gaylor_lakes", "then at Gaylor Lakes")
	# with the Tioga Road shut the only way up is shut too: the map sends you back to him, not into the snow
	GameClock.season = GameClock.Season.WINTER
	check(QuestSights.waits_on_snow("dana_letter_round") and target("kochakji_dead_letter") != "gaylor_lakes", "in winter the map doesn't point at a place you can't reach (%s)" % target("kochakji_dead_letter"))
	GameClock.season = GameClock.Season.SUMMER
	await see("saw_great_sierra_cabin")
	check(QuestLog.is_unlocked("dana_letter_round"), "the cabin finishes the errand")
	var lines := QuestLog.talk_to("michael_kochakji")
	check(QuestLog.is_completed("kochakji_dead_letter") and texts(lines).contains("Sheepherder") and Gear.have("quickdraw") == draws + 1, "he tells of the Sheepherder lode and gives a quickdraw from the hiker box")
	lines = QuestLog.talk_to("michael_kochakji")
	var quest := QuestLog.get_quest("kochakji_wagon_road")
	check(QuestLog.active.get(quest.id) == 0 and QuestLog.objective_text(quest).ends_with("(0 of 4)"), "The Road Silver Built starts: four stops (%s)" % QuestLog.objective_text(quest))
	check(target(quest.id) == "tioga_pass", "the map points at Tioga Pass first")
	await see("saw_wagon_grade")
	check(target(quest.id) == "mono_pass", "then at Mono Pass")
	await see("saw_golden_crown")
	await see("saw_white_wolf_road")
	check(target(quest.id) == "may_lake" and QuestLog.objective_text(quest).ends_with("(3 of 4)"), "then the night at May Lake is left (%s)" % QuestLog.objective_text(quest))
	# a night somewhere else doesn't count; a real night at May Lake does
	check(QuestSights.night("ten_lakes") == "" and not QuestLog.is_unlocked("slept_old_road"), "a night at Ten Lakes isn't the old road")
	await go("may_lake")
	var camp: Array = world.region.find_children("*", "BackcountryCamp", true, false)
	check(not camp.is_empty(), "May Lake has a backpackers' camp")
	var spot: String = str(camp[0].wake_spot) if not camp.is_empty() else "camp"
	Inventory.add("pilot_bread", 2)
	GameClock.minutes = 20 * 60
	await world.sleep(false, spot)
	GameClock.paused = true
	check(QuestLog.is_unlocked("slept_old_road") and QuestLog.is_unlocked("wagon_road_round"), "sleeping at May Lake's camp finishes the road")
	check(target(quest.id) == "tuolumne_store", "the map points back at the post office (%s)" % target(quest.id))
	Inventory.items.clear()
	lines = QuestLog.talk_to("michael_kochakji")
	check(QuestLog.is_completed(quest.id) and texts(lines).contains("fifty-six miles"), "Kochakji tells the road's story")
	check(Inventory.count("pilot_bread") == 3 and Inventory.count("beef_jerky") == 2 and Camp.has("candle_lantern"), "hard bread and dried beef that keep till fall, and a lantern")
	check(texts(lines).contains("New in the Register: a page from Michael Kochakji."), "and a Register page")


func test_canyon() -> void:
	fresh()
	QuestLog.completed.append_array(["kochakji_dead_letter", "kochakji_wagon_road"])
	# the meadow below Cathedral Lakes comes first in Muir's list; set it aside
	QuestLog.completed.append_array(["muir_hoofed_locusts", "muir_sod_and_sedge"])
	check(QuestLog.available_from("john_muir").id == "muir_tuolumne_canyon", "Muir offers the canyon in summer")
	QuestLog.talk_to("john_muir")
	var quest := QuestLog.get_quest("muir_tuolumne_canyon")
	var lines := QuestLog.talk_to("john_muir")
	check(QuestLog.active.get(quest.id) == 0 and texts(lines).contains("Three days' food"), "with an empty pack he says to pack first")
	Inventory.add("pilot_bread", 5)
	QuestLog.talk_to("john_muir")
	check(QuestLog.active.get(quest.id) == 1 and Inventory.count("pilot_bread") == 5 and target(quest.id) == "grand_canyon_tuolumne", "packed, he sends you down; the food stays yours")
	await see("saw_waterwheels")
	check(target(quest.id) == "grand_canyon_tuolumne" or target(quest.id) == "pate_valley", "the night in the canyon is next")
	await see("saw_pate_valley")
	var camp: Array = world.region.find_children("*", "BackcountryCamp", true, false)
	check(not camp.is_empty(), "Pate Valley has a backpackers' camp")
	GameClock.minutes = 20 * 60
	await world.sleep(false, str(camp[0].wake_spot) if not camp.is_empty() else "camp")
	GameClock.paused = true
	check(QuestLog.is_unlocked("slept_in_canyon") and world.region.region_id == "pate_valley", "you sleep in the canyon and wake there")
	check(QuestLog.objective_text(quest).ends_with("(3 of 4)") and target(quest.id) == "white_wolf", "White Wolf is left (%s)" % QuestLog.objective_text(quest))
	await see("out_at_white_wolf")
	check(QuestLog.is_unlocked("tuolumne_canyon_trip"), "out at White Wolf, the trip is done")
	lines = QuestLog.talk_to("john_muir")
	check(QuestLog.active.get(quest.id) == 2 and target(quest.id) == "hetch_hetchy", "Muir sends you on to the dam")
	await see("saw_tuolumne_dammed")
	Inventory.items.clear()
	lines = QuestLog.talk_to("john_muir")
	check(QuestLog.is_completed(quest.id) and Inventory.count("dry_crusts") == 6 and Camp.has("canyon_staff"), "six dry crusts for the wall, and his staff")
	check(texts(lines).contains("New in the Register: a page from John Muir."), "and a Register page")


func test_frogs() -> void:
	fresh()
	QuestLog.completed.append_array(["kochakji_dead_letter", "kochakji_wagon_road", "muir_tuolumne_canyon"])
	check(QuestLog.available_from("greg").id == "greg_high_lakes", "Greg offers the high lakes in summer")
	check(QuestLog.available_from("joseph_grinnell") == null, "Grinnell's question waits for Greg's lakes")
	QuestLog.talk_to("greg")
	var quest := QuestLog.get_quest("greg_high_lakes")
	check(QuestLog.active.get(quest.id) == 0 and QuestLog.objective_text(quest).ends_with("(0 of 5)"), "four lakes and a night (%s)" % QuestLog.objective_text(quest))
	await see("saw_ten_lakes")
	var camp: Array = world.region.find_children("*", "BackcountryCamp", true, false)
	check(not camp.is_empty(), "Ten Lakes has a camp")
	GameClock.minutes = 20 * 60
	await world.sleep(false, str(camp[0].wake_spot) if not camp.is_empty() else "camp")
	GameClock.paused = true
	check(QuestLog.is_unlocked("slept_high_lake"), "a night at Ten Lakes counts")
	await see("saw_mcgee_lake")
	await see("saw_sunrise_lakes")
	check(target(quest.id) == "ostrander_lake", "Ostrander is last (%s)" % target(quest.id))
	await see("saw_ostrander_lake")
	check(QuestLog.is_unlocked("high_lakes_round"), "that's the round")
	var lines := QuestLog.talk_to("greg")
	check(QuestLog.active.get(quest.id) == 1 and texts(lines).contains("Bring Greg 2 brook trout"), "then he wants two brook trout")
	check(Fishing.fish_in("tuolumne_meadows", GameClock.Season.SUMMER).any(func(f: Dictionary) -> bool: return f.id == "brook_trout"), "which swim in the high country in summer")
	Inventory.add("brook_trout", 2)
	lines = QuestLog.talk_to("greg")
	check(QuestLog.is_completed(quest.id) and Inventory.count("brook_trout") == 0, "he takes them")
	check(Recipes.knows("smoked_trout") and Recipes.knows("smoked_brown_trout") and Inventory.count("smoked_trout") == 3 and Camp.has("smoke_rack"), "and teaches you to smoke trout: three to start, and a rack")
	check(texts(lines).contains("frogs"), "and mentions Grinnell's frogs")

	QuestLog.talk_to("joseph_grinnell")
	quest = QuestLog.get_quest("grinnell_silent_shore")
	check(QuestLog.active.get(quest.id) == 0 and target(quest.id) == "sunrise_lakes", "Grinnell sends you to the tarn under Sunrise Mountain")
	await see("saw_frog_tarn")
	lines = QuestLog.talk_to("joseph_grinnell")
	check(QuestLog.active.get(quest.id) == 1 and texts(lines).contains("nearly or quite eliminates the frogs"), "he quotes what he wrote in 1924")
	lines = QuestLog.talk_to("greg")
	check(QuestLog.active.get(quest.id) == 2 and texts(lines).contains("Some lakes for the fish and some for the frogs"), "Greg takes it in")
	lines = QuestLog.talk_to("joseph_grinnell")
	check(QuestLog.is_completed(quest.id) and Camp.has("dip_net") and texts(lines).contains("New in the Register: a page from Joseph Grinnell."), "a dip net, and a Register page")


func test_home() -> void:
	var fittings := Camp.GEAR_TENT.filter(func(p: Dictionary) -> bool: return p.has("at"))
	var mine := ["candle_lantern", "canyon_staff", "smoke_rack", "dip_net"]
	for id: String in mine:
		check(not Camp.get_piece(id).is_empty() and CampPiece.FOOTPRINT.has(id), "%s is a gear tent fitting with a footprint" % id)
	for a: Dictionary in fittings:
		for b: Dictionary in fittings:
			if a.id >= b.id or not (a.id in mine or b.id in mine):
				continue
			var gap: Vector2 = (a.at - b.at).abs()
			var room: Vector2 = (CampPiece.FOOTPRINT.get(a.id, Vector2.ZERO) + CampPiece.FOOTPRINT.get(b.id, Vector2.ZERO)) / 2.0
			check(gap.x > room.x or gap.y > room.y + 8.0, "%s and %s stand apart" % [a.id, b.id])
	for id: String in ["kochakji_wagon_road", "muir_tuolumne_canyon", "grinnell_silent_shore"]:
		check(RegisterPages.HISTORY.has(id) and RegisterPages.HISTORY[id].contains("Dramatized"), "%s's page has a source note" % id)
