class_name SlacklineEdges
extends RefCounted
## The moments at either end of a slackline walk, as poses of the person seen
## from behind: getting up onto the line and finding your feet ([method
## mount]), a hand on the far tree, a turn and a cheer ([method finish]), and
## coming off, thrown or stepping down on purpose ([method fall]); and the
## little rise after a close call ([method catch_layer]).
##
## Everything here is a pure function of time and a few numbers, so the screen
## only has to ask "what does the person look like at age t?". Poses are
## SlackPose dictionaries, and offsets are in the same figure pixels (a person
## is 40 tall), +y down.

## Seconds getting up and finding your feet take.
const MOUNT_TIME := 2.0
## Seconds before the results card: after a fall, and after a crossing, so the
## hand on the bark, the turn and the arms going up are seen.
const FALL_CARD_DELAY := 1.6
const FINISH_CARD_DELAY := 2.0
## When your hands reach the bark, and how long the rise after a save lasts.
const SLAP_TIME := 0.34
const CATCH_TIME := 0.6


static func smooth(t: float) -> float:
	return smoothstep(0.0, 1.0, t)


## 0 before [param a], 1 after [param b], eased between.
static func ramp(x: float, a: float, b: float) -> float:
	return smooth((x - a) / maxf(b - a, 0.0001))


## A bump: 0 outside [a, b], 1 at the middle.
static func bump(x: float, a: float, b: float) -> float:
	return sin(clampf((x - a) / maxf(b - a, 0.0001), 0.0, 1.0) * PI)


## [param base] with only the keys of [param over] moved toward it by [param w].
static func overlay(base: Dictionary, over: Dictionary, w: float) -> Dictionary:
	var out := base.duplicate()
	for k in over:
		var from: Variant = base.get(k)
		if from == null or from is bool:
			if w >= 0.5:
				out[k] = over[k]
		else:
			out[k] = lerp(from, over[k], clampf(w, 0.0, 1.0))
	return out


# ---------------------------------------------------------------- the mount

## Up onto the line from the ground beside it. [param age] is seconds since you
## started, [param height] the line's height off the ground (figure pixels).
## Returns {"pose", "offset" (from standing on the line), "weight" (0..1 of
## yours on the line, for its dip)}.
static func mount(age: float, height: float) -> Dictionary:
	var crouch := ramp(age, 0.15, 0.45) * (1.0 - ramp(age, 0.48, 0.62))
	var fly := clampf((age - 0.5) / 0.36, 0.0, 1.0)
	var from := Vector2(-15.0, height)
	var pose := SlackPose.make({"back": true, "inline": true, "drop": 11.0 * crouch, "knee_l": crouch, "knee_r": crouch,
		"arm_l": 0.3 + 0.3 * crouch, "fore_l": 0.3, "hand_r": Vector2(13.0, maxf(-height, -36.0)),
		"foot_l": Vector2(-2.4, 0.0), "foot_r": Vector2(2.4, 0.0)})
	if fly <= 0.0:
		return {"pose": pose, "offset": from, "weight": 0.35 * crouch}
	if fly < 1.0:
		var up := sin(fly * PI)
		return {"pose": SlackPose.make({"back": true, "inline": true, "drop": 2.0 + 6.0 * fly, "arm_l": 1.0 + 0.9 * fly, "arm_r": 1.0 + 0.9 * fly,
			"fore_l": 0.3, "fore_r": 0.3, "foot_l": Vector2(-1.6, -3.0 * up), "foot_r": Vector2(1.6, -5.0 * up), "knee_l": 0.8, "knee_r": 0.8, "flex": 0.4}),
			"offset": from.lerp(Vector2.ZERO, fly) - Vector2(0, up * (7.0 + height * 0.2)), "weight": 0.0}
	# landed: it shakes under you, and settles as you do
	var find := age - 0.86
	var wob := exp(-find * 2.6)
	var ph := find * 11.0
	var settle := ramp(age, 1.0, 1.9)
	var tilt := 0.6 * wob * sin(ph)
	return {"pose": SlackPose.make({"back": true, "inline": true, "drop": lerpf(9.0, 1.2, settle), "knee_l": 1.0 - settle, "knee_r": 1.0 - settle,
		"arm_l": SlackBalance.ARMS_OUT + tilt, "arm_r": SlackBalance.ARMS_OUT - tilt, "fore_l": 0.2, "fore_r": 0.2,
		"sway": 3.0 * wob * sin(ph + 0.6), "lean": 0.2 * wob * sin(ph), "head": -0.1 * wob * sin(ph), "flex": 0.5 * wob,
		"foot_l": Vector2(-0.7, 0.6), "foot_r": Vector2(1.0, -1.2)}),
		"offset": Vector2.ZERO, "weight": ramp(age, 0.86, 1.0) + 0.7 * wob * absf(cos(ph))}


# ---------------------------------------------------------------- the save

