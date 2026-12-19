extends Node
## Headless test of the two quest chains added up the gear ladder where it
## was thin: John Salathé's Lost Arrow stories (after Hard Steel, then after
## Astroman) and François Matthes's glacier stories (after Living Ice, with
## the ice axe and crampons). It plays both chains start to finish through
## the real conversations, stands at each sight in the real World
## (QuestSights), and checks the map pin, the quest list's count, the
## rewards, the homestead fittings, the Register pages and the house style
## of every new line (docs/WRITING.md).
## Run: godot --headless --path . res://tests/gear_ladder_chains_test.tscn
## Exit code is the number of failed checks.

const CHAIN := ["salathe_lost_arrow", "salathe_five_days", "matthes_inch_a_day", "matthes_little_ice_age"]
## The longest line the dialogue box shows without splitting it.
const PAGE_CHARS := 220

var failures := 0
var world: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://gear_ladder_chains_test_save.json"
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
	await test_salathe_chain()
	await test_matthes_chain()
	test_homestead_and_register()

	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func fresh(done: Array, season := GameClock.Season.SUMMER, hour := 10) -> void:
	NewGame.reset()
	GameClock.paused = true
	GameClock.season = season
	GameClock.day = 5
	GameClock.minutes = hour * 60
	QuestLog.completed.append_array(done)
	QuestLog.changed.emit()


func texts(lines: Array[Dictionary]) -> String:
	return "\n".join(lines.map(func(l: Dictionary) -> String: return str(l.text)))


func test_data() -> void:
	for id: String in CHAIN:
		check(QuestLog.get_quest(id) != null, "%s is in the quest list" % id)
	var arrow := QuestLog.get_quest("salathe_lost_arrow")
	var chimney := QuestLog.get_quest("salathe_five_days")
	var inch := QuestLog.get_quest("matthes_inch_a_day")
	var ice := QuestLog.get_quest("matthes_little_ice_age")
	check(arrow.giver == "john_salathe" and Array(arrow.requires) == ["salathe_steel"], "The Lost Arrow opens at the Hard Steel rung")
	check("johnson_astroman" in chimney.requires and "salathe_lost_arrow" in chimney.requires, "Five Days in the Chimney opens at the Astroman rung, with the wall gear")
	check(inch.giver == "francois_matthes" and "muir_glacier" in inch.requires and inch.offered_in == 6, "An Inch a Day opens after Living Ice, in summer and fall")
	check(Array(ice.requires) == ["matthes_inch_a_day"] and ice.offered_in == 6 and not ice.out_of_season.is_empty(), "The Little Ice Age follows it, and says when to come back")
	for quest: QuestData in [arrow, chimney, inch, ice]:
		check(not quest.main_line and not quest.press_line and not quest.guardian_line, "%s is a side story" % quest.id)
		check(quest.steps.size() >= 1 and quest.intro.size() >= 3 and quest.intro.size() <= 4, "%s has an intro of three or four lines" % quest.id)
	check(arrow.steps.size() + chimney.steps.size() >= 6 and inch.steps.size() + ice.steps.size() >= 3, "each chain has several steps")
	# every sight is a node in a real region, and its quest waits on it
	for sight: Dictionary in QuestSights.SIGHTS:
		if sight.get("night", false):
			continue
		var path := "res://scenes/regions/%s.tscn" % sight.region
		var has_node := FileAccess.file_exists(path) and FileAccess.get_file_as_string(path).contains("[node name=\"%s\"" % sight.node)
		check(has_node, "%s is seen from %s in %s" % [sight.event, sight.node, sight.region])
		var quest := QuestLog.get_quest(sight.quest)
		var wanted := str(sight.get("round", sight.event))
		check(quest != null and quest.steps.any(func(s: Dictionary) -> bool: return s.get("type") == "unlocked" and s.get("ability") == wanted),
			"%s has a step that waits on %s" % [sight.quest, wanted])
	check(QuestSights.round_sights("old_ice_round").size() == 3 and QuestSights.ROUNDS.has("old_ice_round"), "the old ice's round is three places")
	# the regions these chains give a reason to visit had none before
	for region: String in ["yosemite_point", "donohue_pass", "tioga_pass", "gaylor_lakes", "mono_pass"]:
		check(not QuestSights.in_region(region).is_empty(), "%s has something a quest sends you to see" % region)


