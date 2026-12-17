extends Node
## Plays the two chains added up the gear ladder in the real game, with a
## window, and photographs them: John Salathé's "The Lost Arrow" and "Five
## Days in the Chimney", and François Matthes's "An Inch a Day" and "The
## Little Ice Age". Every conversation goes through the real NPC and the
## real dialogue box and is shot line by line (ladder_<beat>_<n>.png); each
## sight is stood at in its own area until QuestSights marks it; then the
## Quests tab, the park map with the quest followed, and the gear tent with
## the four fittings. Travel between areas is skipped (go_to_region).
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/gear_ladder_chains_shot.tscn
## It prints "done: true" when all four quests finished.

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
	get_viewport().get_texture().get_image().save_png("%s/ladder_%s.png" % [dir, shot])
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


func _ready() -> void:
	SaveManager.save_path = "user://gear_ladder_chains_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	dir = _env("SHOT_DIR", "user://")
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await _frames(2)
	NewGame.reset()
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 6
	GameClock.minutes = 10 * 60
	GameClock.paused = true
	QuestLog.unlocks.append(Guidebook.ABILITY)
	var done := ["clark_register", "shop_guidebook", "shop_outfit", "partner_apron", "clark_cave", "leonard_belay",
		"eichorn_apron", "eichorn_spires", "salathe_steel", "tabuce_acorns", "tabuce_chuckah"]
	QuestLog.completed.append_array(done)
	# nobody has news to tell first
	for who: CharacterData in QuestLog.CHARACTERS:
		for beat: Dictionary in who.story_beats:
			QuestLog.heard_beats.append("%s:%s" % [who.id, beat.after])

	# --- John Salathé: The Lost Arrow ---
	await _go("yosemite_village", 10)
	await _talk("john_salathe", "a1_offer")
	_follow("salathe_lost_arrow")
	await _quests_tab("a2_quests_tab")
	await _map("a3_map")
	await _go("yosemite_point", 13)
	_follow("salathe_lost_arrow")
	await _see("YosemitePointSign", "saw_lost_arrow", "a4_yosemite_point")
	await _go("yosemite_village", 16)
	await _talk("john_salathe", "a5_1946")
	await _talk("dick_leonard", "a6_leonard")
	await _talk("john_salathe", "a7_done")

	# --- Five Days in the Chimney ---
	QuestLog.completed.append_array(["robbins_clean", "johnson_astroman"])
	Gear.add("ascenders", 2)
	Gear.add("portaledge")
	Inventory.add("dried_apples", 6)
	await _go("yosemite_village", 10)
	await _talk("john_salathe", "b1_offer")
	await _talk("john_salathe", "b2_food")
	await _go("the_ahwahnee", 12)
	await _talk("royal_robbins", "b3_robbins")
	await _go("yosemite_village", 20)
	await _talk("john_salathe", "b4_fire")

	# --- François Matthes: An Inch a Day ---
	QuestLog.completed.append_array(["robbins_roof", "harding_summit", "muir_cathedral", "muir_glacier", "matthes_reading_ice",
		"matthes_glacial_erratic", "matthes_highest_camp", "muir_soda_springs", "muir_valley_under_water", "muir_cassiope", "muir_south_dome"])
	Park.unlock_hub("tuolumne_meadows")
	await _go("geology_hut", 10)
	await _talk("francois_matthes", "c1_offer")
	await _go("tuolumne_meadows", 12)
	await _talk("john_muir", "c2_muir")
	_follow("matthes_inch_a_day")
	await _map("c3_map")
	await _go("donohue_pass", 14)
	_follow("matthes_inch_a_day")
	# first without the tools, then with them
	var maclure := world.region.find_child("MaclureSign", true, false) as Node2D
	world.player.global_position = maclure.global_position + Vector2(0, 28)
	world._camera().reset_smoothing()
	for i in 400:
		await get_tree().process_frame
		if str(world.hud.message_label.text).contains("ice axe") and world.hud.message_label.modulate.a > 0.9:
			break
	_save("c4_maclure_no_tools")
	await _frames(240)
	Gear.add("ice_axe")
	Gear.add("crampons")
	await _see("MaclureSign", "maclure_line_sighted", "c5_maclure")
	await _go("geology_hut", 16)
	await _talk("francois_matthes", "c6_done")

	# --- The Little Ice Age ---
	await _talk("francois_matthes", "d1_offer")
	_follow("matthes_little_ice_age")
	await _quests_tab("d2_quests_tab")
	await _go("tioga_pass", 10)
	_follow("matthes_little_ice_age")
	await _see("DanaMeadowsSign", "saw_dana_kettles", "d3_dana_meadows")
	await _map("d4_map_next")
	await _go("gaylor_lakes", 12)
	_follow("matthes_little_ice_age")
	await _see("UpperGaylorSign", "saw_gaylor_basin", "d5_gaylor")
	await _go("mono_pass", 15)
	_follow("matthes_little_ice_age")
	await _see("MonoPassSign", "saw_mono_pass_ice", "d6_mono_pass")
	await _quests_tab("d7_quests_tab_done")
	await _go("geology_hut", 17)
	await _talk("francois_matthes", "d8_done")

	# --- what they leave at home ---
	MapFog.untrack()
	await _go("lamon_homestead", 11)
	world.player.global_position = GearTent.POS + Vector2(70, 96)
	world.player.facing = Vector2i.UP
	world._camera().reset_smoothing()
	await _frames(60)
	_save("e1_gear_tent")
	var journal: Journal = get_tree().get_first_node_in_group("journal")
	journal.open(Journal.Tab.JOURNAL)
	await _frames(20)
	_save("e2_journal")
	journal.close()
	print("done: ", ["salathe_lost_arrow", "salathe_five_days", "matthes_inch_a_day", "matthes_little_ice_age"].all(QuestLog.is_completed))
	SaveManager.delete_save()
	get_tree().quit()