## The breath after a close call: sink, throw both arms wide, then rise.
## [param age] is seconds since. Returns {"w" (how much of it), "pose"}.
static func catch_layer(age: float) -> Dictionary:
	if age < 0.0 or age >= CATCH_TIME:
		return {"w": 0.0, "pose": {}}
	return {"w": bump(age, 0.0, CATCH_TIME), "pose": {"drop": 7.0, "arm_l": 1.75, "arm_r": 1.75, "fore_l": 0.1, "fore_r": 0.1, "flex": 0.3}}


## Tipping right off toward [param side], [param t] of the way gone (0..1): the
## far foot comes off the line and the arms go round. Laid over the balance.
static func slip(t: float, side: int) -> Dictionary:
	var wheel := t * 9.0
	var kick := smoothstep(0.0, 0.7, t)
	var high := Vector2(-side * (3.0 + 8.0 * kick), -7.0 * kick)
	return {"drop": 2.0 + 3.0 * t, "arm_l": 1.6 + 0.9 * sin(wheel), "arm_r": 1.6 + 0.9 * sin(wheel + 2.0), "fore_l": 0.2, "fore_r": 0.2,
		"foot_l": high if side < 0 else Vector2(0.4, 0.0), "foot_r": high if side > 0 else Vector2(-0.4, 0.0), "flex": 0.0}


# ---------------------------------------------------------------- the finish

## The far tree: both hands on the bark, a breather, then round to face the
## way you came with your arms up, and a wave. [param behind] is false if you
## arrived backwards. Returns {"pose", "offset"}.
static func finish(age: float, behind := true) -> Dictionary:
	var reach := ramp(age, 0.0, SLAP_TIME)
	var turn := ramp(age, 0.8, 1.25) if behind else 1.0
	var up := ramp(age, 1.1, 1.5)
	var hop := bump(age, 1.4, 1.8)
	var base := {"back": true, "inline": true, "foot_l": Vector2(-1.2, 0.0), "foot_r": Vector2(1.2, 0.0)}
	if turn < 0.5:
		var hold := base.duplicate()
		hold.merge({"yaw": turn * 2.0, "drop": 2.0 * reach + 2.5 * bump(age, 0.3, 0.9), "head": 0.0,
			"arm_l": SlackBalance.ARMS_OUT, "arm_r": SlackBalance.ARMS_OUT}, true)
		if turn < 0.1:
			hold["hand_l"] = Vector2(-13.0, -29.0).lerp(Vector2(-9.5, -41.0), reach)
			hold["hand_r"] = Vector2(13.0, -29.0).lerp(Vector2(9.5, -41.0), reach)
		return {"pose": SlackPose.make(hold), "offset": Vector2.ZERO}
	var wave := ramp(age, 1.9, 2.1)
	var wv := sin(age * 10.0)
	var cheer := base.duplicate()
	cheer.merge({"back": false, "yaw": (1.0 - turn) * 2.0, "arm_l": lerpf(1.3, 2.55, up), "arm_r": lerpf(lerpf(1.3, 2.55, up), 1.5, wave),
		"fore_l": lerpf(0.15, 0.6 + 0.5 * wv, wave), "fore_r": 0.15, "drop": 5.0 * bump(age, 1.05, 1.4), "head": 0.1 * sin(age * 3.0) * wave,
		"foot_l": Vector2(1.4, -2.5 * hop), "foot_r": Vector2(-1.4, -2.5 * hop)}, true)
	return {"pose": SlackPose.make(cheer), "offset": Vector2(0.0, -4.0 * hop)}


# ---------------------------------------------------------------- coming off

## How a walk ends off the line. [param ctx]: "side" (-1 left, 1 right),
## "speed" (0..1, how hard you were thrown), "height" (the line's, in figure
## pixels), "stepped" (true if you stepped off on purpose), "front" (true if
## you were walking backwards, facing us). [param age] is
## seconds since you came off. Returns {"pose", "offset" (from where you stood),
## "land" (when your feet hit the dirt), "air" (still in the air), "done" (age
## at which you've settled)}.
static func fall(age: float, ctx: Dictionary) -> Dictionary:
	var s := float(ctx.get("side", 1))
	var k := clampf(float(ctx.get("speed", 0.5)), 0.0, 1.0)
	var h := maxf(float(ctx.get("height", 24.0)), 8.0)
	var stepped := bool(ctx.get("stepped", false))
	var prep := 0.3 if stepped else 0.12
	var air := 0.24 + h / (170.0 if stepped else 130.0)
	var land := prep + air
	var u := clampf((age - prep) / air, 0.0, 1.0)
	var x := s * (3.0 * ramp(age, 0.0, prep) + (12.0 if stepped else 15.0 + 10.0 * k) * u)
	var y := h * u * u - (3.0 if stepped else 5.0) * 4.0 * u * (1.0 - u)
	var pose: Dictionary
	if stepped:
		pose = _step_down(age, s, prep, land)
	else:
		pose = _thrown(age, s, k, prep, land)
		# the momentum carries you on a stride
		x += s * 8.0 * k * ramp(age, land, land + 0.4)
		pose["roll"] = s * (0.75 * ramp(age, 0.0, prep) - 0.45 * ramp(age, prep, land)) * (1.0 - ramp(age, land, land + 0.2))
	if ctx.get("front", false) and pose.back:
		pose = _from_front(pose)
	return {"pose": pose, "offset": Vector2(x, y), "land": land, "air": age >= prep and age < land, "done": land + 2.2}


