extends Node
## Headless test of the climbing v2 foundation (scripts/climb/v2): the switch,
## the system registry and its stubs, the frozen fixture pitch, the move
## pipeline (pure previews), a scripted climber getting up the fixture
## through every stub (clips, a cam, the crux, the belay), a fall, snapshots,
## determinism, verbs on the screen, and the old climbing left alone.
## Other threads' tests pin the systems they don't own to stubs the same way
## (ClimbSystems.pin_stubs_except).
## Run: godot --headless --path . res://tests/climb_v2_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	ClimbSystems.pin_stubs_except([])
	test_flag()
	test_registry()
	test_fixture()
	test_preview_is_pure()
	test_climb_fixture()
	test_fall()
	test_snapshot()
	test_determinism()
	test_verbs()
	await test_screen()
	test_ladder_route()
	test_crux_contract()
	await test_polish()
	ClimbSystems.pins.clear()
	ClimbV2.force = null
	print("\nOK: %d failure(s)" % failures)
	get_tree().quit(failures)


static func fixture_route(pitches := 2) -> RouteData:
	var r := RouteData.new()
	r.id = "v2_fixture"
	r.display_name = "Fixture"
	r.grade = "5.8"
	r.protection = "bolts"
	var p: Array[int] = []
	for i in pitches:
		p.append(2)
	r.pitches = p
	return r


## A rack with the sizes the fixture's hand crack takes, plus draws.
static func fixture_rack() -> V2Rack:
	var r := V2Rack.new()
	r.items.assign([
		{"id": "nut_mid", "kind": "nut", "width_min": 2, "width_max": 3, "count": 1, "name": "Nut"},
		{"id": "cam_075", "kind": "cam", "width_min": 3, "width_max": 3, "count": 1, "name": "#0.75"},
		{"id": "cam_1", "kind": "cam", "width_min": 4, "width_max": 4, "count": 1, "name": "#1"},
		{"id": "cam_2", "kind": "cam", "width_min": 5, "width_max": 5, "count": 1, "name": "#2"},
		{"id": "quickdraw", "kind": "draw", "width_min": -1, "width_max": -1, "count": 6, "name": "Quickdraw"},
		{"id": "sling", "kind": "sling", "width_min": -1, "width_max": -1, "count": 2, "name": "Sling"},
	])
	return r


func new_director(seed := 7, pitches := 2) -> ClimbDirector:
	var d := ClimbDirector.new()
	d.setup(fixture_route(pitches), seed, V2Modifiers.new(), fixture_rack())
	return d


func test_flag() -> void:
	ClimbV2.force = null
	OS.set_environment("VALLEY_CLIMB_V2", "")
	check(not ClimbV2.enabled(), "v2 is off by default (no project setting valley/climb_v2)")
	for file in DirAccess.get_files_at("res://data/routes"):
		if file.ends_with(".tres"):
			var r: RouteData = load("res://data/routes/" + file)
			check(not ClimbStart.uses_v2(r), "%s climbs on the original screen" % r.id)
	OS.set_environment("VALLEY_CLIMB_V2", "0")
	check(not ClimbV2.enabled_for("swan_slab") and not ClimbV2.enabled(), "VALLEY_CLIMB_V2=0 turns v2 off")
	OS.set_environment("VALLEY_CLIMB_V2", "swan_slab, nutcracker")
	check(ClimbV2.enabled_for("nutcracker") and not ClimbV2.enabled_for("the_nose") and not ClimbV2.enabled(), "VALLEY_CLIMB_V2 can list routes")
	OS.set_environment("VALLEY_CLIMB_V2", "1")
	check(ClimbV2.enabled() and ClimbV2.enabled_for("the_nose"), "VALLEY_CLIMB_V2=1 turns it on everywhere")
	OS.set_environment("VALLEY_CLIMB_V2", "")
	ClimbV2.force = false
	check(not ClimbStart.uses_v2(fixture_route()), "ClimbV2.force=false switches ClimbStart back to v1")
	ClimbV2.force = true
	check(ClimbStart.uses_v2(fixture_route()), "ClimbV2.force=true switches ClimbStart to v2")
	ClimbV2.force = null
	var back := ClimbV2.to_wall(ClimbV2.to_screen(Vector2(2, 5), Vector2(3, 4), Vector2(960, 540)), Vector2(3, 4), Vector2(960, 540))
	check(back.is_equal_approx(Vector2(2, 5)), "to_screen and to_wall undo each other (y up on the wall)")


