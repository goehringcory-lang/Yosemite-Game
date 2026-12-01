extends Node
## Screenshots of people being alive: someone turning to look at you as you
## walk up, two neighbours chatting, and a run of frames of a speaker's face in
## the conversation box (mouth moving as the words type, then a blink), for a
## GIF. Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/alive_shot.tscn
## Writes alive_notice.png, alive_chat.png, alive_talk_NN.png.


func _snap(dir: String, shot_name: String, frames := 6) -> void:
	for i in frames:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/alive_%s.png" % [dir, shot_name])


func _ready() -> void:
	SaveManager.save_path = "user://alive_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	await world.go_to_region("yosemite_village", "degnans_bakery")
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 11 * 60
	GameClock.paused = true
	GameClock.time_changed.emit(11, 0)
	var degnan: NPC = null
	for node in world.region.find_children("*", "NPC", true, false):
		if (node as NPC).character and node.character.id == "bridget_degnan":
			degnan = node
	var player: Player = world.player
	# walking up: she turns to look
	degnan.facing = Vector2i.DOWN
	player.global_position = degnan.global_position + Vector2(-50, 22)
	player.facing = Vector2i.RIGHT
	world._camera().reset_smoothing()
	await _snap(dir, "notice", 20)
	# two neighbours chatting
	player.global_position = degnan.global_position + Vector2(0, 140)
	degnan._noticing = false
	var other := NPC.new()
	other.character = load("res://data/characters/john_muir.tres")
	other.stands_still = true
	degnan.get_parent().add_child(other)
	await get_tree().process_frame
	other.global_position = degnan.global_position + Vector2(30, 0)
	other._home = other.global_position
	# (standing at her spot, not strolling off mid-chat)
	degnan.stands_still = true
	degnan._home = degnan.global_position
	degnan.velocity = Vector2.ZERO
	degnan._chat_rest = 0.0
	degnan._chat_check = 0.0
	other._chat_rest = 0.0
	degnan._look_for_chat(0.1)
	world._camera().reset_smoothing()
	for i in 40:
		await get_tree().process_frame
		if degnan.get_node_or_null("Emote") or other.get_node_or_null("Emote"):
			break
	await _snap(dir, "chat", 2)
	other.queue_free()
	# a face in the conversation box, frame by frame
	player.global_position = degnan.global_position + Vector2(0, 36)
	var box := DialogueBox.open(player)
	box.say([{"speaker": "Bridget Degnan", "text": "We bake before the sun is up, every day of the season. The ovens don't wait for anybody, and neither does the line at the door."}])
	for i in 90:
		await _snap(dir, "talk_%02d" % i, 2)
	get_tree().quit()
