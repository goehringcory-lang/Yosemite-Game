extends Node
## Checks the Compass across the top of the screen: it shows outdoors with
## the Compass setting on, turns with the way you walk, carries the
## landmarks, the tracked pin and the signposts near you, names the mark
## ahead, makes way for the place name, and gives way to the old edge signs
## (Wayfinding) when it's off. Signposts off hides it too, and indoors
## there's none.
## Run: godot --headless --path . res://tests/compass_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _signs(world: Node) -> Wayfinding:
	for node in world.hud.find_children("*", "Control", true, false):
		if node is Wayfinding:
			return node
	return null


## Waits until [param done] is true (real time, up to 30 s).
func _until(done: Callable) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 30000:
		if done.call():
			return true
		await get_tree().process_frame
	return false


func _quiet_hud(hud: HUD) -> void:
	hud.location_panel.modulate.a = 0.0
	hud.arrival_title.visible = false


func _ready() -> void:
	SaveManager.save_path = "user://compass_test_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	Settings.wayfinding = true
	Settings.compass = true
	Engine.time_scale = 4.0
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	FieldLog.set_process(false)
	var hud: HUD = world.hud
	var compass: Compass = hud.compass
	var signs := _signs(world)
	check(compass != null and compass.tracker != null and compass.signs == signs, "the HUD has a compass, with the tracker and the edge signs to read")

	await world.go_to_region("yosemite_village", "arrival")
	_quiet_hud(hud)
	check(await _until(func() -> bool: _quiet_hud(hud); return compass._alpha > 0.9), "outdoors the compass shows")
	compass.refresh(world)
	var half_dome := {}
	for mark: Dictionary in compass.marks:
		if mark.kind == "landmark" and mark.text == "Half Dome":
			half_dome = mark
	check(not half_dome.is_empty() and (half_dome.dir as Vector2).x > 0.9, "Half Dome is on it, to the east (%s)" % [half_dome.get("dir")])
	for i in 30:
		await get_tree().process_frame
	check(signs._alpha == 0.0 and signs._signs.is_empty(), "the edge signs give way to it")

	# turned east, Half Dome is straight ahead and named under the strip
	compass.heading = 0.0
	compass._want = 0.0
	check(absf(compass.ahead_of(Vector2.RIGHT)) < 0.01 and compass.ahead_of(Vector2.DOWN) > 89.0 and compass.ahead_of(Vector2.UP) < -89.0, "east ahead: south is to the right, north to the left")
	var ahead := compass.focused()
	check(not ahead.is_empty() and absf(compass.ahead_of(ahead.dir)) <= Compass.FOCUS, "the mark straight ahead is the one named (%s)" % [ahead.get("text")])

	# walking turns it
	Input.action_press("move_down")
	var turned: bool = await _until(func() -> bool: return absf(compass.ahead_of(Vector2.DOWN)) < 10.0)
	Input.action_release("move_down")
	check(turned, "walking south turns south to the middle")

	# a tracked area: a gold pin, named when nothing else is ahead
	MapFog.track({"kind": "area", "id": "glacier_point", "label": "Glacier Point", "lonlat": MapFog.region_lonlat("glacier_point"), "region": "glacier_point"})
	var got_pin: bool = await _until(func() -> bool:
		compass.refresh(world)
		for mark: Dictionary in compass.marks:
			if mark.kind == "pin":
				return true
		return false)
	check(got_pin, "the tracked place gets a pin on the compass")
	var pin := {}
	var glacier_landmark := false
	for mark: Dictionary in compass.marks:
		if mark.kind == "pin":
			pin = mark
		if mark.kind == "landmark" and mark.text == "Glacier Point":
			glacier_landmark = true
	check(not pin.is_empty() and pin.gold and str(pin.text) == "Glacier Point" and str(pin.detail) != "", "it's gold, with the way and how long (%s)" % [pin.get("detail")])
	check(not glacier_landmark, "and Glacier Point's landmark mark doesn't double it")
	compass.heading = (pin.dir as Vector2).angle()
	check(compass.focused().get("kind") == "pin" or absf(compass.ahead_of(compass.focused().dir)) <= Compass.FOCUS, "facing the pin, the pin (or a mark right on its line) is named")
	compass.heading = (pin.dir as Vector2).angle() + PI
	compass.marks = compass.marks.filter(func(m: Dictionary) -> bool: return m.kind == "pin")
	check(compass.caption_text().begins_with("Glacier Point"), "with nothing ahead, the line names the pin (%s)" % compass.caption_text())
	var font := compass.get_theme_default_font()
	var cut := Compass.fit_caption(compass.caption_text(), font)
	check(font.get_string_size(cut, HORIZONTAL_ALIGNMENT_LEFT, -1, Compass.FONT_SIZE).x <= Compass.CAPTION_MAX and cut.begins_with("Glacier Point"), "a long line is cut to fit clear of the clock (%s)" % cut)
	check(not compass.tracker.current().is_empty(), "the tracker still works the way out (its gold signpost arm, the pin over the spot)")

	# signposts near you get marks, gold when one of their arms is the way
	await world.go_to_region("tuolumne_meadows", "arrival")
	_quiet_hud(hud)
	Fingerposts.place(world.region)
	var posts: Array = world.region.find_children("Fingerpost_*", "Fingerpost", true, false)
	var got_post: bool = await _until(func() -> bool:
		compass.refresh(world)
		for mark: Dictionary in compass.marks:
			if mark.kind == "post":
				return true
		return posts.is_empty())
	check(not posts.is_empty() and got_post, "trail signposts nearby are on it (%d in the area)" % posts.size())

	# the place name at the top: it makes way
	hud.location_panel.visible = true
	hud.location_panel.modulate.a = 1.0
	check(await _until(func() -> bool: hud.location_panel.modulate.a = 1.0; return compass._alpha == 0.0), "it makes way for the place name")
	_quiet_hud(hud)
	check(await _until(func() -> bool: _quiet_hud(hud); return compass._alpha > 0.9), "and comes back after")

	# the Compass setting off: the edge signs and the tracker card come back
	Settings.compass = false
	check(not Compass.active() and await _until(func() -> bool: return compass._alpha == 0.0), "the Compass setting hides it")
	Settings.compass = true
	Settings.wayfinding = false
	check(not Compass.active() and await _until(func() -> bool: return compass._alpha == 0.0), "Signposts off hides it too")
	Settings.wayfinding = true

	await world.go_to_region("welcome_center", "door")
	for i in 120:
		await get_tree().process_frame
	check(compass._alpha == 0.0, "no compass indoors")

	MapFog.untrack()
	world.queue_free()
	await get_tree().process_frame
	SaveManager.delete_save()
	print("%d failure(s)" % failures)
	get_tree().quit(failures)
