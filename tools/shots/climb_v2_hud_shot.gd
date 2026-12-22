extends Node
## Saves the climbing screen's HUD in the states that are slow to reach by
## climbing: the route card, tired and low on energy with every action lit, a
## fall, the summit and the result card.
##   HUD_ROUTE (nutcracker)   HUD_HOUR (10)   HUD_OUT (user://climb_v2_hud)
##   HUD_PAD=1  prompts for a gamepad     VALLEY_TEXT_SIZE=0|1|2  letter size
## Run: xvfb-run godot --path . --fixed-fps 30 res://tools/shots/climb_v2_hud_shot.tscn

var _out := ""
var _n := 0
var screen: ClimbScreenV2


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	ClimbSystems.pins.clear()
	_out = _env("HUD_OUT", "user://climb_v2_hud")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ClimbLookLive.force_hour = float(_env("HUD_HOUR", "10"))
	Settings.ensure_loaded()
	if _env("HUD_PAD", "0") == "1":
		Settings.prompts = Settings.Prompts.GAMEPAD
	Settings.tips = false
	var route := load("res://data/routes/%s.tres" % _env("HUD_ROUTE", "nutcracker")) as RouteData
	ClimbV2LeaderBot.kit_up(route)
	screen = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.auto_close = false
	screen.show_bookends = true
	screen.setup(route, 1)
	add_child(screen)
	if screen.look is ClimbLookLive:
		(screen.look as ClimbLookLive).sound.mute = true
	await _wait(30)
	await _still("route_card")
	screen._start_from_route_card()
	await _wait(20)
	await _still("read")
	var d := screen.director
	d.handle_verb(&"commit", true)
	var bot := ClimbV2LeaderBot.new(d)
	for i in 40:
		if d.done or (d.session.phase == &"climb" and i > 14):
			break
		bot.step()
	await _wait(20)
	if d.session.phase == &"climb":
		d.session.effort.pump = 0.68
		d.session.effort.gas = 0.31
		d.session.bus.send(&"effort_changed", [d.session.effort])
		var aim := d.current as BodyAimPhase
		if aim and not aim.aim_set.is_empty():
			for hid in aim.aim_set:
				var m := d.preview(hid)
				if m.valid and not m.has_tag("reposition"):
					aim.aim_at(hid)
					break
		(d.session.sys.falls as ClimbFalls).session.bus.send(&"partner_said", ["Shake one arm out if you find a good hold. I've got you."])
		await _wait(40)
		await _still("tired")
		d.take_fall("pump")
		await _wait(50)
		await _still("fall")
	var r := V2Result.new()
	r.route = route
	r.success = true
	r.minutes = 312
	r.moves = 148
	r.falls = 1
	r.clips = 17
	r.back_clips = 1
	r.perfect_cruxes = 2
	r.slipped_cruxes = 1
	r.pitches_done = screen._pitch_count
	if route.nights > 0:
		r.nights.append({"night": 1})
	screen.result = r
	screen._open_summit_view(r)
	await _wait(60)
	await _still("summit")
	screen._open_result_from_summit()
	await _wait(5)
	await _still("result")
	ClimbLookLive.force_hour = -1.0
	get_tree().quit()


func _wait(frames: int) -> void:
	for k in frames:
		await get_tree().process_frame


func _still(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var path := "%s/%02d_%s.png" % [_out, _n, tag]
	_n += 1
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))
