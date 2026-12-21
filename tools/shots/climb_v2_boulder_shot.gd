extends Node
## Stills of a boulder problem on the new climbing: the route card, on the
## wall with the spotter under you, a fall onto the pad, up again, and the
## card at the end. Needs a window (xvfb-run, not --headless).
##   BOULDER_OUT  folder for the stills (default user://boulder_shot)
##   BOULDER_HOUR light it at this hour (default 10)
## Run: xvfb-run -a godot --path . res://tools/shots/climb_v2_boulder_shot.tscn

var _out := ""
var _n := 0


func _ready() -> void:
	ClimbSystems.pins.clear()
	_out = OS.get_environment("BOULDER_OUT")
	if _out == "":
		_out = "user://boulder_shot"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	var hour := OS.get_environment("BOULDER_HOUR")
	ClimbLookLive.force_hour = float(hour) if hour != "" else 10.0
	var route := load("res://data/routes/midnight_lightning.tres") as RouteData
	ClimbV2LeaderBot.kit_up(route)
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	# a dry day, so the problem goes
	screen.setup(route, 2, ClimbV2LeaderBot.day_for(route))
	screen.show_bookends = true
	screen.auto_close = false
	add_child(screen)
	(screen.look as ClimbLookLive).sound.mute = true
	await _wait(60)
	await _still("card")
	screen._start_from_route_card()
	await _wait(60)
	await _still("read")
	var director := screen.director
	var bot := ClimbV2LeaderBot.new(director)
	for i in 4:
		bot.step()
		await _wait(30)
	await _wait(30)
	await _still("on_the_wall")
	if director.session.phase == &"climb":
		director.take_fall()
	await _wait(10)
	await _still("falling")
	await _wait(90)
	await _still("on_the_pad")
	director.handle_verb(&"commit", true)
	await _wait(60)
	await _still("try_again")
	for i in 200:
		if director.done:
			break
		var moves := director.session.result.moves
		bot.step()
		await _wait(12)
		if director.session.result.moves > moves and director.session.pose.hip.y > 3.0 and _n < 8:
			await _wait(30)
			await _still("high")
	await _wait(90)
	await _still("end")
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _still(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var path := "%s/%02d_%s.png" % [_out, _n, tag]
	_n += 1
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))