func test_registry() -> void:
	for name: StringName in ClimbSystems.SYSTEMS.keys() + ClimbSystems.VIEWS.keys():
		check(ClimbSystems.path_for(name).contains("/stubs/") and ResourceLoader.exists(ClimbSystems.path_for(name)), "%s falls back to its stub" % name)
	var d := new_director()
	var s := d.session
	check(s.sys.wall is WallSource and s.sys.body is BodySystem and s.sys.cruxes is CruxSystem
		and s.sys.effort is EffortSystem and s.sys.rope is RopeSystem and s.sys.gear is GearSystem
		and s.sys.falls is FallSystem, "every system has its interface's type")
	for phase: StringName in ClimbDirector.PHASES:
		check(d._phases.has(phase), "phase %s has a controller" % phase)
	check(ClimbSystems.make(&"climber") is ClimberView and ClimbSystems.make(&"look") is ClimbLook, "the views have their interfaces' types")


func test_fixture() -> void:
	var w := WallSourceStub.new().build_pitch(fixture_route(), 0, 1)
	check(w.holds.size() > 30 and w.cracks.size() == 1 and w.fixed.size() == 4, "the fixture pitch has its holds, crack and fixed pieces")
	check(w.anchor() != null and w.hold("anchor_hold").has_tag("anchor"), "the fixture has a top anchor")
	check(absf(w.crack("crack_a").width_near(Vector2(4.0, 5.2)) - 4.6) < 0.05, "a crack's width reads along it")
	check(w.zones_at(Vector2(3, 10), &"crux").size() == 1 and w.zones_at(Vector2(3, 6), &"rest").size() == 1, "rest and crux zones are found")
	var again := V2Wall.from_dict(w.to_dict())
	check(JSON.stringify(again.to_dict()) == JSON.stringify(w.to_dict()), "a wall round-trips through plain data")


func test_preview_is_pure() -> void:
	var d := new_director()
	d.start()
	d.handle_verb(&"commit", true)
	var s := d.session
	var before := JSON.stringify(s.snapshot())
	var holds: Array[V2Hold] = s.sys.body.reachable(s.pose.next_hand)
	check(not holds.is_empty(), "the start pose can reach holds")
	var a := d.preview(holds[0].id)
	var b := d.preview(holds[0].id, Vector2(0.15, 0))
	var c := d.preview(holds[0].id)
	check(JSON.stringify(s.snapshot()) == before, "previews change nothing (not even random streams)")
	check(JSON.stringify(a.to_dict()) == JSON.stringify(c.to_dict()), "the same preview twice is the same move")
	check(not a.hip.is_equal_approx(b.hip), "the hip shift moves the previewed hips")
	check(a.cost.pump > 0.0 and a.cost.minutes > 0, "effort prices the previewed move")


