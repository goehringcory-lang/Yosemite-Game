class_name ClimbControls
extends RefCounted
## What your hands do on the wall (the "climb" phase of v2), for each device.
## ClimbInput turns buttons into verbs; this adds what a verb can't say: where
## the stick or the pointer is, how long a key has been down, two keys at
## once. It only ever aims, shifts the hips, swaps or clears. Taking the move
## is always a press of your own.
##
## Gamepad: the left stick points at a hold, from the shoulder that reaches:
##   a full push looks far, a half push near. Letting go keeps the aim. The
##   right stick is the hips (as is the left while B or RT is held), leaning
##   as far as you push. The D-pad steps from hold to hold like the arrows.
##   A tap of B squares the hips; with the hips square it drops the aim.
## Mouse: point at a hold, left click takes it. Off every hold the aim goes,
##   so a click only takes what is under the pointer (a click on a hold that
##   isn't aimed yet aims it). Hold right and drag to shift the hips, middle
##   click swaps hands.
## Keyboard: arrows held down repeat, and two arrows together mean the corner
##   between them, not one step and then another.
##
## A stick or key still held when the stance changes does nothing until it is
## let go: leaning on Up and tapping Space must not climb for you.

# ---- sticks
## A stick aims once pushed this far, and is home again under STICK_HOME.
const STICK_AIM := 0.5
const STICK_HOME := 0.3
const STICK_HIPS := 0.32
## A stick falling back faster than this (per second) has been let go: where
## it passes on the way home is not where you're pointing.
const STICK_LET_GO := 2.5
## How far a half and a full push look, as shares of the arm's reach.
const LOOK_NEAR := 0.35
const LOOK_FAR := 0.92
## Nothing further round than this from the push counts: pushed at bare rock,
## the aim stays where it was.
const STICK_CONE := deg_to_rad(60.0)
## Looking along the stick, being off to the side counts this much more than
## being nearer or further than it says.
const ALONG_WEIGHT := 0.35
## A new hold has to be better than the aimed one by this (metres), so the
## aim doesn't flicker between two.
const AIM_STICKY := 0.06
## The hips change cell once the stick or drag is this far past the last
## one (in steps; 0.5 would flicker on the line).
const HIP_STICKY := 0.6

# ---- keys
const CHORD_S := 0.09
const AIM_REPEAT_AFTER := 0.34
const AIM_REPEAT := 0.15
const HIP_REPEAT_AFTER := 0.26
const HIP_REPEAT := 0.1

# ---- mouse
const POINT_RADIUS_M := 0.40
## The aim is dropped once the pointer is this far from it.
const POINT_LEAVE_M := 0.52
## After you aim with keys or a pad the mouse must move this far to take over.
const MOUSE_WAKE_PX := 14.0
## Pixels of drag for one hip step.
const DRAG_PX := 18.0

const AIM_VERBS := BodyAimPhase.DIRS

var director: ClimbDirector
## Screen point -> wall metres (Vector2(INF, INF) when there is no view).
var to_wall: Callable
## "keys", "mouse" or "pad": what you last used on the wall.
var device := "keys"

var _clock := 0.0
# sticks: left aims, right leans
var _axes := {JOY_AXIS_LEFT_X: 0.0, JOY_AXIS_LEFT_Y: 0.0, JOY_AXIS_RIGHT_X: 0.0, JOY_AXIS_RIGHT_Y: 0.0}
var _was := {"l": 0.0, "r": 0.0}
var _ready_stick := {"l": true, "r": true}
var _turn := -1
# keys: verb -> true, and what the first of a corner started from
var _held := {}
var _repeat_in := 0.0
var _repeat_turn := -1
var _chord_at := -99.0
var _chord_from := ""
var _chord_dir := Vector2.ZERO
# mouse
var _pointer := Vector2(INF, INF)
var _mouse_awake := true
var _mouse_travel := 0.0
var _mouse_hips := false
var _drag := Vector2.ZERO
var _drag_from := Vector2.ZERO


