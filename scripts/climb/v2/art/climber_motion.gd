class_name ClimberMotion
extends RefCounted
## The climber's animation: what the drawn body is doing between the poses
## the body system commits. It never changes the session and nothing waits
## for it; every new pose or event retargets from wherever the drawing is.
##
## How a move plays (see [method retarget]):
## - the hips lead: they start toward the new position first, the legs
##   pushing the body up, while the hand that moves leaves a beat later;
## - the hand travels on an arc and arrives fast with a hard stop (no
##   ease-out mush), the shoulders sag a touch at the latch (a deadpoint),
##   then the feet step up one at a time;
## - big reaches dip first; dynos crouch, launch, cut the feet loose and
##   swing back in.
## Limbs that stay on their holds stay exactly there.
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
const BEND_TIME := 0.15
## Farther than this (metres) and a change is a cut, not a move.
const SNAP_DIST := 3.0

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

## Key (a limb or &"hip") -> {pts: Array[Vector2], at: Array[float], arc: Vector2}.
var _tracks := {}
## Limb -> {pts, at, rel (&"hip" | &"base"), env}.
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
	for l in V2Pose.LIMBS:
		kinds[l] = (pose.limb(l) as V2Limb).kind
	if not _fall.is_empty():
		return
	_haul = {}
	var now := time
	var hand: StringName = move.hand if move and move.to else &""
	var lunge := move != null and (move.has_tag("lunge") or move.reach > 0.88)
	var dyno := move != null and move.has_tag("dyno")
	var dip := 0.0
	var anticipation := 0.0
	if dyno:
		dip = 0.12
		anticipation = 0.25
	elif lunge:
		dip = 0.06
		anticipation = 0.18
	var latch := now
	if hand != &"" and _moved(hand, goal):
		var d := _current(hand).distance_to(goal[hand])
		var start := now + anticipation + (0.08 if not dyno else 0.18)
		var dur := clampf(0.16 + d * 0.2, 0.2, 0.34)
		if lunge:
			dur = 0.3
		if dyno:
			dur = 0.24
		latch = start + dur
		var side := -1.0 if hand == &"lh" else 1.0
		var arc := Vector2(side * clampf(d * 0.12, 0.03, 0.1), 0.02)
		_track(hand, [_current(hand), _current(hand), goal[hand]], [now, start, latch], arc)
		_event(latch, {"kind": "latch", "hand": hand, "big": lunge or dyno})
		# The hips lead and arrive with the hand, dipping first on a big one.
		var h0 := _current(&"hip")
		if dip > 0.0:
			var low := h0 + Vector2(0, -dip)
			_track(&"hip", [h0, low, low, pose.hip], [now, now + anticipation * 0.85, now + anticipation, latch - 0.02], Vector2.ZERO)
		else:
			_track(&"hip", [h0, pose.hip], [now, latch - 0.03], Vector2.ZERO)
		# The other hand: if it changes too (a match), after this one.
		var other: StringName = &"rh" if hand == &"lh" else &"lh"
		if _moved(other, goal):
			_track(other, [_current(other), goal[other]], [latch + 0.05, latch + 0.3], Vector2(0, 0.03))
		# Feet step up after the latch, one at a time; a dyno cuts them loose first.
		var step_at := latch + 0.05
		for f in FEET:
			var fside := -1.0 if f == &"lf" else 1.0
			if dyno:
				var loose: Vector2 = pose.hip + Vector2(fside * 0.12, -0.86)
				_track(f, [_current(f), _current(f), loose, loose, goal[f]],
					[now, latch - 0.06, latch + 0.12, latch + 0.3 + (0.12 if f == &"rf" else 0.0), latch + 0.55 + (0.12 if f == &"rf" else 0.0)], Vector2(0, 0.06))
			elif _moved(f, goal):
				_track(f, [_current(f), goal[f]], [step_at, step_at + 0.18], Vector2(fside * 0.02, 0.05))
				_event(step_at + 0.18, {"kind": "foot", "limb": f})
				step_at += 0.13
		if move.load:
			load = move.load.duplicate()
	else:
		# Any other change (a hand off to the rope or the rack, a stance, a
		# hip shift): everything eases over, hands a little behind the hips.
		var h0 := _current(&"hip")
		if h0.distance_to(pose.hip) > 0.004:
			_track(&"hip", [h0, pose.hip], [now, now + 0.28], Vector2.ZERO)
		var delay := 0.04
		for l in V2Pose.LIMBS:
			if _moved(l, goal):
				var lift := Vector2(0, 0.03) if l in FEET else Vector2((-1.0 if l == &"lh" else 1.0) * 0.03, 0.03)
				_track(l, [_current(l), goal[l]], [now + delay, now + delay + 0.24], lift)
				delay += 0.06
	lean_goal = Vector2.ZERO