## House style for every new line (docs/WRITING.md).
func test_writing() -> void:
	for id: String in CHAIN:
		var quest := QuestLog.get_quest(id)
		var spoken: Array[String] = []
		spoken.append_array(Array(quest.intro))
		spoken.append_array(Array(quest.outro))
		spoken.append_array(Array(quest.out_of_season))
		var own: Array[String] = spoken.duplicate()
		for step: Dictionary in quest.steps:
			var objective := str(step.objective)
			check(objective.length() <= 80, "%s: objective fits (%d): %s" % [id, objective.length(), objective])
			spoken.append(str(step.reminder))
			own.append(str(step.reminder))
			for line in step.get("done", []):
				spoken.append(str(line))
				if step.get("type") != "talk":
					own.append(str(line))
		var long := spoken.filter(func(t: String) -> bool: return t.length() > PAGE_CHARS)
		check(long.is_empty(), "%s: no line is longer than the dialogue box (%s)" % [id, long])
		var dashed := spoken.filter(func(t: String) -> bool: return t.contains("—") or t.contains("–"))
		check(dashed.is_empty(), "%s: no em or en dashes" % id)
		if quest.giver == "john_salathe":
			# Salathé never contracts (a short year like '46 is not one)
			var contraction := RegEx.new()
			contraction.compile("[A-Za-z]'(s|t|ll|re|ve|d|m)\\b")
			var slips := own.filter(func(t: String) -> bool: return contraction.search(t.replace("Salathé's", "").replace("John's", "")) != null)
			check(slips.is_empty(), "%s: Salathé's own lines have no contractions (%s)" % [id, slips])
	for sight: Dictionary in QuestSights.SIGHTS:
		check(not str(sight.note).contains("—") and str(sight.note).length() <= 260, "%s's note is one HUD message, no dashes" % sight.event)


## Arrives in [param region_id], as walking or driving there does.
func go(region_id: String) -> void:
	if world.region and world.region.region_id == region_id:
		return
	world._enter_region(region_id, "arrival")
	for _i in 600:
		await get_tree().process_frame
		if not world._busy and world.region and world.region.region_id == region_id:
			break


## Puts the player by [param node_name] in [param region_id] and waits for
## the watcher to notice (or for [param frames] to pass).
func stand_at(region_id: String, node_name: String, ability: String, frames := 240) -> void:
	await go(region_id)
	var node := world.region.find_child(node_name, true, false) as Node2D
	check(node != null, "%s has %s to stand by" % [region_id, node_name])
	if node == null:
		return
	world.player.global_position = node.global_position + Vector2(0, 28)
	for _i in frames:
		await get_tree().process_frame
		if QuestLog.is_unlocked(ability):
			break


