extends Node
## Screenshots of the gravestones (Memorials): each one with the player
## beside it, and for the first one asked for, its person before, the
## morning's news, the talk at the stone, and last the Guardian's cave with
## lanterns for those who have gone. Needs a window:
##   SHOT_DIR=/tmp/shots SHOT_ONLY=john_muir,ansel_adams xvfb-run -a \
##     godot --path . res://tools/shots/gravestones_shot.tscn
## SHOT_STORY=1 takes the before, news, talk and cave pictures too.


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


var dir := ""


func _shoot(shot: String) -> void:
	for i in 8:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, shot])


func _reveal(frames := 40) -> void:
	for i in frames:
		await get_tree().process_frame
		for child in get_tree().root.get_children():
			if child is DialogueBox:
				child.reveal_all()


func _ready() -> void:
	SaveManager.save_path = "user://gravestones_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	dir = _env("SHOT_DIR", "user://")
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	for quest: QuestData in QuestLog.QUESTS:
		QuestLog.completed.append(quest.id)
		QuestLog.done_year[quest.id] = 2
	QuestLog.unlocks.append(GuardianFeast.FEAST_DONE)
	QuestLog.final_entry = 0
	GameClock.year = 2
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 10
	GameClock.paused = true
	var player: Player = world.player
	var ids := _env("SHOT_ONLY", ",".join(Memorials.SITES.keys())).split(",")
	var story := _env("SHOT_STORY", "") != ""
	for id in ids:
		var site: Dictionary = Memorials.SITES[id]
		Friendship.points[id] = 260
		await world.go_to_region(site.region, site.get("spot", ""))
		Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.1}
		GameClock.minutes = 11 * 60
		GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
		for i in 30:
			await get_tree().physics_frame
		var stone := world.region.entities.get_node("Gravestone_" + id) as Gravestone
		player.global_position = stone.global_position + Vector2(-26, 14)
		player.facing = Vector2i.RIGHT
		world._camera().reset_smoothing()
		if story:
			player.global_position.y += 30
			await _shoot(id + "_before")
			player.global_position.y -= 30
		Memorials.pass_away(id)
		if story:
			DialogueBox.say_to(player, Memorials.take_news())
			await _reveal()
			await _shoot(id + "_news")
			for child in get_tree().root.get_children():
				if child is DialogueBox:
					child.free()
			player.can_act = true
			Friendship.gifted[id] = Friendship.today()
			stone.queue_redraw()
		for i in 20:
			await get_tree().physics_frame
		world._camera().reset_smoothing()
		await _shoot(id)
		if story:
			# in front of it, with the prompt
			player.global_position = stone.global_position + Vector2(0, 22)
			player.facing = Vector2i.UP
			player.interaction_area.position = Vector2(player.facing) * 24.0
			for i in 10:
				await get_tree().physics_frame
			await _shoot(id + "_prompt")
			stone.interact(player)
			await _reveal()
			await _shoot(id + "_stone")
			for child in get_tree().root.get_children():
				if child is DialogueBox:
					child.press()
			await _reveal()
			await _shoot(id + "_menu")
			for child in get_tree().root.get_children():
				if child is DialogueBox:
					child.press()
			await _reveal()
			await _shoot(id + "_history")
			for child in get_tree().root.get_children():
				if child is DialogueBox:
					child.free()
			player.can_act = true
			story = false
	if _env("SHOT_STORY", "") != "":
		await world.go_to_region("guardian_cave", "")
		for mirror in world.region.find_children("*", "GuardianMirror", true, false):
			player.global_position = (mirror as Node2D).global_position + Vector2(0, 30)
			mirror.gather()
			break
		for i in 200:
			await get_tree().physics_frame
		world._camera().reset_smoothing()
		await _shoot("cave")
	get_tree().quit()
