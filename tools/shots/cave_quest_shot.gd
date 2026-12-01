extends Node
## Screenshots of Something Behind the Ahwahnee (QuestLog.CAVE_QUEST), the
## trunk's first mystery: Clark's hint, finding the stacked-shut cave, his
## telling of the sleeping Guardian, the stones that won't give, his "learn
## more", and the Quests tab's story of what the cave waits on. Each talk is
## shot line by line (cave_<beat>_<n>.png). Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/cave_quest_shot.tscn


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


func _save(dir: String, shot: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/cave_%s.png" % [dir, shot])
	print("saved ", shot)


## Talks to Clark and shoots each line of what he says.
func _talk_to_clark(world: Node, dir: String, beat: String) -> void:
	var clark: NPC = null
	for npc: Node in world.region.find_children("*", "NPC", true, false):
		if (npc as NPC).character and (npc as NPC).character.id == "galen_clark":
			clark = npc
	if clark == null:
		print("no Clark here")
		return
	world.player.global_position = clark.global_position + Vector2(0, 28)
	world.player.facing = Vector2i.UP
	world._camera().reset_smoothing()
	await _frames(10)
	clark.interact(world.player)
	for n in 12:
		await _frames(30)
		var box := _box()
		if box == null:
			break
		box.reveal_all()
		await _frames(2)
		_save(dir, "%s_%d" % [beat, n])
		box.press()
	await _frames(10)


## Stands at the cave behind the Ahwahnee, looks, and shoots what it says.
func _at_the_cave(world: Node, dir: String, beat: String) -> void:
	await world.go_to_region("the_ahwahnee", "cave_mouth")
	GameClock.minutes = 11 * 60
	await _frames(30)
	var mouth: GuardianGap = world.region.find_child("GuardianCaveMouth", true, false)
	world.player.global_position = mouth.global_position + Vector2(0, 30)
	world.player.facing = Vector2i.UP
	world._camera().reset_smoothing()
	MapFog.untrack()
	await _frames(240)
	_save(dir, beat + "_view")
	mouth.interact(world.player)
	await _frames(20)
	_save(dir, beat)
	world.hud.message_label.modulate.a = 0.0
	await _frames(60)


func _ready() -> void:
	SaveManager.save_path = "user://cave_quest_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var dir := _env("SHOT_DIR", "user://")
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await _frames(2)
	NewGame.reset()
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 2
	GameClock.minutes = 11 * 60
	GameClock.paused = true
	for id: String in ["clark_register", "shop_guidebook", "shop_outfit", "partner_apron"]:
		QuestLog.completed.append(id)
	QuestLog.heard_beats.append("galen_clark:partner_apron")
	QuestLog.unlocks.append(Guidebook.ABILITY)
	await world.go_to_region("lamon_homestead", "arrival")
	await _frames(30)
	await _talk_to_clark(world, dir, "1_hint")
	await _at_the_cave(world, dir, "2_found")
	await world.go_to_region("lamon_homestead", "arrival")
	await _frames(30)
	await _talk_to_clark(world, dir, "3_reveal")
	await _at_the_cave(world, dir, "4_wont_give")
	await world.go_to_region("lamon_homestead", "arrival")
	await _frames(30)
	await _talk_to_clark(world, dir, "5_learn_more")
	var journal: Journal = get_tree().get_first_node_in_group("journal")
	journal.open(Journal.Tab.QUESTS)
	await _frames(20)
	_save(dir, "6_quests_tab")
	journal.close()
	print("done: ", QuestLog.is_completed(QuestLog.CAVE_QUEST))
	SaveManager.delete_save()
	get_tree().quit()
