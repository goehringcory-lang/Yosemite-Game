class_name LookCamera
extends RefCounted
## The living camera (thread 10): where the view looks, how close, and the
## small kicks a catch or a move gives it, all worked out from the session
## and the bus. Plain maths, no nodes, so tests drive it with fake frames.
##
## Calm by design, since the wall waits for you. Each phase has one place to
## look, and the view gets there on a spring: it starts as gently as it
## stops, and a new target mid-glide never jerks it.
##
##   read     from you up the line to the anchor and back (or scan by hand)
##   climb    close, with more rock above you than below; leans toward the
##            aimed hold; [method look_toward] pulls back to plan ahead
##   fall     hangs back, chases the climber down, runs past the catch, then
##            settles on you and the piece that held
##   belay    close on the anchor, then back to show the pitch under you
##   result   the whole pitch (you, if you came down)
##
## [member reduce_motion] (Settings' Camera moves, off) keeps the view on the
## climber and nothing more: no pan, lean, pull-back, shake or settle, and
## slower glides. Looking around by hand still works.
##
## Units: [member focus] is in wall metres (y up); [member offset] in screen
## pixels; [member zoom] multiplies PX_PER_M.

const T := preload("res://scripts/climb/v2/look/look_tuning.gd")

## What the view is centred on, held inside the painted rock.
var focus := Vector2(3, 2)
var zoom := T.ZOOM_CLOSE
## Pixels added after the focus (shake and settle).
var offset := Vector2.ZERO
## Where across the screen the focus sits (0..1), eased between phases.
var frame_x := T.FRAME_X
var reduce_motion := false
var screen_shake := true
var screen_size := Vector2(960, 540)
## One window pixel in screen pixels (0.5 in a 1920 x 1080 window): the view
## glides in steps this big.
var pixel := 1.0
## Where a night on the wall is spent (wall metres), for the bivy phase.
var camp := Vector2.ZERO
## Pulled back to the wide stop there, with the sky past the arete in view
## (while you sleep).
var camp_wide := false

## The spring: where it is before the clamp, and how fast each part moves.
var _pos := Vector2(3, 2)
## The target, softened: a move or a phase sets a new one in a single frame,
## and the spring chases this instead, so it never lurches off.
var _soft := Vector2(3, 2)
var _vel := Vector2.ZERO
var _zoom_vel := 0.0
var _frame_vel := 0.0
var _lead := Vector2.ZERO
var _rest := Vector2(3, 2)
var _shake := 0.0
var _shake_age := 99.0
var _pending_shake := 0.0
var _settle_age := 99.0
var _phase: StringName = &""
var _age := 0.0
## Reading or looking by hand: how far the player has scanned, and the way
## they are holding (0 = not).
var _scan := 0.0
var _scan_dir := 0.0
var _scan_age := 0.0
var _read_manual := false
## Up (1) or down (-1) while the player looks along the pitch from the wall.
var _look_dir := 0.0
## Seconds of breathing out left after a rest, and the height of the last.
var _breath := 0.0
var _breath_y := -99.0
## The fall being played: seconds until the catch (then counting on past
## it), what caught it, how far.
var _catch_in := -1.0
var _caught_age := -1.0
var _drop := 0.0
var _held_at: Variant = null


## Deterministic delay (seconds) from fall_started until the rope catches,
## matching ClimberMotion's peel + freefall duration.
static func fall_catch_delay(drop_m: float) -> float:
	var free := clampf(sqrt(2.0 * maxf(drop_m, 0.2) / 9.8) / 0.85, 0.22, 0.95)
	return 0.12 + free


