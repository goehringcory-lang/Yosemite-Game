extends Node
## A short clip of the small moving details in the world: smoke off a fire
## ring, step dust, needles falling from the trees, breath and tracks in the
## snow. The player stands by [code]SHOT_NODE[/code] (a node in the region,
## found by name) or the spawn, then walks SHOT_WALK pixels along SHOT_DIR and
## back while the movie writer records. Needs a window (not --headless).
## Environment:
##   SHOT_REGION   region id (default glen_aulin)
##   SHOT_SPAWN    spawn to start from (default arrival)
##   SHOT_NODE     node name in the region to stand by (optional)
##   SHOT_OFFSET   "x,y" from that node or spawn (default 0,40)
##   SHOT_SEASON   0 spring, 1 summer, 2 fall, 3 winter (default 1)
##   SHOT_DAY      day of the season (default 5)
##   SHOT_HOUR     game hour (default 19.5)
##   SHOT_WALK     world pixels to walk out and back (default 160)
##   SHOT_DIR      "x,y" walk direction (default 1,0)
##   SHOT_RUN      1 to run (twice the pace)
##   SHOT_FRAMES   frames to record before quitting (default 150)
##   SHOT_WIND     0 still air (default: the day's wind)
## xvfb-run -a godot --path . --fixed-fps 30 --write-movie /tmp/fx.avi res://tools/shots/fx_shot.tscn


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _vec(key: String, fallback: String) -> Vector2:
	var parts := _env(key, fallback).split(",")
	return Vector2(float(parts[0]), float(parts[1]))


func _ready() -> void:
	SaveManager.save_path = "user://fx_shot_save.json"
	SaveManager.delete_save()
	if _env("SHOT_WIND", "") == "0":
		Wind.enabled = false
	seed(7)
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.season = int(_env("SHOT_SEASON", "1"))
	GameClock.day = int(_env("SHOT_DAY", "5"))
	GameClock.minutes = int(float(_env("SHOT_HOUR", "19.5")) * 60.0)
	GameClock.paused = true
	await world.go_to_region(_env("SHOT_REGION", "glen_aulin"), _env("SHOT_SPAWN", "arrival"))
	world.hud.visible = false
	GameClock.paused = true
	if _env("SHOT_LIST", "") == "1":
		for fx in world.region.find_children("*", "CPUParticles2D", true, false):
			if fx is AmbientFx:
				print("FX %s %s emitting=%s at %s" % [fx.get_path(), fx.effect, fx.emitting, fx.global_position])
	if _env("SHOT_NOFX", "") == "1":
		for fx in world.region.find_children("*", "CPUParticles2D", true, false):
			if fx is AmbientFx:
				fx.queue_free()
	var player: Node2D = world.player
	var start := player.global_position
	var node_name := _env("SHOT_NODE", "")
	if node_name != "":
		var node := world.region.find_child(node_name, true, false) as Node2D
		if node:
			start = node.global_position
	start += _vec("SHOT_OFFSET", "0,40")
	player.global_position = start
	player.get_node("Camera").reset_smoothing()
	var frames := int(_env("SHOT_FRAMES", "150"))
	var walk := float(_env("SHOT_WALK", "160"))
	var dir := _vec("SHOT_DIR", "1,0").normalized()
	var pace := 3.0 if _env("SHOT_RUN", "") == "1" else 1.5
	# stand a moment, walk out, walk back, stand again
	var stand := 20
	var out := int(walk / pace)
	for f in frames:
		var t := f - stand
		var pos := start
		if t >= 0 and t < out * 2 and walk > 0.0:
			var along := t if t < out else out * 2 - t
			pos = start + dir * along * pace
			var going := dir if t < out else -dir
			player.facing = Vector2i(roundi(going.x), roundi(going.y))
			if "velocity" in player:
				player.velocity = going * pace * 60.0
		elif "velocity" in player:
			player.velocity = Vector2.ZERO
		player.global_position = pos
		await get_tree().process_frame
	if _env("SHOT_LIST", "") == "1":
		for fx in world.region.find_children("*", "CPUParticles2D", true, false):
			if fx is AmbientFx and fx.effect in ["campfire", "sparks"]:
				print("END %s %s emitting=%s mode=%d vis=%s z=%d" % [fx.name, fx.effect, fx.emitting, fx.process_mode, fx.is_visible_in_tree(), fx.z_index])
	get_tree().quit()
