extends Node
## Plays the three summer High Sierra chains in the real game, with a
## window, and photographs them: Michael Kochakji's "No Such Address" and
## "The Road Silver Built", John Muir's "The Great Tuolumne Cañon", Greg's
## "Fish Where There Weren't Any" and Joseph Grinnell's "The Silent Shore".
## Every conversation goes through the real NPC and dialogue box and is shot
## line by line (summer_<beat>_<n>.png); each sight is stood at until
## QuestSights marks it; each trip's night is slept at a real backcountry
## camp. Travel between areas is skipped (go_to_region).
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/summer_high_sierra_shot.tscn
## It prints "done: true" when all five quests finished.

var world: Node
var dir := ""


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _box() -> DialogueBox:
	for child in get_tree().root.get_children():
		if child is DialogueBox and not child.is_queued_for_deletion():
			return child
	return null


func _save(shot: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/summer_%s.png" % [dir, shot])
	print("saved ", shot)


func _go(region_id: String, hour := -1) -> void:
	if hour >= 0:
		GameClock.minutes = hour * 60
	await world.go_to_region(region_id, "arrival")
	await _frames(30)


## Talks to [param who] in the area you're in, shooting each line.
func _talk(who: String, beat: String) -> void:
	var found: NPC = null
	for npc: Node in world.region.find_children("*", "NPC", true, false):
		if (npc as NPC).character and (npc as NPC).character.id == who and (npc as NPC).visible:
			found = npc
	if found == null:
		print("nobody called %s in %s" % [who, world.region.region_id])
		return
	world.player.global_position = found.global_position + Vector2(0, 28)
	world.player.facing = Vector2i.UP
	world._camera().reset_smoothing()
	await _frames(12)
	found.interact(world.player)
	for n in 16:
		await _frames(24)
		var box := _box()
		if box == null:
			break
		box.reveal_all()
		await _frames(2)
		_save("%s_%d" % [beat, n])
		box.press()
	await _frames(10)


## Walks out to [param node_name] and waits for the sight to be marked.
func _see(node_name: String, ability: String, beat: String) -> void:
	var node := world.region.find_child(node_name, true, false) as Node2D
	world.player.global_position = node.global_position + Vector2(-200, 60)
	world._camera().reset_smoothing()
	await _frames(40)
	_save(beat + "_arriving")
	world.player.global_position = node.global_position + Vector2(0, 28)
	world.player.facing = Vector2i.UP
	world._camera().reset_smoothing()
	for i in 200:
		await get_tree().process_frame
		if QuestLog.is_unlocked(ability):
			break
	await _frames(20)
	_save(beat)
	print(ability, ": ", QuestLog.is_unlocked(ability))
	await _frames(60)


func _follow(quest_id: String) -> void:
	var quest := QuestLog.get_quest(quest_id)
	var target := QuestTarget.for_quest(quest)
	MapFog.untrack()
	MapFog.track({"kind": "quest", "id": quest.id, "label": quest.title, "lonlat": MapFog.region_lonlat(str(target.region)), "region": str(target.region)})


func _quests_tab(beat: String) -> void:
	var journal: Journal = get_tree().get_first_node_in_group("journal")
	journal.open(Journal.Tab.QUESTS)
	await _frames(20)
	_save(beat)
	journal.close()
	await _frames(5)


func _map(beat: String) -> void:
	world.open_map()
	var map: ParkMap = world.park_map
	map._tab = ParkMap.Tab.PARK
	map._refresh()
	await _frames(20)
	_save(beat)
	map.close()
	await _frames(5)


## Sleeps at the backcountry camp in the area you're in, and shoots the morning.
func _night(beat: String) -> void:
	var camps: Array = world.region.find_children("*", "BackcountryCamp", true, false)
	var spot := str(camps[0].wake_spot) if not camps.is_empty() else "camp"
	GameClock.minutes = 20 * 60
	GameClock.paused = false
	var day := GameClock.day
	world.sleep(false, spot)
	# turn past the day's page that sleeping shows, until it's morning
	for i in 1200:
		await get_tree().process_frame
		for page in get_tree().root.find_children("*", "DaySummary", true, false):
			if page.is_open():
				page.press()
		if GameClock.day != day and not world._busy:
			break
	GameClock.paused = true
	await _frames(30)
	_save(beat)
	await _frames(60)


func _ready() -> void:
	SaveManager.save_path = "user://summer_high_sierra_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	dir = _env("SHOT_DIR", "user://")
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await _frames(2)
	NewGame.reset()
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 18
	GameClock.minutes = 10 * 60
	GameClock.paused = true
	QuestLog.unlocks.append(Guidebook.ABILITY)
	QuestLog.completed.append_array(["clark_register", "shop_guidebook", "shop_outfit", "partner_apron", "clark_cave", "leonard_belay",
		"eichorn_apron", "eichorn_spires", "hodges_patrol", "hodges_first_night", "kochakji_general_delivery", "kochakji_camp_mail",
		"kochakji_sign_raid", "greg_first_rod", "greg_beach_ball", "enid_press", "grinnell_field_notes", "muir_cathedral", "muir_glacier",
		"muir_soda_springs", "muir_valley_under_water", "muir_cassiope", "muir_south_dome", "anderson_half_dome", "anderson_cables",
		"grinnell_life_zones", "hodges_herbarium", "hodges_canyon", "enid_rim", "grinnell_century", "clark_guardian_rounds",
		"matthes_reading_ice", "matthes_inch_a_day", "matthes_little_ice_age", "ansel_brownie", "ansel_monolith", "ansel_high_country"])
	for who: CharacterData in QuestLog.CHARACTERS + QuestLog.STAFF:
		for beat: Dictionary in who.story_beats:
			QuestLog.heard_beats.append("%s:%s" % [who.id, beat.after])
	Park.unlock_hub("tuolumne_meadows")
	Gear.add(Backcountry.CANISTER)
	Inventory.add(Backcountry.PERMIT)
	Gear.add("fly_rod")

	# --- The Tioga mines ---
	await _go("tuolumne_store", 10)
	await _talk("michael_kochakji", "a1_offer")
	_follow("kochakji_dead_letter")
	await _go("tioga_pass", 12)
	await _see("GaylorTrailheadSign", "saw_gaylor_trailhead", "a2_trailhead")
	await _go("gaylor_lakes", 13)
	_follow("kochakji_dead_letter")
	await _see("GreatSierraCabin", "saw_great_sierra_cabin", "a2_great_sierra_cabin")
	await _go("tuolumne_store", 16)
	await _talk("michael_kochakji", "a3_done")
	await _talk("michael_kochakji", "a4_road_offer")
	await _go("tioga_pass", 10)
	_follow("kochakji_wagon_road")
	await _see("TiogaRoadSign", "saw_wagon_grade", "a5_tioga_pass")
	await _go("mono_pass", 13)
	_follow("kochakji_wagon_road")
	await _see("GoldenCrownCabin0", "saw_golden_crown", "a6_golden_crown")
	await _map("a7_map")
	await _go("white_wolf", 15)
	_follow("kochakji_wagon_road")
	await _see("OldTiogaRoadSign", "saw_white_wolf_road", "a8_white_wolf")
	await _go("may_lake", 18)
	Inventory.add("pilot_bread", 2)
	await _night("a9_may_lake_morning")
	Inventory.items.clear()
	await _go("tuolumne_store", 11)
	await _talk("michael_kochakji", "a10_done")

	# --- Down the Grand Canyon of the Tuolumne ---
	Inventory.add("pilot_bread", 5)
	await _go("tuolumne_meadows", 9)
	await _talk("john_muir", "b1_offer")
	await _talk("john_muir", "b2_packed")
	await _go("grand_canyon_tuolumne", 12)
	_follow("muir_tuolumne_canyon")
	await _see("WaterwheelFallsSign", "saw_waterwheels", "b3_waterwheel")
	await _go("pate_valley", 17)
	_follow("muir_tuolumne_canyon")
	await _see("PateValleySign", "saw_pate_valley", "b4_pate_valley")
	await _night("b5_canyon_morning")
	await _map("b6_map")
	await _go("white_wolf", 15)
	_follow("muir_tuolumne_canyon")
	await _see("WhiteWolfSign", "out_at_white_wolf", "b7_white_wolf")
	await _go("tuolumne_meadows", 10)
	await _talk("john_muir", "b8_trip_done")
	await _go("hetch_hetchy", 14)
	_follow("muir_tuolumne_canyon")
	await _see("DamSign", "saw_tuolumne_dammed", "b9_dam")
	await _go("tuolumne_meadows", 10)
	await _talk("john_muir", "b10_done")

	# --- The frogs and the trout ---
	Inventory.items.clear()
	await _go("curry_village", 12)
	await _talk("greg", "c1_offer")
	await _go("ten_lakes", 15)
	_follow("greg_high_lakes")
	await _see("TenLakesSign", "saw_ten_lakes", "c2_ten_lakes")
	Inventory.add("pilot_bread", 2)
	await _night("c3_ten_lakes_morning")
	await _go("mcgee_lake", 11)
	await _see("McGeeLakeSign", "saw_mcgee_lake", "c4_mcgee")
	await _go("sunrise_lakes", 14)
	await _see("UpperLakeSign", "saw_sunrise_lakes", "c5_sunrise")
	await _go("ostrander_lake", 17)
	_follow("greg_high_lakes")
	await _see("OstranderLakeSign", "saw_ostrander_lake", "c6_ostrander")
	await _go("curry_village", 12)
	await _talk("greg", "c7_lakes_done")
	Inventory.add("brook_trout", 2)
	await _talk("greg", "c8_trout")
	var at := "yosemite_museum" if QuestTarget.region_of("joseph_grinnell") == "yosemite_museum" else QuestTarget.region_of("joseph_grinnell")
	await _go(at, 10)
	await _talk("joseph_grinnell", "d1_offer")
	await _go("sunrise_lakes", 13)
	_follow("grinnell_silent_shore")
	await _see("wild_mountain_tarn", "saw_frog_tarn", "d2_tarn")
	await _go(at, 10)
	await _talk("joseph_grinnell", "d3_found")
	await _go("curry_village", 12)
	await _talk("greg", "d4_greg")
	await _go(at, 10)
	await _talk("joseph_grinnell", "d5_done")

	# --- what they leave at home ---
	MapFog.untrack()
	await _go("lamon_homestead", 11)
	world.player.global_position = GearTent.POS + Vector2(40, 110)
	world.player.facing = Vector2i.UP
	world._camera().reset_smoothing()
	await _frames(60)
	_save("e1_gear_tent")
	print("done: ", ["kochakji_dead_letter", "kochakji_wagon_road", "muir_tuolumne_canyon", "greg_high_lakes", "grinnell_silent_shore"].all(QuestLog.is_completed))
	SaveManager.delete_save()
	get_tree().quit()
