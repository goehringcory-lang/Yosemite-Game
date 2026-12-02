extends Node
## Screenshots of word getting around (Echoes): a day after you top out on
## the Nose, someone in Yosemite Village has heard; and the bulletin board
## there keeps clippings about you.
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/echoes_shot.tscn
## Environment:
##   SHOT_WHO     who's heard (default bridget_degnan)


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _snap(dir: String, shot_name: String, frames := 6) -> void:
	for i in frames:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/echoes_%s.png" % [dir, shot_name])


func _box() -> DialogueBox:
	for child in get_tree().root.get_children():
		if child is DialogueBox and not child.is_queued_for_deletion():
			return child
	return null


func _ready() -> void:
	SaveManager.save_path = "user://echoes_shot_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := _env("SHOT_DIR", "user://")
	var who := _env("SHOT_WHO", "bridget_degnan")
	await world.go_to_region("yosemite_village", "arrival")
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 5
	GameClock.minutes = 11 * 60
	GameClock.paused = true
	PlayerLook.set_player_name("Juniper")
	# the Nose, two days back, and the photographs at Best's yesterday
	for quest_id in ["harding_summit", "ansel_exhibition"]:
		QuestLog.completed.append(quest_id)
		QuestLog.quest_completed.emit(QuestLog.get_quest(quest_id))
		GameClock.day += 1
	var npc: NPC = null
	for node in world.region.find_children("*", "NPC", true, false):
		if (node as NPC).character and node.character.id == who:
			npc = node
	var player: Player = world.player
	if npc:
		npc._home = npc.global_position
		player.global_position = npc.global_position + Vector2(0, 36)
		player.facing = Vector2i.UP
		world._camera().reset_smoothing()
		npc.interact(player)
		for i in 200:
			await get_tree().process_frame
			var box := _box()
			if box:
				box.reveal_all()
				await _snap(dir, "talk", 4)
				box.close()
				break
		await get_tree().create_timer(0.5).timeout
	else:
		push_error("nobody called %s here" % who)
	var board: BulletinBoard = null
	for node in world.region.find_children("*", "", true, false):
		if node is BulletinBoard:
			board = node
	if board:
		player.global_position = board.global_position + Vector2(0, 30)
		player.facing = Vector2i.UP
		world._camera().reset_smoothing()
		board.interact(player)
		await _snap(dir, "board", 20)
	SaveManager.delete_save()
	get_tree().quit()
