extends Node
## Measures how well the climbing screen (v2) aims at the hold you mean, by
## sending real input events to it at every stance a bot climbs through:
##   - flick: the left stick pushed one of 16 ways and let go. Counts the
##     flicks that end on a hold well off the way you pushed when another hold
##     lay that way, and the ones that move the aim twice;
##   - pick: can one flick aim at each hold in reach?
##   - keys: can the arrows get to each hold in reach, and in how many presses?
##   - chord: Up+Right (and the other corners) pressed together;
##   - drift: a worn stick resting at 0.25 must not aim at anything.
## Prints one line per route and a total. Changes nothing in the climb.
##   PROBE_ROUTES (nutcracker,snake_dike,the_nose)  PROBE_STANCES (25)
## Run: godot --headless --path . res://tools/climb/aim_probe.tscn

const KEYS := {&"move_up": Vector2(0, 1), &"move_down": Vector2(0, -1), &"move_left": Vector2(-1, 0), &"move_right": Vector2(1, 0)}
## A flick is wrong when the hold it picks is this much further off the push
## than the best hold there was.
const WRONG_DEG := 25.0

var screen: ClimbScreenV2
var _aims := 0
var _total := {}


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	for id in _env("PROBE_ROUTES", "nutcracker,snake_dike,the_nose").split(","):
		_add(await _route(id), id)
	_line("ALL", _total)
	print("an arrow press is worked out in %.2f ms, worst %.2f" % [float(_total.ms) / float(_total.timed), float(_total.worst)])
	get_tree().quit()


func _route(id: String) -> Dictionary:
	ClimbSystems.pins.clear()
	var route := load("res://data/routes/%s.tres" % id) as RouteData
	ClimbV2LeaderBot.kit_up(route)
	screen = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(route, 7, ClimbV2LeaderBot.day_for(route))
	add_child(screen)
	screen.set_process(false)
	await get_tree().process_frame
	screen.session.bus.aim_changed.connect(func(h: String) -> void: _aims += 1 if h != "" else 0)
	var bot := ClimbV2LeaderBot.new(screen.director)
	var got := {}
	var seen := {}
	var want := int(_env("PROBE_STANCES", "25"))
	for i in 4000:
		if screen.director.done or seen.size() >= want:
			break
		var phase := screen.director.current as BodyAimPhase
		var key := str(screen.session.pose.to_dict())
		if phase and not seen.has(key) and not phase.aim_set.is_empty():
			seen[key] = true
			_probe(phase, got)
			phase._memory.clear()
			phase._new_turn()
		bot.step()
	screen.queue_free()
	await get_tree().process_frame
	return got


func _bump(got: Dictionary, key: String, by := 1.0) -> void:
	got[key] = float(got.get(key, 0.0)) + by