func bind(p_director: ClimbDirector, p_to_wall: Callable) -> void:
	director = p_director
	to_wall = p_to_wall


## The aim phase, or null when you're not picking holds.
func _phase() -> BodyAimPhase:
	if director == null or director.done or director.session == null or director.session.phase != &"climb":
		return null
	return director.current as BodyAimPhase


## Lets go of everything (the window lost focus, a card came up).
func release() -> void:
	_held.clear()
	_mouse_hips = false
	for axis: int in _axes:
		_axes[axis] = 0.0
	_was = {"l": 0.0, "r": 0.0}
	var phase := _phase()
	if phase and phase.body_held:
		phase.keep_hips()
		phase.handle(&"body", false)


## One input event. True if it was used here; anything else is a plain verb
## for the director.
func handle(event: InputEvent) -> bool:
	if event is InputEventJoypadMotion:
		return _stick_moved(event as InputEventJoypadMotion)
	var phase := _phase()
	if phase == null:
		_held.clear()
		_mouse_hips = false
		return false
	if event is InputEventMouseMotion:
		_mouse_moved(phase, event as InputEventMouseMotion)
		return true
	if event is InputEventMouseButton:
		return _mouse_button(phase, event as InputEventMouseButton)
	return _buttons(phase, event)


## Each frame: the sticks are read whole (their two axes arrive one at a
## time), and held keys repeat.
func step(delta: float) -> void:
	_clock += delta
	var phase := _phase()
	var left := _stick("l")
	var right := _stick("r")
	if phase == null:
		# A stick pushed on a card must come home before it points at rock.
		_ready_stick.l = left.length() < STICK_HOME
		_ready_stick.r = right.length() < STICK_HOME
		_was = {"l": left.length(), "r": right.length()}
		_turn = -1
		return
	phase.device = device
	if phase.turn != _turn:
		_turn = phase.turn
		_ready_stick.l = false
		_ready_stick.r = false
	if left.length() < STICK_HOME:
		_ready_stick.l = true
	if right.length() < STICK_HOME:
		_ready_stick.r = true
	if _ready_stick.l and not _letting_go("l", left, delta):
		if phase.body_held:
			_lean(phase, left)
		elif left.length() >= STICK_AIM:
			_point(phase, left)
	if _ready_stick.r and not _letting_go("r", right, delta):
		_lean(phase, right)
	_was = {"l": left.length(), "r": right.length()}
	_repeat(phase, delta)


# -------------------------------------------------------------------- sticks

func _stick_moved(event: InputEventJoypadMotion) -> bool:
	if not _axes.has(event.axis):
		return false
	_axes[event.axis] = event.axis_value
	var phase := _phase()
	if phase == null:
		return false
	if absf(event.axis_value) > STICK_AIM:
		_use("pad")
	# Keeps the verbs' memory of the stick true for the next card, unused here.
	ClimbInput.verbs_for(event)
	return true


## A stick, y up.
func _stick(which: String) -> Vector2:
	var v := Vector2(_axes[JOY_AXIS_LEFT_X], -_axes[JOY_AXIS_LEFT_Y]) if which == "l" else Vector2(_axes[JOY_AXIS_RIGHT_X], -_axes[JOY_AXIS_RIGHT_Y])
	return v.limit_length(1.0)


func _letting_go(which: String, now: Vector2, delta: float) -> bool:
	return float(_was[which]) - now.length() > STICK_LET_GO * delta


## Aims at the hold the stick points to.
func _point(phase: BodyAimPhase, stick: Vector2) -> void:
	var s := director.session
	var dir := stick.normalized()
	var push := clampf((stick.length() - STICK_AIM) / (0.95 - STICK_AIM), 0.0, 1.0)
	var far := lerpf(LOOK_NEAR, LOOK_FAR, push) * BodyTuning.REACH_M
	var from := ClimbBody.shoulder(phase.body.base_hip(), s.pose.next_hand)
	var best := ""
	var best_cost := INF
	for hid in phase.aim_set:
		var to := s.wall.hold(hid).pos - from
		if to.is_zero_approx() or absf(dir.angle_to(to)) > STICK_CONE:
			continue
		var along := to.dot(dir)
		var cost := absf(to.cross(dir)) + absf(along - far) * ALONG_WEIGHT
		# A hold by the shoulder is near every line: go by the angle too.
		cost += absf(dir.angle_to(to)) * 0.25
		if hid == phase.aimed:
			cost -= AIM_STICKY
		if cost < best_cost:
			best_cost = cost
			best = hid
	if best != "" and best != phase.aimed:
		phase.aim_at(best)


