class_name ClimbLookLive
extends ClimbLook
## Thread 10's look for climbing v2: the lit granite wall, the sky and valley
## past the arete, the bolts and gear on the rock, the living camera and the
## climb's sounds, all derived from the session and bus events. It never
## changes the session, and nothing waits on it.
##
##   LookBackdrop   sky, stars, clouds, skyline and valley (screen-fixed)
##   wall sprite    LookWallPaint's height picture lit by look_wall.gdshader
##   LookFixtures   ground, ledge grass, bolts, pins, anchors, gear, ticks
##   LookAhead      paints the next pitch while you climb this one
##   LookCamera     where the world node looks (phase by phase, see there)
##   LookSound      what plays on each event, breathing with the pump
##
## The hour is the game clock when the climb began plus the climb's minutes
## (or [member hour_override] for shots). Sound's "climb" ambience finds this
## node in the "climb_screen" group and asks it for [method exposure].

const T := preload("res://scripts/climb/v2/look/look_tuning.gd")
const WALL_SHADER := preload("res://scripts/climb/v2/look/look_wall.gdshader")

## For still shots and tests: the hour every new look lights the wall at
## (-1 = the game clock). Copied into [member hour_override] at bind.
static var force_hour := -1.0
## The hour to light the wall at (-1 = the game clock).
var hour_override := -1.0
var reduce_motion := false
var screen_shake := true

var camera := LookCamera.new()
var sound := LookSound.new()
var backdrop := LookBackdrop.new()
var wall_sprite := Sprite2D.new()
var fixtures := LookFixtures.new()
var paint := {}
var ahead := LookAhead.new()

var _start_minutes := 8 * 60
var _aim: Variant = null
var _aim_id := ""
var _special_zone := Rect2()
var _clip_state_key := ""
var _material := ShaderMaterial.new()
var _ramp_hour := -99.0
var _time := 0.0


func bind(p_session: ClimbSession, p_world: Node2D, p_screen_size: Vector2) -> void:
	super.bind(p_session, p_world, p_screen_size)
	add_to_group("climb_screen")
	hour_override = force_hour
	camera.screen_size = screen_size
	camera.reduce_motion = reduce_motion
	camera.screen_shake = screen_shake
	var clock := _autoload("GameClock")
	if clock:
		_start_minutes = int(clock.minutes)
	backdrop.name = "Backdrop"
	backdrop.screen_size = screen_size
	add_child(backdrop)
	backdrop.setup(session.route_id, hour(), int(clock.season) if clock else VistaArt.SUMMER, _on_boulder())
	wall_sprite.name = "Wall"
	wall_sprite.centered = false
	wall_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_material.shader = WALL_SHADER
	wall_sprite.material = _material
	add_child(wall_sprite)
	fixtures.name = "Fixtures"
	fixtures.session = session
	add_child(fixtures)
	if session.sys.wall:
		ahead.prepare(session.sys.wall, session.route, session.pitch, session.seed)
	var bus := session.bus
	sound.sync_fall_timing = true
	sound.listen(bus, session)
	bus.phase_changed.connect(_on_phase_changed)
	bus.aim_changed.connect(_on_aim_changed)
	bus.move_committed.connect(func(_m: V2Move) -> void:
		camera.move_committed()
		_aim = null
		_aim_id = ""
		_refresh_fixtures())
	bus.fall_caught.connect(func(f: V2Fall) -> void:
		camera.fall_caught(f.drop_m, LookCamera.fall_catch_delay(f.drop_m))
		_refresh_fixtures())
	for event: StringName in [&"clipped", &"unclipped", &"rope_pulled", &"piece_placed", &"piece_popped", &"piece_cleaned", &"hand_swapped"]:
		bus.connect(event, func(_a: Variant = null, _b: Variant = null) -> void: _refresh_fixtures())
	bus.special_started.connect(func(_kind: StringName) -> void:
		_special_zone = _resolve_special_zone())


## Nudges ReadPhase vertical pan (+dir scans up toward the anchor, -dir down).
func nudge_read_pan(dir: float) -> void:
	camera.nudge_read_pan(dir, session.wall if session else null)


## The wall spot (metres, y up) under screen point [param screen_pos].
func to_wall(screen_pos: Vector2) -> Vector2:
	return camera.to_wall(screen_pos)


