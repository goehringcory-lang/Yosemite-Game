extends Node
## Headless test of what is drawn over the climb (ClimbInk, ClimbVitals and the
## overlays' cards):
##   - every ink reads on the paper it is printed on;
##   - hints turn into key buttons, whichever keys they name;
##   - at every Text size the corner cards, the partner's words and the key
##     line stay on the screen and clear of each other and of mid-wall;
##   - the pump and energy card says in words what its colours say, and goes
##     away behind a full-screen card;
##   - a hold's tag never covers the badge that says which hand moves.
## Run: godot --headless --path . res://tests/climb_v2_hud_test.tscn
## Exit code is the number of failed checks.

const VIEW := Rect2(0, 0, 960, 540)

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	ClimbSystems.pins.clear()
	GameClock.paused = true
	var saved_minutes := GameClock.minutes
	GameClock.minutes = 11 * 60
	var saved_gear: Dictionary = Gear.owned.duplicate(true)
	var saved_size := Settings.text_size
	Gear.owned = {"climbing_shoes": 1, "chalk_bag": 1, "harness": 1, "rope": 1, "cam": 4, "quickdraw": 2}
	test_inks()
	test_keys()
	test_tag()
	for step in Settings.TextSize.size():
		Settings.text_size = step as Settings.TextSize
		await test_screen(Settings.TextSize.keys()[step])
	Settings.text_size = saved_size
	Gear.owned = saved_gear
	GameClock.minutes = saved_minutes
	print("\nOK: %d failure(s)" % failures)
	get_tree().quit(failures)


func test_inks() -> void:
	var inks := {"text": ClimbInk.TEXT, "heading": ClimbInk.HEADING, "dim": ClimbInk.DIM, "good": ClimbInk.GOOD,
		"warn": ClimbInk.WARN, "bad": ClimbInk.BAD}
	for ink: String in inks:
		var got := UiInkScan.contrast(inks[ink], ClimbInk.PAPER)
		check(got >= 4.5, "the %s ink reads on the paper (%.1f)" % [ink, got])


func test_keys() -> void:
	var cases := {
		"Space: tug pin · Z swap": "[Space] tug pin · [Z] swap",
		"Arrows aim · Space move": "[Arrows] aim · [Space] move",
		"[Space] Start climbing": "[Space] Start climbing",
		"You topped out!": "You topped out!",
		"Left stick aim · X move · Right stick hips · LB swap": "[L stick] aim · [X] move · [R stick] hips · [LB] swap",
		"X move · Tap B to square up · LB swap": "[X] move · Tap [B] to square up · [LB] swap",
		"Click to move · Right-drag hips · Middle-click swap": "Click to move · Right-drag hips · Middle-click swap",
	}
	for hint: String in cases:
		var got := ClimbInk.bracket(hint)
		check(got == cases[hint], "\"%s\" is drawn as \"%s\" (%s)" % [hint, cases[hint], got])


func test_tag() -> void:
	var box := Vector2(90, 24)
	var hits := 0
	var off := 0
	for x in range(20, 950, 15):
		for bx in range(-40, 60, 8):
			for by in range(-30, 40, 8):
				var at := Vector2(x, 270)
				var badge := Rect2(at + Vector2(bx, by), Vector2.ZERO).grow(12.0)
				var tag := Rect2(BodyOverlay.tag_at(at, 20.0, box, VIEW.size, badge), box)
				# Rounding to whole pixels may leave them touching.
				hits += int(tag.grow(-1.0).intersects(badge))
				off += int(not VIEW.encloses(tag))
	check(hits == 0, "a hold's tag never covers the hand badge (%d times)" % hits)
	check(off == 0, "and never leaves the screen (%d times)" % off)


func test_screen(at_size: String) -> void:
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(load("res://data/routes/nutcracker.tres") as RouteData, 7)
	screen.auto_close = false
	add_child(screen)
	await _frames(2)
	screen.director.handle_verb(&"commit", true)
	await _frames(2)
	var s := screen.session
	check(s.phase == &"climb", "%s: the climb is under way" % at_size)
	# Everything the corners can hold at once.
	s.effort.pump = 0.9
	s.effort.gas = 0.12
	s.bus.send(&"effort_changed", [s.effort])
	s.bus.send(&"partner_said", ["Shake one arm out if you find a good hold, then we can both think about lunch."])
	for chip: Control in screen._chips_row.get_children():
		chip.visible = true
	screen._place_corners()
	await _frames(3)
	var falls := _overlay(screen, "FallsOverlay") as FallsOverlay
	check(falls != null, "%s: the partner has somewhere to speak" % at_size)
	if falls == null:
		screen.queue_free()
		return
	for chip: Control in screen._chips_row.get_children():
		chip.visible = true
	screen._place_corners()
	var strip := RopeCard.strip_size()
	var pieces := {
		"route strip": screen._route_panel.get_global_rect(),
		"pump and energy": screen._vitals.get_global_rect(),
		"partner's words": falls._bubble.get_global_rect(),
		"rope card": Rect2(VIEW.size - strip - Vector2(10, ClimbInk.foot()), strip),
		"actions": _scaled(screen._chips_row),
		"key line": _scaled(screen._key_card),
	}
	var names := pieces.keys()
	for i in names.size():
		var a: Rect2 = pieces[names[i]]
		check(a.has_area() and VIEW.encloses(a), "%s: the %s is on the screen %s" % [at_size, names[i], a])
		for j in range(i + 1, names.size()):
			if a.intersects(pieces[names[j]]):
				check(false, "%s: the %s %s is clear of the %s %s" % [at_size, names[i], a, names[j], pieces[names[j]]])
		if names[i] != "key line":
			check(not a.intersects(Rect2(360, 60, 240, 340)), "%s: the %s leaves the climber in view" % [at_size, names[i]])
	# The words say what the colours say.
	check(screen._vitals.shown(), "%s: the pump and energy show while you climb" % at_size)
	check(screen._vitals.pump_word() in ["pumped", "failing"], "%s: nearly boxed arms are called that (%s)" % [at_size, screen._vitals.pump_word()])
	s.effort.pump = 0.05
	check(screen._vitals.pump_word() == "fresh", "%s: rested arms are fresh (%s)" % [at_size, screen._vitals.pump_word()])
	screen._showing_result = true
	screen._update_footer()
	check(not screen._vitals.shown(), "%s: the gauges go away behind the result card" % at_size)
	screen._showing_result = false
	screen.queue_free()
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _scaled(c: Control) -> Rect2:
	return Rect2(c.position, c.get_combined_minimum_size().max(c.size) * c.scale)


func _overlay(screen: ClimbScreenV2, kind: String) -> Node:
	for node in screen.overlays.find_children("*", "Control", true, false):
		var script := node.get_script() as Script
		if script and script.get_global_name() == kind:
			return node
	return null
