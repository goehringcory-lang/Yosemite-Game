extends Node
## Screenshots of people noticing the smaller things (Noticed): a fall on the
## Nose, and golden slippers, as seen in Yosemite Village.
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/noticed_shot.tscn
## Environment:
##   SHOT_WHO     who's talking (default bridget_degnan)


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _box() -> DialogueBox:
	for child in get_tree().root.get_children():
		if child is DialogueBox and not child.is_queued_for_deletion():
			return child
	return null


func _ready() -> void:
	SaveManager.save_path = "user://noticed_shot_save.json"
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
	# a night out on your feet
	Friendship.note_news("passout", "late")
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
				for f in 4:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png("%s/noticed_talk.png" % dir)
				box.close()
				break
	else:
		push_error("nobody called %s here" % who)
	SaveManager.delete_save()
	get_tree().quit()
