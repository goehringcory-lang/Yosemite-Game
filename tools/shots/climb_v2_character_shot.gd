extends Node
## Stills of what makes each v2 route itself: starts at a given pitch, lets the
## leader bot climb to a height, and saves the real climbing screen there.
##   CHAR_CASES  "route:pitch:height[:hour],..." (pitch from 1, height in metres;
##               pitch 0 = the route card before the climb)
##   CHAR_OUT    folder for the stills (default user://climb_v2_character)
## Run: xvfb-run godot --path . --fixed-fps 30 res://tools/shots/climb_v2_character_shot.tscn

const DEFAULT := "snake_dike:0:0,snake_dike:2:8.8,the_nose:4:12.4,lyell_glacier:3:6.8:7,royal_arches:6:3.9"


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	ClimbSystems.pins.clear()
	var out := ProjectSettings.globalize_path(_env("CHAR_OUT", "user://climb_v2_character"))
	DirAccess.make_dir_recursive_absolute(out)
	for case in _env("CHAR_CASES", DEFAULT).split(",", false):
		var parts := case.split(":")
		await _shoot(parts[0], int(parts[1]), float(parts[2]), float(parts[3]) if parts.size() > 3 else 10.0, out)
	get_tree().quit()


func _shoot(id: String, pitch: int, height: float, hour: float, out: String) -> void:
	var route := load("res://data/routes/%s.tres" % id) as RouteData
	ClimbLookLive.force_hour = hour
	ClimbV2LeaderBot.kit_up(route)
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(route, 1)
	screen.auto_close = false
	add_child(screen)
	if screen.look is ClimbLookLive:
		(screen.look as ClimbLookLive).sound.mute = true
	if pitch == 0:
		screen.call("_open_route_card")
	else:
		var d := screen.director
		if pitch > 1:
			d._begin_pitch(pitch - 1)
		var bot := ClimbV2LeaderBot.new(d)
		for i in 400:
			if d.done or d.session.pitch != pitch - 1 or (d.session.phase == &"climb" and d.session.pose.hip.y >= height):
				break
			bot.step()
			if i % 4 == 0:
				await get_tree().process_frame
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path := "%s/%s_p%d_%d.png" % [out, id, pitch, roundi(height)]
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)
	screen.queue_free()
	await get_tree().process_frame
