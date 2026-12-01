extends Node
## Walks the player along a river bank and saves frames, to look at the water
## near the player while it moves. Environment (as light_shot):
##   SHOT_DIR, SHOT_REGION, SHOT_AT "x,y", SHOT_HOURS (one hour),
##   SHOT_DIRS  moves, e.g. "right:30,down:10" (action:frames)
##   SHOT_EVERY save every N frames (default 5)
##   SHOT_CROP  0 for the whole screen (default: 480x300 around the player, x2)


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	seed(7)
	Transition.hold_long_frames = false
	Wind.enabled = false
	SaveManager.save_path = "user://river_walk_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.season = int(_env("SHOT_SEASON", "1"))
	GameClock.day = int(_env("SHOT_DAY", "20"))
	GameClock.paused = true
	GameClock.minutes = roundi(float(_env("SHOT_HOURS", "12")) * 60.0)
	var region_id := _env("SHOT_REGION", "tuolumne_meadows")
	await world.go_to_region(region_id, _env("SHOT_SPAWN", "arrival"))
	var xy := _env("SHOT_AT", "1300,878").split(",")
	world.player.global_position = (world.region as Node2D).to_global(Vector2(float(xy[0]), float(xy[1])))
	world._camera().reset_smoothing()
	world.hud.visible = false
	for i in 40:
		await get_tree().process_frame
	var dir := _env("SHOT_DIR", "user://")
	var every := int(_env("SHOT_EVERY", "5"))
	var n := 0
	for step in _env("SHOT_DIRS", "right:30").split(",", false):
		var kv := step.split(":")
		Input.action_press(kv[0])
		for f in int(kv[1]):
			await get_tree().process_frame
			if f % every == 0:
				_save(world, "%s/walk_%03d.png" % [dir, n])
				n += 1
		Input.action_release(kv[0])
	if OS.get_environment("SHOT_DIFF") != "":
		# the same frame with and without the player, to find what the
		# player changes around itself
		for f in 10:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/with.png" % dir)
		world.player.visible = false
		for f in 3:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/without.png" % dir)
	get_tree().quit()


func _save(world: Node, path: String) -> void:
	var image := get_viewport().get_texture().get_image()
	if _env("SHOT_CROP", "1") != "0":
		var p: Vector2 = world.player.get_global_transform_with_canvas().origin
		var k := float(image.get_width()) / get_viewport().get_visible_rect().size.x
		var r := Rect2i(Vector2i((p * k) - Vector2(240, 170) * k), Vector2i(Vector2(480, 300) * k))
		image = image.get_region(r.intersection(Rect2i(Vector2i.ZERO, image.get_size())))
	image.save_png(path)
