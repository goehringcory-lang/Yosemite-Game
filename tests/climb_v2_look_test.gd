extends Node
## Headless test of thread 10's look for climbing v2 (scripts/climb/v2/look):
## the registry picks it up, the wall paints from V2Wall data (holds stand
## out, cracks go deep, the arete ends the rock, the same wall paints the
## same), the camera (snap, read pan, dead zone, lead, catch shake, reduce
## motion, clamps, whole pixels), the light by the hour, exposure, the
## sounds each event plays and their mix rules, and that the look never
## changes the climb: a full climb with the real look plays exactly as with
## the stub. Every other system is pinned to its stub.
## Run: godot --headless --path . res://tests/climb_v2_look_test.tscn
## Exit code is the number of failed checks.

const T := preload("res://scripts/climb/v2/look/look_tuning.gd")
const V2Test := preload("res://tests/climb_v2_test.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	ClimbSystems.pin_stubs_except([&"look"])
	test_registry()
	test_paint()
	test_hold_kinds()
	test_boulder()
	test_camera()
	test_light()
	test_light_line()
	test_weather()
	test_air()
	test_night_hours()
	test_sound()
	await test_screen_and_purity()
	test_paint_time()
	ClimbSystems.pins.clear()
	await test_live_views()
	print("\nOK: %d failure(s)" % failures)
	get_tree().quit(failures)


func fixture_wall() -> V2Wall:
	var w := V2Wall.from_dict(V2Data.load_json(WallSourceStub.FIXTURE))
	w.route_id = "v2_fixture"
	return w


func test_registry() -> void:
	check(ClimbSystems.is_real(&"look"), "the registry finds the real look at look/look.gd")
	var look: Object = ClimbSystems.make(&"look")
	check(look is ClimbLookLive and look is ClimbLook, "it is a ClimbLook")
	(look as Node).free()


func test_paint() -> void:
	var w := fixture_wall()
	var p := LookWallPaint.paint(w, 7)
	var rect: Rect2 = p.rect
	var h: Image = p.height
	check(h.get_width() == int(ceil(rect.size.x * LookWallPaint.DENSITY)) and h.get_height() == int(ceil(rect.size.y * LookWallPaint.DENSITY)),
		"the height picture covers the face and its margins at DENSITY (%dx%d)" % [h.get_width(), h.get_height()])
	check(rect.position.x < 0.0 and rect.end.x > w.size.x and rect.end.y > w.size.y, "rock carries on past the climbable face")
	# A hold stands out against the same spot painted without it.
	var bare := V2Wall.from_dict(w.to_dict())
	bare.holds.clear()
	var hb: Image = LookWallPaint.paint(bare, 7).height
	var hold := w.hold("h0")
	var c := LookWallPaint.to_px(hold.pos, rect)
	var diff := 0.0
	for dy in range(-4, 5):
		for dx in range(-8, 9):
			diff += absf(h.get_pixel(int(c.x) + dx, int(c.y) + dy).r - hb.get_pixel(int(c.x) + dx, int(c.y) + dy).r)
	check(diff > 3.0, "an edge is carved into the rock (relief changed by %.1f)" % diff)
	# Its lip is proud on top and drops away on the pull side (below).
	var lip := h.get_pixel(int(c.x), int(c.y) - 2).r - hb.get_pixel(int(c.x), int(c.y) - 2).r
	check(lip > 0.1, "the edge's lip stands proud (%.2f)" % lip)
	# Chalk on hand holds, none on a foot-only chip.
	var marks: Image = p.marks
	var mc := LookWallPaint.to_px(hold.pos, rect, ClimbV2.PX_PER_M)
	var chalk := 0.0
	for dy in range(-6, 3):
		for dx in range(-8, 9):
			chalk = maxf(chalk, marks.get_pixel(int(mc.x) + dx, int(mc.y) + dy).b)
	check(chalk > 0.2, "hand holds carry chalk (%.2f)" % chalk)
	if not w.cracks.is_empty():
		var crack := w.cracks[0]
		var mid := crack.points[0].lerp(crack.points[crack.points.size() - 1], 0.5)
		var cp := LookWallPaint.to_px(mid, rect)
		var low := 1.0
		for dx in range(-6, 7):
			low = minf(low, h.get_pixel(int(cp.x) + dx, int(cp.y)).r)
		check(low < 0.25, "a crack goes deep into the rock (%.2f)" % low)
	# The rock ends at the arete, on every row, past the corner it turns.
	var edge: Image = p.edge
	check(edge.get_height() == h.get_height(), "the arete is drawn for every row of rock")
	var face_ok := true
	for y in range(0, edge.get_height(), 7):
		var e := edge.get_pixel(0, y)
		var sky_m := rect.position.x + e.g / LookWallPaint.DENSITY
		face_ok = face_ok and e.r < e.g and absf(sky_m - float(p.arete)) < 0.75 and sky_m > w.size.x
	check(face_ok, "rock on the face, sky past the arete")
	var again := LookWallPaint.paint(fixture_wall(), 7)
	check((again.height as Image).get_data() == h.get_data() and (again.marks as Image).get_data() == marks.get_data(),
		"the same wall and seed paint the same picture")
	check((LookWallPaint.paint(fixture_wall(), 8).height as Image).get_data() != h.get_data(), "another seed paints other rock")
	var later := fixture_wall()
	later.pitch = 1
	var ledge := LookWallPaint.paint(later, 7)
	var lp := LookWallPaint.to_px(later.start + Vector2(0, -0.05), ledge.rect)
	check((ledge.height as Image).get_pixel(int(lp.x), int(lp.y) - 2).r > (LookWallPaint.paint(w, 7).height as Image).get_pixel(int(lp.x), int(lp.y) - 2).r,
		"later pitches start from a belay ledge")


## Every kind of hold shows, on rock and on ice, whichever way it's pulled;
## glaciers get steps and crevasses, never chalk or lichen.
func test_hold_kinds() -> void:
	for style: StringName in [&"face", &"ice"]:
		var w := fixture_wall()
		w.style = style
		w.cracks.clear()
		w.zones.clear()
		w.holds.clear()
		var bare: Image = LookWallPaint.paint(w, 3).height
		var kinds: Array[StringName] = [&"jug", &"edge", &"crimp", &"sloper", &"pinch", &"pocket", &"undercling", &"sidepull", &"gaston", &"horn", &"stance"]
		for i in kinds.size():
			var hold := V2Hold.new()
			hold.id = "k%d" % i
			hold.kind = kinds[i]
			hold.size = 0.2
			hold.pos = Vector2(3, 1.0 + i * 1.5)
			hold.pull = Vector2(0.6, -0.8) if hold.kind in [&"sidepull", &"gaston"] else Vector2(0, -1)
			w.holds.append(hold)
		w.size.y = maxf(w.size.y, 1.0)
		var p := LookWallPaint.paint(w, 3)
		var h: Image = p.height
		var faint := PackedStringArray()
		for hold in w.holds:
			var c := Vector2i(LookWallPaint.to_px(hold.pos, p.rect))
			var lo := 1.0
			var hi := 0.0
			for dy in range(-14, 15):
				for dx in range(-14, 15):
					var at := c + Vector2i(dx, dy)
					if at.y < 0 or at.y >= h.get_height():
						continue
					var d := h.get_pixelv(at).r - bare.get_pixelv(at).r
					lo = minf(lo, d)
					hi = maxf(hi, d)
			if hi - lo < 0.2:
				faint.append(hold.kind)
		check(faint.is_empty(), "every kind of hold stands out on %s (faint: %s)" % [style, ", ".join(faint)])
		if style == &"ice":
			var marks: Image = p.marks
			var dirty := 0
			for y in range(0, marks.get_height(), 3):
				for x in range(0, marks.get_width(), 3):
					var m := marks.get_pixel(x, y)
					if m.g > 0.0 or m.b > 0.0:
						dirty += 1
			check(dirty == 0, "no chalk or lichen on a glacier")
			var deep := 0
			for y in range(0, bare.get_height(), 2):
				for x in range(0, bare.get_width(), 4):
					if bare.get_pixel(x, y).r < 0.15:
						deep += 1
			check(deep > 20, "crevasses open beside the line")


## A boulder problem stands in the woods and has a top; a cliff does neither.
func test_boulder() -> void:
	for id: String in ["midnight_lightning", "nutcracker"]:
		var route := load("res://data/routes/%s.tres" % id) as RouteData
		var wall := (ClimbSystems.make(&"wall") as WallSource).build_pitch(route, 0, 1)
		var s := _session(wall)
		s.route = route
		s.route_id = id
		s.sys = ClimbSystemSet.new()
		var world := Node2D.new()
		add_child(world)
		var look := ClimbLookLive.new()
		world.add_child(look)
		look.bind(s, world, Vector2(960, 540))
		look.show_wall(wall)
		look.backdrop.finish_painting()
		var crown := float(look._material.get_shader_parameter("crown"))
		if route.boulder:
			var top := 0.0
			for h in wall.holds:
				top = maxf(top, h.pos.y)
			check(crown > 0.0 and crown < LookWallPaint.to_px(Vector2(0, top), look.paint.rect).y, "the boulder's top is just over its last hold")
			check(look.backdrop._layers.size() == 3, "and the woods stand behind it")
		else:
			check(crown < 0.0, "a cliff carries on up")
			check(look.backdrop._layers.size() == 5, "with the valley behind it")
		world.queue_free()


func _session(w: V2Wall) -> ClimbSession:
	var s := ClimbSession.new()
	s.wall = w
	s.pose.hip = w.start + Vector2(0, 0.9)
	return s


func _run(cam: LookCamera, s: ClimbSession, seconds: float, aim: Variant = null) -> void:
	var t := 0.0
	while t < seconds:
		cam.step(1.0 / 60.0, s, aim)
		t += 1.0 / 60.0


func test_camera() -> void:
	var w := fixture_wall()
	w.size = Vector2(6, 30)
	w.top = Vector2(3, 29)
	var s := _session(w)
	var cam := LookCamera.new()
	cam.snap_to(w, s.pose.hip)
	cam.phase_changed(&"read")
	var foot := cam.focus.y
	check(cam.zoom == T.ZOOM_WIDE and _on_screen(cam, s.pose.hip), "reading starts wide, on you at the foot of the pitch (y %.1f)" % foot)
	_run(cam, s, T.READ_START_HOLD * 0.5)
	check(absf(cam.focus.y - foot) < 0.3, "it holds there a moment")
	_run(cam, s, 4.0)
	check(_on_screen(cam, w.top), "then runs up the line to the anchor (y %.1f)" % cam.focus.y)
	_run(cam, s, 8.0)
	check(absf(cam.focus.y - foot) < 0.1, "and comes back to you (y %.1f)" % cam.focus.y)
	cam.scan(1.0)
	cam.scan(0.0)
	_run(cam, s, 1.5)
	check(absf(cam.focus.y - foot - T.SCAN_STEP) < 0.1, "a tap scans up a step (y %.1f)" % cam.focus.y)
	cam.scan(1.0)
	_run(cam, s, 5.0)
	cam.scan(0.0)
	check(_on_screen(cam, w.top), "holding it glides to the anchor")
	cam.phase_changed(&"climb")
	_run(cam, s, 4.0)
	check(cam.zoom == T.ZOOM_CLOSE, "climbing comes back to the close stop")
	var rest := cam.focus
	s.pose.hip += Vector2(0.1, 0.15)
	_run(cam, s, 2.0)
	check(cam.focus.distance_to(rest) < 0.02, "a small hip shift stays inside the dead zone")
	s.pose.hip = Vector2(3, 6)
	_run(cam, s, 4.0)
	check(absf(cam.focus.y - (6.0 + T.CLIMB_LIFT)) < 0.1, "climbing higher, the view follows the hips (y %.2f)" % cam.focus.y)
	var above := cam.to_wall(Vector2(480, 0)).y - 6.0
	var below := 6.0 - cam.to_wall(Vector2(480, 540)).y
	check(above > below + 1.5, "more of the rock ahead shows than the rock behind (%.1f m up, %.1f m down)" % [above, below])
	# A move starts and stops gently: no frame jumps to full speed.
	s.pose.hip = Vector2(3, 7)
	var was := cam.focus.y
	var speed := 0.0
	var jerk := 0.0
	for i in 120:
		cam.step(1.0 / 60.0, s)
		var now := (cam.focus.y - was) * 60.0
		jerk = maxf(jerk, absf(now - speed))
		speed = now
		was = cam.focus.y
	check(jerk < 0.7, "following a move, the view eases in as well as out (%.2f m/s in a frame)" % jerk)
	s.pose.hip = Vector2(3, 6)
	_run(cam, s, 4.0)
	var before := cam.focus
	_run(cam, s, 3.0, Vector2(4.5, 7.5))
	var lead := cam.focus - before
	check(lead.x > 0.2 and lead.y > 0.2 and lead.length() <= T.LEAD_MAX + 0.05, "aiming leads the view toward the hold (%.2f, %.2f)" % [lead.x, lead.y])
	var t := cam.world_transform()
	check(t.origin == t.origin.round(), "the world sits on whole pixels")
	cam.pixel = 0.5
	t = cam.world_transform()
	check((t.origin * 2.0) == (t.origin * 2.0).round(), "or on whole window pixels where the window has more")
	cam.pixel = 1.0
	# Looking along the pitch from the wall.
	cam.look_toward(1.0)
	_run(cam, s, 3.0)
	check(cam.zoom == T.ZOOM_WIDE and cam.focus.y > 6.0 + T.LOOK_AHEAD - 0.1 and _on_screen(cam, s.pose.hip), "looking up pulls back to plan, with you still in view (y %.1f)" % cam.focus.y)
	cam.look_toward(-1.0)
	_run(cam, s, 3.0)
	check(cam.focus.y < 9.0 and _on_screen(cam, s.pose.hip), "looking down shows the drop (y %.1f)" % cam.focus.y)
	cam.look_toward(0.0)
	_run(cam, s, 3.0)
	check(cam.zoom == T.ZOOM_CLOSE and cam.focus.distance_to(before) < 0.1, "letting go comes back to the climber")
	# A rest on a stance breathes out once, and a new aim ends it.
	cam.rested(6.0)
	_run(cam, s, 1.5)
	check(cam.zoom < 0.7, "a good rest lets the view breathe out (zoom %.2f)" % cam.zoom)
	cam.attend()
	_run(cam, s, 3.0)
	cam.rested(6.0)
	_run(cam, s, 1.0)
	check(cam.zoom == T.ZOOM_CLOSE, "once a stance, and climbing on brings it back")
	cam.fall_caught(3.0)
	cam.step(0.02, s, null)
	check(absf(cam.offset.y) > 1.0, "a caught fall shakes the view (%.1f px)" % cam.offset.y)
	_run(cam, s, 1.0)
	check(cam.offset == Vector2.ZERO, "the shake dies away")
	test_calm_camera(w)
	# Clamps: the left edge of the view never runs past the painted rock.
	s.pose.hip = Vector2(-20, 6)
	_run(cam, s, 6.0)
	var left := cam.to_wall(Vector2(0, 270)).x
	check(left >= -T.MARGIN_LEFT - 0.05, "no sky past the rock on the left (edge %.2f m)" % left)
	s.pose.hip = Vector2(3, -5)
	_run(cam, s, 6.0)
	check(cam.to_wall(Vector2(480, 540)).y >= w.start.y - T.MARGIN_BELOW - 0.05, "nor under the foot of the pitch")
	s.pose.hip = Vector2(3, 27)
	cam.phase_changed(&"belay")
	_run(cam, s, T.BELAY_HOLD * 0.8)
	check(cam.zoom == T.ZOOM_CLOSE, "the belay stays close on the anchor for a moment")
	_run(cam, s, 5.0)
	check(cam.zoom == T.ZOOM_WIDE and cam.to_wall(Vector2(480, 540)).y < 14.0 and _on_screen(cam, s.pose.hip), "then pulls back to show the pitch under you")
	cam.phase_changed(&"result")
	s.result.success = true
	_run(cam, s, 8.0)
	check(cam.zoom == T.ZOOM_WIDE and _on_screen(cam, w.top), "topping out pulls back to see the pitch")
	s.pose.hip = Vector2(3, 5)
	s.result.success = false
	_run(cam, s, 8.0)
	check(_on_screen(cam, s.pose.hip), "backing off, it stays with you")
	test_fall_camera(w)


## True if wall spot [param at] is on screen, clear of the edges.
func _on_screen(cam: LookCamera, at: Vector2) -> bool:
	var p := cam.world_transform() * ClimberView.px(at)
	return Rect2(20, 20, 920, 490).has_point(p)


## Camera moves off: the view stays with the climber and nothing else moves it.
func test_calm_camera(w: V2Wall) -> void:
	var s := _session(w)
	var cam := LookCamera.new()
	cam.reduce_motion = true
	cam.snap_to(w, s.pose.hip)
	cam.phase_changed(&"read")
	var foot := cam.focus.y
	_run(cam, s, 4.0)
	check(absf(cam.focus.y - foot) < 0.01, "camera moves off: reading the pitch doesn't pan by itself")
	cam.phase_changed(&"climb")
	s.pose.hip = Vector2(3, 8)
	_run(cam, s, 5.0)
	var at := cam.focus
	cam.rested(8.0)
	cam.fall_caught(5.0)
	cam.move_committed()
	cam.step(0.02, s, Vector2(5, 10))
	check(cam.offset == Vector2.ZERO, "camera moves off: no shake, no settle")
	_run(cam, s, 1.0, Vector2(5, 10))
	check(cam.focus.distance_to(at) < 0.01 and cam.zoom == T.ZOOM_CLOSE, "nor any lean or pull back")
	cam.phase_changed(&"belay")
	_run(cam, s, 5.0)
	check(cam.zoom == T.ZOOM_CLOSE, "nor a pull back at the belay")


## A long fall, played the way ClimberMotion draws it.
func test_fall_camera(w: V2Wall) -> void:
	for calm: bool in [false, true]:
		var s := _session(w)
		var cam := LookCamera.new()
		cam.reduce_motion = calm
		cam.snap_to(w, Vector2(3, 20))
		s.pose.hip = Vector2(3, 20)
		cam.phase_changed(&"climb")
		_run(cam, s, 4.0)
		var from := cam.focus.y
		var drop := 9.0
		var held := Vector2(3, 15.5)
		var delay := LookCamera.fall_catch_delay(drop)
		s.pose.hip = Vector2(3, 20 - drop)
		cam.phase_changed(&"fall")
		cam.fall_caught(drop, delay, held)
		var seen := true
		var lowest := INF
		var early := 0.0
		var age := 0.0
		while age < 4.0:
			var air := clampf((age - 0.12) / (delay - 0.12), 0.0, 1.0)
			var body := Vector2(3, 20.0 - drop * air * air)
			cam.step(1.0 / 60.0, s, null, Rect2(), body)
			seen = seen and _on_screen(cam, body)
			lowest = minf(lowest, cam.focus.y)
			if age < 0.15:
				early = from - cam.focus.y
			age += 1.0 / 60.0
		var tag := " (camera moves off)" if calm else ""
		check(seen, "falling %d m, the climber never leaves the view%s" % [drop, tag])
		check(_on_screen(cam, s.pose.hip) and _on_screen(cam, held), "it settles on you and the piece that held" + tag)
		check(cam.zoom == T.ZOOM_CLOSE, "and stays close" + tag)
		if not calm:
			check(early < 0.3, "the view hangs back as you come off (%.2f m)" % early)
			check(lowest < cam.focus.y - 0.4, "and runs on past the catch (%.2f m)" % (cam.focus.y - lowest))


func test_light() -> void:
	var noon: Dictionary = ClimbLookLive.sun_at(12.5)
	var dusk: Dictionary = ClimbLookLive.sun_at(19.3)
	check(float(noon.strength) > float(dusk.strength) and float(dusk.strength) >= T.SUN_MIN, "the sun is strongest at midday, and never too weak to show holds")
	check(float(ClimbLookLive.sun_at(23.0).strength) == 0.0, "no sun at night")
	check((ClimbLookLive.sun_at(7.5).travel as Vector2).x > 0.0 and (ClimbLookLive.sun_at(17.0).travel as Vector2).x < 0.0,
		"morning light comes from the left, evening light from the right")
	check(ClimbLookLive.night_at(12.0) == 0.0 and ClimbLookLive.night_at(23.0) == 1.0 and ClimbLookLive.night_at(20.0) > 0.0 and ClimbLookLive.night_at(20.0) < 1.0,
		"night falls through dusk")


## Sun and shade: gold and blue late in the day, the light line down the wall
## in the morning and up it in the evening, on the route's own hours.
func test_light_line() -> void:
	var noon := LookLight.at(12.0)
	check((noon.sun as Color).is_equal_approx(Color.WHITE) and noon.direct == 1.0, "midday sun leaves the rock its own colours")
	var late := LookLight.at(18.6)
	check(late.sun.r > late.sun.b * 1.5 and late.shade.b > late.shade.r, "late sun is gold and the shade beside it blue")
	check((LookLight.at(23.0).shade as Color).get_luminance() < 0.4 and LookLight.at(23.0).direct == 0.0, "night is moonlight only")
	check(LookLight.at(12.0, 1.0).direct == 0.0, "no sun gets through a lid of cloud")
	var span := [12, 18]
	check(LookLight.line(8.0, span) > 1.0 and LookLight.line(14.0, span) < 0.0, "a west face is in shade all morning and in the sun all afternoon")
	var first := LookLight.line(11.8, span)
	var later := LookLight.line(12.2, span)
	check(first > later and first < 1.0 and later > 0.0, "the sun comes down the wall (%.2f, then %.2f)" % [first, later])
	var dusk := LookLight.line(19.2, span)
	check(dusk > 0.0 and dusk < LookLight.line(19.6, span), "the shade climbs it in the evening, and the top keeps the last light")
	check(LookLight.line(12.0, [0, 0]) > 1.0, "a north face never sees the sun")
	var jump := 0.0
	var was: Color = LookLight.at(0.0).shade
	for i in range(1, 24 * 20 + 1):
		var now: Color = LookLight.at(i / 20.0).shade
		jump = maxf(jump, absf(now.get_luminance() - was.get_luminance()))
		was = now
	check(jump < 0.02, "the light never jumps, round the whole clock (%.3f)" % jump)


func test_weather() -> void:
	var dry := WallWeather.CALM.duplicate()
	dry["storm_hour"] = -1.0
	check(LookWeather.at(12.0, dry).rain == 0.0 and LookWeather.at(12.0, dry).cover < 0.6, "a dry day is a fair sky")
	var wet := dry.duplicate()
	wet["rain"] = 0.6
	check(LookWeather.at(12.0, wet).rain > 0.0 and LookWeather.at(12.0, wet).cover == 1.0, "a rainy day rains under a lid of cloud")
	var storm := dry.duplicate()
	storm["storm_hour"] = 14.0
	storm["lightning"] = true
	var building := LookWeather.at(13.0, storm)
	var breaking := LookWeather.at(14.6, storm)
	check(building.storm > 0.1 and building.rain == 0.0 and not building.electric, "thunderheads build before the storm breaks")
	check(breaking.rain > 0.5 and breaking.electric, "then it rains, with lightning")
	check(LookWeather.at(22.0, storm).rain == 0.0 and LookWeather.at(22.0, storm).cover < 0.3, "and the night after is clear")


## Rain falls as short ticks: long streaks across the screen are out (Cory,
## 2026-12-20).
func test_air() -> void:
	var air := LookAir.new()
	add_child(air)
	var w := LookWeather.CLEAR.duplicate()
	air.weather = w
	air.frame(0.1)
	check(not air.visible, "nothing in the air on a still, dry day")
	w["rain"] = 1.0
	air.wind = 1.0
	air.landing = PackedVector2Array([Vector2(300, 200)])
	air.frame(0.1)
	air._points.clear()
	air._colors.clear()
	air._rain(1.0, -1.0)
	var longest := 0.0
	for i in range(0, air._points.size(), 2):
		longest = maxf(longest, air._points[i].distance_to(air._points[i + 1]))
	check(air.visible and air._points.size() > 100 and longest <= 12.0, "raindrops are short (longest %.0f px)" % longest)
	air.free()


func test_night_hours() -> void:
	var was := 0.0
	var ok := true
	for i in 101:
		var h := LookBivy.hour_at(i / 100.0, 18.5)
		ok = ok and h >= was
		was = h
	check(ok and is_equal_approx(was, LookBivy.WAKE), "the night runs forward from supper to 6:30")
	var bivy := LookBivy.new()
	bivy.start(1.5, Vector2(3, 5), Vector2(3, 7), true)
	check(bivy.hour >= 24.0 and bivy.hour < LookBivy.WAKE, "in after midnight, the night starts there")
	bivy.hour = 20.5
	check(bivy.lantern() > 0.9 and not bivy.asleep(), "supper by lantern light")
	bivy.hour = 26.0
	check(bivy.lantern() == 0.0 and bivy.asleep(), "then it's out, and you sleep")
	bivy.free()


## The bivy phase shows the night and puts it away again, and leaves the
## session alone.
func _night_on_the_wall() -> void:
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(V2Test.fixture_route(2), 7, V2Modifiers.new(), V2Test.fixture_rack())
	add_child(screen)
	await get_tree().process_frame
	var look := screen.look as ClimbLookLive
	look.sound.mute = true
	var before := [screen.session.minutes, screen.session.pose.hip, screen.session.pitch]
	look._on_phase_changed(&"belay", &"bivy")
	check(look.bivy.on and not screen.climber.visible, "a night on the wall: you're in the bag, not on the rock")
	for i in 5:
		look.frame(2.0)
	check(look.hour() > 24.0, "the night goes by (%.1f)" % look.hour())
	look._on_phase_changed(&"bivy", &"read")
	check(not look.bivy.on and screen.climber.visible and look.hour() < 24.0, "and in the morning you're back on the rock")
	check(before == [screen.session.minutes, screen.session.pose.hip, screen.session.pitch], "none of it touches the climb")
	screen.queue_free()


func test_sound() -> void:
	var s := _session(fixture_wall())
	var snd := LookSound.new()
	snd.mute = true
	snd.listen(s.bus, s)
	var m := V2Move.new()
	m.hold_id = "h0"
	s.bus.send(&"move_committed", [m])
	check(snd.played.size() == 1 and snd.played[0].begins_with("climb_move_"), "an edge sounds like a hand on rock (%s)" % [snd.played])
	snd.step(1.0, 0.0, 0.0)
	s.bus.send(&"clipped", ["b1", false])
	s.bus.send(&"clipped", ["b2", false])
	check(snd.played.count("climb_clip") == 1, "the same sound never doubles up inside the gap")
	snd.step(1.0, 0.0, 0.0)
	var f := V2Fall.new()
	f.drop_m = 6.0
	s.bus.send(&"fall_started", [f])
	s.bus.send(&"fall_caught", [f])
	check(snd.played.has("climb2_whoosh") and snd.played.has("climb2_catch") and snd.played.has("slack_twang"), "a long fall: the air, the catch, the rope's twang")
	snd.played.clear()
	var last := ""
	var repeats := 0
	for i in 30:
		snd.step(1.0, 0.0, 0.0)
		snd.play("climb_move")
		if snd.played[-1] == last:
			repeats += 1
		last = snd.played[-1]
	check(repeats == 0, "a sound with takes never plays the same take twice running")
	snd.played.clear()
	for i in 300:
		snd.step(1.0 / 30.0, 0.0, 0.0)
	check(not snd.played.has("climb2_breath_1") and not snd.played.has("climb2_breath_2") and not snd.played.has("climb2_breath_3"), "fresh forearms: no hard breathing")
	var e := V2Effort.new()
	e.pump = 0.9
	s.bus.send(&"effort_changed", [e])
	for i in 300:
		snd.step(1.0 / 30.0, 0.0, 0.0)
	var breaths := snd.played.filter(func(id: String) -> bool: return id.begins_with("climb2_breath")).size()
	check(breaths >= 5, "pumped: breathing hard, often (%d breaths in 10 s)" % breaths)
	snd.played.clear()
	for tone in ["rising", "rising", "ring", "clack"]:
		snd.special_step(&"nail", {"tone": tone})
	check(snd.played.count("climb_pin") == 4, "every hammer tap on a pin sounds, even fast ones")
	snd.step(1.0, 0.0, 0.0)
	snd.special_step(&"swing", {"stage": "swing", "peak": 0.8})
	snd.special_step(&"swing", {"stage": "grabbed"})
	check(snd.played.has("climb2_whoosh") and snd.played.has("climb2_slap"), "a pendulum whooshes and slaps the far hold")
	for id in ["climb2_rope_pull", "climb2_catch", "climb2_breath_1", "climb2_nut", "climb2_slap"]:
		check(ResourceLoader.exists("res://assets/audio/%s.wav" % id), "the %s sound is built" % id)


func test_screen_and_purity() -> void:
	var traces := []
	for real in [false, true]:
		if real:
			ClimbSystems.pin_stubs_except([&"look"])
		else:
			ClimbSystems.pin_stubs_except([])
		var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
		screen.setup(V2Test.fixture_route(2), 7, V2Modifiers.new(), V2Test.fixture_rack())
		add_child(screen)
		await get_tree().process_frame
		var s := screen.session
		var look := screen.look
		if real:
			check(look is ClimbLookLive, "the screen mounts the real look")
			check(look.is_in_group("climb_screen") and (look as ClimbLookLive).exposure() >= 0.0, "Sound's climb ambience finds it")
			(look as ClimbLookLive).sound.mute = true
			check(screen.world.scale == Vector2(T.ZOOM_WIDE, T.ZOOM_WIDE), "the climb opens on the wide read view")
			var low := (look as ClimbLookLive).exposure()
			s.pose.hip.y += 8.0
			check((look as ClimbLookLive).exposure() > low, "higher up is more exposed")
			s.pose.hip.y -= 8.0
		var bot := ClimbV2TestBot.new(screen.director)
		var n := 0
		while not screen.director.done and n < 900:
			bot.step()
			n += 1
			if n % 15 == 0:
				await get_tree().process_frame
		traces.append([s.bus.names(), s.result.to_dict()])
		if real:
			await _night_on_the_wall()
		await get_tree().process_frame
	check(traces[0][0] == traces[1][0], "the climb's events are the same with the real look as with the stub (%d events)" % traces[1][0].size())
	check(traces[0][1] == traces[1][1], "and so is the result: the look never changes the climb")
	ClimbSystems.pin_stubs_except([&"look"])


func test_paint_time() -> void:
	var w := fixture_wall()
	w.size = Vector2(6, 40)
	w.top = Vector2(3, 39)
	var t0 := Time.get_ticks_msec()
	LookWallPaint.paint(w, 3)
	var ms := Time.get_ticks_msec() - t0
	print("      a 40 m pitch paints in %d ms" % ms)
	check(ms < 6000, "a 40 m pitch paints in reasonable time (%d ms)" % ms)


## The real screen on a real route: the look key, a fall that plays, and the
## view from the top.
func test_live_views() -> void:
	var route := load("res://data/routes/nutcracker.tres") as RouteData
	ClimbV2LeaderBot.kit_up(route)
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(route, 1, ClimbV2LeaderBot.day_for(route, true))
	screen.auto_close = false
	screen.show_bookends = true
	add_child(screen)
	var look := screen.look as ClimbLookLive
	look.sound.mute = true
	screen._start_from_route_card()
	var bot := ClimbV2LeaderBot.new(screen.director)
	for i in 400:
		if screen.session.phase == &"climb" and screen.session.pose.hip.y > 8.0:
			break
		bot.step()
	var frames := func(n: int) -> void:
		for i in n:
			screen._process(1.0 / 60.0)
			(screen.climber as ClimberArt)._step(1.0 / 60.0)
	frames.call(240)
	var key := InputEventKey.new()
	key.physical_keycode = Settings.key_for("camera")
	key.keycode = key.physical_keycode
	key.pressed = true
	var hand_aim: String = screen.director.current.aimed
	screen._unhandled_input(key)
	frames.call(120)
	check(look.looking() and look.camera.zoom == T.ZOOM_WIDE, "holding the camera key pulls back to look up the pitch")
	var up := InputEventKey.new()
	up.physical_keycode = KEY_UP
	up.keycode = KEY_UP
	up.pressed = true
	screen._unhandled_input(up)
	check(screen.director.current.aimed == hand_aim, "the arrows scan while you look, and don't aim")
	key.pressed = false
	screen._unhandled_input(key)
	frames.call(180)
	check(not look.looking() and look.camera.zoom == T.ZOOM_CLOSE, "letting go comes back in")
	var click := InputEventJoypadButton.new()
	click.button_index = JOY_BUTTON_RIGHT_STICK
	click.pressed = true
	screen._unhandled_input(click)
	check(look.looking(), "pressing the right stick in looks up too")
	click.pressed = false
	screen._unhandled_input(click)
	frames.call(180)
	check(not look.looking() and look.camera.zoom == T.ZOOM_CLOSE, "and letting it go comes back")
	var motion := (screen.climber as ClimberArt).motion
	var from := motion.hip.y
	var fall := screen.director.take_fall()
	check(absf(motion.hip.y - from) < 0.2, "a fall of %.1f m starts where you came off, and plays from there" % fall.drop_m)
	var seen := true
	for i in 240:
		frames.call(1)
		var at := screen.world.transform * ClimberView.px(motion.hip)
		seen = seen and at.y > 20.0 and at.y < 510.0
	check(seen and absf(motion.hip.y - fall.settle_pos.y) < 0.2, "the view keeps you in it all the way down")
	screen.director.finish(true)
	var top := screen._summit_picture
	check(top != null and top._people, "the top shows the real view, with the two of you on the rock")
	if top:
		var began := top.camera_at(0.0)
		var ends := top.camera_at(60.0)
		check(ends.y > began.y, "and the view tilts up from you to the country")
		top.moving = false
		check(top.camera_at(0.0) == ends, "or stands still with Camera moves off")
	screen.queue_free()
	await get_tree().process_frame
	for id: String in DirAccess.get_directories_at(VistaPicture.DIR):
		if not id.begins_with("topout_"):
			continue
		var climb := load("res://data/routes/%s.tres" % id.trim_prefix("topout_")) as RouteData
		if not ClimbSummitView.has_view(climb):
			continue
		var far := (load(VistaPicture.DIR + id + "/terrain.webp") as Texture2D).get_image()
		# (the older screen has no footer, and lets you stand lower)
		for feet: float in [ClimbSummitView.FEET_Y, ClimbSummitView.FEET_LOW]:
			var view := ClimbSummitView.new()
			view.feet_low = feet
			view.setup(climb, 10.0, 1, {})
			var shown := VistaPicture.size_of(view._pic.meta) * view._zoom()
			var inside := true
			for at: float in [0.0, 2.0, 4.0, 60.0]:
				var cam := view.camera_at(at)
				inside = inside and cam.x <= 0.0 and cam.y <= 0.0 and cam.x + shown.x >= 479.9 and cam.y + shown.y >= 269.9
			var rock := view._people
			for spot: Vector2 in [view._you, view._mate]:
				rock = rock and far.get_pixelv(Vector2i(spot * VistaPicture.TEXELS)).g < ClimbSummitView.NEAR
			check(inside and rock, "%s: rock under both of you, and no edge of the picture shows" % climb.id)
			check(is_equal_approx(view._zoom(), 1.0), "%s: its top is drawn pixel for pixel, not stretched to fill the screen" % climb.id)
			view.free()