## A new pitch: jump to it (the look dissolves over the cut).
func snap_to(wall: V2Wall, hip: Vector2) -> void:
	_rest = hip + Vector2(0, T.CLIMB_LIFT)
	_lead = Vector2.ZERO
	_vel = Vector2.ZERO
	_zoom_vel = 0.0
	_frame_vel = 0.0
	_breath = 0.0
	_breath_y = -99.0
	_look_dir = 0.0
	_catch_in = -1.0
	_caught_age = -1.0
	_restart_read()
	if wall:
		frame_x = 0.5
		zoom = T.ZOOM_WIDE
		_pos = read_focus(wall, 0.0, screen_size.y)
		focus = clamp_focus(_pos, wall)
		_pos = focus
	else:
		_pos = _rest
		focus = _rest
	_soft = _pos


func phase_changed(to: StringName) -> void:
	if to == &"read":
		_restart_read()
	if to == &"fall":
		_lead = Vector2.ZERO
	if to != &"climb":
		_look_dir = 0.0
		_breath = 0.0
	_phase = to
	_age = 0.0


func _restart_read() -> void:
	_age = 0.0
	_scan = 0.0
	_scan_dir = 0.0
	_read_manual = false


## Scans the view along the pitch by hand (+1 up toward the anchor, -1 down,
## 0 when the key is let go): a step for a tap, a glide while held. Reading,
## it takes over from the pan; on the wall it only counts while looking.
func scan(dir: float) -> void:
	_scan_dir = signf(dir)
	_scan_age = 0.0
	if dir == 0.0:
		return
	if _phase == &"read" and not _read_manual:
		_read_manual = true
		_scan = _pos.y
	_scan += signf(dir) * T.SCAN_STEP


## True while the player is looking along the pitch from the wall.
func looking() -> bool:
	return _look_dir != 0.0


## Pulls back and looks up the pitch (+1) or down it (-1) from the wall; 0
## comes back to the climber. Only while climbing.
func look_toward(dir: float) -> void:
	if dir != 0.0 and _phase != &"climb":
		return
	if signf(dir) != _look_dir:
		_scan = 0.0
		_scan_dir = 0.0
	_look_dir = signf(dir)


## A shake-out on a good stance: the view breathes out for a moment to show
## where you are. [param hip_y] keeps it to once a stance.
func rested(hip_y: float) -> void:
	if reduce_motion or _phase != &"climb" or absf(hip_y - _breath_y) < T.REST_EVERY:
		return
	_breath = T.REST_TIME
	_breath_y = hip_y


## The player is climbing again: back in close.
func attend() -> void:
	_breath = 0.0


## A move went in: the view settles down a touch.
func move_committed() -> void:
	attend()
	if not reduce_motion:
		_settle_age = 0.0


## The rope caught a fall of [param drop_m] metres. Pass [param delay] > 0 to
## synchronize the catch with the freefall (0 catches immediately).
## [param held_at] is where the piece that held is, if one did.
func fall_caught(drop_m: float, delay := 0.0, held_at: Variant = null) -> void:
	_drop = maxf(drop_m, 0.0)
	_held_at = held_at
	_catch_in = maxf(delay, 0.0)
	_caught_age = -1.0
	_pending_shake = 0.0 if reduce_motion or not screen_shake else minf(T.SHAKE_MAX, T.SHAKE_BASE + T.SHAKE_PER_M * _drop)
	if delay <= 0.0:
		_catch()


func _catch() -> void:
	_catch_in = -1.0
	_caught_age = 0.0
	if _pending_shake > 0.0:
		_shake = _pending_shake
		_shake_age = 0.0
	if _phase == &"fall" and not reduce_motion:
		_vel.y -= minf(_drop * T.CATCH_PUSH, T.CATCH_PUSH_MAX)


## The lowest and highest the middle of the view goes on [param wall] at
## [param at_zoom].
static func _span(wall: V2Wall, view_h: float, at_zoom: float) -> Vector2:
	var half_h := view_h * 0.5 / (ClimbV2.PX_PER_M * at_zoom)
	var bottom := wall.start.y - T.MARGIN_BELOW + half_h
	return Vector2(bottom, maxf(bottom, wall.top.y + T.MARGIN_ABOVE - half_h))


