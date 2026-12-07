class_name SlacklineEdges
extends RefCounted
## The moments at the edges of balance on a slackline, as poses of the person:
## stepping up from the tree and finding your feet (see [method mount]), the
## windmilling save as you tip toward the edge ([method save_layer]) and the
## flourish after a close call ([method catch_layer]), reaching for the far
## tree ([method reach_layer]) and slapping it ([method finish]), and coming
## off: thrown, with a stumble and a breather, or stepping down on purpose
## ([method fall]). [method snap] is how the line whips back when you leave it.
##
## Everything here is a pure function of time and a few numbers, so the screen
## only has to ask "what does the person look like at age t?". A pose is the
## body rig's Dictionary (see SlackPose): drop, sway, lean, torso, yaw,
## arm_l/arm_r, fore_l/fore_r, foot_l/foot_r, head, gaze, flex, and optional
## hand_l/hand_r targets, in figure space (pixels, origin at the feet, +y
## down). Poses are plain Dictionaries here so this file stands alone; any key
## left out is the standing value.
## [method to_climb_pose] turns one into the old climber's pose, so the screen
## can draw it until the body rig's own drawing replaces that.

## How high the ground-level step-up starts below the line, in pixels.
const STEP_UP := 10.0
## Seconds the step-up and finding your feet take.
const MOUNT_TIME := 2.0
## Seconds the figure takes from stepping off to a settled stance, thrown
## and on purpose; the screen holds the result card until [constant
## FALL_CARD_DELAY] but the person keeps recovering underneath it.
const FALL_CARD_DELAY := 1.6


## Relaxed standing (the body rig's default).
static func stand() -> Dictionary:
	return {"drop": 0.0, "sway": 0.0, "lean": 0.0, "torso": 0.0, "shoulders": 0.0, "yaw": 0.0, "back": false,
		"arm_l": 0.22, "arm_r": 0.22, "fore_l": 0.25, "fore_r": 0.25,
		"foot_l": Vector2(-1.6, 0.0), "foot_r": Vector2(1.6, 0.0), "knee_l": 0.0, "knee_r": 0.0,
		"head": 0.0, "gaze": Vector2.ZERO, "flex": 0.0}


## [param over] on top of the standing pose.
static func make(over := {}) -> Dictionary:
	var p := stand()
	for k in over:
		p[k] = over[k]
	return p


