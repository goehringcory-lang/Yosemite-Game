extends Node
## Films the climbing screen (v2) answering a gamepad: the left stick is pushed
## toward one hold after another, the right stick leans the hips, a bad hold is
## refused, a good one is taken. The stick is drawn in the corner.
##   HANDS_ROUTE (nutcracker)  HANDS_SEED (7)  HANDS_OUT: a folder for stills
## Run: xvfb-run godot --path . --fixed-fps 30 --write-movie out.avi res://tools/shots/climb_v2_hands_shot.tscn

const PUSHES := [Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(0, 1), Vector2(1, 0.1), Vector2(-1, 0.1), Vector2(0.4, 0.9)]

var screen: ClimbScreenV2
var _axis := {"l": Vector2.ZERO, "r": Vector2.ZERO}
var _pad := Control.new()
var _shots := 0


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	ClimbSystems.pins.clear()
	var route := load("res://data/routes/%s.tres" % _env("HANDS_ROUTE", "nutcracker")) as RouteData
	ClimbLookLive.force_hour = 10.0
	ClimbV2LeaderBot.kit_up(route)
	screen = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(route, int(_env("HANDS_SEED", "7")), ClimbV2LeaderBot.day_for(route))
	screen.auto_close = false
	add_child(screen)
	if screen.look is ClimbLookLive:
		(screen.look as ClimbLookLive).sound.mute = true
	Lessons.stop("climb_v2")
	_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.draw.connect(_draw_pad)
	screen.add_child(_pad)
	await _wait(30)
	screen.director.handle_verb(&"commit", true)
	# A few moves up, so there is rock all round.
	var bot := ClimbV2LeaderBot.new(screen.director)
	for i in 400:
		if screen.session.phase == &"climb" and screen.session.result.moves >= 6:
			break
		bot.step()
	Lessons.stop("climb_v2")
	await _wait(45)
	_button(JOY_BUTTON_X)
	await _wait(12)
	await _still("nothing_aimed")
	await _wait(24)
	for to: Vector2 in PUSHES:
		await _push("l", to, 16)
	for to: Vector2 in [Vector2(0, -1), Vector2(0.9, 0), Vector2(-0.6, 0.6)]:
		await _push("r", to, 14)
	_button(JOY_BUTTON_B)
	await _wait(12)
	_button(JOY_BUTTON_X)
	await _wait(40)
	ClimbLookLive.force_hour = -1.0
	get_tree().quit()


func _push(which: String, to: Vector2, hold: int) -> void:
	for t: float in [0.4, 0.8, 1.0]:
		_stick(which, to.limit_length(1.0) * t)
		await _wait(1)
	await _wait(hold)
	await _still("left" if which == "l" else "hips")
	for t: float in [0.4, 0.0]:
		_stick(which, to * t)
		await _wait(1)
	await _wait(6)


func _stick(which: String, v: Vector2) -> void:
	_axis[which] = v
	var x := JOY_AXIS_LEFT_X if which == "l" else JOY_AXIS_RIGHT_X
	var y := JOY_AXIS_LEFT_Y if which == "l" else JOY_AXIS_RIGHT_Y
	for pair: Array in [[x, v.x], [y, -v.y]]:
		var e := InputEventJoypadMotion.new()
		e.axis = pair[0]
		e.axis_value = pair[1]
		screen._unhandled_input(e)


func _button(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		screen._unhandled_input(e)


func _draw_pad() -> void:
	var at := Vector2(_pad.size.x - 190.0, 56.0)
	for which: String in ["l", "r"]:
		_pad.draw_circle(at, 34.0, Color(0.08, 0.1, 0.14, 0.8))
		_pad.draw_arc(at, 34.0, 0.0, TAU, 40, Color(1, 1, 1, 0.6), 1.5, true)
		var v: Vector2 = _axis[which]
		_pad.draw_circle(at + Vector2(v.x, -v.y) * 24.0, 11.0, Color("f2b850") if v.length() > 0.1 else Color(1, 1, 1, 0.7))
		at.x += 90.0


func _wait(frames: int) -> void:
	for k in frames:
		_pad.queue_redraw()
		await get_tree().process_frame


func _still(tag: String) -> void:
	var out := _env("HANDS_OUT", "")
	if out == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [out, _shots, tag])
	_shots += 1
