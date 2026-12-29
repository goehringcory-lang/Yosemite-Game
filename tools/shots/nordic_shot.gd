extends Node
## Screenshots of the cross-country skis (PlayerSkis, SnowBank): skiing each
## way in Tuolumne Meadows in winter with the tracks behind, and the snow
## across the Merced River Trail without them. Needs a window:
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/nordic_shot.tscn
## SHOT_ONLY=bank stops after the snow bank. SHOT_AT="x,y" is where to ski in Tuolumne (default: where you arrive).

const KEYS := {"right": "move_right", "left": "move_left", "up": "move_up", "down": "move_down"}


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	SaveManager.save_path = "user://nordic_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	_noon()
	await world.go_to_region("merced_river", "")
	_noon()
	var player: Player = world.player
	for child in world.region.get_children():
		if child is SnowBank:
			player.global_position = Vector2(child.global_position.x - 90, child.exit.global_position.y)
	player.facing = Vector2i.RIGHT
	world._camera().reset_smoothing()
	await _wait(40)
	_save("bank")
	Input.action_press("move_right")
	await _wait(60)
	Input.action_release("move_right")
	_save("bank_stopped")
	if _env("SHOT_ONLY", "") == "bank":
		get_tree().quit()
		return
	Gear.add(SkiTouring.SKIS)
	await world.go_to_region("tuolumne_meadows", "")
	_noon()
	var at := _env("SHOT_AT", "").split_floats(",")
	if at.size() == 2:
		player.global_position = world.region.to_global(Vector2(at[0], at[1]))
	print("skiing from ", world.region.to_local(player.global_position))
	world._camera().reset_smoothing()
	await _wait(30)
	for way: String in ["right", "up", "left", "down"]:
		Input.action_press(KEYS[way])
		await _wait(50)
		_save("ski_" + way)
		Input.action_release(KEYS[way])
		await _wait(5)
	await _wait(60)
	_save("ski_stand")
	SaveManager.delete_save()
	get_tree().quit()


func _noon() -> void:
	GameClock.season = GameClock.Season.WINTER
	GameClock.day = 14
	GameClock.minutes = 11 * 60
	GameClock.paused = true
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.1}
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame
		await get_tree().process_frame


func _save(what: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/nordic_%s.png" % [_env("SHOT_DIR", "user://"), what])
