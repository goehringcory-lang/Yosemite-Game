class_name ClimberMotion
extends RefCounted
## The climber's animation: what the drawn body is doing between the poses
## the body system commits. It never changes the session and nothing waits
## for it; every new pose or event retargets from wherever the drawing is.
##
## How a move plays (see [method retarget]):
## - the weight goes first: the hips sink a little and slide over the pushing
##   foot, then drive up through the shoulders to the hand that moves;
## - the hand comes off, travels in an arc and arrives along the hold's own
##   pull (down onto an edge, across into a sidepull, straight into a crack),
##   then the shoulders sag a touch as it takes weight (a deadpoint);
## - the hips only go as high as the feet still on their holds let them; the
##   feet then step up one at a time and the hips finish over them. If the
##   reach needs a foot higher first, that foot goes first;
## - each way of climbing has its own timing: a mantel pulls, turns over and
##   presses; a layback swings out from the crack; jams set with a turn of
##   the elbow; a stem presses out through the feet; a dyno crouches, flies,
##   cuts the feet loose and swings back in.
## Limbs that stay on their holds stay exactly there.
##
## Every path is a smooth curve that starts at the speed the part already
## has, so a move that interrupts another flows out of it: a hand still in
## the air hurries to its hold before the other one lets go.
##
## On top of that: breathing (faster when pumped or low on gas), tremor in
## the loaded limbs as pump rises, posture decay (shoulders up, elbows out),
## the head looking where you aim, gestures (pulling rope, clipping, placing
## gear, chalking, shaking out, eating), the fall (peel, drop, catch, bounce,
## pendulum swing, settle) and swinging gear.
##
## Deterministic: no random numbers or wall-clock reads, only [member time].

const HANDS: Array[StringName] = [&"lh", &"rh"]
const FEET: Array[StringName] = [&"lf", &"rf"]
## Seconds a joint takes to swap which way it bends.
const BEND_TIME := 0.24
## Farther than this (metres) and a change is a cut, not a move.
const SNAP_DIST := 3.0
## How far a leg reaches from its hip joint before the foot has to move, and
## an arm from its shoulder (metres, with a little left in the joint).
const LEG_ROOM := ClimbV2.LEG_M * 1.01
const ARM_ROOM := ClimbV2.ARM_M + ClimberRig.CHEST_GIVE * 0.7
## The hips would be held this far below a reach by a low foot: step it first.
const STEP_FIRST := 0.1
## A hand still in the air lands within this long when the next move starts.
const HURRY := 0.14
## How far the hips give (metres) to keep a planted hand or foot on its hold.
const CONTACT_GIVE := 0.2
## Elbows and knees: the quickest they speed up (m/s per second), the
## farthest off the exact joint they're drawn (metres), how fast that fades.
const JOINT_ACCEL := 65.0
const JOINT_GIVE := 0.8
const EASE_FADE := 18.0
## The same for the hips: they carry the weight, so they change speed slower.
const HIP_ACCEL := 45.0
const HIP_GIVE := 0.3
## A joint has to want its other bend this long before it swaps.
const BEND_HOLD := 0.07

## The moving hand has landed on its hold ([param big]: a lunge or a dyno).
signal latched(big: bool)

var time := 0.0
## The drawn hips and hand/foot ends (wall metres), before overlays.
var hip := Vector2.ZERO
var ends := {}
## The pose being moved toward (the session's, copied).
var target: V2Pose
## What each limb is doing in the target.
var kinds := {}
var bend := {}
var bend_goal := {}
var twist := 0.0
var look := Vector2.ZERO
var look_goal := Vector2.ZERO
## Hand -> the hold it's going to or on, {kind, pull}: how the hand comes in.
## Set by the view before [method retarget]; empty plays a plain edge.
var grips := {}
## Pump and gas, 0..1, as last heard.
var pump := 0.0
var gas := 1.0
## Share of weight per limb (the last move's load).
var load := {&"lh": 0.25, &"rh": 0.25, &"lf": 0.25, &"rf": 0.25}
## Hips nudged toward an aimed hip shift (the body button), metres.
var lean := Vector2.ZERO
var lean_goal := Vector2.ZERO
## Effort just spent: makes breathing quicker for a while (0..1).
var exertion := 0.0
var chalk := {&"lh": 0.7, &"rh": 0.7}
## Strain signs from the effort system (session.notes.effort.signs: tremble,
## chicken_wing, breath, hip_sag, sweat, bonked ... each 0..1). Empty: the
## motion works them out from pump and gas itself.
var signs := {}

# springs
var _sag := Vector2.ZERO
var _sag_v := Vector2.ZERO
var _swing := Vector2.ZERO
var _swing_v := Vector2.ZERO
var _last_hip := Vector2.ZERO
var _last_hip_v := Vector2.ZERO
var _breath_phase := 0.0
var _look_v := Vector2.ZERO

var _twist_v := 0.0
## The hips and shoulders open a little toward a reach (added to the twist).
var _open := 0.0
## The torso leans into a reach ahead of the hand (radians), on a spring.
var _tilt := 0.0
var _tilt_v := 0.0
var _tilt_goal := 0.0
## Elbows and knees knocked by a jam being set or a foot landing: limb ->
## offset and speed, on springs. Contacts never move.
var _kick := {}
var _kick_v := {}
var _bend_wait := {}
## Limb -> 0..1: how surely it's planted, eased so a hand taking hold draws
## the body to it instead of tugging it.
var _planted := {}
## Parts eased by [method _eased] (the hips, and each limb's joint about its
## root) -> {at, v, off}: where it was drawn, its speed, how far off exact.
var _easing := {}
var _step_dt := 0.0
## The body settling onto a straight arm to shake out: {start, end, by}.
var _settle := {}

## Key (a limb or &"hip") -> {pts: Array[Vector2], at: Array[float], v: Array[Vector2]}:
## a smooth curve through pts, at speed v[i] as it passes each.
var _tracks := {}
## Limb -> {pts, at, v, rel (&"hip" | &"base"), start, end, from, blend_in, blend_out}.
var _gestures := {}
## Timed things to do: {at, kind, ...}, kept sorted by at.
var _events: Array[Dictionary] = []
## Puffs of chalk or dust the view should show: {pos, kind, size}.
var fx: Array[Dictionary] = []
## An active fall, or {}.
var _fall := {}
## Pulling back up the rope: {t0, dur, from, to, pulls}, or {}.
var _haul := {}
## When the last fall was caught (for the rope's whip), -1 if never.
var caught_at := -1.0
var _bend_scratch := ClimberRig.new()


func _init() -> void:
	for l in V2Pose.LIMBS:
		ends[l] = Vector2.ZERO
		bend[l] = 1.0
		bend_goal[l] = 1.0
		kinds[l] = &"free"
		_kick[l] = Vector2.ZERO
		_kick_v[l] = Vector2.ZERO
		_bend_wait[l] = 0.0
		_planted[l] = 1.0


