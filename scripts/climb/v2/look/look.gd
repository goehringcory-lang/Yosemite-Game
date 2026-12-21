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
##   LookAir        rain, snow and what the wind carries, in front of it all
##   LookBivy       a night on the wall, dusk to dawn, between two pitches
##   LookLight      the sun's and the sky's colours, and where shade falls
##   LookWeather    what the day's weather is doing at this hour
##   LookAhead      paints the next pitch while you climb this one
##   LookCamera     where the world node looks (phase by phase, see there)
##   LookSound      what plays on each event, breathing with the pump
##
## The hour is the game clock when the climb began plus the climb's minutes
## (or [member hour_override] for shots). Sound's "climb" ambience finds this
## node in the "climb_screen" group and asks it for [method exposure].

const T := preload("res://scripts/climb/v2/look/look_tuning.gd")
const Light := preload("res://scripts/climb/v2/look/look_light.gd")
const Air := preload("res://scripts/climb/v2/look/look_weather.gd")
## The outdoors' lightning, so a stroke looks the same on the wall as off it.
const Outdoors := preload("res://scripts/world/atmosphere.gd")
const WALL_SHADER := preload("res://scripts/climb/v2/look/look_wall.gdshader")
const FIXTURES_SHADER := preload("res://scripts/climb/v2/look/look_fixtures.gdshader")

## For still shots and tests: conditions to use in place of the day's (null =
## the day's own).
static var force_conditions: Variant = null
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
var _fixtures_material := ShaderMaterial.new()
var air := LookAir.new()
var bivy := LookBivy.new()
var paint := {}
var ahead := LookAhead.new()

var _start_minutes := 8 * 60
var _aim: Variant = null
var _aim_id := ""
var _special_zone := Rect2()
var _clip_state_key := ""
var _material := ShaderMaterial.new()
var _time := 0.0
const MOOD_EVERY := 0.25
var _mood_wait := 0.0
var _mood_fear := 0.0
## The day's weather over this wall (WallWeather) and what it's doing at this
## hour (LookWeather).
var conditions := {}
var weather := LookWeather.CLEAR.duplicate()
## The route's hours of sun, and how many clouds a fair day has.
var _sun_span: Array = [10, 16]
var _fair := 0.3
## The hour the light shows: it glides after the clock, which jumps by a move's
## or a rest's minutes at a time.
var _shown_hour := -99.0
## The rock's wetness as it shows: it spreads and dries rather than switching.
var _shown_wet := -1.0
var _cloud_at := Vector2.ZERO
var _lamp := Vector2.ZERO
var _light_now := {}
var _lit_line := -1.0
## Lightning: seconds to the next stroke, into this one (-1 none), and until
## its thunder arrives (-1 none).
var _strike_wait := 5.0
var _strike_t := -1.0
var _thunder_wait := -1.0
## The clock's hour as of the last frame off the bivy (sleeping moves the
## clock to the morning at once; the night shown starts here).
var _day_hour := 8.0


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
	_sun_span = ClimbProfiles.get_profile(session.route_id).get("sun", [10, 16]) if session.route_id != "" else [8, 17]
	if force_conditions is Dictionary:
		conditions = force_conditions
	elif clock and session.route_id != "":
		conditions = WallWeather.today(session.route_id)
		_fair = fposmod(hash([clock.year, clock.season, clock.day, "fair"]) / 1000.0, 1.0)
	weather = Air.at(hour(), conditions, _fair)
	backdrop.weather = weather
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
	_fixtures_material.shader = FIXTURES_SHADER
	fixtures.material = _fixtures_material
	add_child(fixtures)
	bivy.name = "Bivy"
	bivy.visible = false
	add_child(bivy)
	air.name = "Air"
	air.screen_size = screen_size
	air.still = reduce_motion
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
		var held := session.piece(f.caught_by) if f.caught_by != "" else null
		camera.fall_caught(f.drop_m, LookCamera.fall_catch_delay(f.drop_m), held.pos if held else null)
		_refresh_fixtures())
	bus.hip_changed.connect(func(_hip: Vector2) -> void: camera.attend())
	bus.rested.connect(func(kind: StringName) -> void:
		if kind in [&"stance", &"ledge"] and session.pose:
			camera.rested(session.pose.hip.y))
	for event: StringName in [&"clipped", &"unclipped", &"rope_pulled", &"piece_placed", &"piece_popped", &"piece_cleaned", &"piece_tugged", &"piece_taken", &"hand_swapped"]:
		bus.connect(event, func(_a: Variant = null, _b: Variant = null) -> void: _refresh_fixtures())
	bus.special_started.connect(func(_kind: StringName) -> void:
		_special_zone = _resolve_special_zone())