## [param pose], drawn from behind, as it looks from in front: the same shape on
## the screen, so what was the left arm is now the right.
static func _from_front(pose: Dictionary) -> Dictionary:
	var out := pose.duplicate()
	out["back"] = false
	for part in ["arm", "fore", "hand", "foot", "knee"]:
		for side: String in ["l", "r"]:
			var from := "%s_%s" % [part, "r" if side == "l" else "l"]
			var to := "%s_%s" % [part, side]
			if pose.has(from):
				out[to] = pose[from]
			else:
				out.erase(to)
	return out


## Thrown: arms flung up as you go, a leg kicking out, feet reaching for the
## dirt, a hard landing and a stumble, hands on knees, then up to look back at
## the line.
static func _thrown(age: float, s: float, k: float, prep: float, land: float) -> Dictionary:
	var ph := age * 16.0
	var out := {"back": true, "inline": true}
	if age < land:
		var fly := ramp(age, prep, land)
		out.merge({"arm_l": lerpf(2.7, 1.9 + 0.7 * sin(ph), fly), "arm_r": lerpf(2.7, 1.9 + 0.7 * sin(ph + PI), fly), "fore_l": 0.2, "fore_r": 0.2, "flex": 1.0,
			"foot_l": Vector2(-3.0 - (9.0 if s > 0.0 else 0.0) * (1.0 - fly), -4.0 * (1.0 - fly) + 2.0 * fly),
			"foot_r": Vector2(3.0 + (9.0 if s < 0.0 else 0.0) * (1.0 - fly), -4.0 * (1.0 - fly) + 2.0 * fly),
			"drop": 4.0, "knee_l": 0.6, "knee_r": 0.6}, true)
		return SlackPose.make(out)
	var hit := bump(age, land, land + 0.26)
	var stride := ramp(age, land + 0.05, land + 0.5)
	out.merge({"arm_l": 1.4 - 0.7 * stride, "arm_r": 1.4 - 0.7 * stride, "fore_l": 0.6, "fore_r": 0.6, "flex": 0.8, "drop": 12.0 * hit + 2.0 * (1.0 - stride),
		"torso": s * 0.35 * (1.0 - stride), "foot_l": Vector2(-3.4, -4.0 * k * bump(age, land + 0.1, land + 0.4) * float(s < 0.0)),
		"foot_r": Vector2(3.4, -4.0 * k * bump(age, land + 0.1, land + 0.4) * float(s > 0.0)), "knee_l": hit, "knee_r": hit}, true)
	var pose := SlackPose.make(out)
	# a breather, hands on knees
	var knees := SlackPose.make({"back": true, "inline": true, "drop": 8.0 + sin(age * 7.0), "arm_l": 0.35, "arm_r": 0.35, "fore_l": 0.1, "fore_r": 0.1, "head": 0.0,
		"foot_l": Vector2(-4.2, 0.0), "foot_r": Vector2(4.2, 0.0), "knee_l": 0.5, "knee_r": 0.5})
	pose = SlackPose.blend(pose, knees, ramp(age, land + 0.45, land + 0.75))
	# and round to look back at the line
	var look := SlackPose.make({"yaw": -s * 0.7, "arm_l": 0.3, "arm_r": 0.3, "head": 0.08 * sin(age * 2.4), "gaze": Vector2(-s * 0.8, -0.5),
		"foot_l": Vector2(-2.6, 0.0), "foot_r": Vector2(2.6, 0.0)})
	return SlackPose.blend(pose, look, ramp(age, land + 1.1, land + 1.5))


## Stepping down on purpose: weight over, the lead foot out over the edge, a
## soft landing and a look back.
static func _step_down(age: float, s: float, prep: float, land: float) -> Dictionary:
	var reach := ramp(age, 0.05, prep)
	var air := ramp(age, prep, land)
	var soft := bump(age, land, land + 0.3)
	var lead := "foot_r" if s > 0.0 else "foot_l"
	var pose := SlackPose.make({"back": true, "inline": true, "arm_l": 1.2, "arm_r": 1.2, "fore_l": 0.3, "fore_r": 0.3, "sway": s * 2.0 * reach, "torso": s * 0.1 * reach,
		"drop": 3.0 * reach * (1.0 - air) + 8.0 * soft, "knee_l": soft, "knee_r": soft})
	pose[lead] = Vector2(s * 8.0, 4.0) * reach * (1.0 - air) + Vector2(s * 2.0, 0.0)
	if age < land:
		return pose
	var look := SlackPose.make({"yaw": -s * 0.7, "arm_l": 0.25, "arm_r": 0.25, "gaze": Vector2(-s * 0.8, -0.4), "head": -s * 0.08 * sin(age * 2.2)})
	return SlackPose.blend(pose, look, ramp(age, land + 0.45, land + 0.95))