## Leans the hips the way the stick is pushed, as far as it is pushed.
func _lean(phase: BodyAimPhase, stick: Vector2) -> void:
	if stick.length() < STICK_HIPS:
		return
	var span := Vector2(BodyTuning.HIP_MAX.x, BodyTuning.HIP_MAX.y if stick.y > 0.0 else -BodyTuning.HIP_MIN.y)
	# A round stick reaches the lattice's corners.
	var v := stick * (1.0 + 0.35 * absf(stick.x * stick.y) * 2.0)
	_hips_to(phase, Vector2(clampf(v.x, -1.0, 1.0), clampf(v.y, -1.0, 1.0)) * span)


## Moves the hips to the lattice cell at [param want] (metres), holding the
## one they're in until it's clearly past.
func _hips_to(phase: BodyAimPhase, want: Vector2) -> void:
	var step := BodyTuning.HIP_STEP
	var cell := phase.hip_shift
	for i in 2:
		if absf(want[i] - cell[i]) > step * HIP_STICKY:
			cell[i] = roundf(want[i] / step) * step
	phase.keep_hips()
	phase.set_hip_shift(cell)


# ---------------------------------------------------------- keys and buttons

func _buttons(phase: BodyAimPhase, event: InputEvent) -> bool:
	if event is InputEventKey and (event as InputEventKey).echo:
		return false
	var pad := event is InputEventJoypadButton
	if event.is_pressed():
		_use("pad" if pad else "keys")
		if event.is_action_pressed(ClimbInput.VERBS[&"body"]):
			_mouse_hips = false
	# B with nothing to square lets go of the aim.
	if pad and event.is_action_released(ClimbInput.VERBS[&"body"]) and phase.body_held and not phase.hips_moved() \
			and phase.hip_shift == Vector2.ZERO and not phase.guided():
		phase.clear_aim()
		return false
	for verb: StringName in AIM_VERBS:
		var action: StringName = ClimbInput.VERBS[verb]
		if event.is_action_pressed(action):
			director.disarm_retreat()
			_arrow(phase, verb)
			return true
		if event.is_action_released(action) and _held.has(verb):
			_held.erase(verb)
			return true
	return false


func _arrow(phase: BodyAimPhase, verb: StringName) -> void:
	var dir: Vector2 = AIM_VERBS[verb]
	_held[verb] = true
	_repeat_in = HIP_REPEAT_AFTER if phase.body_held else AIM_REPEAT_AFTER
	_repeat_turn = phase.turn
	if phase.body_held:
		phase.handle(verb, true)
		return
	if _clock - _chord_at <= CHORD_S and absf(_chord_dir.dot(dir)) < 0.1:
		# The second arrow of a corner: start again from where the first did.
		phase.aim_toward((_chord_dir + dir).normalized(), _chord_from)
		_chord_at = -99.0
		return
	_chord_at = _clock
	_chord_from = phase.aimed
	_chord_dir = dir
	phase.aim_toward(dir)


func _repeat(phase: BodyAimPhase, delta: float) -> void:
	if _held.is_empty() or _repeat_turn != phase.turn:
		return
	_repeat_in -= delta
	if _repeat_in > 0.0:
		return
	var dir := Vector2.ZERO
	for verb: StringName in _held:
		dir += AIM_VERBS[verb]
	_repeat_in = HIP_REPEAT if phase.body_held else AIM_REPEAT
	if dir == Vector2.ZERO:
		return
	if phase.body_held:
		phase.keep_hips()
		phase.set_hip_shift(phase.hip_shift + dir * BodyTuning.HIP_STEP)
	else:
		phase.aim_toward(dir.normalized())