## [param a] to [param b] by [param t].
static func mix(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	t = clampf(t, 0.0, 1.0)
	var out := {}
	var keys := {}
	for k in a:
		keys[k] = true
	for k in b:
		keys[k] = true
	var base := stand()
	for k in keys:
		var va = a.get(k, base.get(k))
		var vb = b.get(k, base.get(k))
		if va == null:
			out[k] = vb
		elif vb == null:
			out[k] = va
		elif va is bool:
			out[k] = vb if t >= 0.5 else va
		else:
			out[k] = lerp(va, vb, t)
	return out


## [param base] with only the keys of [param over] moved toward it by [param w]
## (the save, catch and reach layers).
static func overlay(base: Dictionary, over: Dictionary, w: float) -> Dictionary:
	var out := base.duplicate()
	var std := stand()
	for k in over:
		var va = base.get(k, std.get(k))
		var vb = over[k]
		if va == null:
			out[k] = vb
		elif va is bool:
			out[k] = vb if w >= 0.5 else va
		else:
			out[k] = lerp(va, vb, clampf(w, 0.0, 1.0))
	return out


static func smooth(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## 0 before [param a], 1 after [param b], eased between.
static func ramp(x: float, a: float, b: float) -> float:
	return smooth((x - a) / maxf(b - a, 0.0001))


## A bump: 0 outside [a, b], 1 at the middle.
static func bump(x: float, a: float, b: float) -> float:
	return sin(clampf((x - a) / maxf(b - a, 0.0001), 0.0, 1.0) * PI)


# ---------------------------------------------------------------- the mount

## Stepping up from the ground beside the first tree and finding your feet.
## [param age] is seconds since you grabbed the line. Returns {"pose",
## "offset" (how far below the line the body is), "angle", "weight" (0 none ..
## 1 your whole weight on the line, for the line's dip)}.
static func mount(age: float) -> Dictionary:
	var reach := ramp(age, 0.0, 0.3)
	var step := ramp(age, 0.42, 0.8)
	var find := age - 0.8
	var wob := exp(-maxf(find, 0.0) * 2.1) * ramp(age, 0.7, 0.85)
	var settle := ramp(age, 1.0, 1.9)
	# on the ground by the tree: one hand on the trunk behind, a foot lifting
	var pose := make({"yaw": 0.6, "gaze": Vector2(0.4, -0.25), "arm_l": 0.9, "arm_r": 0.3,
		"hand_l": Vector2(-9.0, -26.0 - 4.0 * reach), "fore_r": 0.4,
		"foot_r": Vector2(3.0 + 3.0 * reach, -9.0 * reach * (1.0 - step)),
		"torso": 0.1 * reach, "drop": 2.0 * reach})
	if age < 0.42:
		var o := _offset(Vector2(0, STEP_UP))
		return {"pose": pose, "offset": o, "angle": 0.0, "weight": 0.0}
	# up onto the line: the trailing foot comes up, arms fly wide
	var up := make({"yaw": 0.6, "arm_l": 1.9, "arm_r": 1.9, "fore_l": 0.3, "fore_r": 0.3,
		"foot_l": Vector2(-3.0, -5.0 * (1.0 - ramp(age, 0.66, 0.84))), "foot_r": Vector2(3.0, 0.0),
		"drop": 10.0, "flex": 0.7, "torso": 0.08, "gaze": Vector2(0.9, -0.2)})
	pose = mix(pose, up, step)
	# finding balance: a wobble that dies away, the arms coming down
	var ph := age * 11.0
	var over := make({"yaw": 0.6, "arm_l": 1.55 - 0.45 * settle + 0.45 * wob * sin(ph),
		"arm_r": 1.55 - 0.45 * settle - 0.45 * wob * sin(ph), "fore_l": 0.35, "fore_r": 0.35,
		"drop": lerpf(10.0, 1.5, settle), "sway": 4.0 * wob * sin(ph), "lean": 0.16 * wob * sin(ph + 1.0),
		"flex": 0.6 * wob, "foot_l": Vector2(-3.0, 0.0), "foot_r": Vector2(3.0, 0.0),
		"gaze": Vector2(1.0, -0.15), "head": 0.0})
	pose = mix(pose, over, ramp(age, 0.75, 0.95))
	return {"pose": pose, "offset": _offset(Vector2(0, STEP_UP * (1.0 - step))), "angle": float(pose.lean),
		"weight": ramp(age, 0.5, 0.85)}


static func _offset(v: Vector2) -> Vector2:
	return v


# ---------------------------------------------------------------- the save

## Overrides for the walking pose as you tip toward the edge: windmilling
## arms, the free leg kicked out the other way, hips dropped. Returns {"w"
## (0 nothing .. 1 all of it), "pose"}; blend it over the walking pose with
## [method mix] by "w". [param lean] and [param speed] are the state's.
static func save_layer(lean: float, speed: float, age: float) -> Dictionary:
	var s := signf(lean) if lean != 0.0 else 1.0
	var a := absf(lean)
	var out := clampf(speed * s * 0.25, 0.0, 0.25)
	var w := clampf(ramp(a, 0.5, 0.88) + out * ramp(a, 0.35, 0.6), 0.0, 1.0)
	if w <= 0.001:
		return {"w": 0.0, "pose": {}}
	var ph := age * (9.0 + 6.0 * w)
	var over := {
		"arm_l": 1.95 + 0.8 * sin(ph), "arm_r": 1.95 + 0.8 * sin(ph + PI * 0.92),
		"fore_l": 0.45, "fore_r": 0.45,
		"foot_r": Vector2(-s * (7.0 + 5.0 * w), -4.0 - 3.0 * w), "foot_l": Vector2(s * 1.5, 0.0),
		"drop": 4.0 + 5.0 * w, "sway": -s * 3.0 * w, "torso": -s * 0.34 * w, "head": -s * 0.2 * w,
		"flex": w, "gaze": Vector2(s * 0.2, -0.3)}
	return {"w": w, "pose": over}


## The flourish right after a close call: sink, throw both arms wide, then
## rise. [param age] is seconds since it happened (it lasts [constant
## CATCH_TIME]). Returns {"w", "pose"} like [method save_layer].
const CATCH_TIME := 0.6


static func catch_layer(age: float) -> Dictionary:
	if age < 0.0 or age >= CATCH_TIME:
		return {"w": 0.0, "pose": {}}
	var k := bump(age, 0.0, CATCH_TIME)
	var w := ramp(age, 0.0, 0.07) * (1.0 - ramp(age, CATCH_TIME - 0.22, CATCH_TIME))
	var over := {"arm_l": 1.5, "arm_r": 1.5, "fore_l": 0.1, "fore_r": 0.1, "drop": 11.0 * k,
		"flex": 0.5, "torso": 0.0, "sway": 0.0, "head": 0.0, "gaze": Vector2(0.6, -0.1),
		"foot_l": Vector2(-3.5, 0.0), "foot_r": Vector2(3.5, 0.0)}
	return {"w": w, "pose": over}


# ---------------------------------------------------------------- the end

## Overrides while you reach for the far tree over the last steps
## ([param progress] 0..1).
static func reach_layer(progress: float) -> Dictionary:
	var w := ramp(progress, 0.9, 0.995)
	if w <= 0.001:
		return {"w": 0.0, "pose": {}}
	return {"w": w, "pose": {"hand_r": Vector2(11.0, -29.0), "arm_r": 1.9, "fore_r": 0.2, "lean": 0.1 * w,
		"torso": 0.12, "gaze": Vector2(1.0, -0.3)}}


## Reaching the far tree: the last lunge, a slap on the trunk, a breath
## against it, then turning round to face everybody with arms up, a hop and a
## wave. [param age] is seconds since you arrived. Returns {"pose", "offset",
## "angle", "slap" (when your hand hits the bark)}.
const SLAP_TIME := 0.34


static func finish(age: float) -> Dictionary:
	var lunge := ramp(age, 0.0, SLAP_TIME)
	var lean_on := ramp(age, SLAP_TIME, 0.5) * (1.0 - ramp(age, 0.95, 1.25))
	var turn := ramp(age, 1.0, 1.5)
	var up := ramp(age, 1.1, 1.55)
	var hop := bump(age, 1.35, 1.75)
	var wave := ramp(age, 1.9, 2.1)
	var pose := make({"yaw": lerpf(0.75, 0.0, turn),
		"hand_r": Vector2(10.0 + 3.0 * lunge, -29.0), "arm_l": 0.9 - 0.4 * lunge, "fore_l": 0.3,
		"lean": 0.14 * lunge + 0.05 * lean_on, "torso": 0.12 * lean_on, "drop": 3.0 * lunge * (1.0 - up) + 2.0 * lean_on,
		"head": 0.25 * lean_on * (1.0 - turn), "gaze": Vector2(1.0, -0.3).lerp(Vector2(-0.2, -0.1), turn),
		"foot_r": Vector2(3.0 + 2.0 * lunge, 0.0)})
	# up to cheer: the free hand lets go of the bark
	if up > 0.0:
		var cheer := make({"yaw": lerpf(0.75, 0.0, turn), "arm_l": 2.9, "arm_r": 2.9, "fore_l": 0.15, "fore_r": 0.15,
			"drop": -1.0 * hop, "flex": 0.0, "gaze": Vector2(0.0, -0.15), "head": 0.0,
			"foot_l": Vector2(-3.0, -2.5 * hop), "foot_r": Vector2(3.0, -2.5 * hop)})
		var drop := 6.0 * bump(age, 1.1, 1.4)
		cheer["drop"] = drop
		if wave > 0.0:
			var wv := sin(age * 10.0)
			cheer["arm_l"] = lerpf(2.9, 2.7 + 0.25 * wv, wave)
			cheer["fore_l"] = lerpf(0.15, 0.7 + 0.5 * wv, wave)
			cheer["arm_r"] = lerpf(2.9, 1.9, wave * 0.5)
			cheer["head"] = 0.12 * sin(age * 3.0) * wave
			cheer["drop"] = drop + 0.6 * sin(age * 2.4) * wave
		pose = mix(pose, cheer, up)
	return {"pose": pose, "offset": Vector2(0.0, -3.0 * hop), "angle": float(pose.lean), "slap": SLAP_TIME}


# ---------------------------------------------------------------- coming off

## How a walk ends off the line. [param ctx]: "side" (-1 left, 1 right),
## "speed" (0..1, how hard you were thrown), "height" (pixels from the line
## down to the dirt), "stepped" (true if you stepped off on purpose).
## [param age] is seconds since you came off. Returns {"pose", "offset" (from
## where you were on the line), "angle", "land" (when your feet hit the
## dirt), "air" (still in the air), "done" (age at which you've settled)}.
static func fall(age: float, ctx: Dictionary) -> Dictionary:
	var s := float(ctx.get("side", 1))
	var k := clampf(float(ctx.get("speed", 0.5)), 0.0, 1.0)
	var h := maxf(float(ctx.get("height", 40.0)), 12.0)
	var stepped := bool(ctx.get("stepped", false))
	var prep := 0.34 if stepped else 0.13
	var air := (0.26 + h / 300.0) if stepped else (0.32 + h / 230.0)
	var land := prep + air
	var u := clampf((age - prep) / air, 0.0, 1.0)
	var out_x := (9.0 if stepped else 12.0 + 14.0 * k)
	var x := s * (3.0 * ramp(age, 0.0, prep) + out_x * u)
	var y := h * u * u - (3.0 if stepped else 6.0) * 4.0 * u * (1.0 - u) * (1.0 if age > prep else 0.0)
	var angle := 0.0
	var pose: Dictionary
	var phase := "prep"
	if stepped:
		pose = _step_down(age, s, prep, land, h)
	else:
		pose = _thrown(age, s, k, prep, land)
		var tip := s * (0.5 * ramp(age, 0.0, prep) - 0.35 * ramp(age, prep, land))
		angle = tip * (1.0 - ramp(age, land, land + 0.2))
	if age >= land:
		phase = "land"
		# thrown: the momentum carries you on a stride
		if not stepped:
			x += s * 7.0 * k * ramp(age, land, land + 0.4)
	if age >= prep and age < land:
		phase = "air"
	return {"pose": pose, "offset": Vector2(x, y), "angle": angle, "land": land,
		"air": age >= prep and age < land, "phase": phase, "done": land + 2.2}


## The thrown body: arms flung up as it goes, kicking out, reaching for the
## dirt, a hard landing, a stumbling stride, hands on knees, then dusting off
## and looking back at the line.
static func _thrown(age: float, s: float, k: float, prep: float, land: float) -> Dictionary:
	var loss := ramp(age, 0.0, prep)
	var air := ramp(age, prep, land)
	var hit := bump(age, land, land + 0.22)
	var stride := ramp(age, land + 0.05, land + 0.5)
	var breath := ramp(age, land + 0.5, land + 0.8) * (1.0 - ramp(age, land + 1.1, land + 1.4))
	var rise := ramp(age, land + 1.1, land + 1.5)
	var dust := ramp(age, land + 1.3, land + 1.6)
	var ph := age * 16.0
	var pose := stand()
	# the loss of balance: arms up, the free leg kicking away
	pose = mix(pose, make({"yaw": 0.0, "arm_l": 2.9, "arm_r": 2.7, "fore_l": 0.1, "fore_r": 0.1, "flex": 1.0,
		"foot_r": Vector2(-s * 10.0, -6.0), "foot_l": Vector2(s * 3.0, 0.0), "torso": -s * 0.25,
		"head": -s * 0.3, "gaze": Vector2(s * 0.6, 0.5), "drop": 3.0}), loss)
	# in the air: arms windmilling, legs reaching down for the dirt
	var fly := make({"yaw": 0.0, "arm_l": 2.2 + 0.7 * sin(ph), "arm_r": 2.2 + 0.7 * sin(ph + PI), "fore_l": 0.3,
		"fore_r": 0.3, "flex": 0.9, "foot_l": Vector2(-3.0, 3.0), "foot_r": Vector2(4.0, 4.0 + 2.0 * k),
		"drop": 4.0, "torso": -s * 0.15, "gaze": Vector2(0.0, 0.6), "knee_l": 0.3, "knee_r": 0.3})
	pose = mix(pose, fly, air)
	if age < land:
		return pose
	# the landing: knees buckle, arms out wide for balance
	var after := make({"yaw": 0.0, "arm_l": 1.3, "arm_r": 1.3, "fore_l": 0.7, "fore_r": 0.7, "flex": 0.8,
		"drop": 12.0 * hit + 3.0 * (1.0 - stride), "torso": s * 0.3 * (1.0 - stride), "gaze": Vector2(s * 0.4, 0.5),
		"foot_l": Vector2(-3.0, 0.0), "foot_r": Vector2(s * 8.0 * (1.0 - stride) * k + 3.0, -3.0 * bump(age, land + 0.1, land + 0.45))})
	pose = mix(pose, after, ramp(age, land, land + 0.05))
	# a breather: hands on knees
	var knees := make({"yaw": -s * 0.6, "drop": 9.0, "torso": 0.45, "hand_l": Vector2(-4.0, -13.0),
		"hand_r": Vector2(4.0, -13.0), "head": 0.0, "flex": 0.2, "gaze": Vector2(0.0, 0.7),
		"foot_l": Vector2(-4.0, 0.0), "foot_r": Vector2(4.0, 0.0)})
	knees["drop"] = 9.0 + 1.2 * sin(age * 7.0)
	pose = mix(pose, knees, breath)
	# up again: brush off the shorts, look back at the line
	var pat := sin(age * 11.0)
	var tidy := make({"yaw": -s * 0.75, "drop": 0.0, "arm_l": 0.3, "arm_r": 0.35, "hand_r": Vector2(5.0, -12.0 + 2.5 * pat),
		"hand_l": Vector2(-5.0, -12.0 - 2.5 * pat), "fore_r": 0.6, "head": -s * 0.12 * sin(age * 2.5),
		"gaze": Vector2(-s * 0.8, -0.45), "flex": 0.0})
	if rise > 0.0:
		var calm := mix(tidy, make({"yaw": -s * 0.75, "arm_l": 0.25, "arm_r": 0.25, "head": 0.1 * sin(age * 2.0),
			"gaze": Vector2(-s * 0.8, -0.45)}), ramp(age, land + 1.8, land + 2.1))
		pose = mix(pose, calm, rise)
	return pose


## Stepping down on purpose: arms low and easy, weight over, the lead foot
## reaching over the edge, then a soft landing and a look back.
static func _step_down(age: float, s: float, prep: float, land: float, h: float) -> Dictionary:
	var shift := ramp(age, 0.0, prep * 0.6)
	var reach := ramp(age, prep * 0.4, prep)
	var air := ramp(age, prep, land)
	var soft := bump(age, land, land + 0.3)
	var turn := ramp(age, land + 0.45, land + 0.95)
	var pose := make({"yaw": 0.0, "arm_l": 0.5 + 0.4 * shift, "arm_r": 0.5 + 0.4 * shift, "sway": s * 3.0 * shift,
		"torso": s * 0.12 * shift, "foot_r": Vector2(s * 9.0 * reach, 8.0 * reach * (1.0 - air)), "foot_l": Vector2(-s * 1.0, 0.0),
		"drop": 2.0 * shift, "gaze": Vector2(s * 0.5, 0.5)})
	if air > 0.0:
		var fall_p := make({"arm_l": 0.9, "arm_r": 0.9, "fore_l": 0.5, "fore_r": 0.5, "foot_l": Vector2(-2.0, 4.0),
			"foot_r": Vector2(3.0, 5.0), "drop": 1.0, "gaze": Vector2(s * 0.3, 0.6)})
		pose = mix(pose, fall_p, air)
	if age >= land:
		var down := make({"arm_l": 0.8, "arm_r": 0.8, "fore_l": 0.6, "fore_r": 0.6, "drop": 8.0 * soft,
			"torso": 0.1 * soft, "gaze": Vector2(0.0, 0.3), "foot_l": Vector2(-3.0, 0.0), "foot_r": Vector2(3.0, 0.0)})
		pose = mix(pose, down, ramp(age, land, land + 0.04))
		var look := make({"yaw": -s * 0.7, "arm_l": 0.25, "arm_r": 0.25, "gaze": Vector2(-s * 0.8, -0.4),
			"head": -s * 0.1 * sin(age * 2.2)})
		pose = mix(pose, look, turn)
	return pose


# ---------------------------------------------------------------- the line

## How the webbing springs back when you leave it: the dip you left in it
## (1 = fully sagging under you) at [param age] seconds after. It overshoots
## the other way once, then rings down.
static func snap(age: float) -> float:
	if age < 0.0:
		return 1.0
	return exp(-age * 4.2) * cos(age * 24.0)


# ---------------------------------------------------------------- drawing it

## The old climber's pose (hr/hl/fr/fl/lean/tilt, relative to a sprite whose
## feet are at y 22), for [param pose]. Also returns what the sprite needs
## that those keys can't say: "shift" (Vector2, move the sprite by this) and
## "squash".
static func to_climb_pose(pose: Dictionary) -> Dictionary:
	var drop := float(pose.get("drop", 0.0))
	var arm_l := float(pose.get("arm_l", 0.22))
	var arm_r := float(pose.get("arm_r", 0.22))
	var out := {
		"hr": _hand(pose.get("hand_r"), arm_r, float(pose.get("fore_r", 0.25)), 1.0, drop),
		"hl": _hand(pose.get("hand_l"), arm_l, float(pose.get("fore_l", 0.25)), -1.0, drop),
		"fr": Vector2(0, 22.0 - drop) + _foot(pose.get("foot_r", Vector2(1.6, 0.0))),
		"fl": Vector2(0, 22.0 - drop) + _foot(pose.get("foot_l", Vector2(-1.6, 0.0))),
		"lean": 0,
	}
	out["fr"].x = clampf(out["fr"].x, -14.0, 14.0)
	out["fl"].x = clampf(out["fl"].x, -14.0, 14.0)
	out["tilt"] = clampf(float(pose.get("torso", 0.0)) * 5.0, -2.0, 2.0)
	return {"pose": out, "shift": Vector2(float(pose.get("sway", 0.0)), drop)}


static func _foot(v: Variant) -> Vector2:
	return Vector2(v.x, v.y) if v is Vector2 else Vector2.ZERO


## A hand in the old pose's space: the target if there is one, else out from
## the shoulder at the arm's angle.
static func _hand(target: Variant, arm: float, fore: float, side: float, drop: float) -> Vector2:
	if target is Vector2:
		return Vector2(target.x, target.y + 22.0 - drop)
	var length := 12.0 * (1.0 - 0.3 * clampf(fore / 2.6, 0.0, 1.0))
	return Vector2(side * (4.0 + length * sin(arm) + 3.0 * arm / PI), -7.0 + length * cos(arm))