func test_climb_fixture() -> void:
	var d := new_director()
	d.start()
	var bot := ClimbV2TestBot.new(d)
	var ok := bot.run()
	var s := d.session
	var r := s.result
	check(ok, "a scripted climber tops out the fixture through the stubs (%d steps)" % bot.steps)
	check(r.pitches_done == 2 and r.moves > 20, "two pitches climbed, %d moves" % r.moves)
	check(s.bus.count(&"clipped") >= 8, "bolts, pin and anchors clipped (%d clips)" % s.bus.count(&"clipped"))
	check(s.bus.count(&"piece_placed") >= 1 and s.bus.count(&"piece_offered") >= 1, "a cam offered and placed")
	check(s.bus.count(&"rope_pulled") >= s.bus.count(&"clipped") - 4, "rope pulled up before clips")
	check(s.bus.count(&"piece_cleaned") == s.bus.count(&"piece_placed") and r.placements.size() == s.bus.count(&"piece_placed"), "the partner cleans and grades every placed piece")
	check(s.rack.count("cam_1") + s.rack.count("cam_075") + s.rack.count("cam_2") + s.rack.count("nut_mid") == 4, "cleaned gear is back on the rack")
	check(r.perfect_cruxes + r.slipped_cruxes == 2, "the crux is sent on each pitch")
	check(r.minutes == s.minutes and r.minutes > 0, "the clock ran (%d minutes)" % r.minutes)
	var golden := [&"climb_started", &"pitch_started", &"crux_entered", &"crux_sent", &"pitch_finished",
		&"piece_cleaned", &"pitch_started", &"crux_entered", &"crux_sent", &"pitch_finished", &"piece_cleaned", &"climb_finished"]
	var got := s.bus.names(golden)
	check(got == golden, "the climb's story events come in order: %s" % [got])


func test_fall() -> void:
	var d := new_director(7, 1)
	d.start()
	var bot := ClimbV2TestBot.new(d)
	var s := d.session
	while not d.done and bot.steps < 400 and not (s.rope.clipped.size() >= 2 and s.phase == &"climb" and s.pose.hip.y > 8.0):
		bot.step()
	var top := s.piece(s.rope.top_piece())
	var height := s.pose.tie_in().y
	var fall := d.take_fall()
	check(fall.caught_by == top.id and fall.popped.is_empty(), "a good bolt catches the fall")
	check(absf(fall.length_m - (2.0 * (height - top.pos.y) + fall.slack_m)) < 0.01, "fall length = twice the height above the piece plus slack")
	check(s.phase == &"fall" and s.pose.tags.has("hang") and s.result.falls == 1, "the climber hangs on the rope")
	check(s.bus.names([&"fall_started", &"fall_caught"]) == [&"fall_started", &"fall_caught"], "fall events go out")
	# A bad piece pops, and a fall can never reach the ground on a story route.
	var d2 := new_director(7, 1)
	d2.start()
	var s2 := d2.session
	var bad := V2Piece.new()
	bad.id = "bad"
	bad.kind = &"cam"
	bad.pos = Vector2(3, 2.0)
	bad.quality = 0.1
	bad.clipped = true
	s2.pieces["bad"] = bad
	s2.rope.clipped.append("bad")
	d2.handle_verb(&"commit", true)
	var fall2 := d2.take_fall()
	check(fall2.popped == PackedStringArray(["bad"]) and not s2.rope.clipped.has("bad"), "a poor piece pops and comes off the rope")
	check(fall2.settle_pos.y > s2.wall.start.y and fall2.lands_on == &"", "story routes never deck")
	ClimbV2TestBot.new(d).run()
	check(d.done and s.result.success, "back on the rock and up after the fall")


func test_snapshot() -> void:
	var d := new_director()
	d.start()
	var bot := ClimbV2TestBot.new(d)
	for i in 12:
		bot.step()
	var s := d.session
	var snap := s.snapshot()
	var text := JSON.stringify(snap)
	for i in 15:
		bot.step()
	check(JSON.stringify(s.snapshot()) != text, "climbing changes the snapshot")
	s.restore(snap)
	check(JSON.stringify(s.snapshot()) == text, "restore puts a snapshot back exactly")


func test_determinism() -> void:
	var runs := []
	for i in 2:
		var d := new_director(42)
		d.start()
		ClimbV2TestBot.new(d).run()
		runs.append([d.session.minutes, d.session.bus.names(), JSON.stringify(d.session.result.to_dict())])
	check(runs[0] == runs[1], "the same seed climbs the same way")


