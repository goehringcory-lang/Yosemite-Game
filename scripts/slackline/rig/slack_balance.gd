class_name SlackBalance
extends RefCounted
## What a person does to stay on a slackline, seen from behind (or from in
## front, once they've turned round), as a SlackPose each frame. It reads the
## balance rules (never changing them) and moves a body the way one moves:
##
##  - the feet stay on the webbing, one ahead of the other, and the body tips
##    over them as the lean grows; the head stays as level as it can;
##  - the webbing swings and the hips come along a beat late;
##  - the arms are the balance pole. They tilt with the body, and the way you
##    press they reach out and down, with weight, so they overshoot a little
##    and settle;
##  - soft knees sink the whole body and bow the knees out;
##  - near the edge the arms windmill and the free leg flies out the other way.
##
## Call [method step] every frame, then [method pose].

## How far a full lean (+-1) tips the body, radians, and how much of it the
## spine takes back.
const LEAN_RAD := 0.66
const SPINE_BACK := 0.24
const ARM_W := 14.0
const ARM_Z := 0.42
const BODY_W := 15.0
const BODY_Z := 0.75
## Arms held out just under level.
const ARMS_OUT := 1.42

var _t := 0.0
var _left := _Spring.new()
var _right := _Spring.new()
var _lean := _Spring.new()
var _hips := _Spring.new()
var _drop := _Spring.new()
var _kick := 0.0
var _out := {}


class _Spring extends RefCounted:
	var x := 0.0
	var v := 0.0

	func step(target: float, w: float, z: float, delta: float) -> float:
		var n := maxi(1, ceili(delta / 0.008))
		var h := delta / n
		for i in n:
			v += (w * w * (target - x) - 2.0 * z * w * v) * h
			x += v * h
		return x


func _init() -> void:
	_left.x = ARMS_OUT
	_right.x = ARMS_OUT


## A shove down through the knees (a landing, a hard step), 0..1.
func kick(strength: float) -> void:
	_kick = maxf(_kick, clampf(strength, 0.0, 1.5))


## Advance by [param delta] seconds for [param s]. [param ahead] is where a
## point a metre further along the line is from the feet, in figure pixels.
func step(delta: float, s: SlacklineState, ahead := Vector2(4.0, -6.0)) -> void:
	_t += delta
	var lean := s.lean
	var e := absf(lean)
	# never quite still, less so near the edge
	var wob := (sin(_t * 5.3) * 0.6 + sin(_t * 8.9 + 1.3) * 0.4) * (0.05 + 0.3 * e)
	_kick = move_toward(_kick, 0.0, delta * 3.5)
	var tip := _lean.step(lean * LEAN_RAD + wob * 0.05, BODY_W, BODY_Z, delta)
	var hips := _hips.step(clampf(-s.sway_speed * 0.55, -2.6, 2.6) + s.effort * 1.2, 11.0, 0.6, delta)
	var drop := _drop.step(1.2 + e * 2.6 + s.sink * 8.5 + _kick * 5.0, 14.0, 0.6, delta)
	# the pole: tilted with the body, dropped on the side you press
	var pole := lean * 0.4 + s.effort * 0.55
	var spin := smoothstep(0.62, 0.95, e)
	var ph := _t * 15.0
	var left := _left.step(ARMS_OUT + pole + wob * 0.5 + spin * 0.8 * sin(ph), ARM_W, ARM_Z, delta)
	var right := _right.step(ARMS_OUT - pole - wob * 0.5 + spin * 0.8 * sin(ph + 2.9), ARM_W, ARM_Z, delta)
	var facing := s.facing
	var feet := _feet(s, ahead * float(facing))
	# the free foot flies out against the tip
	if spin > 0.0 and not s.walking:
		var free := 0 if lean > 0.0 else 1
		feet[free] = (feet[free] as Vector2).lerp(Vector2(-signf(lean) * 13.0, -7.0), spin)
	var from_behind := facing > 0
	_out = SlackPose.make({
		"back": from_behind, "yaw": 0.0, "inline": true,
		"drop": drop + s.gait.foot(s.gait.swing).lift * 0.9, "sway": hips, "lean": tip, "torso": -lean * SPINE_BACK - s.effort * 0.05,
		"head": -(tip - lean * SPINE_BACK) * 0.6,
		"arm_l" if from_behind else "arm_r": clampf(left, 0.2, 2.9), "arm_r" if from_behind else "arm_l": clampf(right, 0.2, 2.9),
		"fore_l": 0.2 + 0.25 * s.sink, "fore_r": 0.2 + 0.25 * s.sink,
		"foot_l": feet[0] if from_behind else feet[1], "foot_r": feet[1] if from_behind else feet[0],
		"knee_l": s.sink, "knee_r": s.sink,
		"flex": clampf((e - 0.5) / 0.35, 0.0, 1.0),
	})


## Where the feet are (screen left, screen right), from the walk's own
## footwork: the swinging foot leaves the line, arcs out round the other and
## feels for the webbing ahead.
func _feet(s: SlacklineState, ahead: Vector2) -> Array:
	var out := []
	for i in 2:
		var f := s.gait.foot(i)
		var at := ahead * clampf(float(f.along), -0.42, 0.42)
		var side := -1.0 if i == 0 else 1.0
		at += Vector2(side * (0.7 + 4.6 * float(f.lift)), -4.0 * float(f.lift))
		out.append(at)
	return out


## The balance pose as of the last [method step].
func pose() -> Dictionary:
	return _out if not _out.is_empty() else SlackPose.make({"back": true, "inline": true, "arm_l": ARMS_OUT, "arm_r": ARMS_OUT})