## Where reading the pitch looks at [param age] seconds in: on you, up the
## line to the anchor, and back down.
static func read_focus(wall: V2Wall, age: float, view_h := 540.0) -> Vector2:
	var span := _span(wall, view_h, T.ZOOM_WIDE)
	var glide := clampf((span.y - span.x) / T.READ_SPEED, T.READ_MIN_TIME, T.READ_MAX_TIME)
	var t := age - T.READ_START_HOLD
	var up := smoothstep(0.0, glide, t) * (1.0 - smoothstep(0.0, glide, t - glide - T.READ_TOP_HOLD))
	return Vector2(wall.size.x * 0.5, lerpf(span.x, span.y, up))


## One frame. [param aim] is the aimed hold's spot (or null), [param zone]
## the rect a special frames (or an empty Rect2), [param body] where the
## climber's hips are drawn (a fall is followed as it plays; null = the pose).
func step(delta: float, session: ClimbSession, aim: Variant = null, zone := Rect2(), body: Variant = null) -> void:
	var wall := session.wall
	var hip := session.pose.hip
	var drawn: Vector2 = body if body is Vector2 else hip
	var target := _rest
	var rate := T.RATE_CLIMB
	var want_zoom := T.ZOOM_CLOSE
	var zoom_rate := T.RATE_ZOOM
	var want_frame := T.FRAME_X
	_age += delta
	_breath = maxf(0.0, _breath - delta)
	_step_scan(delta)
	# The dead zone: the frame only moves once the hips leave it, and then
	# all the way, so a move up always wins back the view above.
	var d := hip + Vector2(0, T.CLIMB_LIFT) - _rest
	if absf(d.x) > T.DEAD_ZONE.x or absf(d.y) > T.DEAD_ZONE.y:
		_rest = hip + Vector2(0, T.CLIMB_LIFT)
	var lead := Vector2.ZERO
	if aim is Vector2 and not reduce_motion:
		lead = (((aim as Vector2) - hip) * T.LEAD_SHARE).limit_length(T.LEAD_MAX)
	_lead = _lead.lerp(lead, 1.0 - exp(-T.RATE_LEAD * delta))
	match _phase:
		&"read":
			want_zoom = T.ZOOM_WIDE
			want_frame = 0.5
			rate = T.RATE_READ
			if wall:
				var span := _span(wall, screen_size.y, T.ZOOM_WIDE)
				_scan = clampf(_scan, span.x, span.y)
				target = read_focus(wall, 0.0 if reduce_motion else _age, screen_size.y)
				if _read_manual:
					target.y = _scan
		&"clip", &"place":
			target = _rest + _lead * 0.5
			rate = T.RATE_WORK
		&"fall":
			_rest = hip + Vector2(0, T.CLIMB_LIFT)
			target = _fall_target(hip, drawn)
			rate = _fall_rate()
		&"belay":
			var anchor := wall.top if wall else hip
			target = (hip + Vector2(0, T.CLIMB_LIFT)).lerp(anchor, 0.3)
			rate = T.RATE_BELAY
			if _age > T.BELAY_HOLD and not reduce_motion:
				target = hip - Vector2(0, T.BELAY_DROP)
				want_zoom = T.ZOOM_WIDE
				zoom_rate = T.RATE_ZOOM_SLOW
				want_frame = 0.5
		&"special":
			target = zone.get_center() if zone.has_area() else _rest + _lead
			want_zoom = _special_zoom(session, zone)
			if want_zoom < T.ZOOM_CLOSE - 0.01:
				var wide_t := clampf((T.ZOOM_CLOSE - want_zoom) / maxf(T.ZOOM_CLOSE - T.ZOOM_WIDE, 0.01), 0.0, 1.0)
				want_frame = lerpf(T.FRAME_X, 0.5, wide_t)
			rate = T.RATE_WORK
		&"bivy":
			_target = camp
			_zoom_target = T.ZOOM_WIDE if camp_wide else T.ZOOM_CLOSE
			want_frame = 0.34
			rate = T.RATE_BELAY
		&"result":
			var sent := session.result == null or session.result.success
			target = Vector2(wall.size.x * 0.5, wall.top.y - 3.0) if wall and sent else hip
			want_zoom = T.ZOOM_WIDE
			zoom_rate = T.RATE_ZOOM_SLOW
			want_frame = 0.5
			rate = T.RATE_RESULT
		_:
			target = _rest + _lead
			if looking():
				_scan = _hold_scan(_scan, hip, wall)
				target = hip + Vector2(0, _look_dir * T.LOOK_AHEAD + _scan)
				want_zoom = T.ZOOM_WIDE
				want_frame = 0.5
				rate = T.RATE_LOOK
			elif _breath > 0.0:
				target = hip - Vector2(0, 1.0)
				want_zoom = T.ZOOM_WIDE
				want_frame = 0.5
				rate = T.RATE_BELAY
				zoom_rate = T.RATE_ZOOM_SLOW
	if reduce_motion and _phase != &"fall":
		rate *= T.CALM_RATE
		zoom_rate *= T.CALM_RATE
	# Zoom on a log scale, so out and in feel alike; it rests on the stops.
	var z := _spring(log(zoom), log(want_zoom), _zoom_vel, zoom_rate, delta)
	zoom = exp(z.x)
	_zoom_vel = z.y
	if absf(zoom - want_zoom) < 0.002 and absf(_zoom_vel) < 0.02:
		zoom = want_zoom
		_zoom_vel = 0.0
	var f := _spring(frame_x, want_frame, _frame_vel, zoom_rate, delta)
	frame_x = f.x
	_frame_vel = f.y
	if wall:
		target = clamp_focus(target, wall, want_zoom, want_frame)
	_soft = target if _phase == &"fall" else _soft.lerp(target, 1.0 - exp(-rate * T.SOFTEN * delta))
	target = _soft
	var x := _spring(_pos.x, target.x, _vel.x, rate, delta)
	var y := _spring(_pos.y, target.y, _vel.y, rate, delta)
	_pos = Vector2(x.x, y.x)
	_vel = Vector2(x.y, y.y)
	if _phase == &"fall":
		_keep_in_view(drawn, delta)
	focus = clamp_focus(_pos, wall) if wall else _pos
	_step_kicks(delta)