func test_salathe_chain() -> void:
	fresh(["clark_register", "shop_guidebook", "shop_outfit", "partner_apron", "clark_cave", "leonard_belay", "eichorn_apron", "eichorn_spires"])
	check(QuestLog.available_from("john_salathe").id == "salathe_steel", "before Hard Steel, Salathé offers only Hard Steel")
	QuestLog.completed.append("salathe_steel")
	check(QuestLog.available_from("john_salathe").id == "salathe_lost_arrow", "after Hard Steel he offers The Lost Arrow")
	var cams := Gear.have("cam")
	var lines := QuestLog.talk_to("john_salathe")
	check(QuestLog.active.get("salathe_lost_arrow") == 0 and texts(lines).contains("New quest: The Lost Arrow"), "talking to him starts it")
	# the map follows the step up to Yosemite Point
	var target := QuestTarget.for_quest(QuestLog.get_quest("salathe_lost_arrow"))
	check(target.get("region") == "yosemite_point", "the map points at Yosemite Point (%s)" % target.get("region"))
	lines = QuestLog.talk_to("john_salathe")
	check(texts(lines).contains("falls trail") and QuestLog.active.get("salathe_lost_arrow") == 0, "until you've been, he says where to go")
	# standing at the railing in the real World marks the sight
	await go("yosemite_point")
	var railing := world.region.find_child("YosemitePointSign", true, false) as Node2D
	check(railing != null and Tracker._step_spot(world.region, "salathe_lost_arrow") == world.region.to_local(railing.global_position),
		"once you're up there the tracker points at the railing")
	check(not QuestLog.is_unlocked("saw_lost_arrow"), "arriving isn't seeing: you have to walk out to the point")
	await stand_at("yosemite_point", "YosemitePointSign", "saw_lost_arrow")
	check(QuestLog.is_unlocked("saw_lost_arrow"), "standing at Yosemite Point's railing, you see the Lost Arrow")
	target = QuestTarget.for_quest(QuestLog.get_quest("salathe_lost_arrow"))
	check(target.get("region") == "yosemite_village", "then the map points back at Salathé in Camp 4 (%s)" % target.get("region"))
	lines = QuestLog.talk_to("john_salathe")
	check(QuestLog.active.get("salathe_lost_arrow") == 1 and texts(lines).contains("Dick Leonard"), "he tells 1946 and sends you to Dick Leonard")
	lines = QuestLog.talk_to("dick_leonard")
	check(QuestLog.active.get("salathe_lost_arrow") == 2 and texts(lines).contains("nightmare"), "Leonard tells of the rope over the tip")
	lines = QuestLog.talk_to("john_salathe")
	check(QuestLog.is_completed("salathe_lost_arrow"), "telling Salathé finishes The Lost Arrow")
	check(Gear.have("cam") == cams + 1, "he gives one more cam from the axle")
	check(Camp.has("anvil") and lines[-1].text.contains("For your homestead") and lines[-1].text.contains("anvil"), "and his anvil stands by the gear tent (%s)" % lines[-1].text)
	check(RegisterPages.on_completed("salathe_lost_arrow").is_empty(), "the first story writes no page yet")

	# the second story waits for the wall gear from Astroman
	check(QuestLog.available_from("john_salathe") == null, "Five Days in the Chimney waits on Astroman")
	QuestLog.completed.append_array(["robbins_clean", "johnson_astroman"])
	check(QuestLog.available_from("john_salathe").id == "salathe_five_days", "after Astroman he offers Five Days in the Chimney")
	cams = Gear.have("cam")
	Inventory.items.clear()
	lines = QuestLog.talk_to("john_salathe")
	check(QuestLog.active.get("salathe_five_days") == 0, "it starts")
	lines = QuestLog.talk_to("john_salathe")
	check(QuestLog.active.get("salathe_five_days") == 0 and texts(lines).contains("Five days of food"), "with an empty pack he asks again")
	Inventory.add("dried_apples", 6)
	check(FoodDB.carried_energy() >= 60, "six bags of dried apples are five days' food (%d)" % FoodDB.carried_energy())
	lines = QuestLog.talk_to("john_salathe")
	check(QuestLog.active.get("salathe_five_days") == 1 and Inventory.count("dried_apples") == 6, "he looks at the food, takes none, and sends you to Royal Robbins")
	check(QuestTarget.for_quest(QuestLog.get_quest("salathe_five_days")).get("region") == "the_ahwahnee", "the map points at Robbins at the Ahwahnee")
	lines = QuestLog.talk_to("royal_robbins")
	check(QuestLog.active.get("salathe_five_days") == 2 and texts(lines).contains("Salathé Wall"), "Robbins tells how the Salathé Wall got its name")
	GameClock.minutes = 14 * 60
	lines = QuestLog.talk_to("john_salathe")
	check(QuestLog.active.get("salathe_five_days") == 2 and texts(lines).contains("evening"), "in the afternoon he says to come to the fire in the evening")
	GameClock.minutes = 20 * 60
	lines = QuestLog.talk_to("john_salathe")
	check(QuestLog.is_completed("salathe_five_days"), "at the fire after seven he tells the five days")
	check(texts(lines).contains("New in the Register: a page from John Salathé."), "it writes his page in the Register")
	check(Gear.have("cam") == cams + 1 and Camp.has("wall_hammer"), "a cam, and his wall hammer for the gear tent")
	# he's at the Camp 4 fire at that hour on an ordinary day
	var routine: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/park/routines.json"))
	var day: Array = routine.get("john_salathe", {}).get("yosemite_village", {}).get("day", [])
	check(day.has("19:00 camp_4_fire fire") and day.has("22:00 camp_4 bed"), "Salathé sits at the Camp 4 fire from 7 to 10 PM")