## Scans along the pitch by hand (+1 up toward the anchor, -1 down, 0 when
## the key is let go) while reading it or looking from the wall.
func scan(dir: float) -> void:
	camera.scan(dir)


## Pulls back to look up the pitch (+1) or down it (-1) from the wall; 0
## comes back to the climber.
func look_toward(dir: float) -> void:
	camera.look_toward(dir)


## True while the player is looking along the pitch from the wall.
func looking() -> bool:
	return camera.looking()


## How hard it's raining on the wall now (Sound's climb ambience asks).
func rain() -> float:
	return float(weather.rain)


func _notification(what: int) -> void:
	# Never mounted in front of the climber (a look with no frames): ours to free.
	if what == NOTIFICATION_PREDELETE and is_instance_valid(air) and air.get_parent() == null:
		air.free()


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
	if bivy.on:
		return bivy.hour
	if hour_override >= 0.0:
		return hour_override
	return (_start_minutes + (session.minutes if session else 0)) / 60.0


## How exposed you are, 0 (at the foot) to 1 (EXPOSED_M up): the beds turn
## to wind, the valley sinks away.
func exposure() -> float:
	return _exposure_at(session.pose.hip.y if session and session.pose else 0.0)


## The same for [param y] metres up this pitch.
func _exposure_at(y: float) -> float:
	if session == null or session.route == null:
		return 0.0
	var route_m := float(session.route.total_height_ft()) * 0.3048
	var pitches := maxi(1, session.sys.wall.pitch_count(session.route) if session.sys.wall else 1)
	var below := route_m * float(session.pitch) / pitches
	return clampf((below + maxf(y, 0.0)) / minf(T.EXPOSED_M, maxf(route_m, 30.0)), 0.0, 1.0)


## How the climb is going, for the music (Sound.climb_mood): how high and how
## scared you are, and how near the end: over the last pitch's upper half, at
## a belay, and at the top. Each 0 to 1.
func climb_mood() -> Dictionary:
	if session == null or session.wall == null or session.pose == null:
		return {}
	if _mood_wait <= 0.0:
		# Fear walks the rope and the wall: a few times a second is plenty.
		_mood_wait = MOOD_EVERY
		_mood_fear = float(session.sys.effort.call("fear")) if session.phase in [&"climb", &"clip", &"place"] and session.sys.effort.has_method("fear") else 0.0
	var finale := 0.0
	match session.phase:
		&"belay":
			finale = 0.8
		&"result":
			finale = 1.0 if session.result.success else 0.0
		_:
			if session.pitch + 1 >= session.sys.wall.pitch_count(session.route):
				finale = smoothstep(0.4, 0.8, session.pose.hip.y / maxf(session.wall.top.y, 1.0))
	return {"exposure": exposure(), "fear": _mood_fear, "finale": finale}


## A new pitch: paint it, jump the camera to it, light it.
func show_wall(wall: V2Wall) -> void:
	# The cut to a new pitch: the old view fades over it.
	LookDissolve.over(world, T.DISSOLVE_TIME)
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
	_rock_colors(wall)
	_shown_hour = -99.0
	_shown_wet = -1.0
	_lamp = lamp_at()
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
	_mood_wait -= delta
	if bivy.on:
		bivy.frame(delta)
		camera.camp_wide = bivy.asleep()
	else:
		_day_hour = hour()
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
	if is_inside_tree():
		camera.pixel = 1.0 / maxf(get_viewport().get_final_transform().get_scale().x, 1.0)
	camera.step(delta, session, _aim, _special_zone, _drawn_hip())
	_apply_camera()
	_step_light(delta)
	_light()
	backdrop.weather = weather
	backdrop.wind = session.mods.wind if session.mods else 0.0
	var flash := _lightning(delta)
	_material.set_shader_parameter("flash", flash)
	# The valley sinks as the view climbs, so a pan or a fall has depth too.
	backdrop.frame(delta, shown_hour(), _exposure_at(camera.focus.y), flash)
	_step_air(delta, flash)
	sound.step(delta, session.mods.wind if session.mods else 0.0, exposure())


