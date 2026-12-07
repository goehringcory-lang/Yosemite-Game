class_name SlackTrickPoses
extends RefCounted
## How each static trick looks, moment by moment. A trick is three beats: down
## into it (the first ~18% of its time), held, and back up (the last ~18%),
## and every pose here is made to be blended with that envelope so nobody
## pops in or out of a position.
##
## Two forms of the same pose:
## Poses are SlackPose dictionaries (the slackliner body rig's keys: drop,
## yaw, arm_l/arm_r, hand_l/hand_r, foot_l/foot_r, knee_l/knee_r, head, gaze,
## flex, and "roll" for lying; sitting is drop 18.4, which puts the pelvis on
## the line). [method held] is the trick's full pose at a moment, for the
## screen to blend over the balancing body with [method envelope];
## [method pose] is that already blended from standing.
## [param t] is trick_age / trick.time and [param time] is the screen's
## running clock for the little tremors.

const IN := 0.18
const OUT := 0.82


## 0 standing .. 1 fully in the trick, easing in and out at the ends.
static func envelope(t: float) -> float:
	var up := smoothstep(0.0, IN, t)
	var down := 1.0 - smoothstep(OUT, 1.0, t)
	return minf(up, down)


## 0 .. 1 across [param from]..[param to] of the trick's clock (for a turn).
static func span(t: float, from: float, to: float) -> float:
	return smoothstep(from, to, t)


## The held pose of a trick (before the envelope), or empty for an unknown id.
static func held(id: String, t: float, time: float) -> Dictionary:
	var shake := sin(time * 11.0)
	match id:
		"drop_knee":
			return {"drop": 9.0, "yaw": 0.6, "foot_r": Vector2(5, 0), "foot_l": Vector2(-9, -3), "knee_l": 0.8,
				"arm_l": 1.25, "arm_r": 1.0, "fore_l": 0.3, "fore_r": 0.3, "flex": 0.25}
		"sit":
			return {"drop": 18.4, "foot_l": Vector2(-10, -2), "foot_r": Vector2(10, -2),
				"knee_l": 0.5, "knee_r": 0.5, "arm_l": 0.6, "arm_r": 0.6, "fore_l": 0.7, "fore_r": 0.7,
				"torso": -0.05, "head": 0.0}
		"one_foot":
			return {"yaw": 0.3, "foot_l": Vector2(0, 0), "foot_r": Vector2(4, -14), "knee_r": 0.7, "sway": -1.5,
				"arm_l": 1.55 + shake * 0.1, "arm_r": 1.45 - shake * 0.1, "fore_l": 0.2, "fore_r": 0.2, "flex": 0.5}
		"foot_plant":
			return {"foot_l": Vector2(0, 0), "foot_r": Vector2(-2, -12), "knee_r": 1.0, "sway": 1.0,
				"arm_l": 2.9, "arm_r": 2.9, "fore_l": 1.1, "fore_r": 1.1, "flex": 0.45, "head": 0.0}
		"kneel_free":
			return {"drop": 14.0, "foot_l": Vector2(-5, -3), "foot_r": Vector2(5, -3), "knee_l": 0.9, "knee_r": 0.9,
				"hand_l": Vector2(5, -22), "hand_r": Vector2(-5, -22), "arm_l": 0.5, "arm_r": 0.5,
				"fore_l": 2.4, "fore_r": 2.4, "flex": 0.5}
		"buddha":
			return {"drop": 18.4, "foot_l": Vector2(7, -3), "foot_r": Vector2(-7, -3),
				"knee_l": 1.0, "knee_r": 1.0, "hand_l": Vector2(3, -9), "hand_r": Vector2(-3, -9),
				"arm_l": 0.45, "arm_r": 0.45, "fore_l": 1.5, "fore_r": 1.5, "torso": 0.04, "head": 0.03}
		"turnaround":
			# a pivot: face-on to the line's far end, through the back, to the front again
			var turn := span(t, 0.2, 0.78)
			return {"drop": 3.0, "yaw": lerpf(0.75, -0.75, turn), "back": turn > 0.35 and turn < 0.65,
				"arm_l": 1.3, "arm_r": 1.3, "fore_l": 0.3, "fore_r": 0.3, "flex": 0.35}
		"exposure":
			# a slow turn, then the long look down past your feet
			var turn := span(t, 0.2, 0.62)
			var look := span(t, 0.6, 0.78)
			return {"drop": 4.0, "yaw": lerpf(0.75, -0.75, turn), "back": turn > 0.4 and turn < 0.6,
				"arm_l": 1.45, "arm_r": 1.45, "fore_l": 0.3, "fore_r": 0.3, "flex": 0.55 * look,
				"head": 0.0, "gaze": Vector2(0.0, look)}
		"lie_down":
			# sit, then back until you're flat along the line, hands behind your head
			var back := span(t, 0.3, 0.55)
			return {"drop": 18.4, "roll": 1.5 * back, "foot_l": Vector2(-8, -4), "foot_r": Vector2(9, -13),
				"knee_l": 0.6, "knee_r": 1.0, "arm_l": 2.5, "arm_r": 2.5, "fore_l": 2.3, "fore_r": 2.3,
				"gaze": Vector2(0.0, -back), "flex": 0.2}
	return {}


## The pose of [param id] at [param t] of the way through, eased in and out of
## standing, with the little tremor of holding it ([param lean] is how far the
## line has tipped you, -1..1).
static func pose(id: String, t: float, lean := 0.0, time := 0.0) -> Dictionary:
	var h := held(id, t, time)
	if h.is_empty():
		return {}
	var e := envelope(t)
	var out := SlackPose.stand()
	for k in h:
		var a = out.get(k)
		var b = h[k]
		if a == null:
			# hand targets and the like fade in from nothing: leave them to the
			# rig to solve until the pose is mostly there
			if e > 0.5:
				out[k] = b
		elif a is bool:
			out[k] = b if e >= 0.5 else a
		else:
			out[k] = lerp(a, b, e)
	out["lean"] = lean * 0.5 * e
	return out
