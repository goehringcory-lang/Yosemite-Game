extends Node
## Plays a real route on the new climbing (v2) with the full-stack bot at a
## watchable pace, on the kit the game would give you, and saves a still the
## first time each kind of moment comes up (read, climb, clip, place, fall,
## special, belay, result) plus one every PLAY_EVERY bot steps. With
## --write-movie it films the climb. Needs a window (xvfb-run, not --headless).
##   PLAY_ROUTE  route id (default nutcracker)     PLAY_SEED   wall seed (1)
##   PLAY_STEPS  bot steps before stopping (400)   PLAY_PACE   frames per step (10)
##   PLAY_EVERY  a still every this many steps (0 = off)
##   PLAY_HOUR   light it at this hour (default the game clock)
##   PLAY_OUT    folder for the stills (default user://climb_v2_play)
## Run: xvfb-run godot --path . --fixed-fps 30 res://tools/shots/climb_v2_play.tscn

const Bot := preload("res://tests/climb_v2_integration_test.gd")

var _seen := {}
var _out := ""
var _n := 0


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	ClimbSystems.pins.clear()
	var route := load("res://data/routes/%s.tres" % _env("PLAY_ROUTE", "nutcracker")) as RouteData
	_out = _env("PLAY_OUT", "user://climb_v2_play")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	if _env("PLAY_HOUR", "") != "":
		ClimbLookLive.force_hour = float(_env("PLAY_HOUR", "10"))
	ClimbV2LeaderBot.kit_up(route)
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(route, int(_env("PLAY_SEED", "1")))
	screen.auto_close = false
	add_child(screen)
	var look := screen.look as ClimbLookLive
	if look and _env("PLAY_SOUND", "0") != "1":
		look.sound.mute = true
	var bot := ClimbV2LeaderBot.new(screen.director)
	var pace := int(_env("PLAY_PACE", "10"))
	var every := int(_env("PLAY_EVERY", "0"))
	var steps := int(_env("PLAY_STEPS", "400"))
	for i in 45:
		await get_tree().process_frame
	await _still("read")
	for step in steps:
		if screen.director.done:
			break
		bot.step()
		for i in pace:
			await get_tree().process_frame
		var phase := String(screen.session.phase)
		if not _seen.has(phase):
			await _still(phase)
		elif every > 0 and step % every == 0:
			await _still("step%03d_%s" % [step, phase])
	for i in 60:
		await get_tree().process_frame
	await _still("end")
	ClimbLookLive.force_hour = -1.0
	get_tree().quit()


func _still(tag: String) -> void:
	_seen[tag] = true
	await RenderingServer.frame_post_draw
	var path := "%s/%02d_%s.png" % [_out, _n, tag]
	_n += 1
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))