## Where the climber's hips are drawn right now (mid-fall, not where the fall
## ends), or null when the climber beside us can't say.
func _drawn_hip() -> Variant:
	var climber := world.get_node_or_null("Climber") as ClimberArt
	return climber.motion.hip if climber and climber.motion.target else null


func _apply_camera() -> void:
	if world:
		world.transform = camera.world_transform()
		backdrop.transform = world.transform.affine_inverse()
		if air.get_parent():
			air.transform = backdrop.transform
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


## The light and the view behind brought up to this hour at once, the camera
## left where it is: for still shots.
func settle_light(flash := 0.0) -> void:
	_step_light(0.0)
	_light()
	backdrop.weather = weather
	backdrop.bolt = 3
	_material.set_shader_parameter("flash", flash)
	backdrop.frame(0.0, shown_hour(), exposure(), flash)
	backdrop.wind = session.mods.wind if session.mods else 0.0
	_step_air(3.3, flash)
	backdrop.finish_painting()
	backdrop.queue_redraw()


# ---------------------------------------------------------------- weather

## Rain, snow and wind in front of the wall. Mounted beside the look on its
## first frame, so it comes after the climber and draws over them.
func _step_air(delta: float, flash := 0.0) -> void:
	if air.get_parent() == null:
		world.add_child(air)
		air.transform = world.transform.affine_inverse()
	air.weather = weather
	air.wind = session.mods.wind if session.mods else 0.0
	air.still = reduce_motion
	air.view = world.transform.origin
	air.light = light_at(session.pose.hip + Vector2(3, 3)).lerp(Color.WHITE, clampf(flash, 0.0, 1.0))
	air.night = night_at(shown_hour())
	var zoom := world.transform.get_scale().x
	air.lamp = world.transform * ClimberView.px(_lamp)
	air.lamp_radius = lamp_reach() * ClimbV2.PX_PER_M * zoom
	if float(weather.rain) > 0.0 and session.wall:
		air.landing.clear()
		for h in session.wall.holds_within(to_wall(screen_size * 0.5), 8.0 / maxf(zoom, 0.1)):
			air.landing.append(world.transform * ClimberView.px(h.pos))
	air.frame(delta)
	fixtures.sway(air.gust() if air.wind > 0.05 and not reduce_motion else 0.0)


## Steps the lightning; how brightly a stroke lights the wall now (0 none). The
## same soft double flicker, spacing and Reduce flashes setting as outdoors
## (Atmosphere), its thunder a second or two behind.
func _lightning(delta: float) -> float:
	if _thunder_wait >= 0.0:
		_thunder_wait -= delta
		if _thunder_wait < 0.0 and not sound.mute:
			var player := _autoload("Sound")
			if player:
				player.play_call("thunder")
			Rumble.play("thunder")
	if _strike_t >= 0.0:
		_strike_t += delta
		if _strike_t < Outdoors.STRIKE_SECONDS:
			return Outdoors.strike_light(_strike_t) * 0.8 * Settings.flash_scale()
		_strike_t = -1.0
	if not weather.electric:
		_strike_wait = maxf(_strike_wait, 2.0)
		return 0.0
	_strike_wait -= delta
	if _strike_wait <= 0.0:
		_strike_wait = randf_range(Outdoors.STRIKE_GAP.x, Outdoors.STRIKE_GAP.y)
		_strike_t = 0.0
		_thunder_wait = randf_range(0.7, 2.6)
		backdrop.bolt = randi() % 100000
	return 0.0


# ------------------------------------------------------------------ light

## The rock's own midday colours, for the shader to light.
func _rock_colors(wall: V2Wall) -> void:
	var colors := ClimbRock.colors(_rock_key(wall), ClimbSky.palette(12.0))
	var tones := PackedVector3Array()
	for col: Color in colors.ramp:
		tones.append(Vector3(col.r, col.g, col.b))
	_material.set_shader_parameter("ramp", tones)
	_material.set_shader_parameter("ramp_count", tones.size())
	_material.set_shader_parameter("chalk_color", colors.chalk)
	_material.set_shader_parameter("lichen_color", (colors.lichen_g as Color).lerp(colors.lichen_y, 0.35))
	_material.set_shader_parameter("streak_color", colors.streak)
	_material.set_shader_parameter("rust_color", (colors.lichen_o as Color).lerp(colors.streak, 0.25))


## The hour the light is showing: [method hour], eased.
func shown_hour() -> float:
	return hour() if _shown_hour < -90.0 else _shown_hour