## Holding a scan key glides on after the first step.
func _step_scan(delta: float) -> void:
	if _scan_dir == 0.0:
		return
	_scan_age += delta
	if _scan_age > T.SCAN_AFTER:
		_scan += _scan_dir * T.SCAN_SPEED * delta


## Looking from the wall, the scan stops where the pitch does (no dead
## travel to undo at either end).
func _hold_scan(value: float, hip: Vector2, wall: V2Wall) -> float:
	if wall == null:
		return value
	var span := _span(wall, screen_size.y, T.ZOOM_WIDE)
	var from := hip.y + _look_dir * T.LOOK_AHEAD
	return clampf(value, minf(span.x - from, 0.0), maxf(span.y - from, 0.0))


## In the air, just below the climber; once the rope has held, you and the
## piece that held you.
func _fall_target(hip: Vector2, drawn: Vector2) -> Vector2:
	if _caught_age < T.FALL_SETTLE:
		return drawn - Vector2(0, T.FALL_BIAS)
	var target := hip + Vector2(0, T.CLIMB_LIFT * 0.5)
	if _held_at is Vector2:
		var up := clampf(((_held_at as Vector2).y - hip.y) * 0.5, 0.0, T.FALL_KEEP - 0.6)
		target.y = maxf(target.y, hip.y + up)
	return target


func _fall_rate() -> float:
	if reduce_motion:
		return T.RATE_FALL * T.CALM_RATE
	if _caught_age >= T.FALL_SETTLE:
		return T.RATE_FALL_SETTLE
	return lerpf(T.RATE_FALL_START, T.RATE_FALL, clampf(_age / T.FALL_HANG, 0.0, 1.0))


