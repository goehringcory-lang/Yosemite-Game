extends Node
## Screenshots of the High Sierra Camps' setup crew (CampSetupCrew) at Glen
## Aulin early in summer: at work on the first day, the foreman saying when
## the camp opens, the cookout after work, and the calendar's camp dates.
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/camp_setup_shot.tscn
## SHOT_CAMP picks another camp (it's set to that camp's first setup day).

func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _snap(dir: String, shot_name: String, frames := 30) -> void:
	for i in frames:
		await get_tree().process_frame
		for child in get_tree().root.get_children():
			if child is DialogueBox:
				child.reveal_all()
	get_viewport().get_texture().get_image().save_png("%s/camp_setup_%s.png" % [dir, shot_name])


func _set_time(day: int, minutes: int) -> void:
	GameClock.day = day
	GameClock.minutes = minutes
	GameClock._elapsed = 0.0
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)


func _site(world: Node) -> CampSetupSite:
	for i in 60:
		await get_tree().physics_frame
		var field: CampSetupCrew = null
		for child in world.get_children():
			if child is CampSetupCrew:
				field = child
		if field:
			field.refresh()
			if field.site and is_instance_valid(field.site) and field.site.is_inside_tree():
				return field.site
	return null


func _ready() -> void:
	SaveManager.save_path = "user://camp_setup_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var camp := _env("SHOT_CAMP", "glen_aulin")
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := _env("SHOT_DIR", "user://")
	var first: Array = HighSierraCamps.setup_starts(camp)
	GameClock.season = first[0]
	_set_time(first[1], 10 * 60 + 30)
	await world.go_to_region(HighSierraCamps.region_of(camp), HighSierraCamps.marker(camp, "dining_tent"))
	GameClock.paused = true
	_set_time(first[1], 10 * 60 + 30)
	var site := await _site(world)
	if site == null:
		print("no setup site")
		get_tree().quit(1)
		return
	var player: Player = world.player
	player.global_position = site.global_position + Vector2(0, 110)
	player.facing = Vector2i.UP
	world._camera().reset_smoothing()
	await _snap(dir, "work")
	# the foreman's word
	player.global_position = site.hands[0].global_position + Vector2(0, 30)
	player.facing = Vector2i.UP
	world._camera().reset_smoothing()
	site.hands[0].interact(player)
	await _snap(dir, "foreman", 60)
	for child in get_tree().root.get_children():
		if child is DialogueBox:
			child.queue_free()
	player.can_act = true
	# the cookout, the second evening
	_set_time(first[1] + 1, 20 * 60 + 15)
	site = await _site(world)
	if site:
		player.global_position = site.global_position + Vector2(0, 120)
		player.facing = Vector2i.UP
		world._camera().reset_smoothing()
		await _snap(dir, "party", 60)
	SaveManager.delete_save()
	get_tree().quit()