## Jumps straight to [param pose] (a new pitch).
func snap(pose: V2Pose) -> void:
	target = pose.copy()
	var at := ClimberRig.settle_free(pose, _pose_ends(pose))
	hip = pose.hip
	_last_hip = hip
	_last_hip_v = Vector2.ZERO
	for l in V2Pose.LIMBS:
		ends[l] = at[l]
		kinds[l] = (pose.limb(l) as V2Limb).kind
	twist = float(pose.facing)
	_tracks.clear()
	_gestures.clear()
	_events.clear()
	_fall = {}
	_haul = {}
	_sag = Vector2.ZERO
	_sag_v = Vector2.ZERO
	_twist_v = 0.0
	_open = 0.0
	_tilt = 0.0
	_tilt_v = 0.0
	_tilt_goal = 0.0
	_settle = {}
	_easing.clear()
	for l in V2Pose.LIMBS:
		_planted[l] = 1.0
		_kick[l] = Vector2.ZERO
		_kick_v[l] = Vector2.ZERO
	look = hip + Vector2(0, 1.5)
	look_goal = look
	var rig := _bend_rig()
	for l in V2Pose.LIMBS:
		bend[l] = rig.bend_wanted(l, pose.tags)
		bend_goal[l] = bend[l]


static func _pose_ends(pose: V2Pose) -> Dictionary:
	var out := {}
	for l in V2Pose.LIMBS:
		out[l] = (pose.limb(l) as V2Limb).pos
	return out


## Moves toward [param pose]. [param move] (when this is a committed move)
## sets the timing: which hand leads, how big the reach, a dyno.
func retarget(pose: V2Pose, move: V2Move = null) -> void:
	if target == null:
		snap(pose)
		return
	var goal := ClimberRig.settle_free(pose, _pose_ends(pose))
	if pose.hip.distance_to(hip) > SNAP_DIST and _fall.is_empty():
		snap(pose)
		return
	target = pose.copy()
	var kinds_before := kinds.duplicate()
	for l in V2Pose.LIMBS:
		kinds[l] = (pose.limb(l) as V2Limb).kind
	if not _fall.is_empty():
		return
	_haul = {}
	if not _settle.is_empty():
		_settle.end = minf(float(_settle.end), time + 0.35)
	for l: StringName in _gestures.keys():
		# A limb that has somewhere new to go drops what it was doing, from
		# where it's drawn.
		if _moved(l, goal):
			var at := _gesture_pos(l, ends[l])
			_gestures.erase(l)
			_tracks.erase(l)
			ends[l] = at
	var hand: StringName = move.hand if move and move.to else &""
	if hand != &"" and _moved(hand, goal):
		_play_move(pose, goal, move, hand, kinds_before)
	else:
		_play_shift(pose, goal)
	if move and move.load:
		load = move.load.duplicate()
	lean_goal = Vector2.ZERO


## A hand going to a new hold, and the body that takes it there.
func _play_move(pose: V2Pose, goal: Dictionary, move: V2Move, hand: StringName, kinds_before: Dictionary) -> void:
	var now := time
	var other: StringName = &"rh" if hand == &"lh" else &"lh"
	var side: float = ClimberRig.SIDE[hand]
	var dyno := move.has_tag("dyno")
	var lunge := not dyno and (move.has_tag("lunge") or move.reach > 1.0)
	var mantle := move.has_tag("mantle")
	var layback := move.has_tag("layback")
	var stem := move.has_tag("stem")
	var h0 := _current(&"hip")
	var from := _current(hand)
	var d := from.distance_to(goal[hand])
	var flowing := _speed(&"hip").length() > 0.35
	# The other hand lands before this one lets go.
	var free_at := now
	if _tracks.has(other) and not _moved(other, goal):
		var left: float = _last_time(other) - now
		if left > HURRY:
			_track(other, [_current(other), goal[other]], [now, now + HURRY])
			_drop_events("latch")
			_event(now + HURRY, {"kind": "latch", "hand": other, "big": false})
		free_at = now + minf(left, HURRY)

	# Which feet step, and whether one has to go before the reach.
	var steps: Array[StringName] = []
	for f in FEET:
		if _moved(f, goal):
			steps.append(f)
	if steps.size() == 2 and (_track_end(&"rf")).y < (_track_end(&"lf")).y:
		steps.reverse()
	var old := {}
	for f in steps:
		if kinds_before.get(f, &"free") in [&"hold", &"smear"]:
			old[f] = _current(f)
	var held := {hand: goal[hand]}
	if kinds.get(other, &"") == &"hold":
		held[other] = goal[other]
	var first: StringName = &""
	if not dyno and not steps.is_empty():
		var low := _within(pose.hip, old, held)
		if pose.hip.distance_to(low) > STEP_FIRST:
			first = steps[0]

	# Getting ready: a crouch for a big one, a short sink for the rest. In the
	# middle of a flowing climb there's no stop to gather yourself.
	var ready := 0.09
	var dip := 0.018 + 0.03 * clampf(move.reach, 0.0, 1.0)
	if dyno:
		ready = 0.3
		dip = 0.14
	elif lunge:
		ready = 0.2
		dip = 0.075
	elif stem:
		dip = 0.045
	elif flowing:
		ready = 0.04
		dip = 0.0
	var rising := false
	if first != &"":
		old.erase(first)
		steps.erase(first)
		dip = maxf(dip, 0.03)
		# A foothold up at the hips can't be stepped on until they rise.
		rising = (goal[first] as Vector2).y > h0.y - 0.3
		if not rising:
			var step_time := _step_time(first, goal)
			_step(first, goal, now, step_time)
			ready = maxf(ready, step_time * 0.75)
	var leave := maxf(now + ready + (0.05 if dyno else 0.0), free_at)
	var dur := clampf(0.2 + d * 0.2, 0.22, 0.42)
	if lunge:
		dur = clampf(0.18 + d * 0.13, 0.22, 0.32)
	elif dyno:
		dur = clampf(0.16 + d * 0.12, 0.22, 0.34)
	var latch := leave + dur
	_reach(hand, from, goal[hand], now, leave, latch, dyno or lunge)
	_event(latch, {"kind": "latch", "hand": hand, "big": lunge or dyno})
	if rising:
		_step(first, goal, lerpf(leave, latch, 0.35), maxf(_step_time(first, goal), latch - leave))
	if _moved(other, goal):
		_track(other, [_current(other), (_current(other) + (goal[other] as Vector2)) * 0.5 + Vector2(-side * 0.03, 0.05), goal[other]],
			[latch + 0.05, latch + 0.18, latch + 0.32])

	# The hips: gather over the pushing foot, drive up, then finish over the
	# feet as each one steps.
	var push := _push_foot(hand, goal)
	var gather := h0 + Vector2(clampf((push.x - h0.x) * 0.25, -0.05, 0.05), -dip)
	if dyno or lunge:
		gather.x = lerpf(h0.x, push.x, 0.3) if absf(push.x - h0.x) < 0.5 else h0.x
	var pts: Array = [h0]
	var at: Array = [now]
	if dip > 0.0:
		pts.append(gather)
		at.append(now + ready)
	var up_to := _within(pose.hip, old, held)
	if layback:
		# Swing out on straight arms, away from the crack, then in again.
		pts.append(gather.lerp(up_to, 0.55) + Vector2(-signf(_pull(hand).x if _pull(hand).x != 0.0 else side) * -0.07, 0.0))
		at.append(lerpf(leave, latch, 0.55))
	elif move.has_tag("barndoor"):
		# The door starts to swing, and is held.
		pts.append(gather.lerp(up_to, 0.6) + Vector2(side * 0.06, 0.0))
		at.append(lerpf(leave, latch, 0.6))
	if mantle:
		# Pull the chest up to the ledge; the press comes after.
		up_to = Vector2(lerpf(h0.x, pose.hip.x, 0.7), minf(pose.hip.y, (goal[hand] as Vector2).y - 0.42))
		up_to = _within(up_to, old, {})
	if dyno:
		# Still rising as the hand hits: past the hold, then the drop onto it.
		pts.append(pose.hip + Vector2(0, 0.03))
		at.append(latch - 0.01)
		pts.append(pose.hip + Vector2(0, -0.05))
		at.append(latch + 0.16)
	else:
		pts.append(up_to)
		at.append(latch + 0.03)

	# The feet.
	var step_at := latch + (0.2 if rising else 0.04)
	if mantle:
		var press := latch + 0.12
		# Elbows over the top, a beat, then press it out.
		pts.append(up_to.lerp(pose.hip, 0.3) + Vector2(side * 0.05, 0.0))
		at.append(press + 0.12)
		step_at = press + 0.2
	var cut := dyno or move.has_tag("feetcut")
	if not cut:
		for f in steps:
			var step_time := _step_time(f, goal)
			_step(f, goal, step_at, step_time)
			old.erase(f)
			var next := _within(pose.hip, old, held)
			if next.distance_to(pts[pts.size() - 1]) > 0.01 and not mantle:
				pts.append(next)
				at.append(step_at + step_time)
			step_at += step_time * 0.75
	if (pts[pts.size() - 1] as Vector2).distance_to(pose.hip) > 0.002:
		pts.append(pose.hip)
		at.append(maxf(float(at[at.size() - 1]) + (0.3 if mantle or dyno else 0.16), step_at))
	_track(&"hip", pts, at)
	if cut:
		_cut_feet(pose, goal, leave, latch, 1.0 if dyno else 0.6, signf(up_to.x - h0.x) if absf(up_to.x - h0.x) > 0.02 else side)

	# The shoulders open toward the hold and lean in ahead of the hand.
	var dx: float = (goal[hand] as Vector2).x - pose.hip.x
	_open = clampf(dx * 0.5, -0.22, 0.22)
	_tilt_goal = clampf(dx * 0.22, -0.12, 0.12)
	_event(latch, {"kind": "square"})
	# A glance at a long step while the hand takes the weight.
	if not steps.is_empty() and not dyno and (_current(steps[0]) as Vector2).distance_to(goal[steps[0]]) > 0.3:
		_event(latch + 0.02, {"kind": "glance", "to": goal[steps[0]], "from": look_goal})