func _resolve_special_zone() -> Rect2:
	var r := Rect2()
	if session == null:
		return r
	var crux_notes: Variant = session.notes.get(&"cruxes", {})
	var sp: Variant = (crux_notes as Dictionary).get("special", {}) if crux_notes is Dictionary else {}
	if sp is Dictionary and not (sp as Dictionary).is_empty():
		var kind := str((sp as Dictionary).get("kind", ""))
		var spot: Variant = (sp as Dictionary).get("spot", {})
		if spot is Dictionary and (spot as Dictionary).has("rect"):
			r = V2Data.rect((spot as Dictionary).rect)
		var st: Variant = (sp as Dictionary).get("state", {})
		if kind == "swing" and st is Dictionary:
			var pivot := V2Data.vec((st as Dictionary).get("pivot", V2Data.arr(session.pose.hip)))
			var target := V2Data.vec((st as Dictionary).get("target", V2Data.arr(pivot)))
			var rope := float((st as Dictionary).get("rope", 2.0))
			var box := Rect2(pivot, Vector2.ZERO).expand(target).expand(pivot - Vector2(0, rope))
			box = box.expand(session.pose.hip)
			r = r.merge(box) if r.has_area() else box
		elif kind == "haul" and session.wall:
			var w := session.wall
			var bag_y := w.start.y + (float((st as Dictionary).get("bag", 0.0)) if st is Dictionary else 0.0)
			var lo_y := minf(bag_y, w.top.y)
			var hi_y := maxf(bag_y, w.top.y)
			r = Rect2(Vector2(w.top.x - 1.5, lo_y), Vector2(3.0, maxf(hi_y - lo_y, 2.0)))
	if not r.has_area() and session.wall and session.pose:
		for z in session.wall.zones_at(session.pose.hip, &"crux"):
			r = z.rect
	return r


## The hour of the day now (0-24, may run past 24 on a long climb).
func hour() -> float:
	if hour_override >= 0.0:
		return hour_override
	return (_start_minutes + (session.minutes if session else 0)) / 60.0


## How exposed you are, 0 (at the foot) to 1 (EXPOSED_M up): the beds turn
## to wind, the valley sinks away.
func exposure() -> float:
	if session == null or session.route == null:
		return 0.0
	var route_m := float(session.route.total_height_ft()) * 0.3048
	var pitches := maxi(1, session.sys.wall.pitch_count(session.route) if session.sys.wall else 1)
	var below := route_m * float(session.pitch) / pitches
	var hip := session.pose.hip.y if session.pose else 0.0
	return clampf((below + maxf(hip, 0.0)) / minf(T.EXPOSED_M, maxf(route_m, 30.0)), 0.0, 1.0)


## A new pitch: paint it, jump the camera to it, light it.
func show_wall(wall: V2Wall) -> void:
	var seed_value := session.seed if session else 0
	paint = ahead.take(wall, seed_value)
	if paint.is_empty():
		paint = LookWallPaint.paint(wall, seed_value)
		paint["textures"] = LookAhead.textures(paint)
	var rect: Rect2 = paint.rect
	wall_sprite.texture = paint.textures.height
	wall_sprite.position = ClimberView.px(Vector2(rect.position.x, rect.end.y))
	wall_sprite.scale = Vector2.ONE * ClimbV2.PX_PER_M / LookWallPaint.DENSITY
	for picture: String in ["forms", "plates", "chips", "stains", "mottle", "marks", "swell", "relief", "edge"]:
		_material.set_shader_parameter(picture + "_tex", paint.textures[picture])
	_rock_character(wall)
	_ramp_hour = -99.0
	camera.snap_to(wall, session.pose.hip if session else wall.start)
	_light()
	_refresh_fixtures()
	_apply_camera()
	if session and session.sys.wall:
		ahead.prepare(session.sys.wall, session.route, wall.pitch + 1, seed_value)


func _exit_tree() -> void:
	ahead.finish()


## A boulder problem: a lone rock on the forest floor, with a top.
func _on_boulder() -> bool:
	return session != null and session.route != null and session.route.boulder


