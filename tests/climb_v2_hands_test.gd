extends Node
## Headless test of what your hands do on the wall (ClimbControls), by sending
## the climbing screen real key, mouse and gamepad events:
##   - the left stick aims at the hold it points to, one aim per push, keeps it
##     when let go, ignores a worn stick's drift, and never climbs by itself;
##   - the right stick, B + left stick and a right-drag lean the hips; a tap
##     squares them; B again drops the aim;
##   - two arrows together mean the corner, a held arrow repeats, and one held
##     over from the last stance does nothing;
##   - a click only takes the hold under the pointer, and a nudged mouse
##     doesn't steal the aim from the keys;
##   - swapping hands and back finds the aim and the hips again;
##   - a move that can't go says so and costs nothing;
##   - with "Simple" climbing moves the body still picks for you.
## Run: godot --headless --path . res://tests/climb_v2_hands_test.tscn
## Exit code is the number of failed checks.

const IT := preload("res://tests/climb_v2_integration_test.gd")

var failures := 0
var screen: ClimbScreenV2
var phase: BodyAimPhase


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	ClimbSystems.pins.clear()
	await test_stick()
	await test_hips()
	await test_keys()
	await test_mouse()
	await test_mind_changes()
	await test_simple()
	Rumble.pad = -1
	print("OK: %d failure(s)" % failures)
	get_tree().quit(failures)


func _open(assists := PackedStringArray()) -> void:
	var it = IT.new()
	var mods: V2Modifiers = it._easy_mods()
	mods.assists = assists
	screen = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(load("res://data/routes/nutcracker.tres"), 7, mods, it._full_rack())
	it.free()
	add_child(screen)
	screen.set_process(false)
	await get_tree().process_frame
	screen.director.handle_verb(&"commit", true)
	phase = screen.director.current as BodyAimPhase
	_frames(2)


func _shut() -> void:
	screen.queue_free()
	await get_tree().process_frame


func _frames(n: int) -> void:
	for i in n:
		screen._process(1.0 / 60.0)


func _stick(x: float, y: float, right := false) -> void:
	for pair: Array in [[JOY_AXIS_RIGHT_X if right else JOY_AXIS_LEFT_X, x], [JOY_AXIS_RIGHT_Y if right else JOY_AXIS_LEFT_Y, -y]]:
		var e := InputEventJoypadMotion.new()
		e.axis = pair[0]
		e.axis_value = pair[1]
		screen._unhandled_input(e)
	_frames(1)