## Any other change (a hand off to the rope or the rack, a stance, a hip
## shift): the body eases over, the limbs one after another a little behind.
func _play_shift(pose: V2Pose, goal: Dictionary) -> void:
	var now := time
	var h0 := _current(&"hip")
	var gap := h0.distance_to(pose.hip)
	if gap > 0.004 or _tracks.has(&"hip"):
		_track(&"hip", [h0, pose.hip], [now, now + clampf(0.24 + gap * 0.5, 0.26, 0.5)])
	var delay := 0.04
	for l in V2Pose.LIMBS:
		if not _moved(l, goal):
			continue
		if l in FEET:
			var step_time := _step_time(l, goal)
			_step(l, goal, now + delay, step_time)
			delay += step_time * 0.6
		else:
			var from := _current(l)
			var d := from.distance_to(goal[l])
			var dur := clampf(0.18 + d * 0.16, 0.2, 0.4)
			_reach(l, from, goal[l], now, now + delay, now + delay + dur, false)
			delay += 0.06


## Hand [param l] from [param from] to [param to]: off the hold, out round the
## body on an arc, and in along the hold's own pull.
func _reach(l: StringName, from: Vector2, to: Vector2, now: float, leave: float, land: float, fast: bool) -> void:
	var side: float = ClimberRig.SIDE[l]
	var d := from.distance_to(to)
	var pull := _pull(l)
	var in_from := to - pull * clampf(d * 0.14, 0.02, 0.07)
	var bow := Vector2(side * clampf(d * 0.1, 0.02, 0.09), 0.0)
	var mid := from.lerp(in_from, 0.52) + bow
	var span := land - leave
	var pts: Array = [from, mid, in_from, to]
	var at: Array = [leave, leave + span * 0.48, land - span * 0.16, land]
	if _speed(l).length() > 0.3:
		# Already in the air: carry on from here.
		at[0] = now
	_track(l, pts, at, pull * (0.5 if fast else 0.25))


## Which way hand [param l] will pull on its hold (down, if nobody said).
func _pull(l: StringName) -> Vector2:
	var g: Dictionary = grips.get(l, {})
	if str(g.get("kind", "")) == "jam":
		return Vector2(0, -0.35)
	var p: Vector2 = g.get("pull", Vector2(0, -1))
	return p.normalized() if p.length() > 0.01 else Vector2(0, -1)


## The foot the reach pushes off: the one on the rock away from the hand.
func _push_foot(hand: StringName, goal: Dictionary) -> Vector2:
	for f: StringName in ([&"lf", &"rf"] if hand == &"rh" else [&"rf", &"lf"]):
		if kinds.get(f, &"free") in [&"hold", &"smear"]:
			return goal[f]
	return _current(&"hip")


func _step_time(f: StringName, goal: Dictionary) -> float:
	return clampf(0.17 + _current(f).distance_to(goal[f]) * 0.2, 0.18, 0.36)


## Foot [param f] steps to its goal: peeled off, knee up, set down from above.
func _step(f: StringName, goal: Dictionary, at: float, dur: float) -> void:
	var from := _current(f)
	var to: Vector2 = goal[f]
	var side: float = ClimberRig.SIDE[f]
	var d := from.distance_to(to)
	if kinds.get(f, &"free") == &"free":
		# A leg hung out to flag: it swings past and comes to rest.
		var past := (to - from).limit_length(0.07)
		_track(f, [from, to + past, to], [at, at + dur * 1.1, at + dur * 1.9])
		return
	var over := to + Vector2(side * 0.01, clampf(d * 0.16, 0.025, 0.07))
	var mid := from.lerp(over, 0.5) + Vector2(side * clampf(0.02 + d * 0.09, 0.02, 0.08), clampf(d * 0.06, 0.0, 0.04))
	_track(f, [from, mid, over, to], [at, at + dur * 0.46, at + dur * 0.82, at + dur], Vector2(0, -0.2))
	_event(at + dur, {"kind": "foot", "limb": f})


## The feet push until the legs run out, come off, swing under the hands and find their holds.
func _cut_feet(pose: V2Pose, goal: Dictionary, leave: float, latch: float, big: float, way: float) -> void:
	for f in FEET:
		var fside: float = ClimberRig.SIDE[f]
		var lag := 0.05 if f == &"rf" else 0.0
		var under: Vector2 = pose.hip + Vector2(fside * 0.11, -0.84)
		var pts: Array = [_current(f), under + Vector2(way * 0.24 * big, 0.05), under + Vector2(-way * 0.13 * big, 0.02)]
		var off := latch - 0.07 + lag
		var t := leave
		while t < off:
			var joint := _curve(_tracks[&"hip"].pts, _tracks[&"hip"].at, _tracks[&"hip"].v, t)[0] + Vector2(fside * ClimberRig.HIP_HALF, -0.04)
			if joint.distance_to(_current(f)) > LEG_ROOM * 0.96:
				off = t
			t += 0.015
		var at: Array = [off, off + 0.24, off + 0.52]
		if kinds.get(f, &"free") == &"free":
			pts.append(goal[f])
			at.append(off + 0.85)
		else:
			pts.append((goal[f] as Vector2) + Vector2(fside * 0.02, 0.05))
			pts.append(goal[f])
			at.append(off + 0.7 + lag)
			at.append(off + 0.81 + lag)
			_event(off + 0.81 + lag, {"kind": "foot", "limb": f})
		_track(f, pts, at)


