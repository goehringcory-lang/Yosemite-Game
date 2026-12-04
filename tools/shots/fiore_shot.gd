extends Node
## Screenshots of Nic Fiore at Badger Pass on a winter morning: standing on
## the slopes by the Eagle chair, and the first words of his lesson
## ("Where Do the Beginners Ski?"). Needs a window:
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/fiore_shot.tscn


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	SaveManager.save_path = "user://fiore_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := _env("SHOT_DIR", "user://")
	QuestLog.completed.append_array(["clark_register", SkiArea.QUEST])
	Gear.add(SkiArea.SKIS)
	GameClock.season = GameClock.Season.WINTER
	GameClock.day = 12
	GameClock.minutes = 10 * 60
	await world.go_to_region(SkiArea.REGION, "slopes")
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.1}
	GameClock.paused = true
	GameClock.minutes = 10 * 60
	GameClock._elapsed = 0.0
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
	for i in 30:
		await get_tree().physics_frame
	var nic: NPC = null
	for npc in get_tree().get_nodes_in_group("talkers"):
		if npc is NPC and npc.character and npc.character.id == "nic_fiore":
			nic = npc
	if nic == null:
		push_error("Nic Fiore isn't at Badger Pass")
		get_tree().quit(1)
		return
	nic.wander_radius = 0
	var player: Player = world.player
	player.global_position = nic.global_position + Vector2(0, 72)
	player.facing = Vector2i.UP
	world._camera().reset_smoothing()
	for i in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/fiore_slopes.png" % dir)
	nic.interact(player)
	for i in 40:
		await get_tree().process_frame
		for child in get_tree().root.get_children():
			if child is DialogueBox:
				child.reveal_all()
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/fiore_talk.png" % dir)
	get_tree().quit()
