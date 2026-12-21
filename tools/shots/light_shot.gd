extends Node
## Screenshots for checking the light, weather and water at one spot: any
## hours, any season and day, with the day's weather forced if wanted.
## Needs a window (not --headless). Environment:
##   SHOT_DIR      folder for the PNGs (default user://)
##   SHOT_REGION   region id (default mirror_lake)
##   SHOT_SPAWN    spawn to arrive at (default arrival)
##   SHOT_AT       "x,y" where to stand, region pixels (default: the spawn)
##   SHOT_SEASON   0 spring, 1 summer, 2 fall, 3 winter (default 1)
##   SHOT_DAY      day of the season (default 20)
##   SHOT_HOURS    comma-separated game hours (default 12)
##   SHOT_WEATHER  "rain=0.8,clouds=1" forces the park's weather for the day
##   SHOT_OFF      comma-separated class names or node names to remove from
##                 the world first, to see what each one adds
##   SHOT_FRAMES   frames to let run before each shot (default 40)
##   SHOT_NAME     file name prefix (default the region id)
##   SHOT_WIND     0 for still air (default: the wind blows)
##   SHOT_FLASH    0..1: also save each hour lit by a lightning stroke this
##                 bright, as <name>_<hour>_flash.png
##   SHOT_GEAR     comma-separated gear to carry (headlamp: worn once it's dark)
##   SHOT_CLIP     also save this many frames after each hour's shot, as
##                 <name>_<hour>_clip_NNN.png, for a clip of things moving
##                 (run with --fixed-fps 30 so each frame is a 30th of a second)
## Run: SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/light_shot.tscn


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	seed(7)
	Transition.hold_long_frames = false
	Wind.enabled = _env("SHOT_WIND", "1") == "1"
	SaveManager.save_path = "user://light_shot_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.season = int(_env("SHOT_SEASON", "1"))
	GameClock.day = int(_env("SHOT_DAY", "20"))
	GameClock.paused = true
	for gear in OS.get_environment("SHOT_GEAR").split(",", false):
		Gear.add(gear)
	var hours := _env("SHOT_HOURS", "12").split(",", false)
	GameClock.minutes = roundi(float(hours[0]) * 60.0)
	var forced := {}
	if OS.get_environment("SHOT_WEATHER") != "":
		forced = {"snow": 0.0, "rain": 0.0, "clouds": 0.3}
		for pair in OS.get_environment("SHOT_WEATHER").split(",", false):
			var kv := pair.split("=")
			forced[kv[0]] = float(kv[1])
		_force(forced)
	var region_id := _env("SHOT_REGION", "mirror_lake")
	await world.go_to_region(region_id, _env("SHOT_SPAWN", "arrival"))
	if OS.get_environment("SHOT_AT") != "":
		var xy := OS.get_environment("SHOT_AT").split(",")
		world.player.global_position = (world.region as Node2D).to_global(Vector2(float(xy[0]), float(xy[1])))
		world._camera().reset_smoothing()
	world.hud.visible = false
	var off := OS.get_environment("SHOT_OFF").split(",", false)
	if not off.is_empty():
		for node in world.find_children("*", "", true, false):
			var script: Script = node.get_script()
			var cls := str(script.get_global_name()) if script else ""
			if str(node.name) in off or cls in off or node.get_class() in off:
				node.queue_free()
	var dir := _env("SHOT_DIR", "user://")
	var frames := int(_env("SHOT_FRAMES", "40"))
	for hour in hours:
		GameClock.minutes = roundi(float(hour) * 60.0)
		for i in frames:
			if not forced.is_empty():
				_force(forced)
			await get_tree().process_frame
		var image := get_viewport().get_texture().get_image()
		image.save_png("%s/%s_%s.png" % [dir, _env("SHOT_NAME", region_id), hour.replace(".", "_")])
		for i in int(_env("SHOT_CLIP", "0")):
			await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/%s_%s_clip_%03d.png" % [dir, _env("SHOT_NAME", region_id), hour.replace(".", "_"), i])
		if OS.get_environment("SHOT_FLASH") != "":
			var atmosphere: Node = world.get_node("Atmosphere")
			atmosphere.set_process(false)
			atmosphere._mat.set_shader_parameter("flash", float(OS.get_environment("SHOT_FLASH")))
			for i in 3:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/%s_%s_flash.png" % [dir, _env("SHOT_NAME", region_id), hour.replace(".", "_")])
			atmosphere._last_flash = -1.0
			atmosphere.set_process(true)
	get_tree().quit()


## Makes today's weather [param w], whatever the date rolled.
func _force(w: Dictionary) -> void:
	Weather.park_today()
	Weather._today = w
