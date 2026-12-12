extends Node
## Checks the camera's framing (LandmarkFraming) beyond the look up at the
## cliffs: the lead ahead of a walk (further at a run, eased on a spring with
## no lurch when the player turns round, never past the edge of the map, and
## kept over a seam crossing), the open view at a lookout, the Camera moves
## setting, and the beat's bars (CameraBeat).
## Run: godot --headless --path . res://tests/camera_test.tscn
## Exit code is the number of failed checks. Uses its own save and settings.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	Settings.path = "user://camera_test_settings.cfg"
	Settings.camera_moves = true
	SaveManager.save_path = "user://camera_test_save.json"
	SaveManager.delete_save()
	test_spring()
	var world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	GameClock.paused = true
	await test_lead(world)
	await test_edge(world)
	await test_crossed(world)
	await test_open_view(world)
	await test_beat(world)
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


## The spring starts gently, gets there, and never overshoots.
func test_spring() -> void:
	var at := Vector2.ZERO
	var vel := Vector2.ZERO
	var first := 0.0
	var most := 0.0
	for i in 120:
		var stepped := LandmarkFraming.damp(at, Vector2(100, 0), vel, 0.5, 1.0 / 60.0)
		if i == 0:
			first = stepped[0].x
		at = stepped[0]
		vel = stepped[1]
		most = maxf(most, at.x)
	check(first < 2.0, "the spring sets off gently (%.2f px in the first frame of 100)" % first)
	check(absf(at.x - 100.0) < 1.0, "and gets there in two seconds (%.1f)" % at.x)
	check(most <= 100.001, "without overshooting (%.3f)" % most)


## Walks the player [param way] for [param seconds], running if
## [param run]; returns the lead each frame.
## The frame time each lead returned by _walk was moved with, and the last one seen.
var walk_dts: Array[float] = []
var last_dt := 1.0 / 60.0


func _walk(world: Node, way: String, seconds: float, run := false) -> Array[Vector2]:
	var framing: LandmarkFraming = world.framing
	var leads: Array[Vector2] = []
	walk_dts.clear()
	Input.action_press(way)
	if run:
		Input.action_press("run")
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
		# process_frame fires before the nodes run, so the lead read here was
		# set by the frame before, with that frame's delta (kept below).
		walk_dts.append(last_dt)
		last_dt = get_process_delta_time()
		leads.append(framing.lead)
	Input.action_release(way)
	Input.action_release("run")
	return leads


## Puts the player at [param spot] (global) with the view settled there.
func _place(world: Node, spot: Vector2) -> void:
	world.player.global_position = spot
	world.player.velocity = Vector2.ZERO
	world._settle_view()
	for i in 3:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()


func _open_spot(world: Node) -> Vector2:
	# the middle of the widest open run of the map, well inside its edges
	var bounds: Rect2 = world.region.get_bounds()
	return world.region.to_global(bounds.get_center())


func test_lead(world: Node) -> void:
	await world.go_to_region("el_capitan_meadow", "arrival")
	world.player.can_act = true
	var framing: LandmarkFraming = world.framing
	await _place(world, world.player.global_position)
	var walk := await _walk(world, "move_right", 1.5)
	var walked: float = walk[-1].x
	var start: Vector2 = world.player.global_position
	await _place(world, start - Vector2(300, 0))
	var run := await _walk(world, "move_right", 1.5, true)
	var ran: float = run[-1].x
	check(walked > 20.0, "walking right, the view leads to the right (%.1f px)" % walked)
	check(ran > walked + 10.0, "further at a run (%.1f px against %.1f)" % [ran, walked])
	# turning round at a run: the view swings over smoothly, no lurch
	var back := await _walk(world, "move_left", 1.5, true)
	var worst := 0.0
	# The spring moves by speed * delta, so on a busy machine (long, uneven
	# frames) the raw step sizes wobble with the frame times. Measure the speed
	# in px per 60 Hz frame and how much it changes over a 60 Hz frame.
	var speeds: Array[float] = []
	for i in range(1, back.size()):
		speeds.append((back[i].x - back[i - 1].x) / maxf(walk_dts[i], 0.0001) / 60.0)
	for i in range(1, speeds.size()):
		var change := absf(speeds[i] - speeds[i - 1]) / maxf(walk_dts[i + 1] * 60.0, 0.0001)
		worst = maxf(worst, change)
	check(back[-1].x < -20.0, "turned round, it leads the other way (%.1f px)" % back[-1].x)
	check(worst < 2.0, "and the swing eases, never jerks (step changes by %.2f px at most)" % worst)
	await _wait(2.0)
	check(framing.lead.length() < 4.0, "standing, it settles back over the player (%.1f px)" % framing.lead.length())
	# a tap doesn't swing the view far
	var tap := await _walk(world, "move_up", 0.07)
	var most := 0.0
	var t := 0.0
	while t < 1.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		most = maxf(most, framing.lead.length())
	for l in tap:
		most = maxf(most, l.length())
	check(most < 20.0, "a tap barely moves it (%.1f px)" % most)
	# Camera moves off: the view stays on the player
	Settings.camera_moves = false
	await _wait(2.0)
	var still := await _walk(world, "move_right", 1.0)
	check(still[-1].length() < 0.5, "with Camera moves off, it doesn't lead (%.1f px)" % still[-1].length())
	Settings.camera_moves = true
	await _wait(1.0)