func test_matthes_chain() -> void:
	var before := ["clark_register", "shop_guidebook", "shop_outfit", "partner_apron", "clark_cave", "leonard_belay", "eichorn_apron",
		"eichorn_spires", "salathe_steel", "robbins_clean", "johnson_astroman", "robbins_roof", "tabuce_acorns", "tabuce_chuckah",
		"harding_summit", "muir_cathedral", "matthes_reading_ice", "matthes_glacial_erratic", "matthes_highest_camp",
		"muir_soda_springs", "muir_valley_under_water", "muir_cassiope", "muir_south_dome", "matthes_tenaya_polish"]
	fresh(before, GameClock.Season.SUMMER)
	check(QuestLog.available_from("francois_matthes") == null, "before Living Ice, Matthes has nothing new")
	QuestLog.completed.append("muir_glacier")
	GameClock.season = GameClock.Season.WINTER
	check(QuestLog.available_from("francois_matthes") == null, "in winter he holds An Inch a Day back")
	var lines := QuestLog.talk_to("francois_matthes")
	check(texts(lines).contains("Tioga Road"), "and says to come back when the Tioga Road is open (%s)" % texts(lines))
	GameClock.season = GameClock.Season.SUMMER
	lines = QuestLog.talk_to("francois_matthes")
	check(QuestLog.active.get("matthes_inch_a_day") == 0, "in summer it starts")
	check(QuestTarget.for_quest(QuestLog.get_quest("matthes_inch_a_day")).get("region") == "tuolumne_meadows", "the map points at Muir in Tuolumne")
	lines = QuestLog.talk_to("john_muir")
	check(QuestLog.active.get("matthes_inch_a_day") == 1 and texts(lines).contains("forty-seven inches"), "Muir tells how his stakes moved")
	check(QuestTarget.for_quest(QuestLog.get_quest("matthes_inch_a_day")).get("region") == "donohue_pass", "then it points at the Maclure, under Donohue Pass")
	# on the ice without the tools: nothing, and a line saying why
	Gear.owned.erase("ice_axe")
	Gear.owned.erase("crampons")
	await stand_at("donohue_pass", "MaclureSign", "maclure_line_sighted", 60)
	check(not QuestLog.is_unlocked("maclure_line_sighted"), "without an ice axe and crampons the line can't be sighted")
	var sign_node := world.region.find_child("MaclureSign", true, false) as Node2D
	world.player.global_position = sign_node.global_position + Vector2(0, 600)
	for _i in 40:
		await get_tree().process_frame
	Gear.add("ice_axe")
	Gear.add("crampons")
	check(Gear.carried("ice_axe") > 0 and Gear.carried("crampons") > 0, "Muir's axe and crampons go in the gear bag")
	await stand_at("donohue_pass", "MaclureSign", "maclure_line_sighted")
	check(QuestLog.is_unlocked("maclure_line_sighted"), "with them, you sight along Muir's line on the Maclure")
	lines = QuestLog.talk_to("francois_matthes")
	check(QuestLog.is_completed("matthes_inch_a_day") and Camp.has("range_pole"), "Matthes enters the measurement and gives you a range pole")
	check(lines[-1].text.contains("For your homestead"), "the reward is for the homestead (%s)" % lines[-1].text)

	# The Little Ice Age: three places, any order
	lines = QuestLog.talk_to("francois_matthes")
	var quest := QuestLog.get_quest("matthes_little_ice_age")
	check(QuestLog.active.get(quest.id) == 0, "The Little Ice Age starts next")
	check(QuestLog.objective_text(quest).ends_with("(0 of 3)"), "the quest list counts the places (%s)" % QuestLog.objective_text(quest))
	check(QuestTarget.for_quest(quest).get("region") == "tioga_pass", "the map points at Dana Meadows first")
	# out of order: Mono Pass first
	await stand_at("mono_pass", "MonoPassSign", "saw_mono_pass_ice")
	check(QuestLog.is_unlocked("saw_mono_pass_ice") and not QuestLog.is_unlocked("old_ice_round"), "Mono Pass counts, seen first")
	check(QuestLog.objective_text(quest).ends_with("(1 of 3)"), "one of three (%s)" % QuestLog.objective_text(quest))
	check(QuestTarget.for_quest(quest).get("region") == "tioga_pass", "the map still points at Dana Meadows")
	await stand_at("tioga_pass", "DanaMeadowsSign", "saw_dana_kettles")
	check(QuestLog.is_unlocked("saw_dana_kettles"), "the kettle ponds in Dana Meadows")
	check(QuestTarget.for_quest(quest).get("region") == "gaylor_lakes", "then the map points at Gaylor Lakes (%s)" % QuestTarget.for_quest(quest).get("region"))
	lines = QuestLog.talk_to("francois_matthes")
	check(QuestLog.active.get(quest.id) == 0 and texts(lines).contains("Gaylor"), "with one to go he says where they are")
	await stand_at("gaylor_lakes", "UpperGaylorSign", "saw_gaylor_basin")
	check(QuestLog.is_unlocked("saw_gaylor_basin") and QuestLog.is_unlocked("old_ice_round"), "Upper Gaylor Lake is the third, and the round is done")
	check(QuestLog.objective_text(quest).contains("Tell François Matthes"), "the quest list says who to tell (%s)" % QuestLog.objective_text(quest))
	check(QuestTarget.for_quest(quest).get("region") == "geology_hut", "and the map points back at Matthes (%s)" % QuestTarget.for_quest(quest).get("region"))
	lines = QuestLog.talk_to("francois_matthes")
	check(QuestLog.is_completed(quest.id) and texts(lines).contains("Little Ice Age"), "he names the Little Ice Age")
	check(texts(lines).contains("New in the Register: a page from François Matthes."), "and it goes in the Register")
	check(Camp.has("glacier_chart"), "his glacier chart is pinned up by your gear tent")
	check(QuestLog.available_from("francois_matthes") == null, "and that's the end of the chain")