func test_verbs() -> void:
	var d := new_director()
	d.start()
	var s := d.session
	check(s.phase == &"read", "a pitch starts with a look up")
	d.handle_verb(&"commit", true)
	check(s.phase == &"climb", "commit starts climbing")
	var y := s.pose.high_point()
	var hand := s.pose.next_hand
	d.handle_verb(&"aim_up", true)
	d.handle_verb(&"commit", true)
	check(s.pose.high_point() > y and s.pose.next_hand != hand, "aim + commit moves a hand up and the other goes next")
	d.handle_verb(&"swap", true)
	check(s.pose.next_hand == hand, "swap changes the next hand")
	var hip := s.pose.hip
	d.handle_verb(&"body", true)
	d.handle_verb(&"aim_left", true)
	d.handle_verb(&"body", false)
	d.handle_verb(&"commit", true)
	check(s.pose.hip.x < hip.x + 0.5, "the body button shifts the hips")
	d.handle_verb(&"cancel", true)
	check(not d.done, "one cancel doesn't retreat")
	d.handle_verb(&"cancel", true)
	check(d.done and not s.result.success, "a second cancel retreats")


func test_screen() -> void:
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(fixture_route(1), 7, V2Modifiers.new(), fixture_rack())
	add_child(screen)
	await get_tree().process_frame
	check(screen.look is ClimbLookStub and screen.climber is ClimberViewStub, "the screen mounts the look and the climber")
	var s := screen.session
	_press(screen, &"use_tool")
	check(s.phase == &"climb", "Space on the screen starts climbing")
	var y := s.pose.high_point()
	_press(screen, &"move_up")
	_press(screen, &"use_tool")
	check(s.pose.high_point() > y, "arrow + Space on the screen moves")
	await get_tree().process_frame
	var got := []
	screen.finished.connect(func(ok: bool, minutes: int) -> void: got.append([ok, minutes]))
	ClimbV2TestBot.new(screen.director).run()
	await get_tree().process_frame
	check(got.size() == 1 and got[0][0] == true and got[0][1] > 0, "the screen says when it's done, like the old one")
	check(not is_instance_valid(screen) or screen.is_queued_for_deletion(), "the screen closes itself")


## Presses [param action] on the screen as a player would after a beat: the
## screen drops a Space for SETTLE_S after a read, belay or result comes up.
func _press(screen: ClimbScreenV2, action: StringName) -> void:
	screen._settle = 0.0
	var down := InputEventAction.new()
	down.action = action
	down.pressed = true
	screen._unhandled_input(down)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	screen._unhandled_input(up)


func test_ladder_route() -> void:
	var route: RouteData = load("res://data/routes/swan_slab_aid.tres") if ResourceLoader.exists("res://data/routes/swan_slab_aid.tres") else null
	if route == null:
		for path in DirAccess.get_files_at("res://data/routes"):
			if path.ends_with(".tres"):
				route = load("res://data/routes/" + path)
				if not route.boulder:
					break
	var d := ClimbDirector.new()
	d.setup(route, 3, V2Modifiers.new(), fixture_rack())
	d.start()
	var ok := ClimbV2TestBot.new(d).run(4000)
	check(ok, "a real route (%s) climbs end to end on the stub ladder wall" % route.id)


## Cruxes that haul at every belay (CONTRACT_VERSION 2's belay special).
class HaulCruxes extends CruxStub:
	func belay_special() -> StringName:
		return &"haul"


