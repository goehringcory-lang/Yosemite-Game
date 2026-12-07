class_name SlackBalance
extends RefCounted
## What a person does to stay on a slackline, as a SlackPose each frame.
## It reads the balance rules (SlacklineState.lean, never changing them) and
## the keys held, and moves a body the way one really moves:
##
##  - the hips and knees take the tip first: the pelvis shifts under the
##    lean and drops a little as it grows, the knees soften;
##  - the shoulders and head stay as level as they can: the spine leans
##    against the tip and the head tilts back to keep the eyes on the line;
##  - the arms are the balance pole: the arm on the tip side drops, the far
##    arm is thrown up and out, each on its own spring, so they overshoot and
##    settle like arms with weight rather than snapping to a position;
##  - tiny constant corrections ride on top (a person is never still), bigger
##    the closer they are to the edge;
##  - the free leg counterweights: it lifts and swings out against a big tip;
##  - bucks and landings kick the body down through the knees.
##
## Call [method step] every frame, then [method pose]. Other motion layers on
## top by blending its own SlackPose over this one (SlackPose.blend) or by
## overriding keys of the result.

## How far the full lean (+-1) tips the body, radians.
const LEAN_RAD := 0.3
## Spring: stiffness (rad/s) and damping ratio for the arms and the body.
const ARM_W := 13.0
const ARM_Z := 0.45
const BODY_W := 10.0
const BODY_Z := 0.7

var yaw := 0.75
var _t := 0.0
var _arm_l := _Spring.new()
var _arm_r := _Spring.new()
var _fore_l := _Spring.new()
var _fore_r := _Spring.new()
var _lean := _Spring.new()
var _torso := _Spring.new()
var _sway := _Spring.new()
var _drop := _Spring.new()
var _head := _Spring.new()
var _kick := 0.0
var _foot_swing := _Spring.new()
var _out := {}


class _Spring extends RefCounted:
	var x := 0.0
	var v := 0.0

	func step(target: float, w: float, z: float, delta: float) -> float:
		# semi-implicit damped spring, stable for any delta we get
		var n := maxi(1, ceili(delta / 0.008))
		var h := delta / n
		for i in n:
			var a := w * w * (target - x) - 2.0 * z * w * v
			v += a * h
			x += v * h
		return x

	func snap(to: float) -> void:
		x = to
		v = 0.0


func _init() -> void:
	_arm_l.snap(0.22)
	_arm_r.snap(0.22)
	_fore_l.snap(0.25)
	_fore_r.snap(0.25)


## A shove down through the knees (a buck landing, a hard step), 0..1.
func kick(strength: float) -> void:
	_kick = maxf(_kick, clampf(strength, 0.0, 1.5))


## Advance by [param delta] seconds. [param lean] is the state's lean (-1..1),
## [param push] the lean keys held (-1..1), [param edge] 0..1 how close to
## falling (derived from lean if left at -1), [param facing] the way you are
## going (+1 right, -1 left).
func step(delta: float, lean: float, push: float, edge := -1.0, facing := 1.0) -> void:
	_t += delta
	var e := absf(lean) if edge < 0.0 else edge
	var side := signf(lean)
	# the corrections: two slow incommensurate waves, bigger near the edge
	var wob := sin(_t * 5.3) * 0.6 + sin(_t * 8.9 + 1.3) * 0.4
	var fid := (0.05 + 0.35 * e)
	var hip_t := lean * 2.6 + wob * fid * 1.6
	_kick = move_toward(_kick, 0.0, delta * 3.5)
	var drop_t := 1.1 + e * 3.2 + absf(wob) * fid * 0.8 + _kick * 5.0
	# the body: tipped, spine leaning against it, head level
	var lean_rad := lean * LEAN_RAD + wob * fid * 0.03
	var torso_t := -lean * 0.42 + push * 0.04
	var head_t := -(lean_rad + torso_t) * 0.9 + wob * fid * 0.02
	# arms: the one on the tip side drops toward the line, the far arm goes up
	# and out; the push keys fling them a touch harder
	var tip := clampf(lean + push * 0.25, -1.0, 1.0)
	var base := 1.05 + 0.5 * e
	# SlackRig puts arm_l on the screen's right and arm_r on the left (the
	# arms swing out along the screen), so tip>0 (leaning right) drops arm_l and throws arm_r
	var right_t := base - 0.55 * maxf(tip, 0.0) + 0.95 * maxf(-tip, 0.0) + wob * fid * 0.35
	var left_t := base + 0.95 * maxf(tip, 0.0) - 0.55 * maxf(-tip, 0.0) - wob * fid * 0.35
	var fore_r_t := 0.35 + 0.5 * e + 0.25 * maxf(-tip, 0.0)
	var fore_l_t := 0.35 + 0.5 * e + 0.25 * maxf(tip, 0.0)
	var al := _arm_l.step(clampf(right_t, 0.1, 2.9), ARM_W, ARM_Z, delta)
	var ar := _arm_r.step(clampf(left_t, 0.1, 2.9), ARM_W * 1.05, ARM_Z, delta)
	var fl := _fore_l.step(fore_r_t, ARM_W * 0.8, 0.4, delta)
	var fr := _fore_r.step(fore_l_t, ARM_W * 0.8, 0.4, delta)
	# the free leg counterweights: the foot on the tip side stays planted and
	# the other lifts and swings out
	var swing := _foot_swing.step(clampf(e - 0.45, 0.0, 1.0), 9.0, 0.6, delta)
	var lift := swing * 3.0
	var ahead := facing
	_out = SlackPose.make({
		"drop": _drop.step(drop_t, BODY_W * 1.2, 0.6, delta),
		"sway": _sway.step(hip_t, BODY_W, BODY_Z, delta),
		"lean": _lean.step(lean_rad, BODY_W, BODY_Z, delta),
		"torso": _torso.step(torso_t, BODY_W, BODY_Z, delta),
		"head": _head.step(head_t, BODY_W * 1.4, 0.8, delta),
		"yaw": yaw * ahead,
		"arm_l": al, "arm_r": ar, "fore_l": fl, "fore_r": fr,
		"foot_l": Vector2(-2.6 * ahead, 0.0 - (lift if side > 0.0 else 0.0)),
		"foot_r": Vector2(2.6 * ahead, 0.0 - (lift if side <= 0.0 else 0.0)),
		"flex": clampf((e - 0.55) / 0.35, 0.0, 1.0),
		"gaze": Vector2(ahead, 0.0),
	})


## The balance pose as of the last [method step].
func pose() -> Dictionary:
	return _out if not _out.is_empty() else SlackPose.stand()
