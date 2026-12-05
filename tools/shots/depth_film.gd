extends Node
## Walks the player a set path so the moving depth layers (DepthLayers) can be
## filmed or shot: the far skylines sliding slowly behind and the foreground
## boughs and grass slipping past in front.
## Environment:
##   SHOT_REGION   region id (default el_capitan_meadow)
##   SHOT_SPAWN    spawn name (default arrival)
##   SHOT_AT       "x,y" region pixels to start from (default: the spawn)
##   SHOT_HOUR     game hour (default 12)
##   SHOT_SEASON   0 spring, 1 summer, 2 fall, 3 winter (default 1)
##   SHOT_DIRS     moves, e.g. "move_right:90,move_left:90" (action:frames;
##                 "wait:N" stands still). Hold "run" with a "+run" suffix.
##   SHOT_PATH     "x,y>x,y>..." region pixels: carry the player along these
##                 at SHOT_SPEED px/s (default 90) instead of walking
##   SHOT_DEPTH    0 turns the depth layers off, for a "before" (default 1)
##   SHOT_DIR      a folder: save every SHOT_EVERY-th frame there as PNGs
##   SHOT_EVERY    (default 10)
## Film: SHOT_REGION=el_capitan_meadow xvfb-run -a -s "-screen 0 1920x1080x24"
##   godot --path . --write-movie /tmp/depth.avi --fixed-fps 30
##   res://tools/shots/depth_film.tscn


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	seed(7)
	Transition.hold_long_frames = false
	Wind.enabled = false
	DepthLayers.enabled = _env("SHOT_DEPTH", "1") != "0"
	if _env("SHOT_TINT", "") != "":
		DepthLayers.tint = Color(_env("SHOT_TINT", ""))
	SaveManager.save_path = "user://depth_film_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.season = int(_env("SHOT_SEASON", "1"))
	GameClock.day = int(_env("SHOT_DAY", "20"))
	GameClock.minutes = roundi(float(_env("SHOT_HOUR", "12")) * 60.0)
	GameClock.paused = true
	await world.go_to_region(_env("SHOT_REGION", "el_capitan_meadow"), _env("SHOT_SPAWN", "arrival"))
	if _env("SHOT_AT", "") != "":
		var xy := _env("SHOT_AT", "").split(",")
		world.player.global_position = (world.region as Node2D).to_global(Vector2(float(xy[0]), float(xy[1])))
		world._settle_view()
	world.hud.visible = false
	if not DepthLayers.enabled:
		# the "before": the far skylines hang still too
		for sprite in get_tree().get_nodes_in_group("hung_painting"):
			var m := (sprite as CanvasItem).material as ShaderMaterial
			if m:
				m.set_shader_parameter("lag", 0.0)
	GameClock.minutes = roundi(float(_env("SHOT_HOUR", "12")) * 60.0)
	GameClock.paused = true
	for i in 30:
		await get_tree().process_frame
	var dir := _env("SHOT_DIR", "")
	var every := int(_env("SHOT_EVERY", "10"))
	var n := 0
	if _env("SHOT_PATH", "") != "":
		# "x,y>x,y>..." region pixels, glided along at SHOT_SPEED px/s (the
		# player is carried, not walked, so nothing blocks the way)
		var pts: Array[Vector2] = []
		for p in _env("SHOT_PATH", "").split(">"):
			var xy := p.split(",")
			pts.append(Vector2(float(xy[0]), float(xy[1])))
		# in the first area's own pixels: a seam crossing shifts the world
		var home := world.region as Node2D
		world.player.global_position = home.to_global(pts[0])
		world._settle_view()
		var speed := float(_env("SHOT_SPEED", "90"))
		var f := 0
		for i in range(1, pts.size()):
			var from: Vector2 = pts[i - 1]
			var frames := int(from.distance_to(pts[i]) / speed * 30.0)
			for k in frames:
				world.player.global_position = home.to_global(from.lerp(pts[i], float(k + 1) / frames))
				await get_tree().physics_frame
				await get_tree().process_frame
				if dir != "" and f % every == 0:
					get_viewport().get_texture().get_image().save_png("%s/frame_%03d.png" % [dir, n])
					n += 1
				if OS.get_environment("SHOT_LOG") != "":
					var dl := world.get_node_or_null("DepthLayers") as DepthLayers
					print("FRAME %d %d %s" % [f, dl.showing() if dl else 0, str(dl.drawn()) if dl and f % 60 == 0 else ""])
					if f % 30 == 0:
						print("AT ", world.region.region_id, " ", home.to_local(world.player.global_position), " tilt ", world.framing.tilt, " cam ", world.player.get_node("Camera").get_screen_center_position())
				f += 1
	for step in _env("SHOT_DIRS", "move_right:90" if _env("SHOT_PATH", "") == "" else "wait:1").split(",", false):
		var kv := step.split(":")
		var action := kv[0]
		var run := action.ends_with("+run")
		action = action.trim_suffix("+run")
		if action != "wait":
			Input.action_press(action)
		if run:
			Input.action_press("run")
		for f in int(kv[1]):
			await get_tree().process_frame
			if dir != "" and f % every == 0:
				get_viewport().get_texture().get_image().save_png("%s/frame_%03d.png" % [dir, n])
				n += 1
		if action != "wait":
			Input.action_release(action)
		if run:
			Input.action_release("run")
	var depth := world.get_node_or_null("DepthLayers") as DepthLayers
	if depth:
		print("DEPTH center=", world.player.get_node("Camera").get_screen_center_position(), " player=", world.player.global_position, " anchors=", DepthLayers.lay_out(world.region).size(), " showing=", depth.showing(), " drawn=", depth.drawn())
	get_tree().quit()