func test_crux_contract() -> void:
	var d := new_director()
	d.start()
	d.handle_verb(&"commit", true)
	var s := d.session
	var hold: V2Hold = s.sys.body.reachable(s.pose.next_hand)[0]
	var m := d.preview(hold.id)
	var base := m.cost.pump
	m.crux_cost = 2.0
	s.sys.effort.price(m)
	check(absf(m.cost.pump - base * 2.0) < 0.0001, "effort multiplies a move's pump by its crux cost")
	m.crux_risk = 0.4
	s.sys.falls.risk(m)
	check(absf(m.risk - 0.4) < 0.0001, "falls adds a move's crux risk")
	check(s.sys.gear.can_rack() == not s.sys.gear.placeable().is_empty() and s.sys.gear.grade_for(V2Piece.new()).is_empty(), "gear's can_rack and grade_for default sensibly")
	d.hang_at(Vector2(4, 5), PackedStringArray(["aiders"]))
	check(s.pose.hip == Vector2(4, 5) and s.pose.tags.has("hang") and s.pose.tags.has("aiders"), "hang_at hangs the climber with tags")
	d.count_aid(2)
	check(s.result.aid_moves == 2, "count_aid counts aid moves")
	var h := ClimbDirector.new()
	h.setup(fixture_route(1), 7, V2Modifiers.new(), fixture_rack())
	h.session.sys.cruxes = HaulCruxes.new()
	h.session.sys.cruxes.attach(h.session)
	h.start()
	var ok := ClimbV2TestBot.new(h).run()
	var names := h.session.bus.names([&"pitch_finished", &"special_started", &"special_step", &"special_finished", &"piece_cleaned"])
	check(ok and names.slice(0, 4) == [&"pitch_finished", &"special_started", &"special_step", &"special_finished"] and names.has(&"piece_cleaned"),
		"a belay special (the haul) runs before the belay: %s" % [names])


