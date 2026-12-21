extends Node
## Stills of a night on the wall on the v2 climbing screen (LookBivy), as the
## real screen shows it. Needs a window (xvfb-run, not --headless).
##   BIVY_PITCH  the pitch below the bivy (default 4; 14 sleeps hanging)
##   BIVY_AT     seconds into the night to shoot at (default "1,4,7,12.9")
##   BIVY_SKY    clear (default) or rain
##   BIVY_OUT    path without the ending (default user://climb_v2_bivy)
## Run: xvfb-run godot --path . --fixed-fps 30 res://tools/shots/climb_v2_bivy_shot.tscn


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	var conditions := WallWeather.CALM.duplicate()
	conditions["storm_hour"] = -1.0
	conditions["rain"] = 0.7 if _env("BIVY_SKY", "clear") == "rain" else 0.0
	ClimbLookLive.force_conditions = conditions
	var route := load("res://data/routes/the_nose.tres") as RouteData
	ClimbV2LeaderBot.kit_up(route)
	GameClock.minutes = int(float(_env("BIVY_FROM", "18.4")) * 60.0)
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(route, 1)
	screen.auto_close = false
	add_child(screen)
	var look := screen.look as ClimbLookLive
	look.sound.mute = true
	var director := screen.director
	director._begin_pitch(int(_env("BIVY_PITCH", "4")))
	director.go(&"climb")
	screen.session.pose.hip = screen.session.wall.top - Vector2(0, 0.8)
	director.go(&"belay")
	for i in 60:
		await get_tree().process_frame
	director.go(&"bivy")
	var clock := 0.0
	var n := 0
	for at: String in _env("BIVY_AT", "1,4,7,12.9").split(",", false):
		while clock < float(at):
			await get_tree().process_frame
			clock += get_process_delta_time()
		await RenderingServer.frame_post_draw
		var path := "%s_%d.png" % [_env("BIVY_OUT", "user://climb_v2_bivy"), n]
		get_viewport().get_texture().get_image().save_png(path)
		print("saved ", path, " at ", look.hour())
		n += 1
	ClimbLookLive.force_conditions = null
	get_tree().quit()
