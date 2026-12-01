extends Node
## Saves screenshots of the camera's framing (LandmarkFraming, CameraBeat):
## the view at the Glacier Point railing with Camera moves off and on (the
## open view), the same during a beat, and a run across El Capitan Meadow
## with the lead off and on. Needs a window (not --headless).
##   SHOT_DIR=/tmp/shots xvfb-run -a -s "-screen 0 1920x1080x24" godot --fixed-fps 60 --path . res://tools/shots/camera_shot.tscn

var world: Node
var dir := ""


func _ready() -> void:
	dir = OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	SaveManager.save_path = "user://camera_shot_save.json"
	SaveManager.delete_save()
	Settings.path = "user://camera_shot_settings.cfg"
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 10
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	GameClock.paused = true
	GameClock.minutes = 17 * 60
	var vista: Dictionary = Vistas.get_vista("glacier_point")
	await world.go_to_region(vista.region, "arrival")
	var spot: Vector2 = world.region.to_global(Vector2(vista.pos[0], vista.pos[1]))
	for moves in [false, true]:
		Settings.camera_moves = moves
		await _place(spot)
		await _wait(2.5)
		await _save("glacier_point_%s" % ("open" if moves else "off"))
	world.framing.beat.force = true
	world.framing.beat.play()
	await _wait(1.4)
	await _save("glacier_point_beat")
	world.framing.beat.cut()
	await world.go_to_region("el_capitan_meadow", "arrival")
	GameClock.minutes = 10 * 60
	var start: Vector2 = world.player.global_position
	for moves in [false, true]:
		Settings.camera_moves = moves
		await _place(start)
		world.player.can_act = true
		Input.action_press("move_right")
		Input.action_press("run")
		await _wait(1.6)
		await _save("run_right_%s" % ("lead" if moves else "off"))
		Input.action_release("move_right")
		Input.action_release("run")
	SaveManager.delete_save()
	get_tree().quit()


func _place(at: Vector2) -> void:
	world.player.global_position = at
	world.player.velocity = Vector2.ZERO
	world._settle_view()
	await get_tree().process_frame


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path := "%s/camera_%s.png" % [dir, name]
	get_viewport().get_texture().get_image().save_png(path)
	print("shot ", path)