## The hips nearest [param want] that leave every foot in [param feet] and
## hand in [param hands] (limb -> where it holds) within reach.
func _within(want: Vector2, feet: Dictionary, hands: Dictionary) -> Vector2:
	var p := want
	for i in 4:
		for f: StringName in feet:
			var root := p + Vector2(float(ClimberRig.SIDE[f]) * ClimberRig.HIP_HALF, -0.04)
			var off: Vector2 = (feet[f] as Vector2) - root
			if off.length() > LEG_ROOM:
				p += off.normalized() * (off.length() - LEG_ROOM)
		for h: StringName in hands:
			var root := p + Vector2(float(ClimberRig.SIDE[h]) * ClimberRig.SHOULDER_HALF, ClimbV2.TORSO_M)
			var off: Vector2 = (hands[h] as Vector2) - root
			if off.length() > ARM_ROOM:
				p += off.normalized() * (off.length() - ARM_ROOM)
	return p


func _moved(l: StringName, goal: Dictionary) -> bool:
	return _track_end(l).distance_to(goal[l]) > 0.004


func _track_end(key: StringName) -> Vector2:
	if _tracks.has(key):
		var pts: Array = _tracks[key].pts
		return pts[pts.size() - 1]
	return hip if key == &"hip" else ends[key]


func _current(key: StringName) -> Vector2:
	return _eval(key) if _tracks.has(key) else (hip if key == &"hip" else ends[key])


func _last_time(key: StringName) -> float:
	var at: Array = _tracks[key].at
	return at[at.size() - 1]


## Sends [param key] along [param pts] at the times [param at], leaving at the
## speed it already has and passing [param v_end] at the last point.
func _track(key: StringName, pts: Array, at: Array, v_end := Vector2.ZERO) -> void:
	var v0 := _speed(key)
	if v0.length() > 0.3 and float(at[0]) > time:
		# In motion already: don't stop to wait for the start.
		at[0] = time
	_tracks[key] = {"pts": pts, "at": at, "v": _speeds(pts, at, v0, v_end)}


## The speed through each point of a path: the average of the legs either
## side, held back so the curve doesn't overshoot on a short leg.
static func _speeds(pts: Array, at: Array, v0: Vector2, v_end: Vector2) -> Array:
	var out: Array = []
	var last := pts.size() - 1
	for i in pts.size():
		if i == 0:
			out.append(v0.limit_length(6.0))
		elif i == last:
			out.append(v_end)
		else:
			var a := ((pts[i] as Vector2) - (pts[i - 1] as Vector2)) / maxf(float(at[i]) - float(at[i - 1]), 0.001)
			var b := ((pts[i + 1] as Vector2) - (pts[i] as Vector2)) / maxf(float(at[i + 1]) - float(at[i]), 0.001)
			var v := Vector2.ZERO
			for axis in 2:
				# Turning round on this axis: come to rest there.
				if a[axis] * b[axis] > 0.0:
					v[axis] = 2.0 * a[axis] * b[axis] / (a[axis] + b[axis])
			out.append(v)
	return out


## How fast [param key] is moving along its path now (m/s).
func _speed(key: StringName) -> Vector2:
	if not _tracks.has(key):
		return Vector2.ZERO
	var tr: Dictionary = _tracks[key]
	return _curve(tr.pts, tr.at, tr.v, time)[1]


## The point and speed at time [param t] on the curve through [param pts].
static func _curve(pts: Array, at: Array, v: Array, t: float) -> Array[Vector2]:
	var last := pts.size() - 1
	if t <= float(at[0]):
		return [pts[0], Vector2.ZERO]
	if t >= float(at[last]):
		return [pts[last], Vector2.ZERO]
	var i := 0
	while t > float(at[i + 1]):
		i += 1
	var span: float = maxf(float(at[i + 1]) - float(at[i]), 0.0001)
	var s: float = (t - float(at[i])) / span
	var p0: Vector2 = pts[i]
	var p1: Vector2 = pts[i + 1]
	var m0: Vector2 = (v[i] as Vector2) * span
	var m1: Vector2 = (v[i + 1] as Vector2) * span
	var s2 := s * s
	var s3 := s2 * s
	var p := p0 * (2.0 * s3 - 3.0 * s2 + 1.0) + m0 * (s3 - 2.0 * s2 + s) + p1 * (3.0 * s2 - 2.0 * s3) + m1 * (s3 - s2)
	var dp := p0 * (6.0 * s2 - 6.0 * s) + m0 * (3.0 * s2 - 4.0 * s + 1.0) + p1 * (6.0 * s - 6.0 * s2) + m1 * (3.0 * s2 - 2.0 * s)
	return [p, dp / span]


func _event(at: float, e: Dictionary) -> void:
	e["at"] = at
	_events.append(e)
	_events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)


func _drop_events(kind: String) -> void:
	_events = _events.filter(func(e: Dictionary) -> bool: return str(e.kind) != kind)


## Where [param key]'s track is now.
func _eval(key: StringName) -> Vector2:
	var tr: Dictionary = _tracks[key]
	return _curve(tr.pts, tr.at, tr.v, time)[0]


## Plays [param pts] (offsets from the hips or from the limb's own end) on
## [param l] over [param dur] seconds, easing in from and back to where the
## limb belongs. The points are evenly spaced in time unless [param times]
## (0..1 each) says otherwise.
func gesture(l: StringName, pts: Array, dur: float, rel: StringName = &"hip", delay := 0.0, times: Array = []) -> void:
	# One gesture into the next (rope pull after rope pull): from where it is.
	var from: Vector2 = Vector2.ZERO
	if _gestures.has(l):
		from = _gesture_pos(l, ends[l]) - (ends[l] as Vector2)
	var at: Array = []
	for i in pts.size():
		at.append(time + delay + dur * (float(times[i]) if i < times.size() else float(i) / maxf(pts.size() - 1, 1)))
	var origin: Vector2 = hip if rel == &"hip" else ends[l]
	# The farther the first and last points are, the longer the hand takes.
	var there: float = (origin + (pts[0] as Vector2)).distance_to((ends[l] as Vector2) + from)
	var back: float = (origin + (pts[pts.size() - 1] as Vector2)).distance_to(ends[l])
	_gestures[l] = {"pts": pts, "at": at, "v": _speeds(pts, at, Vector2.ZERO, Vector2.ZERO), "rel": rel,
		"start": time + delay, "end": time + delay + dur, "from": from,
		"blend_in": minf(clampf(there * 0.3, 0.1, 0.34), dur * 0.4), "blend_out": minf(clampf(back * 0.3, 0.12, 0.34), dur * 0.4)}


## True while limb [param l] (or &"hip") is on its way somewhere.
func moving(l: StringName) -> bool:
	return _tracks.has(l) or _gestures.has(l)


func gesturing(l: StringName) -> bool:
	return _gestures.has(l)