## However far behind the view hangs, the climber never leaves it.
func _keep_in_view(drawn: Vector2, delta: float) -> void:
	var held := clampf(_pos.y, drawn.y - T.FALL_KEEP, drawn.y + T.FALL_KEEP)
	if held != _pos.y:
		if delta > 0.0:
			_vel.y += (held - _pos.y) / delta * 0.5
		_pos.y = held


func _step_kicks(delta: float) -> void:
	offset = Vector2.ZERO
	if _catch_in >= 0.0:
		_catch_in -= delta
		if _catch_in <= 0.0:
			_catch()
	elif _caught_age >= 0.0:
		_caught_age += delta
	_shake_age += delta
	if _shake_age < T.SHAKE_TIME * 3.0:
		var fade := exp(-_shake_age / T.SHAKE_TIME * 2.0)
		offset.y += sin(_shake_age * 55.0) * _shake * fade
	_settle_age += delta
	if _settle_age < T.SETTLE_TIME:
		offset.y += sin(_settle_age / T.SETTLE_TIME * PI) * T.SETTLE_PX


func _special_zoom(session: ClimbSession, zone: Rect2) -> float:
	var sp: Variant = session.notes.get(&"cruxes", {}).get("special", {}) if session else {}
	var kind := str((sp as Dictionary).get("kind", "")) if sp is Dictionary else ""
	if kind in ["swing", "haul"] and zone.has_area():
		var fit_x := screen_size.x / maxf((zone.size.x + 2.4) * ClimbV2.PX_PER_M, 1.0)
		var fit_y := screen_size.y / maxf((zone.size.y + 2.4) * ClimbV2.PX_PER_M, 1.0)
		return clampf(minf(fit_x, fit_y), T.ZOOM_WIDE, T.ZOOM_CLOSE)
	return T.ZOOM_CLOSE


## Keeps the view on painted rock: no sky past the rock on the left, at most
## a slice under the start and over the top, and the valley on the right.
## [param at_zoom] and [param at_frame] ask about a view it is on its way to
## (the view now by default).
func clamp_focus(f: Vector2, wall: V2Wall, at_zoom := zoom, at_frame := frame_x) -> Vector2:
	var ppm := ClimbV2.PX_PER_M * at_zoom
	var left_m := screen_size.x * at_frame / ppm
	var half_h := screen_size.y * 0.5 / ppm
	var lo_x := -T.MARGIN_LEFT + left_m
	var hi_x := maxf(lo_x, wall.size.x + T.MARGIN_RIGHT)
	f.x = clampf(f.x, lo_x, hi_x)
	var lo_y := wall.start.y - T.MARGIN_BELOW + half_h
	var hi_y := wall.size.y + T.MARGIN_ABOVE - half_h
	f.y = lo_y if hi_y < lo_y else clampf(f.y, lo_y, hi_y)
	return f


## The world node's transform for this view: scale and position, rounded to
## whole window pixels so the pixel art doesn't shimmer.
func world_transform() -> Transform2D:
	var at := Vector2(screen_size.x * frame_x, screen_size.y * 0.5)
	var pos := at - ClimberView.px(focus) * zoom + offset
	return Transform2D(0.0, Vector2(zoom, zoom), 0.0, pos.snappedf(pixel))


## The wall spot under screen point [param p].
func to_wall(p: Vector2) -> Vector2:
	var t := world_transform()
	var local := t.affine_inverse() * p
	return Vector2(local.x, -local.y) / ClimbV2.PX_PER_M


## A critically damped spring from [param at] toward [param to], moving at
## [param speed]: [where it is, how fast it moves] after [param delta]. Exact
## for any frame time.
static func _spring(at: float, to: float, speed: float, rate: float, delta: float) -> Vector2:
	var away := at - to
	var pull := (speed + rate * away) * delta
	var fade := exp(-rate * delta)
	return Vector2(to + (away + pull) * fade, (speed - rate * pull) * fade)
