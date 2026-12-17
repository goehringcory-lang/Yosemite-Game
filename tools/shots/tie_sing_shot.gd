extends Node
## Photographs Tie Sing's kitchen (TieSingKitchen) as a player meets it: the
## Survey camp at Ostrander Lake by day, Tie Sing talking under the cook fly,
## the stove's menu with the plum pudding, the camp at night, Matthes at his
## plane table on Taft Point with lunch, and the cabin with the linen cloth,
## the sourdough crock and the field sheet. Needs a window (not --headless).
## Run: SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/tie_sing_shot.tscn


func _ready() -> void:
	SaveManager.save_path = "user://tie_sing_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	NewGame.reset()
	for id in ["clark_register", "eichorn_apron", "hodges_first_night", "degnan_bread", "muir_cathedral", "matthes_reading_ice",
			"matthes_glacial_erratic", "matthes_highest_camp", "tie_sing_survey_cook"]:
		QuestLog.completed.append(id)
	QuestLog.active["tie_sing_bread"] = 3
	Recipes.learn("plum_pudding")
	Inventory.add("dried_apples", 2)
	Inventory.add("dried_apricots", 1)
	Inventory.add("pilot_bread", 1)
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 16
	GameClock.minutes = 10 * 60
	GameClock.paused = true
	Camp.note_read = true
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	await world.go_to_region("ostrander_lake", "arrival")
	_pause()
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 16
	GameClock.minutes = 10 * 60
	GameClock.time_changed.emit(10, 0)
	var kitchen := world.region.find_child("SurveyKitchen", true, false) as Node2D
	var stove := world.region.find_child("SurveyStove", true, false) as Node2D
	await _shoot(world, kitchen.global_position + Vector2(0, 90), Vector2i.UP, dir, "tie_sing_camp_day")
	# talking under the fly
	var sing := world.region.find_child("TieSing", true, false) as NPC
	world.player.global_position = sing.global_position + Vector2(0, 40)
	world.player.facing = Vector2i.UP
	sing.interact(world.player)
	await _frames(40)
	_save(dir, "tie_sing_talk")
	_close_dialogue()
	await _frames(10)
	# the stove's menu
	world.player.global_position = stove.global_position + Vector2(0, 34)
	stove.interact(world.player)
	await _frames(40)
	_save(dir, "tie_sing_stove_menu")
	_close_dialogue()
	await _frames(10)
	# the camp at night
	GameClock.minutes = 21 * 60
	GameClock.time_changed.emit(GameClock.minutes / 60, GameClock.minutes % 60)
	await _shoot(world, kitchen.global_position + Vector2(-40, 80), Vector2i.UP, dir, "tie_sing_camp_night")
	# lunch on Taft Point
	QuestLog.completed.append("tie_sing_bread")
	QuestLog.active.erase("tie_sing_bread")
	QuestLog.active["tie_sing_white_linen"] = 1
	Inventory.add("survey_lunch", 1)
	QuestLog.changed.emit()
	GameClock.minutes = 12 * 60
	GameClock.time_changed.emit(GameClock.minutes / 60, GameClock.minutes % 60)
	await world.go_to_region("taft_point", "arrival")
	_pause()
	var table := world.region.find_child("PlaneTable", true, false) as Node2D
	await _shoot(world, table.global_position + Vector2(-20, 70), Vector2i.UP, dir, "tie_sing_taft_point")
	# home: the cloth, the crock and the sheet
	QuestLog.active.erase("tie_sing_white_linen")
	QuestLog.completed.append("tie_sing_white_linen")
	QuestLog.changed.emit()
	await world.go_to_region("guardian_cabin")
	_pause()
	await _shoot(world, Vector2(330, 300), Vector2i.UP, dir, "tie_sing_cabin")
	get_tree().quit()


func _pause() -> void:
	GameClock.paused = true
	Travelers.forget()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _close_dialogue() -> void:
	for box in get_tree().get_nodes_in_group("dialogue_box"):
		box.queue_free()
	for node in get_tree().root.find_children("*", "DialogueBox", true, false):
		node.queue_free()
	var world := get_tree().get_first_node_in_group("world")
	if world:
		world.player.can_act = true


func _save(dir: String, shot_name: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, shot_name])
	print("shot ", shot_name)


func _shoot(world: Node, at: Vector2, facing: Vector2i, dir: String, shot_name: String) -> void:
	world.player.global_position = at
	world.player.facing = facing
	world.player.get_node("Camera").reset_smoothing()
	await _frames(30)
	_save(dir, shot_name)
