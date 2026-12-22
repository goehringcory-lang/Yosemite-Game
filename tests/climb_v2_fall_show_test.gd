extends Node
## Headless test that a climbing v2 fall is seen, not skipped: on the real
## screen the climber drops through the air over time, Space can't cut the
## fall short, the reason and the partner wait for the rope to catch, and the
## camera, sounds and overlay share one clock (FallClock).
## Run: godot --headless --path . res://tests/climb_v2_fall_show_test.tscn
## Exit code is the number of failed checks.

const Falls := preload("res://tests/climb_v2_falls_test.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	Settings.tips = false
	await test_fall_plays()
	await test_slip_plays()
	print("\nOK: %d failure(s)" % failures)
	get_tree().quit(failures)


func new_screen() -> ClimbScreenV2:
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(Falls.fixture_route(2), 7, V2Modifiers.new(), Falls.fixture_rack())
	add_child(screen)
	await get_tree().process_frame
	screen.director.go(&"climb")
	return screen


func overlay_of(screen: Node) -> FallsOverlay:
	return screen.find_children("*", "FallsOverlay", true, false)[0]


func press_space() -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = ClimbInput.VERBS[&"commit"]
		e.pressed = down
		get_viewport().push_input(e)


func test_fall_plays() -> void:
	var screen := await new_screen()
	var s := screen.session
	for piece_id in ["bolt_1", "bolt_2"]:
		if s.piece(piece_id):
			s.piece(piece_id).clipped = true
			s.rope.clipped.append(piece_id)
	var bolt := s.piece(s.rope.clipped[-1])
	s.pose.hip = bolt.pos + Vector2(0.1, 2.0)
	screen.climber.show_pose(s.pose)
	var motion: ClimberMotion = (screen.climber as ClimberArt).motion
	var o := overlay_of(screen)
	for i in 5:
		await get_tree().process_frame
	motion.snap(s.pose)
	var top := motion.hip.y
	screen.director.take_fall("feet")
	var low := s.pose.hip.y
	var fall_m := float(s.note(&"falls").last_fall.drop_m)
	check(top - low > 2.0, "the fixture falls a way (%.1f m)" % (top - low))
	check(is_equal_approx(LookCamera.fall_catch_delay(fall_m), FallClock.catch_time(fall_m)), "the camera catches with the rope")
	var between := 0
	var early := false
	var t := 0.0
	var caught_at := -1.0
	while t < 5.0 and caught_at < 0.0:
		if t < FallClock.catch_time(fall_m) * 0.8:
			press_space()
		await get_tree().process_frame
		t += get_process_delta_time()
		if motion.hip.y < top - 0.3 and motion.hip.y > low + 0.3:
			between += 1
		if t < FallClock.catch_time(fall_m) - 0.1:
			early = early or o._tag.modulate.a > 0.0 or o._bubble.modulate.a > 0.5
		if o._tag.modulate.a > 0.5:
			caught_at = t
	check(between >= 5, "the climber is seen in the air (%d frames)" % between)
	check(not early, "the reason and the partner wait for the catch")
	check(caught_at > 0.0 and o._why.text == "Your feet cut loose.", "then the card says why: %s" % o._why.text)
	check(s.phase == &"fall", "tapping Space while falling doesn't skip it")
	while t < 6.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	check(absf(motion.hip.y - low) < 0.4, "and you end up hanging where the rules say")
	press_space()
	await get_tree().process_frame
	check(s.phase == &"climb", "one tap gets back on")
	screen.queue_free()
	await get_tree().process_frame


func test_slip_plays() -> void:
	var screen := await new_screen()
	var s := screen.session
	var o := overlay_of(screen)
	var motion: ClimberMotion = (screen.climber as ClimberArt).motion
	s.bus.send(&"partner_said", ["Something long about the weather."])
	s.bus.send(&"near_slip", ["feet", &"lh"])
	s.bus.send(&"partner_said", ["Whoa."])
	check(o.queue == ["Whoa."], "a slip cuts in on whatever the partner was saying")
	check(o._edge.dread > 0.9, "the edges of the view jump dark")
	check(motion.gesturing(&"lf") or motion.gesturing(&"rf"), "a foot skates off and comes back")
	var hip := s.pose.hip
	for i in 90:
		await get_tree().process_frame
	check(s.pose.hip == hip and s.phase == &"climb", "and nothing about the climb changed")
	screen.queue_free()
	await get_tree().process_frame