func _gesture_pos(l: StringName, base: Vector2) -> Vector2:
	var g: Dictionary = _gestures[l]
	var origin: Vector2 = hip if g.rel == &"hip" else base
	var p: Vector2 = origin + _curve(g.pts, g.at, g.v, time)[0]
	if g.rel == &"base" and g.from == Vector2.ZERO:
		return p
	# Ease in from where the limb was and back out to its own place.
	var into := smoothstep(0.0, 1.0, (time - float(g.start)) / maxf(float(g.blend_in), 0.01))
	var out := smoothstep(0.0, 1.0, (float(g.end) - time) / maxf(float(g.blend_out), 0.01))
	return base.lerp((base + (g.from as Vector2)).lerp(p, into), out)


## The body sinks onto its straight arms by [param by] (metres) for
## [param dur] seconds: hanging off the bones to shake out or chalk up.
func settle_back(by: Vector2, dur: float) -> void:
	_settle = {"start": time, "end": time + dur, "by": by}


## Shows a puff ({kind, size}) at [param rel] from the hips, [param delay]
## seconds from now.
func puff(kind: String, size: float, rel: Vector2, delay: float) -> void:
	_event(time + delay, {"kind": "puff", "fx": kind, "size": size, "rel": rel})


func _settle_now() -> Vector2:
	if _settle.is_empty():
		return Vector2.ZERO
	var into := smoothstep(0.0, 1.0, (time - float(_settle.start)) / 0.35)
	var out := smoothstep(0.0, 1.0, (float(_settle.end) - time) / 0.35)
	return (_settle.by as Vector2) * minf(into, out)


## Plays the fall in [param fall]: the session already holds the settled pose.
func start_fall(fall: V2Fall, catch_at: Vector2) -> void:
	if not _fall.is_empty() and _fall.fall == fall:
		return
	var start := _current(&"hip")
	var end := fall.settle_pos
	var drop := maxf(fall.drop_m, start.y - end.y)
	var stretch := clampf(drop * 0.07, 0.08, 0.4)
	var swing_amp := fall.swing_m * signf(start.x - catch_at.x) if fall.swing_m > 0.0 else clampf(start.x - end.x, -1.5, 1.5)
	var rope_len := clampf(catch_at.distance_to(end), 1.0, 12.0)
	var from_ends := {}
	for l in V2Pose.LIMBS:
		from_ends[l] = _current(l) - start
	_tracks.clear()
	_gestures.clear()
	_events.clear()
	_open = 0.0
	_tilt_goal = 0.0
	_settle = {}
	_haul = {}
	# The hand that was moving, else the one with less weight on it.
	var hand := fall.hand
	if not hand in HANDS:
		hand = &"lh" if float(load.get(&"lh", 0.0)) < float(load.get(&"rh", 0.0)) else &"rh"
	_fall = {"fall": fall, "t0": time, "start": start, "end": end, "stretch": stretch,
		"peel": FallClock.peel(fall.drop_m), "free": FallClock.air(fall.drop_m), "line": FallClock.curve(fall.pop_shares),
		"pops": FallClock.pop_times(fall), "swing": swing_amp, "omega": sqrt(9.8 / rope_len), "from": from_ends,
		"hand": hand, "feet_first": fall.cause in FEET_CAUSES, "big": smoothstep(1.5, 6.0, fall.drop_m)}
	fx.append({"pos": start + (from_ends[&"lf" if hand == &"lh" else &"rf"] as Vector2), "kind": "grit", "size": 1.0})
	fx.append({"pos": fall.from_pos, "kind": "dust", "size": 0.7})


func falling() -> bool:
	return not _fall.is_empty()


## Off the rock and not yet caught: the rope is slack.
func in_the_air() -> bool:
	return not _fall.is_empty() and caught_at < float(_fall.t0)


## Back on the rock before the swing has died: the fall ends where it is and
## the next pose is eased into like any other.
func cut_fall() -> void:
	_fall = {}


## After the swing, the climber settles into the hanging pose.
const FALL_SWING := 1.6
const FALL_SETTLE := 0.6
## Causes where the feet go first; for the rest a hand does.
const FEET_CAUSES := ["feet", "wet", "fear", "sequence", "friction", "bridge"]


func _fall_length() -> float:
	return float(_fall.peel) + float(_fall.free) + FALL_SWING + FALL_SETTLE


## The peel: long enough to see what went. Feet first: they skate off, the
## body drops onto straight arms, and the hands are stripped. A hand first:
## it slides off the hold, the body swings open like a door on the other
## hand, and that one goes too.
func _peel(f: Dictionary, s: float, shape: Dictionary) -> void:
	var start: Vector2 = f.start
	var from: Dictionary = f.from
	var first: StringName = f.hand
	var side := -1.0 if first == &"lh" else 1.0
	var go := smoothstep(0.0, 0.55, s)
	var last := smoothstep(0.72, 1.0, s)
	if bool(f.feet_first):
		hip = start + Vector2(side * 0.03 * go, -0.13 * go - 0.04 * last)
		for l in V2Pose.LIMBS:
			var held: Vector2 = start + (from[l] as Vector2)
			if l in FEET:
				var out := -1.0 if l == &"lf" else 1.0
				var lag := clampf(go * 1.25 - (0.0 if l == (&"lf" if first == &"lh" else &"rf") else 0.25), 0.0, 1.0)
				shape[l] = held.lerp(hip + Vector2(out * 0.16, -0.84), lag)
			else:
				shape[l] = held.lerp(hip + (from[l] as Vector2) + Vector2(0, 0.05), last)
	else:
		hip = start + Vector2(-side * 0.1 * go, -0.09 * go - 0.06 * last)
		for l in V2Pose.LIMBS:
			var held: Vector2 = start + (from[l] as Vector2)
			if l == first:
				shape[l] = held.lerp(hip + Vector2(side * 0.5, 0.42), go)
			elif l in HANDS:
				shape[l] = held.lerp(hip + (from[l] as Vector2), last)
			else:
				# The near foot swings off with the hand, the other holds on.
				var near: bool = (l == &"lf") == (first == &"lh")
				var cut := smoothstep(0.25, 0.75, s) if near else last
				shape[l] = held.lerp(hip + Vector2((0.34 if near else 0.12) * side, -0.78), cut)