## Lets the light, the wet and the lamp catch up with the climb.
func _step_light(delta: float) -> void:
	var h := hour()
	if bivy.on or _shown_hour < -90.0 or absf(h - _shown_hour) > T.LIGHT_JUMP or delta <= 0.0:
		_shown_hour = h
	else:
		_shown_hour = lerpf(_shown_hour, h, 1.0 - exp(-T.RATE_LIGHT * delta))
	weather = Air.at(_shown_hour, conditions, _fair)
	var wet := session.mods.wet if session.mods else 0.0
	_shown_wet = wet if _shown_wet < 0.0 or delta <= 0.0 else move_toward(_shown_wet, wet, delta * T.RATE_WET)
	if bivy.on:
		_lamp = bivy.lantern_at()
	else:
		_lamp = _lamp.lerp(lamp_at(), 1.0 - exp(-T.RATE_LAMP * delta)) if delta > 0.0 and _lamp.distance_to(lamp_at()) < 6.0 else lamp_at()
	if not reduce_motion:
		var wind := session.mods.wind if session.mods else 0.0
		_cloud_at += Vector2(-1.0, -0.12) * delta * (0.002 + 0.006 * wind)


## What the hour, the weather and the headlamp do to the wall shader.
func _light() -> void:
	if paint.is_empty():
		return
	var h := shown_hour()
	var sun := sun_at(h)
	var cover := float(weather.cover)
	_light_now = Light.at(h, cover)
	_lit_line = Light.line(h, _sun_span)
	var dark := night_at(h)
	var burning := bivy.lantern() if bivy.on else 1.0
	var rect: Rect2 = paint.rect
	var sun_col: Color = _light_now.sun
	var shade: Color = _light_now.shade
	_material.set_shader_parameter("sun_travel", sun.travel)
	_material.set_shader_parameter("sun_strength", sun.strength)
	_material.set_shader_parameter("sun_light", Vector3(sun_col.r, sun_col.g, sun_col.b))
	_material.set_shader_parameter("shade_light", Vector3(shade.r, shade.g, shade.b))
	_material.set_shader_parameter("direct", _light_now.direct)
	_material.set_shader_parameter("low_sun", _light_now.low)
	_material.set_shader_parameter("line_row", _line_row(rect))
	_material.set_shader_parameter("clouds", _cloud_shade())
	_material.set_shader_parameter("cloud_at", _cloud_at)
	_material.set_shader_parameter("night", dark)
	_material.set_shader_parameter("lamp_pos", LookWallPaint.to_px(_lamp, rect))
	_material.set_shader_parameter("lamp_radius", lamp_reach() * LookWallPaint.DENSITY)
	_material.set_shader_parameter("lamp_on", burning)
	_material.set_shader_parameter("wet", _shown_wet if _shown_wet >= 0.0 else 0.0)
	_material.set_shader_parameter("running", float(weather.rain))
	_material.set_shader_parameter("snow", float(weather.snow))
	_material.set_shader_parameter("time", _time)
	fixtures.night = dark
	fixtures.lamp = _lamp
	# Things on the rock and the ground take the light too, the lamp's only
	# where it reaches.
	var light := _day_light(session.pose.hip.y).lerp(Color.WHITE, 0.15)
	_fixtures_material.set_shader_parameter("light", Vector3(light.r, light.g, light.b))
	_fixtures_material.set_shader_parameter("lamp_pos", ClimberView.px(_lamp))
	_fixtures_material.set_shader_parameter("lamp_radius", lamp_reach() * ClimbV2.PX_PER_M)
	_fixtures_material.set_shader_parameter("lamp_on", dark * burning)
	if bivy.on:
		bivy.modulate = light_at(bivy.at + Vector2(0, 0.5))


## The climb's place on its whole route: the share of the height at the foot
## of this pitch and how much of it one metre is.
func _route_share(y: float) -> float:
	var pitches := maxi(1, session.sys.wall.pitch_count(session.route) if session.sys and session.sys.wall and session.route else 1)
	var tall := maxf(session.wall.size.y, 1.0) if session.wall else 1.0
	return (session.pitch + clampf(y / tall, 0.0, 1.0)) / pitches


## The row of the wall's picture the light line crosses at (far below the
## picture when all of it is lit, far above when none is).
func _line_row(rect: Rect2) -> float:
	if _lit_line <= 0.0:
		return 1e6
	if _lit_line >= 1.0:
		return -1e6
	var pitches := maxi(1, session.sys.wall.pitch_count(session.route) if session.sys and session.sys.wall and session.route else 1)
	var tall := maxf(session.wall.size.y, 1.0)
	return LookWallPaint.to_px(Vector2(0, (_lit_line * pitches - session.pitch) * tall), rect).y