## What sort of stone this pitch is, for the shader: polished slabs peel in
## broad smooth sheets, steep walls are broken and streaked, Cathedral Peak's
## granite is studded with crystals, and a glacier isn't stone at all.
func _rock_character(wall: V2Wall) -> void:
	var ice := LookWallPaint.is_ice(wall)
	var smooth := wall.style in [&"slab", &"dike"]
	_material.set_shader_parameter("ice", 1.0 if ice else 0.0)
	_material.set_shader_parameter("blue_ice", 0.42 if wall.style == &"ice" else 0.32)
	_material.set_shader_parameter("crystals", 1.0 if _rock_key(wall) == "knobby" else 0.0)
	_material.set_shader_parameter("plate_relief", 0.7 if smooth or ice else 1.0)
	_material.set_shader_parameter("chip_relief", 0.45 if smooth else 1.0)
	_material.set_shader_parameter("stain_amount", 0.75 if smooth else 1.0)
	# A boulder rounds off just over its last holds; a cliff carries on up.
	var crown := -99999.0
	if _on_boulder():
		var last := wall.top.y
		for h in wall.holds:
			last = maxf(last, h.pos.y)
		crown = LookWallPaint.to_px(Vector2(0, last + 0.35), paint.rect).y
	_material.set_shader_parameter("crown", crown)
	_material.set_shader_parameter("crown_x", LookWallPaint.to_px(wall.top, paint.rect).x)
	_material.set_shader_parameter("dike", 1.0 if wall.style == &"dike" else 0.0)


## The wall's stone (ClimbRock.ROCKS): the pitch's own, or its route's.
func _rock_key(wall: V2Wall) -> String:
	if wall and wall.rock != "":
		return wall.rock
	return str(ClimbProfiles.get_profile(session.route_id if session else "").get("rock", "apron"))


func frame(delta: float) -> void:
	if session == null or world == null:
		return
	_time += delta
	if session.phase == &"special":
		_special_zone = _resolve_special_zone()
	if session.phase == &"clip":
		var hang: Variant = session.notes.get(&"rope", {}).get("hang", {})
		var key := "%s:%s:%s" % [session.rope.pulling_for, str(hang.get("long", false)) if hang is Dictionary else "", str(hang.get("gate", 0)) if hang is Dictionary else ""]
		if key != _clip_state_key:
			_clip_state_key = key
			_refresh_fixtures()
	elif _clip_state_key != "":
		_clip_state_key = ""
		_refresh_fixtures()
	camera.reduce_motion = reduce_motion
	camera.screen_shake = screen_shake
	camera.step(delta, session, _aim, _special_zone)
	_apply_camera()
	_light()
	backdrop.frame(delta, hour(), exposure())
	sound.step(delta, session.mods.wind if session.mods else 0.0, exposure())


func _apply_camera() -> void:
	if world:
		world.transform = camera.world_transform()
		backdrop.transform = world.transform.affine_inverse()
		backdrop.hidden_to = _rock_covers()


## How far across the screen the rock hides everything behind it, from the
## left edge: 0 if the view shows past its left side, its foot or its top.
func _rock_covers() -> float:
	if paint.is_empty() or _on_boulder() or world.rotation != 0.0 or not wall_sprite.is_visible_in_tree():
		return 0.0
	var rect: Rect2 = paint.rect
	var a := world.transform * ClimberView.px(Vector2(rect.position.x, rect.end.y))
	var b := world.transform * ClimberView.px(Vector2(rect.position.x + float(paint.sky_from) / LookWallPaint.DENSITY, rect.position.y))
	# The camera rests with the rock's edge right on the screen's.
	if a.x > 0.0 or a.y > 0.0 or b.y < screen_size.y:
		return 0.0
	# Two pixels to spare for rounding.
	return clampf(floorf(b.x) - 2.0, 0.0, screen_size.x)


## Pictures painted, light set: for still shots.
func settle() -> void:
	backdrop.finish_painting()
	frame(0.0)


# ------------------------------------------------------------------ light