## Walking into the edge of the map, the lead doesn't look past it (an
## edge with nothing laid out beyond it).
func test_edge(world: Node) -> void:
	var camera: Camera2D = world.player.get_node("Camera")
	var half := camera.get_viewport_rect().size / camera.zoom / 2.0
	var found := false
	for id in ["taft_point", "glacier_point", "tunnel_view", "half_dome", "olmsted_point", "tenaya_lake"]:
		if not ResourceLoader.exists("res://scenes/regions/%s.tscn" % id) and not world.has_method("go_to_region"):
			continue
		await world.go_to_region(id, "arrival")
		world.player.can_act = true
		await _wait(0.3)
		var y: float = world.player.global_position.y
		var x: float = camera.limit_left + half.x + 40.0
		await _place(world, Vector2(x, y))
		await _wait(0.3)
		if world.seam == null and camera.limit_left == roundi(world.region.to_global(world.region.get_bounds().position).x):
			found = true
			break
	check(found, "found a map edge with nothing beyond it")
	var past := 0.0
	var led := 0.0
	Input.action_press("move_left")
	var t := 0.0
	while t < 1.5:
		await get_tree().process_frame
		t += get_process_delta_time()
		var left := camera.get_screen_center_position().x - half.x
		past = maxf(past, camera.limit_left - left)
		led = minf(led, world.framing.lead.x)
	Input.action_release("move_left")
	check(past <= 1.0, "walking to the edge of the map, the view doesn't look past it (%.1f px over, led %.1f)" % [past, led])
	await _wait(1.0)


## Crossing a seam doesn't touch the lead (it's framing, not lag).
func test_crossed(world: Node) -> void:
	var framing: LandmarkFraming = world.framing
	framing.lead = Vector2(40, 0)
	var before := framing.lead
	framing.crossed(world.region, Vector2(100, 0))
	check(framing.lead == before, "a seam crossing keeps the lead as it was")
	framing.lead = Vector2.ZERO
	check(framing.base_offset() == Vector2(framing.open.x, framing.tilt if absf(framing.tilt) >= absf(framing.open.y) else framing.open.y) + framing.lead + framing.talk,
		"the base offset holds every part of the framing")


## At a lookout the view opens out up the screen; away from it, it doesn't.
func test_open_view(world: Node) -> void:
	var vista: Dictionary = Vistas.get_vista("glacier_point")
	await world.go_to_region(vista.region, "arrival")
	var framing: LandmarkFraming = world.framing
	var spot: Vector2 = world.region.to_global(Vector2(vista.pos[0], vista.pos[1]))
	await _place(world, spot)
	await _wait(2.0)
	check(framing.near_vista == "glacier_point", "at the railing it knows the lookout (%s)" % framing.near_vista)
	check(framing.open.y < -24.0, "the view opens out up the screen (%.1f px)" % framing.open.y)
	var camera: Camera2D = world.player.get_node("Camera")
	var half := camera.get_viewport_rect().size / camera.zoom / 2.0
	var top := camera.get_screen_center_position().y - half.y
	check(top >= camera.limit_top - 1.0 or framing.tilt < framing.open.y, "without looking past the top of the map")
	var away := spot + Vector2(0, 600)
	if not world.region.get_bounds().has_point(world.region.to_local(away)):
		away = spot - Vector2(600, 0)
	await _place(world, away)
	await _wait(3.0)
	check(absf(framing.open.y) < 1.0, "away from it the view is the usual (%.1f px)" % framing.open.y)
	await _place(world, spot)
	check(framing.open.y < -24.0, "arriving at the railing, it is open at once (%.1f px)" % framing.open.y)


## A beat: bars ease in, the HUD dims, it lets go, and walking on ends it.
func test_beat(world: Node) -> void:
	var beat: CameraBeat = world.framing.beat
	check(beat != null, "the framing has a beat")
	if beat == null:
		return
	world.player.can_act = true
	beat.play()
	var bars := 0.0
	var dim := 1.0
	var open := 0.0
	var t := 0.0
	while t < 1.2:
		await get_tree().process_frame
		t += get_process_delta_time()
		bars = maxf(bars, beat._top.size.y if beat._top.visible else 0.0)
		dim = minf(dim, world.hud.opacity)
		open = minf(open, world.framing.open.y)
	check(bars >= CameraBeat.BAR - 0.5, "the bars ease in (%.0f px)" % bars)
	check(dim < 0.6, "the HUD dims (%.2f)" % dim)
	t = 0.0
	while beat.phase != CameraBeat.Phase.IDLE and t < 6.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	check(beat.phase == CameraBeat.Phase.IDLE and not beat._top.visible, "then lets go")
	check(is_equal_approx(world.hud.opacity, 1.0), "and the HUD comes back (%.2f)" % world.hud.opacity)
	beat.play()
	await _wait(0.2)
	await _walk(world, "move_down", 0.6)
	check(beat.phase == CameraBeat.Phase.OUT or beat.phase == CameraBeat.Phase.IDLE, "walking on ends a beat early")
	# in the game a beat plays on its own only with a window
	check(not beat._allowed(world, true), "headless (tests, tours) beats never start on their own")
	beat.cut()