func _moved(l: StringName, goal: Dictionary) -> bool:
	return _track_end(l).distance_to(goal[l]) > 0.004


func _track_end(key: StringName) -> Vector2:
	if _tracks.has(key):
		var pts: Array = _tracks[key].pts
		return pts[pts.size() - 1]
	return hip if key == &"hip" else ends[key]


func _current(key: StringName) -> Vector2:
	return _eval(key) if _tracks.has(key) else (hip if key == &"hip" else ends[key])


func _track(key: StringName, pts: Array, at: Array, arc: Vector2) -> void:
	_tracks[key] = {"pts": pts, "at": at, "arc": arc}


func _event(at: float, e: Dictionary) -> void:
	e["at"] = at
	_events.append(e)
	_events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)


## Where [param key]'s track is now.
func _eval(key: StringName) -> Vector2:
	var tr: Dictionary = _tracks[key]
	var pts: Array = tr.pts
	var at: Array = tr.at
	if time <= at[0]:
		return pts[0]
	var last := pts.size() - 1
	if time >= at[last]:
		return pts[last]
	for i in last:
		if time <= at[i + 1]:
			var span: float = at[i + 1] - at[i]
			var s: float = 1.0 if span <= 0.0 else (time - float(at[i])) / span
			var e := _ease(key, s)
			var p: Vector2 = (pts[i] as Vector2).lerp(pts[i + 1], e)
			if last == 1 or i == last - 1:
				p += (tr.arc as Vector2) * sin(PI * s)
			return p
	return pts[last]


## Hands and feet come in fast and stop hard; the hips ease in and out.
func _ease(key: StringName, s: float) -> float:
	if key == &"hip":
		return s * s * (3.0 - 2.0 * s)
	# Slow off the hold, quick into the next: velocity peaks near arrival.
	return s * s * (2.2 - 1.2 * s)


## Plays [param pts] (offsets from the hips or from the limb's own end) on
## [param l] over [param dur] seconds, easing in from and back to where the
## limb belongs.
func gesture(l: StringName, pts: Array, dur: float, rel: StringName = &"hip", delay := 0.0) -> void:
	var at: Array = []
	for i in pts.size():
		at.append(time + delay + dur * float(i) / maxf(pts.size() - 1, 1))
	_gestures[l] = {"pts": pts, "at": at, "rel": rel, "start": time + delay, "end": time + delay + dur}


func gesturing(l: StringName) -> bool:
	return _gestures.has(l)


func _gesture_pos(l: StringName, base: Vector2) -> Vector2:
	var g: Dictionary = _gestures[l]
	var pts: Array = g.pts
	var at: Array = g.at
	var origin: Vector2 = hip if g.rel == &"hip" else base
	var p: Vector2 = origin + (pts[pts.size() - 1] as Vector2)
	if time <= at[0]:
		p = origin + (pts[0] as Vector2)
	else:
		for i in pts.size() - 1:
			if time <= at[i + 1]:
				var s: float = (time - float(at[i])) / maxf(float(at[i + 1]) - float(at[i]), 0.001)
				s = s * s * (3.0 - 2.0 * s)
				p = origin + (pts[i] as Vector2).lerp(pts[i + 1], s)
				break
	# Ease in from and out to the limb's own place.
	var env := clampf((time - float(g.start)) / 0.1, 0.0, 1.0) * clampf((float(g.end) - time) / 0.12 + 0.0, 0.0, 1.0)
	if g.rel == &"base":
		env = 1.0
	env = env * env * (3.0 - 2.0 * env)
	return base.lerp(p, env)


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
const FEET_CAUSES := ["feet", "wet", "fear", "sequence"]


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


