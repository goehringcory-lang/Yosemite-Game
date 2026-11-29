extends Node
## Headless test of the climbing v2 controls polish (all real systems): pad B
## backs out of cards, the mouse can't eat, a card doesn't throw away the aim
## and hips you set, hip shifts don't take in slack, unclipped bolts give
## their draw back, the rack and rest only offer what would do something, and
## Esc at the last anchor can't turn a send into a failure.
## Run: godot --headless --path . res://tests/climb_v2_controls_test.tscn
## Exit code is the number of failed checks.

const IT := preload("res://tests/climb_v2_integration_test.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	ClimbSystems.pins.clear()
	test_input()
	test_card_keeps_aim()
	test_hips_keep_slack()
	test_draw_comes_back()
	test_rack_needs_gear()
	test_rest_needs_gain()
	test_last_anchor()
	ClimbSystems.pins.clear()
	print("OK: %d failure(s)" % failures)
	get_tree().quit(failures)


func _director(route_id: String, rack: V2Rack = null) -> ClimbDirector:
	var it = IT.new()
	var d := ClimbDirector.new()
	d.setup(load("res://data/routes/%s.tres" % route_id), 7, it._easy_mods(), rack if rack else it._full_rack())
	it.free()
	d.start()
	return d


func _pad(button: JoyButton, down := true) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = down
	return e


func test_input() -> void:
	var b := _pad(JOY_BUTTON_B)
	check(ClimbInput.verbs_for(b, &"climb") == [[&"body", true]], "pad B on the wall is the body button")
	for phase: StringName in [&"clip", &"place", &"fall", &"special", &"belay"]:
		check(ClimbInput.verbs_for(b, phase) == [[&"cancel", true]], "pad B backs out of the %s card" % phase)
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	check(ClimbInput.verbs_for(right).is_empty(), "a right click on the wall doesn't eat")
	var left := InputEventMouseButton.new()
	left.button_index = MOUSE_BUTTON_LEFT
	left.pressed = true
	check(ClimbInput.verbs_for(left) == [[&"commit", true]], "a left click takes the move")


func test_card_keeps_aim() -> void:
	var d := _director("nutcracker")
	d.handle_verb(&"commit", true)
	var phase := d.current as BodyAimPhase
	check(phase != null, "climbing after the read")
	var pick := ""
	for hid in phase.aim_set:
		if hid != phase.aimed:
			pick = hid
			break
	phase.aim_at(pick)
	phase.set_hip_shift(Vector2(0.15, 0))
	var shift := phase.hip_shift
	# Back from a card (the rack, a clip) at the same stance.
	d.handle_verb(&"rack", true)
	check(d.session.phase == &"place", "T opens the rack at the crack")
	d.handle_verb(&"cancel", true)
	check(phase.aimed == pick and phase.hip_shift == shift and shift != Vector2.ZERO,
		"coming back from a card keeps the aim and the hips (%s %s)" % [phase.aimed, phase.hip_shift])
	d.retreat()


func test_hips_keep_slack() -> void:
	var d := _director("nutcracker")
	d.handle_verb(&"commit", true)
	var phase := d.current as BodyAimPhase
	d.session.rope.slack_m = 2.0
	phase.set_hip_shift(Vector2(0.15, 0))
	phase.set_hip_shift(Vector2(-0.15, 0))
	phase.set_hip_shift(Vector2.ZERO)
	check(is_equal_approx(d.session.rope.slack_m, 2.0), "shifting the hips doesn't take in slack (%.2f)" % d.session.rope.slack_m)
	d.retreat()


func test_draw_comes_back() -> void:
	var d := _director("nutcracker")
	var s := d.session
	var bolt: V2Piece = null
	for fp in s.wall.fixed:
		if fp.kind != &"anchor":
			bolt = fp
			break
	if bolt == null:
		for id in ["glacier_point_apron", "firefall_slab", "snake_dike", "astroman"]:
			d.retreat()
			d = _director(id)
			s = d.session
			for fp in s.wall.fixed:
				if fp.kind != &"anchor":
					bolt = fp
					break
			if bolt:
				break
	check(bolt != null, "a route with a bolt or pin to clip")
	if bolt == null:
		return
	var before := s.rack.count("quickdraw")
	s.rack.take("quickdraw")
	bolt.clipped = true
	bolt.sling_m = 0.12
	s.rope.clipped.append(bolt.id)
	s.sys.rope.remove(bolt.id)
	check(s.rack.count("quickdraw") == before, "a draw on a bolt the rope left comes back to the rack (%d/%d)" % [s.rack.count("quickdraw"), before])
	d.retreat()


func test_rack_needs_gear() -> void:
	var rack := V2Rack.new()
	rack.items.assign([{"id": "quickdraw", "kind": "draw", "width_min": -1, "width_max": -1, "count": 12, "name": "Quickdraw"}])
	var d := _director("nutcracker", rack)
	d.handle_verb(&"commit", true)
	var g = d.session.sys.gear
	var at_crack: bool = not g.placeable().is_empty()
	var other: bool = not g.pins_in_reach().is_empty() or not g.booty_in_reach().is_empty()
	check(at_crack and not other, "the first stance on the Nutcracker is beside a crack")
	check(not g.can_rack(), "with no cam or nut left, a crack doesn't open the rack")
	check(not d.handle_verb(&"rack", true) and d.session.phase == &"climb", "and T does nothing")
	d.retreat()


func test_rest_needs_gain() -> void:
	var d := _director("nutcracker")
	d.handle_verb(&"commit", true)
	var s := d.session
	var kind: StringName = s.sys.body.rest_kind()
	if kind == &"":
		kind = &"jug"
	s.effort.pump = 0.0
	var minutes := s.minutes
	check(not d.can_rest(kind) or kind in [&"stance", &"hang"], "a rest that wins nothing back isn't offered (%s)" % kind)
	s.effort.pump = 0.8
	check(d.can_rest(kind), "a pumped rest is")
	s.effort.pump = 0.0
	if s.sys.body.rest_kind() != &"" and not d.can_rest():
		d.handle_verb(&"rest", true)
		check(s.minutes == minutes, "and pressing rest then costs no time")
	d.retreat()


func test_last_anchor() -> void:
	var d := _director("midnight_lightning")
	d.handle_verb(&"commit", true)
	d.go(&"belay")
	d.handle_verb(&"cancel", true)
	d.handle_verb(&"cancel", true)
	check(not d.done, "Esc twice at the last anchor doesn't rappel off a finished route")
	d.handle_verb(&"commit", true)
	check(d.done and d.session.result.success, "Space there tops out")