func _step_fall() -> void:
	var f := _fall
	var t := time - float(f.t0)
	var start: Vector2 = f.start
	var end: Vector2 = f.end
	var catch_y: float = end.y - float(f.stretch)
	var swing: float = f.swing
	var peel: float = f.peel
	var free: float = f.free
	var after := t - peel - free
	var fall_to: V2Fall = f.fall
	if fall_to and fall_to.lands_on == &"pad" and t >= peel:
		_step_pad(f, t)
		return
	var shape := {}
	var hang := ClimberRig.settle_free(target, _pose_ends(target)) if target else {}
	if t < peel:
		_peel(f, t / peel, shape)
		f["left"] = hip
		var rel := {}
		for l in V2Pose.LIMBS:
			rel[l] = (shape[l] as Vector2) - hip
		f["left_rel"] = rel
	elif after < 0.0:
		# The drop: gravity's, checked by each piece that rips. Arms windmill
		# and legs run in the air, more the further you go.
		var s := (t - peel) / free
		var from: Vector2 = f.get("left", start)
		var was: Dictionary = f.get("left_rel", f.from)
		hip = Vector2(lerpf(from.x, end.x + swing, s), lerpf(from.y, catch_y, FallClock.dropped(f.line, s)))
		var big: float = f.big
		var spin := (t - peel) * 13.0
		var arm := 0.05 + 0.17 * big
		var leg := 0.04 + 0.13 * big
		var trail := {
			&"lh": Vector2(-0.34, 0.46) + Vector2(cos(spin), sin(spin)) * arm,
			&"rh": Vector2(0.34, 0.5) + Vector2(-cos(spin + 2.1), sin(spin + 2.1)) * arm,
			&"lf": Vector2(-0.18, -0.72) + Vector2(sin(spin * 0.8), cos(spin * 0.8) * 0.6) * leg,
			&"rf": Vector2(0.22, -0.66) - Vector2(sin(spin * 0.8), cos(spin * 0.8) * 0.6) * leg}
		# A ripping piece snatches at the harness: limbs jerk down, then up.
		var jerk := 0.0
		for at: float in f.pops:
			var since := t - at
			if since >= 0.0:
				jerk += exp(-since * 16.0)
		var w := clampf(s * 3.0, 0.0, 1.0)
		for l in V2Pose.LIMBS:
			shape[l] = hip + (was[l] as Vector2).lerp(trail[l], w) + Vector2(0, -0.22 * jerk)
	else:
		# Caught: the rope stretches and bounces, the pendulum swings out
		# and damps, the body folds at the harness, the feet come up to meet
		# the wall, then it hangs.
		if caught_at < float(f.t0):
			caught_at = time
			var fall_obj: V2Fall = f.fall
			if fall_obj and fall_obj.lands_on != &"":
				fx.append({"pos": end, "kind": "dust", "size": 1.3})
		if after > 0.2 and not f.has("braced"):
			f["braced"] = true
			if float(f.big) > 0.05:
				fx.append({"pos": hip + Vector2(0, -0.6), "kind": "dust", "size": 0.5 + 0.7 * float(f.big)})
		var omega: float = f.omega
		var x := end.x + swing * cos(omega * after) * exp(-0.25 * omega * after)
		var y := end.y - float(f.stretch) * cos(TAU * 1.5 * after) * exp(-2.2 * after)
		hip = Vector2(x, y)
		var fold := clampf(1.0 - after / 0.6, 0.0, 1.0) * clampf(after / 0.08, 0.0, 1.0)
		var settle := clampf((after - FALL_SWING) / FALL_SETTLE, 0.0, 1.0)
		settle = settle * settle * (3.0 - 2.0 * settle)
		for l in V2Pose.LIMBS:
			var side := -1.0 if l in [&"lh", &"lf"] else 1.0
			var hang_rel: Vector2 = (hang.get(l, end) as Vector2) - end
			# Hands to the rope in front of the face, feet up and apart.
			var folded := Vector2(side * 0.07, 0.62) if l in HANDS else Vector2(side * 0.26, -0.5)
			shape[l] = hip + hang_rel.lerp(folded, fold)
			if settle > 0.0:
				shape[l] = (shape[l] as Vector2).lerp(hang.get(l, end), settle)
		if settle > 0.0:
			hip = hip.lerp(end, settle)
	for l in V2Pose.LIMBS:
		ends[l] = shape[l]
	if t >= _fall_length():
		_fall = {}
		if target:
			hip = target.hip
			for l in V2Pose.LIMBS:
				ends[l] = hang[l]


## Off a boulder: drop onto the pad, sink, and stay crouched there with the
## hands by the knees until the next try (snap) or the climb ends.
func _step_pad(f: Dictionary, t: float) -> void:
	var start: Vector2 = f.start
	var end: Vector2 = f.end
	var free: float = f.free
	var peel: float = f.peel
	var left: Vector2 = f.get("left", start)
	var was: Dictionary = f.get("left_rel", f.from)
	var s := clampf((t - peel) / free, 0.0, 1.0)
	var after := maxf(0.0, t - peel - free)
	var landed := s >= 1.0
	if landed and caught_at < float(f.t0):
		caught_at = time
		fx.append({"pos": end + Vector2(0, -0.5), "kind": "dust", "size": 1.3})
	hip = Vector2(lerpf(left.x, end.x, s), lerpf(left.y, end.y, s * s))
	# Knees soak up the landing, then come back a little.
	var sink := 0.16 * clampf(after / 0.1, 0.0, 1.0) * exp(-3.0 * after)
	hip.y -= sink
	var air := {&"lh": Vector2(-0.42, 0.5), &"rh": Vector2(0.42, 0.55), &"lf": Vector2(-0.2, -0.7), &"rf": Vector2(0.22, -0.66)}
	var down := {&"lh": Vector2(-0.3, -0.08), &"rh": Vector2(0.3, -0.08), &"lf": Vector2(-0.24, -0.5 + sink), &"rf": Vector2(0.24, -0.5 + sink)}
	var settle := clampf(after / 0.3, 0.0, 1.0)
	for l in V2Pose.LIMBS:
		var from: Vector2 = was[l]
		var rel := from.lerp(air[l], clampf(s * 3.0, 0.0, 1.0))
		if landed:
			rel = (air[l] as Vector2).lerp(down[l], settle)
		ends[l] = hip + rel


## The torso's lean back during a fall (radians).
func fall_tilt() -> float:
	if _fall.is_empty():
		return 0.0
	var t := time - float(_fall.t0)
	var full := 0.22 + 0.2 * float(_fall.big)
	if t < float(_fall.peel):
		return full * smoothstep(0.3, 1.0, t / float(_fall.peel))
	var to: V2Fall = _fall.fall
	if to and to.lands_on == &"pad":
		return full * clampf(1.0 - (t - float(_fall.peel) - float(_fall.free)) / 0.3, 0.0, 1.0)
	var after := t - float(_fall.peel) - float(_fall.free)
	if after < 0.0:
		return full
	return full * clampf(1.0 - after / 0.5, 0.0, 1.0)


## Advances [param delta] seconds.
func step(delta: float) -> void:
	time += delta
	_step_dt = delta
	while not _events.is_empty() and _events[0].at <= time:
		_fire(_events.pop_front())
	if not _fall.is_empty():
		_step_fall()
	elif not _haul.is_empty():
		_step_haul()
	else:
		for key: StringName in _tracks.keys():
			var p := _eval(key)
			if key == &"hip":
				hip = p
			else:
				ends[key] = p
			var at: Array = _tracks[key].at
			if time >= at[at.size() - 1]:
				_tracks.erase(key)
	for l: StringName in _gestures.keys():
		if time >= float(_gestures[l].end):
			_gestures.erase(l)
	for l in V2Pose.LIMBS:
		var on: bool = kinds[l] in [&"hold", &"smear"] and not _tracks.has(l) and not _gestures.has(l) and _fall.is_empty()
		_planted[l] = move_toward(_planted[l], 1.0 if on else 0.0, delta * 6.0)
	# Joints swap their bend over BEND_TIME, never in one frame.
	for l in V2Pose.LIMBS:
		bend[l] = move_toward(bend[l], bend_goal[l], delta * 2.0 / BEND_TIME)
	if target:
		var turn_dt := minf(delta, 0.05)
		_twist_v += ((clampf(float(target.facing) * 0.85 + _open, -0.9, 0.9) - twist) * 110.0 - _twist_v * 2.0 * sqrt(110.0)) * turn_dt
		twist += _twist_v * turn_dt
	if not _settle.is_empty() and time >= float(_settle.end):
		_settle = {}
	# Deadpoint sag, the hip nudge toward an aimed shift, the look.
	var sdt := minf(delta, 0.05)
	_sag_v += (-_sag * 160.0 - _sag_v * 2.0 * sqrt(160.0)) * sdt
	_sag += _sag_v * sdt
	_tilt_v += ((_tilt_goal - _tilt) * 90.0 - _tilt_v * 2.0 * sqrt(90.0)) * sdt
	_tilt += _tilt_v * sdt
	for l in V2Pose.LIMBS:
		_kick_v[l] += (-(_kick[l] as Vector2) * 220.0 - (_kick_v[l] as Vector2) * 17.0) * sdt
		_kick[l] += (_kick_v[l] as Vector2) * sdt
	lean = lean.lerp(lean_goal, clampf(delta * 8.0, 0.0, 1.0))
	_look_v += ((look_goal - look) * 60.0 - _look_v * 2.0 * sqrt(60.0)) * sdt
	look += _look_v * sdt
	# Swinging gear: a damped pendulum pushed by the hips' acceleration.
	var v := (hip - _last_hip) / maxf(delta, 0.001)
	var acc := (v - _last_hip_v) / maxf(delta, 0.001)
	_last_hip = hip
	_last_hip_v = v
	_swing_v += (-_swing * 90.0 - _swing_v * 3.0 - acc.limit_length(40.0) * 0.012) * sdt
	_swing += _swing_v * sdt
	_swing = _swing.limit_length(0.06)
	exertion = maxf(exertion - delta * 0.12, 0.0)
	var puff := clampf(maxf(maxf(pump, 1.0 - gas), exertion), 0.0, 1.0)
	if signs.has("breath"):
		puff = maxf(float(signs.breath), exertion)
	var rate := lerpf(0.33, 1.2, puff)
	_breath_phase = fmod(_breath_phase + rate * delta, 1.0)