## How dark the fair-weather clouds' shadows are on the face: none in a clear
## sky, none under a lid of cloud.
func _cloud_shade() -> float:
	var cover := float(weather.cover)
	return smoothstep(0.12, 0.3, cover) * (1.0 - smoothstep(0.6, 0.85, cover)) * 0.7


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
	return {"travel": travel, "strength": strength}


## The sun as it falls on the climber now: [method sun_at], with no strength in
## the wall's shade or under cloud (their shadow goes soft then).
func sun_now() -> Dictionary:
	var sun := sun_at(shown_hour())
	if not _light_now.is_empty() and session.pose:
		sun.strength = float(sun.strength) * float(_light_now.direct) * Light.lit(_route_share(session.pose.hip.y), _lit_line)
		if sun.strength < 0.05:
			sun.strength = 0.0
	return sun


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


## How far the light in use reaches (m): the headlamp, or the bivy's lantern.
func lamp_reach() -> float:
	return T.LANTERN_RADIUS if bivy.on else T.LAMP_RADIUS


## Light on a spot of the wall, for views that want to match it (thread 9's
## climber): white in full sun, dim and blue at night, warm in the lamp.
func light_at(pos: Vector2) -> Color:
	var h := shown_hour()
	var day := _day_light(pos.y)
	var dark := night_at(h)
	if dark <= 0.0:
		return day
	var pool := clampf(1.0 - pos.distance_to(_lamp) / lamp_reach(), 0.0, 1.0)
	if bivy.on:
		pool *= bivy.lantern()
	return day.lerp(Color(1.0, 0.93, 0.8), smoothstep(0.0, 0.5, pool) * dark)


## The sun's and the sky's own light [param y] metres up this pitch, without
## the lamp.
func _day_light(y: float) -> Color:
	var now: Dictionary = Light.at(shown_hour(), float(weather.cover)) if _light_now.is_empty() else _light_now
	var in_sun: float = float(now.direct) * Light.lit(_route_share(y), _lit_line)
	# Someone standing out from the rock keeps a little more light than it does.
	return (now.shade as Color).lerp(now.sun, in_sun).lerp(Color.WHITE, 0.12)


# ------------------------------------------------------------------ events

func _on_phase_changed(_from: StringName, to: StringName) -> void:
	_bivouac(to == &"bivy")
	camera.phase_changed(to)
	_refresh_fixtures()


## Beds down for the night at this belay, or packs it all up. The climber on
## the rock steps out of sight meanwhile: they're the one in the bag.
func _bivouac(down: bool) -> void:
	if down == bivy.on or session.wall == null:
		return
	if down and session.result.reason == &"no_meal":
		return
	var climber := world.get_node_or_null("Climber") as CanvasItem if world else null
	if climber:
		climber.visible = not down
	if not down:
		bivy.stop()
		return
	var w := session.wall
	var hanging := str(w.info.get("bivy", "ledge")) != "ledge"
	var bed := w.top + Vector2(0, -T.PORTALEDGE_BELOW)
	if not hanging:
		# On the ledge you've just reached, if the wall has one there.
		hanging = true
		for z in w.zones:
			var y := LookWallPaint.ledge_y(z)
			if z.kind in [&"ledge", &"bivy"] and absf(y - w.top.y) < 3.0:
				hanging = false
				bed = Vector2(clampf(w.top.x, z.rect.position.x + 1.2, maxf(z.rect.end.x - 1.2, z.rect.position.x + 1.2)), y)
	bivy.fly = float(weather.rain) > 0.05 or float(weather.snow) > 0.05
	bivy.start(fposmod(_day_hour, 24.0), bed, w.top, hanging)
	camera.camp = bed + Vector2(0, 1.0)


func _on_aim_changed(hold_id: String) -> void:
	_aim_id = hold_id
	if hold_id != "":
		camera.attend()
	var h := session.wall.hold(hold_id) if session.wall and hold_id != "" else null
	_aim = h.pos if h else null
	_refresh_fixtures()


func _refresh_fixtures() -> void:
	fixtures.aim_id = _aim_id
	fixtures.queue_redraw()


func _autoload(name: String) -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("/root/" + name) if tree else null
