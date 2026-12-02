extends Node
## Films the player walking a set of moves from one spot, for before/after
## clips of how walking feels (corners, starts and stops, turning round).
## Record with Godot's movie writer; needs a window (not --headless).
## Environment:
##   MOVE_REGION  region id (default yosemite_village)
##   MOVE_AT      "x,y" world spot to start from (default: the arrival spot)
##   MOVE_STEPS   moves, "way:seconds" separated by commas; a way is up,
##                down, left, right, run+up (and so on), upleft (diagonal),
##                or wait (default "up:1.5,wait:0.5")
##   MOVE_HOUR    game hour (default 11)
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --fixed-fps 60 \
##     --write-movie /tmp/move/f.png res://tools/shots/move_shot.tscn

var world: Node


func _env(key: String, fallback: String) -> String:
	var v := OS.get_environment(key)
	return v if v != "" else fallback


func _ready() -> void:
	seed(7)
	SaveManager.save_path = "user://move_shot_save.json"
	SaveManager.delete_save()
	Settings.path = "user://move_shot_settings.cfg"
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 10
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	GameClock.paused = true
	GameClock.minutes = int(_env("MOVE_HOUR", "11")) * 60
	await world.go_to_region(_env("MOVE_REGION", "yosemite_village"), "arrival")
	var at: Vector2 = world.player.global_position
	var given := _env("MOVE_AT", "").split(",", false)
	if given.size() == 2:
		at = Vector2(float(given[0]), float(given[1]))
	world.player.global_position = at
	world.player.velocity = Vector2.ZERO
	world.player.can_act = true
	world._settle_view()
	await _wait(0.6)
	for step in _env("MOVE_STEPS", "up:1.5,wait:0.5").split(",", false):
		var parts := step.split(":")
		var way := parts[0]
		var actions: Array[String] = []
		if way.begins_with("run+"):
			actions.append("run")
			way = way.substr(4)
		for w in ["up", "down", "left", "right"]:
			if way.contains(w):
				actions.append("move_" + w)
		for a in actions:
			Input.action_press(a)
		await _wait(float(parts[1]))
		for a in actions:
			Input.action_release(a)
	await _wait(0.3)
	SaveManager.delete_save()
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, true).timeout