func _fire(e: Dictionary) -> void:
	match str(e.kind):
		"latch":
			var side: float = ClimberRig.SIDE[e.hand]
			_sag_v += Vector2(0, -0.45 if e.big else -0.2)
			exertion = minf(exertion + (0.35 if e.big else 0.12), 1.0)
			var kind := str((grips.get(e.hand, {}) as Dictionary).get("kind", ""))
			if kind == "jam":
				# Thumb down, elbow rolls in: the hand is locked in the crack.
				_kick_v[e.hand] += Vector2(-side * 1.1, -0.5)
			elif kind == "crimp":
				_kick_v[e.hand] += Vector2(side * 0.5, 0.35)
			else:
				_kick_v[e.hand] += Vector2(0, -0.4)
			fx.append({"pos": ends[e.hand], "kind": "chalk", "size": 1.2 if e.big else 0.7, "limb": e.hand})
			latched.emit(bool(e.big))
		"foot":
			_kick_v[e.limb] += Vector2(float(ClimberRig.SIDE[e.limb]) * 0.35, -0.3)
			fx.append({"pos": ends[e.limb], "kind": "grit", "size": 0.5, "limb": e.limb})
		"slip":
			# The weight drops onto whatever held.
			_sag_v += Vector2(0, -4.0)
			exertion = 1.0
			fx.append({"pos": ends[e.limb], "kind": "grit", "size": 1.8, "limb": e.limb})
			fx.append({"pos": ends[e.limb], "kind": "dust", "size": 0.8})
		"puff":
			fx.append({"pos": hip + (e.rel as Vector2), "kind": e.fx, "size": e.size})
		"square":
			_open = 0.0
			_tilt_goal = 0.0
		"glance":
			# Only if the player hasn't aimed somewhere since.
			if look_goal == e.from:
				look_goal = e.to
				_event(time + 0.34, {"kind": "look_back", "from": e.to, "to": e.from})
		"look_back":
			if look_goal == e.from:
				look_goal = e.to


## The breath, 0..1 (the ribs at the top of a breath).
func breath() -> float:
	return 0.5 - 0.5 * cos(TAU * _breath_phase)


## Secondary swing for dangling gear and hair (metres).
func swing() -> Vector2:
	return _swing


## Pump tremor on limb [param l]'s elbow or knee: bursts at ~10 Hz, bigger
## on loaded limbs and higher pump. Never on the contact itself.
func tremor(l: StringName) -> Vector2:
	return _pump_tremor(l) + leg_shake(l)


## Sewing-machine leg (runout fear, signs.leg_shake): the knee of a foot on
## the rock jackhammers up and down at ~9 Hz, the heel bouncing, the loaded
## leg most. Steady, not in bursts: you can't stop it until you place gear.
func leg_shake(l: StringName) -> Vector2:
	if not l in [&"lf", &"rf"]:
		return Vector2.ZERO
	var s := clampf(float(signs.get("leg_shake", 0.0)), 0.0, 1.0)
	if s <= 0.0 or kinds.get(l, &"free") != &"hold" and kinds.get(l, &"free") != &"smear":
		return Vector2.ZERO
	var seed := 0.0 if l == &"lf" else 1.9
	var share := clampf(0.45 + float(load.get(l, 0.25)) * 1.6, 0.45, 1.0)
	# A slow swell so it reads as a body losing control, not a vibrating sprite.
	var swell := 0.75 + 0.25 * sin(time * 1.7 + seed)
	var amp := s * share * swell * 0.034
	return Vector2(0.25 * sin(time * 51.0 + seed), sin(time * 57.0 + seed * 2.0)) * amp


func _pump_tremor(l: StringName) -> Vector2:
	var p := clampf((pump - 0.25) / 0.75, 0.0, 1.0)
	if signs.has("tremble"):
		p = clampf(float(signs.tremble), 0.0, 1.0)
	if p <= 0.0 or kinds.get(l, &"free") != &"hold" and kinds.get(l, &"free") != &"smear":
		return Vector2.ZERO
	var seed := float(V2Pose.LIMBS.find(l)) * 1.7
	var burst := clampf(sin(time * 1.3 + seed) * 0.8 + sin(time * 0.47 + seed * 2.1) * 0.6 + p * 0.9 - 0.4, 0.0, 1.0)
	var amp := pow(p, 1.5) * (0.4 + float(load.get(l, 0.25)) * 2.4) * 0.011 * burst
	return Vector2(sin(time * 62.0 + seed), sin(time * 71.0 + seed * 3.0)) * amp


## Puts the animation into [param rig]: hips, ends (with gestures), twist,
## bends, look, breath, posture decay, tremor, the fall's lean.
func apply(rig: ClimberRig) -> void:
	rig.hip = hip + _sag + ((lean + _settle_now() + _idle_sway()) if _fall.is_empty() else Vector2.ZERO) + Vector2(0, -0.025 * float(signs.get("hip_sag", 0.0)))
	for l in V2Pose.LIMBS:
		var e: Vector2 = ends[l]
		if _gestures.has(l):
			e = _gesture_pos(l, e)
		rig.ends[l] = e
	rig.twist = twist
	rig.look = look
	rig.breath = breath()
	rig.hunch = maxf(clampf((pump - 0.45) / 0.55, 0.0, 1.0) * 0.8, float(signs.get("bonked", 0.0)))
	rig.torso_tilt = fall_tilt() + _tilt
	for l in V2Pose.LIMBS:
		rig.bend[l] = bend[l]
		var push := tremor(l) + (_kick[l] as Vector2)
		var wing := float(signs.get("chicken_wing", clampf((pump - 0.55) / 0.45, 0.0, 1.0)))
		if l in HANDS and wing > 0.0:
			# Chicken wings: the elbows creep out as the forearms go.
			push += Vector2((-1.0 if l == &"lh" else 1.0) * wing * 0.032, 0.01 * wing)
		rig.joint_push[l] = push
	rig.solve()
	if _fall.is_empty():
		_keep_contacts(rig)
		var hips := _eased(&"hip", rig.hip, HIP_ACCEL, HIP_GIVE)
		if hips != rig.hip:
			rig.hip = hips
			rig.solve()
	else:
		_easing.clear()
	_ease_joints(rig)