func _pad(button: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = down
	screen._unhandled_input(e)


func _key(action: StringName, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = down
	screen._unhandled_input(e)


func _tap(action: StringName) -> void:
	_key(action, true)
	_key(action, false)


func _mouse_to(at: Vector2, from: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.relative = at - from
	screen._unhandled_input(e)


func _click(button: MouseButton, at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.position = at
	e.pressed = down
	screen._unhandled_input(e)


func _px(hid: String) -> Vector2:
	return screen.world.get_transform() * ClimberView.px(screen.session.wall.hold(hid).pos)


func _shoulder() -> Vector2:
	return ClimbBody.shoulder(phase.body.base_hip(), screen.session.pose.next_hand)


## The first hold in reach that can (or can't) be taken as you stand.
func _find(valid: bool) -> String:
	for hid in phase.aim_set:
		if phase.body.preview(hid).valid == valid:
			return hid
	return ""


func test_stick() -> void:
	await _open()
	var s := screen.session
	for v: float in [0.25, 0.15, 0.25]:
		_stick(0.0, v)
	check(phase.aimed == "", "a stick resting off centre aims at nothing")
	_stick(0, 0)
	# Point at every hold as far away as an arm, and count the ones it gets.
	var tried := 0
	var got := 0
	for hid: String in phase.aim_set.duplicate():
		var to := s.wall.hold(hid).pos - _shoulder()
		if to.length() < BodyTuning.REACH_M * 0.8:
			continue
		tried += 1
		phase.clear_aim()
		var dir := to.normalized()
		for t: float in [0.6, 1.0, 1.0, 0.7, 0.3, 0.0]:
			_stick(dir.x * t, dir.y * t)
		if phase.aimed != "":
			var off := rad_to_deg(absf(dir.angle_to(s.wall.hold(phase.aimed).pos - _shoulder())))
			got += 1 if off < 25.0 else 0
	check(tried > 0 and got == tried, "the stick aims the way it points and keeps it when let go (%d of %d)" % [got, tried])
	# Leaning on the stick and mashing X can't climb the pitch.
	phase.clear_aim()
	var moves := s.result.moves
	_stick(0, 1)
	_stick(0, 1)
	for i in 12:
		_pad(JOY_BUTTON_X, true)
		_pad(JOY_BUTTON_X, false)
		_stick(0, 1)
	check(s.result.moves - moves <= 1, "holding the stick and mashing X takes one move at most (%d)" % (s.result.moves - moves))
	_stick(0, 0)
	check(ClimbInput.verbs_for(_axis(0.3)).is_empty() and ClimbInput.verbs_for(_axis(0.6)) == [[&"aim_down", true]]
		and ClimbInput.verbs_for(_axis(0.42)).is_empty() and ClimbInput.verbs_for(_axis(0.2)) == [[&"aim_down", false]], "on the cards a stick needs a real push and doesn't chatter")
	await _shut()


func _axis(v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_LEFT_Y
	e.axis_value = v
	return e


func test_hips() -> void:
	await _open()
	var hid := _find(true)
	phase.aim_at(hid)
	_stick(0, -1, true)
	check(phase.hip_shift == Vector2(0, BodyTuning.HIP_MIN.y), "the right stick sits the hips as low as they go (%s)" % phase.hip_shift)
	_stick(0, 0, true)
	check(phase.hip_shift == Vector2(0, BodyTuning.HIP_MIN.y) and phase.aimed == hid, "and they stay there, on the same aim, when it's let go")
	_stick(0.5, 0, true)
	check(phase.hip_shift == Vector2(0.15, 0), "half a push is one step (%s)" % phase.hip_shift)
	_stick(0, 0, true)
	_pad(JOY_BUTTON_B, true)
	_pad(JOY_BUTTON_B, false)
	check(phase.hip_shift == Vector2.ZERO and phase.aimed == hid, "a tap of B squares the hips and keeps the aim")
	_pad(JOY_BUTTON_B, true)
	_stick(-1, 0)
	_stick(0, 0)
	_pad(JOY_BUTTON_B, false)
	check(phase.hip_shift == Vector2(BodyTuning.HIP_MIN.x, 0) and phase.aimed == hid, "B and the left stick lean them too, and letting go keeps it (%s)" % phase.hip_shift)
	for i in 2:
		_pad(JOY_BUTTON_B, true)
		_pad(JOY_BUTTON_B, false)
	check(phase.hip_shift == Vector2.ZERO and phase.aimed == "" and not screen.director.retreat_armed(), "B again lets go of the aim")
	await _shut()


func test_keys() -> void:
	await _open()
	phase.aim_toward(Vector2(1, 1).normalized(), "")
	var corner := phase.aimed
	phase.clear_aim()
	_frames(10)
	_key(&"move_up", true)
	_frames(1)
	_key(&"move_right", true)
	_key(&"move_up", false)
	_key(&"move_right", false)
	check(phase.aimed == corner, "Up and Right together aim at the corner between (%s)" % [phase.aimed])
	_frames(20)
	phase.clear_aim()
	var seen := {}
	_tap(&"move_down")
	_frames(10)
	_key(&"move_up", true)
	for i in 60:
		seen[phase.aimed] = true
		_frames(1)
	_key(&"move_up", false)
	var last := phase.aimed
	_frames(10)
	_tap(&"move_up")
	check(seen.size() >= 2 and phase.aimed == last, "a held arrow walks on to the last hold (%d holds)" % seen.size())
	_key(&"run", true)
	_key(&"move_down", true)
	_frames(60)
	check(phase.hip_shift == Vector2(0, BodyTuning.HIP_MIN.y), "Shift with a held arrow sits all the way")
	_key(&"move_down", false)
	_key(&"run", false)
	_tap(&"run")
	phase.aim_at(_find(true))
	_key(&"move_up", true)
	phase.aim_at(_find(true))
	_tap(&"use_tool")
	_frames(90)
	check(phase.aimed == "", "an arrow held over from the last stance aims at nothing")
	_key(&"move_up", false)
	await _shut()


func test_mouse() -> void:
	await _open()
	var s := screen.session
	var hid := _find(true)
	_frames(60)
	_mouse_to(_px(hid), _px(hid) + Vector2(40, 0))
	check(phase.aimed != "", "pointing at a hold aims at it")
	phase.aim_at(hid)
	var empty := Vector2(-4000, -4000)
	_mouse_to(empty, _px(hid))
	check(phase.aimed == "", "pointing away from every hold lets go of it")
	var moves := s.result.moves
	_click(MOUSE_BUTTON_LEFT, empty, true)
	_click(MOUSE_BUTTON_LEFT, empty, false)
	check(s.result.moves == moves and s.bus.names()[-1] == &"move_refused", "a click on bare rock takes nothing, and says so")
	# The keys' aim survives a nudge, and a click elsewhere isn't a yes to it.
	_tap(&"move_up")
	var aim := phase.aimed
	_mouse_to(empty + Vector2(3, 0), empty)
	check(phase.aimed == aim and aim != "", "a nudged mouse leaves the keys' aim alone")
	_click(MOUSE_BUTTON_LEFT, empty, true)
	check(s.result.moves == moves, "clicking off the aimed hold doesn't take it")
	# Drag the hips.
	phase.aim_at(hid)
	var at := _px(hid)
	_click(MOUSE_BUTTON_RIGHT, at, true)
	_mouse_to(at + Vector2(0, 40), at)
	_click(MOUSE_BUTTON_RIGHT, at + Vector2(0, 40), false)
	check(phase.hip_shift == Vector2(0, -0.3) and phase.aimed == hid, "a right-drag down sits the hips on the same aim (%s)" % phase.hip_shift)
	_click(MOUSE_BUTTON_RIGHT, at, true)
	_click(MOUSE_BUTTON_RIGHT, at, false)
	check(phase.hip_shift == Vector2.ZERO, "a right click squares them")
	var hand := s.pose.next_hand
	_click(MOUSE_BUTTON_MIDDLE, at, true)
	_click(MOUSE_BUTTON_MIDDLE, at, false)
	check(s.pose.next_hand != hand, "a middle click swaps hands")
	_click(MOUSE_BUTTON_MIDDLE, at, true)
	phase.aim_at(hid)
	_click(MOUSE_BUTTON_LEFT, _px(hid), true)
	check(s.result.moves == moves + 1, "a click on the aimed hold takes it")
	await _shut()


func test_mind_changes() -> void:
	await _open()
	var s := screen.session
	var hid := _find(true)
	phase.aim_at(hid)
	phase.set_hip_shift(Vector2(0.15, -0.15))
	_tap(&"climb_swap")
	check(phase.hip_shift == Vector2.ZERO, "the other hand starts with the hips square")
	_tap(&"climb_swap")
	check(phase.aimed == hid and phase.hip_shift == Vector2(0.15, -0.15), "swapping back finds the aim and the hips you had set")
	phase.set_hip_shift(Vector2.ZERO)
	phase.clear_aim()
	var before := [s.effort.pump, s.effort.gas, s.minutes, s.result.moves]
	Rumble.pad = 0
	_pad(JOY_BUTTON_X, true)
	check(Rumble.last == "refuse", "X with nothing aimed knocks once in the controller")
	var no := _find(false)
	check(no != "", "there is a hold here that can't be taken")
	if no != "":
		phase.aim_at(no)
		_pad(JOY_BUTTON_X, true)
		check(s.bus.names()[-1] == &"move_refused", "a move that can't go is refused out loud")
	check([s.effort.pump, s.effort.gas, s.minutes, s.result.moves] == before, "and costs nothing")
	check(phase.hint().contains("LB swap"), "the hint names the pad's buttons (%s)" % phase.hint())
	phase.aim_at(hid)
	check(Rumble.last in ["aim", "barely"], "trying a hold ticks (%s)" % Rumble.last)
	_pad(JOY_BUTTON_X, true)
	screen.climber._process(0.0)
	for i in 90:
		screen.climber._process(1.0 / 60.0)
	check(Rumble.last == "latch", "and the hand landing is felt (%s)" % Rumble.last)
	Rumble.pad = -1
	await _shut()


func test_simple() -> void:
	await _open(PackedStringArray(["simple_moves"]))
	var s := screen.session
	check(phase.aimed != "", "Simple moves still pick the first hold")
	var moves := s.result.moves
	_tap(&"use_tool")
	check(s.result.moves == moves + 1 and phase.aimed != "", "and Space alone climbs on")
	_mouse_to(Vector2(-4000, -4000), Vector2.ZERO)
	check(phase.aimed != "", "the pointer off the rock doesn't lose the pick")
	_pad(JOY_BUTTON_B, true)
	_pad(JOY_BUTTON_B, false)
	check(phase.aimed != "", "nor does a tap of B")
	await _shut()
