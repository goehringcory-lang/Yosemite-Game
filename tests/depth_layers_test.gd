extends Node
## Checks the near layer (DepthLayers): clumps laid out from the map the same
## every time and none indoors; while the player walks through the woods the
## near things only ever show low along the bottom of the screen, never over
## the player, someone or something you can use, and slide faster than the
## ground; and the layer stands down with the Camera moves setting off, in a
## conversation and indoors. Also that the far skylines hang back (lag).
## Run: godot --headless --path . res://tests/depth_layers_test.tscn
## Exit code is the number of failed checks. Uses its own save and settings.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	Settings.path = "user://depth_layers_test_settings.cfg"
	Settings.camera_moves = true
	DepthLayers.enabled = true
	SaveManager.save_path = "user://depth_layers_test_save.json"
	SaveManager.delete_save()
	var world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	GameClock.paused = true
	await test_layout(world)
	await test_walk(world)
	await test_stands_down(world)
	test_skylines()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_layout(world: Node) -> void:
	await world.go_to_region("mariposa_grove", "arrival")
	var t0 := Time.get_ticks_usec()
	var a := DepthLayers.lay_out(world.region)
	var took := (Time.get_ticks_usec() - t0) / 1000.0
	check(took < 30.0, "laying out Mariposa Grove's near clumps is quick (%.1f ms)" % took)
	var b := DepthLayers.lay_out(world.region)
	check(a.size() > 20, "Mariposa Grove's woods have near clumps (%d)" % a.size())
	check(str(a) == str(b), "laid out the same every time")
	var kinds := {}
	for c in a:
		kinds[c.kind] = true
	check(kinds.has(DepthLayers.Kind.TREES), "some are firs")
	var depth := world.get_node("DepthLayers") as DepthLayers
	var slowest := 0.0
	for c in a.slice(0, 12):
		var t1 := Time.get_ticks_usec()
		depth._picture(c)
		slowest = maxf(slowest, (Time.get_ticks_usec() - t1) / 1000.0)
	check(slowest < 15.0, "putting a clump's picture together is quick (slowest %.1f ms)" % slowest)
	# walking, a part at a time: the same picture
	var same := 0
	var most := 0
	for c in a.slice(0, 6):
		var whole: Image = depth._picture(c).get_image()
		depth._pictures.erase(c.key)
		var goes := 1
		while not depth._put_together(c, 0):
			goes += 1
		most = maxi(most, goes)
		same += 1 if depth._picture(c).get_image().get_data() == whole.get_data() else 0
	check(same == 6 and most > 2, "or a part a frame, up to %d of them, for the same picture (%d of 6)" % [most, same])
	await world.go_to_region("tuolumne_meadows", "arrival")
	check(DepthLayers.lay_out(world.region).size() > 10, "Tuolumne has some too")
	await world.go_to_region("guardian_cabin", "arrival")
	check(DepthLayers.lay_out(world.region).is_empty(), "none indoors")


## Glides the player through Mariposa Grove and checks every frame.
func test_walk(world: Node) -> void:
	await world.go_to_region("mariposa_grove", "arrival")
	var depth := world.get_node("DepthLayers") as DepthLayers
	var camera: Camera2D = world.player.get_node("Camera")
	var home := world.region as Node2D
	var path: Array[Vector2] = [Vector2(1800, 900), Vector2(1800, 1700), Vector2(2800, 1700), Vector2(2800, 1000)]
	world.player.global_position = home.to_global(path[0])
	world._settle_view()
	var frames := 0
	var seen := 0
	var high := 0
	var over_player := 0
	var faster := 0
	var slower := 0
	var last := {}
	var last_center := camera.get_screen_center_position()
	for i in range(1, path.size()):
		var steps := int(path[i - 1].distance_to(path[i]) / 4.0)
		for k in steps:
			world.player.global_position = home.to_global(path[i - 1].lerp(path[i], float(k + 1) / steps))
			await get_tree().physics_frame
			await get_tree().process_frame
			frames += 1
			var center := camera.get_screen_center_position()
			var bottom := center.y + 270.0
			var moved := center - last_center
			last_center = center
			var now := {}
			for d: Dictionary in depth.drawn():
				var rect: Rect2 = d.rect
				now[d.key] = rect.position
				if d.alpha <= 0.0:
					continue
				seen += 1
				if d.alpha >= 1.0 and bottom - rect.position.y > DepthLayers.SHOW_TREES + 8.0:
					high += 1
				var feet: Vector2 = world.player.global_position
				if d.alpha >= 1.0 and rect.intersects(Rect2(feet - Vector2(10, 30), Vector2(20, 34))):
					over_player += 1
				if last.has(d.key) and moved.length() > 1.0:
					# drawn in world pixels: the ground slides on the screen
					# by the view's move; the clump by its own move minus that
					var on_screen: float = (rect.position - last[d.key] - moved).length()
					if on_screen > moved.length() * 1.2:
						faster += 1
					else:
						slower += 1
			last = now
	check(frames > 400, "glided %d frames" % frames)
	check(seen > 30, "near things showed (%d sprite-frames)" % seen)
	check(high == 0, "only low along the bottom edge (%d too high)" % high)
	check(over_player == 0, "never fully over the player (%d)" % over_player)
	check(faster > slower, "they slide past faster than the ground (%d vs %d)" % [faster, slower])


func test_stands_down(world: Node) -> void:
	var depth := world.get_node("DepthLayers") as DepthLayers
	var home := world.region as Node2D
	# a spot where near things show
	var spot := Vector2.INF
	for y in range(900, 1800, 16):
		world.player.global_position = home.to_global(Vector2(1800, y))
		# with the view at rest: one still gliding over shows things that are
		# gone (or behind someone) by the time it stops
		world._settle_view()
		for f in 3:
			await get_tree().physics_frame
			await get_tree().process_frame
		if depth.showing() > 0:
			# the view is still gliding in: only take a spot where they
			# still show once it has come to rest
			await get_tree().create_timer(0.8).timeout
			if depth.showing() > 0:
				spot = Vector2(1800, y)
				break
	check(spot != Vector2.INF, "found a spot where near things show")
	Settings.camera_moves = false
	await get_tree().create_timer(0.8).timeout
	check(depth.showing() == 0, "none with Camera moves off")
	Settings.camera_moves = true
	await get_tree().create_timer(0.8).timeout
	check(depth.showing() > 0, "back with it on")
	var box := Node.new()
	box.add_to_group("dialogue_box")
	add_child(box)
	await get_tree().create_timer(0.8).timeout
	check(depth.showing() == 0, "none in a conversation")
	box.queue_free()
	await world.go_to_region("guardian_cabin", "arrival")
	for f in 10:
		await get_tree().process_frame
	check(depth.showing() == 0, "none indoors")


func test_skylines() -> void:
	for path in ["res://scenes/world/tuolumne_skyline.tscn", "res://scenes/world/sunrise_skyline.tscn"]:
		var scene: Node = load(path).instantiate()
		var lagged := false
		for sprite in scene.get_children():
			if sprite.is_in_group("hung_painting") and sprite.material is ShaderMaterial:
				var lag = (sprite.material as ShaderMaterial).get_shader_parameter("lag")
				var anchor = (sprite.material as ShaderMaterial).get_shader_parameter("anchor")
				var width: float = (sprite as Sprite2D).texture.get_width()
				lagged = lag != null and lag > 0.0 and lag <= 0.2 and absf(anchor - width / 2.0) < 1.0
		check(lagged, "%s hangs back (lag 0..0.2, anchored mid-map)" % path.get_file())
		scene.free()