## A planted hand or foot stays on its hold: where the arm or leg can't quite
## reach (the shoulders turned, a tired sag), the hips give way to it.
func _keep_contacts(rig: ClimberRig) -> void:
	var moved := Vector2.ZERO
	for i in 3:
		var pull := Vector2.ZERO
		for l in V2Pose.LIMBS:
			var short: Vector2 = rig.grip(l) - (rig.tip[l] as Vector2)
			pull += short * smoothstep(0.0, 1.0, float(_planted[l]))
		if pull.length() < 0.001:
			return
		var next := (moved + pull * 1.1).limit_length(CONTACT_GIVE)
		rig.hip += next - moved
		moved = next
		rig.solve()


## Keeps elbows and knees from snapping: near a folded or straight limb the
## exact answer can jump in one frame.
func _ease_joints(rig: ClimberRig) -> void:
	for l in V2Pose.LIMBS:
		var root: Vector2 = rig.root_of(l)
		rig.joint[l] = root + _eased(l, (rig.joint[l] as Vector2) - root, JOINT_ACCEL, JOINT_GIVE)


## [param exact], but changing speed no faster than [param accel] (m/s per
## second), the way a part with weight would: the difference (at most
## [param give] metres) fades out over the next few frames.
func _eased(key: StringName, exact: Vector2, accel: float, give: float) -> Vector2:
	if not _easing.has(key):
		_easing[key] = {"at": exact, "v": Vector2.ZERO, "off": Vector2.ZERO}
		return exact
	var e: Dictionary = _easing[key]
	if _step_dt <= 0.0:
		return exact + (e.off as Vector2)
	var was: Vector2 = e.at
	var want: Vector2 = exact + (e.off as Vector2) * exp(-_step_dt * EASE_FADE)
	var v: Vector2 = (e.v as Vector2) + ((want - was) / _step_dt - (e.v as Vector2)).limit_length(accel * _step_dt)
	var off := (was + v * _step_dt - exact).limit_length(give)
	_easing[key] = {"at": exact + off, "v": (exact + off - was) / _step_dt, "off": off}
	return exact + off


## The weight drifting from foot to foot while the climber stands and looks:
## a body is never quite still. Hands and feet stay on their holds.
func _idle_sway() -> Vector2:
	if target == null or target.tags.has("hang"):
		return Vector2.ZERO
	return Vector2(0.008 * sin(time * 1.15) + 0.004 * sin(time * 0.53 + 1.0), 0.004 * sin(time * 0.87))


## Works out the bends the limbs want now and eases toward them. A joint has
## to want its other side for a moment before it swaps, so a hand passing the
## shoulder doesn't make the elbow flutter.
func update_bends(tags: PackedStringArray, delta := 1.0) -> void:
	var rig := _bend_rig()
	for l in V2Pose.LIMBS:
		var want := rig.bend_wanted(l, tags)
		if want == bend_goal[l]:
			_bend_wait[l] = 0.0
			continue
		_bend_wait[l] += delta
		if float(_bend_wait[l]) >= BEND_HOLD:
			bend_goal[l] = want
			_bend_wait[l] = 0.0


func _bend_rig() -> ClimberRig:
	_bend_scratch.hip = hip
	_bend_scratch.twist = twist
	for l in V2Pose.LIMBS:
		_bend_scratch.ends[l] = _gesture_pos(l, ends[l]) if _gestures.has(l) else ends[l]
	return _bend_scratch


## True once nothing is moving: no tracks, gestures, fall or springs.
func idle() -> bool:
	return _tracks.is_empty() and _gestures.is_empty() and _fall.is_empty() and _haul.is_empty() and _sag.length() < 0.001 and _swing.length() < 0.001


# ------------------------------------------------- a slip caught, and hauling

## Seconds after a move goes in that its slip shows: the hand has arrived.
const SLIP_AFTER := 0.42


## You stuck it, only just: a foot skates off and scrabbles back on (or the
## hand that moved slides and snatches the hold again), and you sag on the rest.
func near_slip(cause: String, hand: StringName) -> void:
	if not _fall.is_empty():
		return
	var l: StringName = hand if hand in HANDS else &"rh"
	if cause in FEET_CAUSES:
		l = &"lf" if hand == &"lh" else &"rf"
		if kinds.get(l, &"free") == &"free":
			l = &"rf" if l == &"lf" else &"lf"
	var side := -1.0 if l in [&"lh", &"lf"] else 1.0
	if l in FEET:
		# Out and up as well as down: a straight leg has nowhere lower to go.
		gesture(l, [Vector2.ZERO, Vector2(side * 0.12, -0.25), Vector2(side * 0.42, 0.08), Vector2(side * 0.16, 0.3),
			Vector2(side * 0.08, 0.04), Vector2.ZERO], 0.75, &"base", SLIP_AFTER)
	else:
		gesture(l, [Vector2.ZERO, Vector2(side * 0.08, -0.26), Vector2(side * 0.16, -0.22), Vector2(0, 0.04), Vector2.ZERO],
			0.55, &"base", SLIP_AFTER)
	_event(time + SLIP_AFTER + 0.06, {"kind": "slip", "limb": l})


## Hand over hand up the rope to hang in [param pose] (after a fall).
func haul_to(pose: V2Pose) -> void:
	var from := hip
	cut_fall()
	target = pose.copy()
	for l in V2Pose.LIMBS:
		kinds[l] = (pose.limb(l) as V2Limb).kind
	_tracks.clear()
	_gestures.clear()
	var up := maxf(pose.hip.y - from.y, 0.0)
	var pulls := clampi(ceili(up / 0.9), 2, 5)
	_haul = {"t0": time, "dur": 0.32 * pulls, "from": from, "to": pose.hip, "pulls": pulls}
	exertion = 1.0


func _step_haul() -> void:
	var s := clampf((time - float(_haul.t0)) / float(_haul.dur), 0.0, 1.0)
	var pulls: int = _haul.pulls
	var k := minf(s * pulls, pulls - 0.0001)
	var one := fposmod(k, 1.0)
	# Each pull: reach (still), then heave.
	var heave := smoothstep(0.35, 1.0, one)
	hip = (_haul.from as Vector2).lerp(_haul.to, (floorf(k) + heave) / pulls)
	var left := int(k) % 2 == 0
	for l in V2Pose.LIMBS:
		var side := -1.0 if l in [&"lh", &"lf"] else 1.0
		var works: bool = (l in [&"lh", &"rf"]) == left
		var rel: Vector2
		if l in HANDS:
			var high := 1.12 - 0.62 * heave
			rel = Vector2(side * 0.05, high if works else 0.5)
		else:
			rel = Vector2(side * 0.2, -0.62 + (0.16 * sin(PI * one) if works else 0.0))
		ends[l] = (ends[l] as Vector2).lerp(hip + rel, 0.45)
	if s >= 1.0:
		var pose := target
		_haul = {}
		retarget(pose)