func test_homestead_and_register() -> void:
	for id: String in ["anvil", "wall_hammer", "range_pole", "glacier_chart"]:
		var piece := Camp.get_piece(id)
		check(not piece.is_empty() and piece.has("at") and CampPiece.FOOTPRINT.has(id), "%s is a gear tent fitting with a footprint" % id)
	# no two fittings stand on each other
	var fittings := Camp.GEAR_TENT.filter(func(p: Dictionary) -> bool: return p.has("at"))
	for i in fittings.size():
		for j in range(i + 1, fittings.size()):
			var a: Dictionary = fittings[i]
			var b: Dictionary = fittings[j]
			if not (a.id in ["anvil", "wall_hammer", "range_pole", "glacier_chart"] or b.id in ["anvil", "wall_hammer", "range_pole", "glacier_chart"]):
				continue
			var gap: Vector2 = (a.at - b.at).abs()
			var room: Vector2 = (CampPiece.FOOTPRINT.get(a.id, Vector2.ZERO) + CampPiece.FOOTPRINT.get(b.id, Vector2.ZERO)) / 2.0
			check(gap.x > room.x or gap.y > room.y + 8.0, "%s and %s stand apart" % [a.id, b.id])
	QuestLog.completed.append_array(["salathe_lost_arrow", "salathe_five_days"])
	var pages := RegisterPages.written().filter(func(p: Dictionary) -> bool: return p.by in ["John Salathé", "François Matthes"])
	var mine := pages.filter(func(p: Dictionary) -> bool: return str(p.text).contains("Lost Arrow") or str(p.text).contains("Little Ice Age"))
	check(mine.size() == 2 and mine.all(func(p: Dictionary) -> bool: return str(p.history) != "" and not p.notes.is_empty()), "both chains leave a page with a source note and a margin note")