func _set_device(kind: String) -> void:
	device = kind
	var phase := _phase()
	if phase:
		phase.device = kind


## You're using [param kind] now. Off the mouse, a nudge of it is ignored.
func _use(kind: String) -> void:
	_set_device(kind)
	if kind != "mouse":
		_mouse_awake = false
		_mouse_travel = 0.0


# --------------------------------------------------------------------- mouse

func _mouse_moved(phase: BodyAimPhase, event: InputEventMouseMotion) -> void:
	_pointer = event.position
	if event.relative == Vector2.ZERO:
		return
	# Right button, or Shift for a trackpad: the hips follow the drag.
	if phase.body_held:
		if not _mouse_hips:
			_start_drag(phase)
		_drag += Vector2(event.relative.x, -event.relative.y)
		if _drag.length() >= DRAG_PX * 0.5:
			_use_mouse()
			_hips_to(phase, (_drag_from + _drag / DRAG_PX * BodyTuning.HIP_STEP).clamp(BodyTuning.HIP_MIN, BodyTuning.HIP_MAX))
		return
	_mouse_hips = false
	if not _mouse_awake:
		_mouse_travel += event.relative.length()
		if _mouse_travel < MOUSE_WAKE_PX:
			return
	_use_mouse()
	var wall_pos := _wall_at(event.position)
	if wall_pos == Vector2(INF, INF):
		return
	var under := _hold_under(phase, wall_pos)
	if under == phase.aimed:
		return
	if under != "":
		phase.aim_at(under)
	elif phase.aimed != "" and not phase.guided() and director.session.wall.hold(phase.aimed).pos.distance_to(wall_pos) > POINT_LEAVE_M:
		phase.clear_aim()


func _mouse_button(phase: BodyAimPhase, event: InputEventMouseButton) -> bool:
	_pointer = event.position
	match event.button_index:
		MOUSE_BUTTON_RIGHT:
			_use_mouse()
			director.disarm_retreat()
			phase.handle(&"body", event.pressed)
			if event.pressed:
				_start_drag(phase)
			else:
				_mouse_hips = false
			return true
		MOUSE_BUTTON_MIDDLE:
			if event.pressed:
				_use_mouse()
				director.handle_verb(&"swap", true)
			return true
	if not event.is_action_pressed(ClimbInput.VERBS[&"commit"]) or phase.guided():
		return false
	# The click takes what it is on. On a hold that isn't aimed it aims.
	var wall_pos := _wall_at(event.position)
	if wall_pos == Vector2(INF, INF):
		return false
	_use_mouse()
	var on_aim := phase.aimed != "" and director.session.wall.hold(phase.aimed).pos.distance_to(wall_pos) <= POINT_LEAVE_M
	if on_aim:
		return false
	var under := _hold_under(phase, wall_pos)
	director.disarm_retreat()
	if under != "":
		phase.aim_at(under)
	else:
		phase.refuse("no hold there")
	return true


func _use_mouse() -> void:
	_set_device("mouse")
	_mouse_awake = true


func _start_drag(phase: BodyAimPhase) -> void:
	_mouse_hips = true
	_drag = Vector2.ZERO
	_drag_from = phase.hip_shift


func _wall_at(screen_pos: Vector2) -> Vector2:
	return to_wall.call(screen_pos) if to_wall.is_valid() else Vector2(INF, INF)


## The hold under the pointer that the next hand could use, "" for none. The
## aimed hold keeps the pointer until another is clearly nearer.
func _hold_under(phase: BodyAimPhase, wall_pos: Vector2) -> String:
	var best := ""
	var best_d := INF
	for hid in phase.aim_set:
		var d := director.session.wall.hold(hid).pos.distance_to(wall_pos)
		if d > POINT_RADIUS_M:
			continue
		if hid == phase.aimed:
			d -= AIM_STICKY
		if d < best_d:
			best_d = d
			best = hid
	return best
