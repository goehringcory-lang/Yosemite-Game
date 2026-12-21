extends Node
## Plays an acted heart scene (HeartStage) from start to finish, pressing
## through it at reading speed. For a film, or stills of each line:
##   SHOT_DIR=/tmp/stage xvfb-run -a godot --path . \
##     --write-movie /tmp/stage/film.avi --fixed-fps 30 res://tools/shots/heart_stage_shot.tscn
## Environment:
##   SHOT_WHO     character id (default james_lamon)
##   SHOT_HEARTS  3 or 5 (default 3)
##   SHOT_PICK    which answer to give (default 0)
##   SHOT_DIR     also write a still at every line there


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	SaveManager.save_path = "user://heart_stage_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := OS.get_environment("SHOT_DIR")
	var who := _env("SHOT_WHO", "james_lamon")
	var hearts := int(_env("SHOT_HEARTS", "3"))
	await world.go_to_region(_env("SHOT_REGION", "lamon_homestead"), "gate")
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = int(_env("SHOT_HOUR", "10")) * 60
	for i in 90:
		await get_tree().physics_frame
	var npc: NPC = null
	for node in world.region.find_children("*", "NPC", true, false):
		if (node as NPC).character and node.character.id == who:
			npc = node
	if hearts >= 5:
		Friendship.scenes[who] = 3
		HeartScenes.remember(who, 3, int(_env("SHOT_FIRST", "0")))
	Friendship.points[who] = hearts * Friendship.POINTS_PER_HEART
	var player: Player = world.player
	player.global_position = npc.global_position + Vector2(0, 30)
	player.facing = Vector2i.UP
	world._settle_view()
	for i in 45:
		await get_tree().physics_frame
	npc.interact(player)
	var shown := 0.0
	var still := 0
	var ticks := 0
	while HeartStage.playing or npc_talking(npc):
		await get_tree().process_frame
		ticks += 1
		var box: DialogueBox = null
		for node in get_tree().get_nodes_in_group("dialogue_box"):
			if not node.is_queued_for_deletion():
				box = node
		if box == null or not box.is_revealed():
			shown = 0.0
			continue
		shown += get_process_delta_time()
		var read := 1.2 + box._text_label.text.length() * 0.03
		if shown < read:
			continue
		if dir != "":
			still += 1
			get_viewport().get_texture().get_image().save_png("%s/still_%02d.png" % [dir, still])
		if not box._options.is_empty():
			box._cursor = int(_env("SHOT_PICK", "0"))
			box._refresh_options()
		box.press()
		shown = 0.0
		if ticks > 30 * 600:
			break
	for i in 45:
		await get_tree().process_frame
	print("done, answers ", Friendship.answers, " player can act ", player.can_act)
	SaveManager.delete_save()
	get_tree().quit()


func npc_talking(npc: Variant) -> bool:
	return is_instance_valid(npc) and npc._talking