## What the hour, the weather and the headlamp do to the wall shader.
func _light() -> void:
	if paint.is_empty():
		return
	var h := hour()
	var pal := ClimbSky.palette(h)
	if absf(h - _ramp_hour) > 1.0 / 12.0:
		_ramp_hour = h
		var rock := _rock_key(session.wall)
		var colors := ClimbRock.colors(rock, pal)
		var tones := PackedVector3Array()
		for col: Color in colors.ramp:
			tones.append(Vector3(col.r, col.g, col.b))
		_material.set_shader_parameter("ramp", tones)
		_material.set_shader_parameter("ramp_count", tones.size())
		var day := PackedVector3Array()
		for col: Color in ClimbRock.colors(rock, ClimbSky.palette(12.0)).ramp:
			day.append(Vector3(col.r, col.g, col.b))
		_material.set_shader_parameter("ramp_day", day)
		_material.set_shader_parameter("chalk_color", colors.chalk)
		_material.set_shader_parameter("lichen_color", (colors.lichen_g as Color).lerp(colors.lichen_y, 0.35))
		_material.set_shader_parameter("streak_color", colors.streak)
		_material.set_shader_parameter("rust_color", (colors.lichen_o as Color).lerp(colors.streak, 0.25))
	var sun := sun_at(h)
	_material.set_shader_parameter("sun_travel", sun.travel)
	_material.set_shader_parameter("sun_strength", sun.strength)
	_material.set_shader_parameter("sun_color", sun.color)
	var dark := night_at(h)
	_material.set_shader_parameter("night", dark)
	_material.set_shader_parameter("night_floor", T.NIGHT_FLOOR)
	var head := lamp_at()
	var rect: Rect2 = paint.rect
	_material.set_shader_parameter("lamp_pos", LookWallPaint.to_px(head, rect))
	_material.set_shader_parameter("lamp_radius", T.LAMP_RADIUS * LookWallPaint.DENSITY)
	_material.set_shader_parameter("wet", session.mods.wet if session.mods else 0.0)
	_material.set_shader_parameter("time", _time)
	fixtures.night = dark
	fixtures.lamp = head
	# Things on the rock take the light too (the lamp keeps them visible).
	var tint: Color = pal.tint
	fixtures.modulate = Color(1, 1, 1).lerp(tint, 0.4).lerp(Color(0.45, 0.5, 0.7), dark * 0.6)


## The sun for [param h]: across the face from the left in the morning to
## the right by evening, highest at midday, gone at night; at least SUN_MIN
## while it's up so the holds' shadows always read.
static func sun_at(h: float) -> Dictionary:
	h = fposmod(h, 24.0)
	var a := clampf((h - 6.0) / 13.5, 0.0, 1.0)
	var up := sin(PI * a)
	var travel := Vector2(lerpf(0.85, -0.85, a), 0.5 + 0.5 * up).normalized()
	var strength := 0.0
	if h > 5.8 and h < 19.8:
		strength = lerpf(T.SUN_MIN, 0.8, up)
	var pal := ClimbSky.palette(h)
	return {"travel": travel, "strength": strength, "color": (pal.sun as Color).lerp(Color.WHITE, 0.4)}


## 0 by day .. 1 at night, easing through dusk and dawn.
static func night_at(h: float) -> float:
	h = fposmod(h, 24.0)
	if h >= 19.6:
		return clampf((h - 19.6) / 1.0, 0.0, 1.0)
	if h <= 6.0:
		return clampf((6.0 - h) / 0.8, 0.0, 1.0)
	return 0.0


## Where the headlamp shines: at the head, leaning toward the aimed hold.
func lamp_at() -> Vector2:
	if session == null or session.pose == null:
		return Vector2.ZERO
	var head := session.pose.hip + Vector2(0, ClimbV2.TORSO_M + 0.25)
	if _aim is Vector2:
		head += ((_aim as Vector2) - head).limit_length(1.0) * T.LAMP_LEAN
	return head


## Light on a spot of the wall, for views that want to match it (thread 9's
## climber): white in full sun, dim and blue at night, warm in the lamp.
func light_at(pos: Vector2) -> Color:
	var h := hour()
	var pal := ClimbSky.palette(h)
	var day := Color(1, 1, 1).lerp(pal.tint, 0.4)
	var dark := night_at(h)
	if dark <= 0.0:
		return day
	var r := pos.distance_to(lamp_at()) / T.LAMP_RADIUS
	var pool := clampf(1.0 - r * r, 0.0, 1.0)
	var night_col := day.lerp(Color(0.3, 0.34, 0.5), dark)
	return night_col.lerp(Color(1.0, 0.93, 0.8), pool * dark)


# ------------------------------------------------------------------ events

func _on_phase_changed(_from: StringName, to: StringName) -> void:
	camera.phase_changed(to)
	_refresh_fixtures()


func _on_aim_changed(hold_id: String) -> void:
	_aim_id = hold_id
	var h := session.wall.hold(hold_id) if session.wall and hold_id != "" else null
	_aim = h.pos if h else null
	_refresh_fixtures()


func _refresh_fixtures() -> void:
	fixtures.aim_id = _aim_id
	fixtures.queue_redraw()


func _autoload(name: String) -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("/root/" + name) if tree else null