func _probe(phase: BodyAimPhase, got: Dictionary) -> void:
	var s := screen.session
	var body: ClimbBody = s.sys.body
	var hand := s.pose.next_hand
	var origins := [(s.pose.limb(hand) as V2Limb).pos, ClimbBody.shoulder(body.base_hip(), hand)]
	var ids := phase.aim_set.duplicate()
	_bump(got, "stances")
	for i in 16:
		var dir := Vector2.from_angle(TAU * i / 16.0)
		_clear(phase)
		_flick(dir)
		var best := INF
		for hid: String in ids:
			best = minf(best, _off(hid, dir, origins))
		if best > deg_to_rad(20.0):
			continue
		_bump(got, "flicks")
		if _aims > 1:
			_bump(got, "double")
		if phase.aimed == "" or _off(phase.aimed, dir, origins) > best + deg_to_rad(WRONG_DEG):
			_bump(got, "wrong")
	for hid: String in ids:
		_bump(got, "holds")
		var hit := false
		for from: Vector2 in origins:
			for mag: float in [1.0, 0.8, 0.6]:
				if hit:
					break
				_clear(phase)
				_flick((s.wall.hold(hid).pos - from).normalized() * mag)
				hit = phase.aimed == hid
		if hit:
			_bump(got, "pick")
	# The arrows, breadth first from nothing aimed.
	var depth := {"": 0}
	var queue := [""]
	while not queue.is_empty():
		var at: String = queue.pop_front()
		for action: StringName in KEYS:
			_clear(phase, at)
			_key(action, true)
			_key(action, false)
			if not depth.has(phase.aimed):
				depth[phase.aimed] = int(depth[at]) + 1
				queue.append(phase.aimed)
	for hid: String in ids:
		if depth.has(hid):
			_bump(got, "keyed")
			_bump(got, "presses", depth[hid])
	for ways: Array in [[&"move_up", &"move_right"], [&"move_up", &"move_left"], [&"move_down", &"move_right"], [&"move_down", &"move_left"]]:
		var dir: Vector2 = (KEYS[ways[0]] + KEYS[ways[1]]).normalized()
		_clear(phase)
		_key(ways[0], true)
		_frame()
		_key(ways[1], true)
		_frame()
		_key(ways[0], false)
		_key(ways[1], false)
		var best := INF
		for hid: String in ids:
			best = minf(best, _off(hid, dir, origins))
		if best > deg_to_rad(20.0):
			continue
		_bump(got, "chords")
		if phase.aimed == "" or _off(phase.aimed, dir, origins) > best + deg_to_rad(WRONG_DEG):
			_bump(got, "chord_wrong")
	_clear(phase)
	for k in 4:
		_stick(Vector2(0.0, 0.25 if k % 2 == 0 else 0.15))
		_frame()
	if phase.aimed != "":
		_bump(got, "drift")
	_stick(Vector2.ZERO)
	_frame()
	_clear(phase)


## Radians between [param dir] and the hold, from the hand or the shoulder,
## whichever is kinder.
func _off(hid: String, dir: Vector2, origins: Array) -> float:
	var pos := screen.session.wall.hold(hid).pos
	var best := INF
	for from: Vector2 in origins:
		if pos.distance_to(from) > 0.02:
			best = minf(best, absf(dir.angle_to(pos - from)))
	return best


func _clear(phase: BodyAimPhase, to := "") -> void:
	phase._set_aim(to)
	# Let any repeat, chord or stick guard run out.
	for k in 12:
		_frame()
	_aims = 0


func _frame() -> void:
	screen._process(1.0 / 60.0)


## Out over three frames, held for five, back over two.
func _flick(to: Vector2) -> void:
	for t: float in [0.3, 0.7, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.4, 0.0]:
		_stick(to * t)
		_frame()


func _stick(v: Vector2) -> void:
	for pair: Array in [[JOY_AXIS_LEFT_X, v.x], [JOY_AXIS_LEFT_Y, -v.y]]:
		var e := InputEventJoypadMotion.new()
		e.axis = pair[0]
		e.axis_value = pair[1]
		screen._unhandled_input(e)


func _key(action: StringName, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = down
	var t := Time.get_ticks_usec()
	screen._unhandled_input(e)
	if down:
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		_bump(_total, "timed")
		_bump(_total, "ms", ms)
		_total["worst"] = maxf(float(_total.get("worst", 0.0)), ms)


func _add(got: Dictionary, id: String) -> void:
	_line(id, got)
	for key: String in got:
		_bump(_total, key, got[key])


func _pct(got: Dictionary, key: String, of: String) -> String:
	return "%.0f%%" % (100.0 * float(got.get(key, 0.0)) / maxf(float(got.get(of, 0.0)), 1.0))


func _line(id: String, got: Dictionary) -> void:
	print("%-14s stances %d | stick: wrong hold %s, moved twice %s, holds one flick can pick %s, drift aims %s | keys: holds in reach of the arrows %s in %.1f presses, corners wrong %s" % [
		id, int(got.get("stances", 0)), _pct(got, "wrong", "flicks"), _pct(got, "double", "flicks"), _pct(got, "pick", "holds"), _pct(got, "drift", "stances"),
		_pct(got, "keyed", "holds"), float(got.get("presses", 0.0)) / maxf(float(got.get("keyed", 0.0)), 1.0), _pct(got, "chord_wrong", "chords")])