## The torso's lean back during a fall (radians).
func fall_tilt() -> float:
	if _fall.is_empty():
		return 0.0
	var t := time - float(_fall.t0)
	var full := 0.22 + 0.2 * float(_fall.big)
	if t < float(_fall.peel):
		return full * smoothstep(0.3, 1.0, t / float(_fall.peel))
	var after := t - float(_fall.peel) - float(_fall.free)
	if after < 0.0:
		return full
	return full * clampf(1.0 - after / 0.5, 0.0, 1.0)


## Advances [param delta] seconds.
func step(delta: float) -> void:
	time += delta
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
	# Joints swap their bend over BEND_TIME, never in one frame.
	for l in V2Pose.LIMBS:
		bend[l] = move_toward(bend[l], bend_goal[l], delta * 2.0 / BEND_TIME)
	if target:
		twist = move_toward(twist, float(target.facing) * 0.85, delta * 3.0)
	# Deadpoint sag, the hip nudge toward an aimed shift, the look.
	var sdt := minf(delta, 0.05)
	_sag_v += (-_sag * 160.0 - _sag_v * 2.0 * sqrt(160.0)) * sdt
	_sag += _sag_v * sdt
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
			_sag_v += Vector2(0, -0.32 if e.big else -0.18)
			exertion = minf(exertion + (0.35 if e.big else 0.12), 1.0)
			fx.append({"pos": ends[e.hand], "kind": "chalk", "size": 1.2 if e.big else 0.7, "limb": e.hand})
		"foot":
			fx.append({"pos": ends[e.limb], "kind": "grit", "size": 0.5, "limb": e.limb})
		"slip":
			# The weight drops onto whatever held.
			_sag_v += Vector2(0, -4.0)
			exertion = 1.0
			fx.append({"pos": ends[e.limb], "kind": "grit", "size": 1.8, "limb": e.limb})
			fx.append({"pos": ends[e.limb], "kind": "dust", "size": 0.8})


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
	rig.hip = hip + _sag + (lean if _fall.is_empty() else Vector2.ZERO) + Vector2(0, -0.025 * float(signs.get("hip_sag", 0.0)))
	for l in V2Pose.LIMBS:
		var e: Vector2 = ends[l]
		if _gestures.has(l):
			e = _gesture_pos(l, e)
		rig.ends[l] = e
	rig.twist = twist
	rig.look = look
	rig.breath = breath()
	rig.hunch = maxf(clampf((pump - 0.45) / 0.55, 0.0, 1.0) * 0.8, float(signs.get("bonked", 0.0)))
	rig.torso_tilt = fall_tilt()
	for l in V2Pose.LIMBS:
		rig.bend[l] = bend[l]
		var push := tremor(l)
		var wing := float(signs.get("chicken_wing", clampf((pump - 0.55) / 0.45, 0.0, 1.0)))
		if l in HANDS and wing > 0.0:
			# Chicken wings: the elbows creep out as the forearms go.
			push += Vector2((-1.0 if l == &"lh" else 1.0) * wing * 0.032, 0.01 * wing)
		rig.joint_push[l] = push
	rig.solve()


## Works out the bends the limbs want now and eases toward them.
func update_bends(tags: PackedStringArray) -> void:
	var rig := _bend_rig()
	for l in V2Pose.LIMBS:
		bend_goal[l] = rig.bend_wanted(l, tags)


func _bend_rig() -> ClimberRig:
	_bend_scratch.hip = hip
	_bend_scratch.twist = twist
	for l in V2Pose.LIMBS:
		_bend_scratch.ends[l] = ends[l]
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