func test_polish() -> void:
	# 1. ClimbInput: JoypadMotion edge-gating (no 60Hz spam) + opposite-axis flip
	ClimbInput.reset_motion()
	var m1 := InputEventJoypadMotion.new()
	m1.device = 0
	m1.axis = JOY_AXIS_LEFT_Y
	m1.axis_value = -0.85
	check(ClimbInput.verbs_for(m1) == [[&"aim_up", true]], "stick up emits aim_up pressed once")
	var m2 := InputEventJoypadMotion.new()
	m2.device = 0
	m2.axis = JOY_AXIS_LEFT_Y
	m2.axis_value = -0.82
	check(ClimbInput.verbs_for(m2).is_empty(), "holding stick up emits no repeat spam")
	var m3 := InputEventJoypadMotion.new()
	m3.device = 0
	m3.axis = JOY_AXIS_LEFT_Y
	m3.axis_value = 0.85
	var flip := ClimbInput.verbs_for(m3)
	check(flip.has([&"aim_up", false]) and flip.has([&"aim_down", true]), "snapping stick up->down releases aim_up and presses aim_down")
	var m4 := InputEventJoypadMotion.new()
	m4.device = 0
	m4.axis = JOY_AXIS_LEFT_Y
	m4.axis_value = 0.05
	check(ClimbInput.verbs_for(m4) == [[&"aim_down", false]], "returning stick inside deadzone emits released once")
	check(ClimbInput.verbs_for(m4).is_empty(), "staying inside deadzone emits nothing")
	ClimbInput.reset_motion()

	# 2. ClimbInput: no gamepad button collisions
	var pad_up := InputEventJoypadButton.new()
	pad_up.button_index = JOY_BUTTON_DPAD_UP
	pad_up.pressed = true
	check(ClimbInput.verbs_for(pad_up) == [[&"aim_up", true]], "D-pad Up emits only aim_up (not rest)")
	var pad_down := InputEventJoypadButton.new()
	pad_down.button_index = JOY_BUTTON_DPAD_DOWN
	pad_down.pressed = true
	check(ClimbInput.verbs_for(pad_down) == [[&"aim_down", true]], "D-pad Down emits only aim_down (not rack)")
	var pad_b := InputEventJoypadButton.new()
	pad_b.button_index = JOY_BUTTON_B
	pad_b.pressed = true
	check(ClimbInput.verbs_for(pad_b) == [[&"body", true]], "Gamepad B emits only body (never cancel)")
	var pad_y := InputEventJoypadButton.new()
	pad_y.button_index = JOY_BUTTON_Y
	pad_y.pressed = true
	check(ClimbInput.verbs_for(pad_y) == [[&"rest", true]], "Gamepad Y emits rest")
	var pad_back := InputEventJoypadButton.new()
	pad_back.button_index = JOY_BUTTON_BACK
	pad_back.pressed = true
	check(ClimbInput.verbs_for(pad_back) == [[&"rack", true]], "Gamepad Back emits rack")
	var pad_start := InputEventJoypadButton.new()
	pad_start.button_index = JOY_BUTTON_START
	pad_start.pressed = true
	check(ClimbInput.verbs_for(pad_start) == [[&"cancel", true]], "Gamepad Start emits cancel")

	# 3. ClimbDirector: clips/back_clips counting + ReadPhase Esc retreat
	var d := new_director(7, 1)
	d.start()
	check(d.current.hint().contains("Esc to back out"), "ReadPhase hint mentions scanning and backing out")
	check(not d.retreat_armed(), "retreat starts disarmed")
	d.handle_verb(&"cancel", true)
	check(d.retreat_armed() and not d.done, "one Esc in ReadPhase arms retreat")
	d.handle_verb(&"cancel", true)
	check(d.done and not d.session.result.success, "second Esc in ReadPhase backs out cleanly")

	var d2 := new_director(7, 1)
	d2.start()
	d2.session.bus.send(&"clipped", ["b1", false])
	d2.session.bus.send(&"clipped", ["b2", true])
	check(d2.session.result.clips == 2 and d2.session.result.back_clips == 1, "ClimbDirector counts clips and back_clips in V2Result")

	# 4. ClimbScreenV2: Result Card stays open when auto_close is false, dismisses on Space
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.auto_close = false
	screen.setup(fixture_route(1), 7, V2Modifiers.new(), fixture_rack())
	add_child(screen)
	await get_tree().process_frame
	# Retreat arm warning on footer
	_press(screen, &"ui_cancel")
	await get_tree().process_frame
	check(screen._hint.text.contains("Press Esc again to retreat"), "HUD footer shows amber retreat warning when armed")
	_press(screen, &"use_tool")
	await get_tree().process_frame
	check(not screen.director.retreat_armed(), "other key disarms retreat")
	var got := []
	screen.finished.connect(func(ok_flag: bool, minutes: int) -> void: got.append([ok_flag, minutes]))
	ClimbV2TestBot.new(screen.director).run()
	await get_tree().process_frame
	check(got.is_empty() and is_instance_valid(screen) and not screen.is_queued_for_deletion(), "Result Card keeps ClimbScreenV2 alive until dismissed")
	check(screen._result_card != null and screen._result_card.visible, "Result Card is shown on top-out")
	# The Space that topped out (or a mashed one) right as the card comes up
	# doesn't dismiss it unseen.
	var mashed := InputEventAction.new()
	mashed.action = &"use_tool"
	mashed.pressed = true
	screen._unhandled_input(mashed)
	check(got.is_empty() and screen._showing_result, "a Space right as the Result Card comes up is dropped")
	_press(screen, &"use_tool")
	await get_tree().process_frame
	check(got.size() == 1 and got[0][0] == true and (not is_instance_valid(screen) or screen.is_queued_for_deletion()), "Space dismisses Result Card, emits finished, and closes screen")

	# 5. V2Modifiers.from_world & Achievements.medal_for(V2Result)
	var r := V2Result.new()
	r.route = fixture_route(1)
	r.success = true
	r.falls = 0
	r.aid_moves = 0
	r.slipped_cruxes = 0
	check(Achievements.medal_for(r) == Achievements.GOLD, "Achievements.medal_for accepts V2Result (Gold)")
	r.slipped_cruxes = 1
	check(Achievements.medal_for(r) == Achievements.SILVER, "V2Result with slipped crux gets Silver")
	r.falls = 1
	check(Achievements.medal_for(r) == Achievements.BRONZE, "V2Result with fall gets Bronze")
	var mods := V2Modifiers.from_world(fixture_route(1))
	check(mods != null and mods.wet >= 0.0 and mods.wet <= 1.0 and mods.wind >= 0.0 and mods.wind <= 1.0, "V2Modifiers.from_world builds safely")
