class_name SlackTrickPoses
extends RefCounted
## How each pose held on the slackline looks from behind the walker, laid over
## the balancing body (SlackBalance) so they still tip and wave their arms in
## it. [method held] is the pose itself; the screen eases from one to the next.
##
## Poses are SlackPose dictionaries. Sitting is a drop of 18.4, which puts the
## pelvis on the line.


## Pose [param id] at [param age] seconds in, over the balancing pose [param
## body]. [param time] is the running clock for the tremble, [param burn] how
## hard the legs shake (0..1). Empty for an unknown id.
static func held(id: String, age: float, time: float, body: Dictionary, burn := 0.0) -> Dictionary:
	var over := _shape(id, age, body)
	if over.is_empty():
		return {}
	var shake := sin(time * 31.0) * burn * 0.6
	var p := body.duplicate()
	p["knee_l"] = 0.0
	p["knee_r"] = 0.0
	p["flex"] = 0.25 + 0.5 * burn
	for k in over:
		p[k] = over[k]
	p["sway"] = float(p.get("sway", 0.0)) + shake
	return p


static func _shape(id: String, age: float, body: Dictionary) -> Dictionary:
	# how far the arms have swung from level, so a pose's arms balance too
	var tilt := (float(body.get("arm_l", 1.4)) - float(body.get("arm_r", 1.4))) * 0.5
	var lean := float(body.get("lean", 0.0))
	match id:
		"one_foot":
			return {"drop": 0.8, "foot_l": Vector2(0.4, 0.0), "foot_r": Vector2(8.5, -12.5), "knee_r": 1.0,
				"arm_l": 1.5 + tilt, "arm_r": 1.5 - tilt, "fore_l": 0.1, "fore_r": 0.1}
		"foot_plant":
			return {"drop": 0.0, "foot_l": Vector2(0.4, 0.0), "foot_r": Vector2(1.8, -9.6), "knee_r": 1.0,
				"hand_l": Vector2(-0.6 + sin(lean) * 42.0, -46.0), "hand_r": Vector2(0.6 + sin(lean) * 42.0, -46.0)}
		"handstand":
			# down onto the hands, then the knees come up over them and open out
			if age < 0.3:
				return {"drop": 13.0, "torso": 0.0, "hand_l": Vector2(-1.8, -1.0), "hand_r": Vector2(1.8, -1.0), "knee_l": 1.0, "knee_r": 1.0}
			var open := smoothstep(0.3, 0.75, age)
			return {"roll": PI + lean, "plant": "hands", "lean": 0.0, "torso": 0.0, "head": 0.0, "sway": 0.0,
				"arm_l": PI + 0.12, "arm_r": PI + 0.12, "fore_l": 0.05, "fore_r": 0.05, "drop": lerpf(12.0, 0.0, open),
				"foot_l": Vector2(-1.0 - 3.2 * open - tilt * 5.0, 0.0), "foot_r": Vector2(1.0 + 3.2 * open - tilt * 5.0, 0.0), "knee_l": 1.0 - open, "knee_r": 1.0 - open}
		"drop_knee":
			return {"drop": 10.5, "foot_l": Vector2(0.6, -2.0), "foot_r": Vector2(1.0, 1.0), "knee_l": 0.2, "knee_r": 1.0,
				"arm_l": 1.45 + tilt, "arm_r": 1.45 - tilt, "fore_l": 0.15, "fore_r": 0.15}
		"kneel_free":
			return {"drop": 12.5, "foot_l": Vector2(-1.6, 1.0), "foot_r": Vector2(1.6, 1.0), "knee_l": 0.9, "knee_r": 0.9,
				"arm_l": 0.5 + tilt * 0.4, "arm_r": 0.5 - tilt * 0.4, "fore_l": -1.5, "fore_r": -1.5}
		"sit", "catch":
			return {"drop": 18.4, "foot_l": Vector2(-6.5 - lean * 6.0, 13.0), "foot_r": Vector2(6.5 - lean * 6.0, 13.0), "knee_l": 0.6, "knee_r": 0.6,
				"arm_l": 1.25 + tilt, "arm_r": 1.25 - tilt, "fore_l": 0.25, "fore_r": 0.25}
		"buddha":
			return {"drop": 18.4, "foot_l": Vector2(5.0, -1.5), "foot_r": Vector2(-5.0, -1.5), "knee_l": 1.0, "knee_r": 1.0,
				"arm_l": 0.75 + tilt * 0.5, "arm_r": 0.75 - tilt * 0.5, "fore_l": -0.55, "fore_r": -0.55}
		"exposure":
			# side-on, both feet across the webbing, looking down past the toes
			return {"yaw": 1.0, "back": true, "inline": false, "drop": 3.0, "foot_l": Vector2(-0.8, 0.0), "foot_r": Vector2(0.8, 0.0),
				"arm_l": 1.35 + tilt, "arm_r": 1.35 - tilt, "fore_l": 0.2, "fore_r": 0.2, "gaze": Vector2(0.4, 1.0), "head": 0.25}
		"turnaround":
			# on round to face the other way
			var on := smoothstep(0.0, 0.5, age)
			var behind := bool(body.get("back", true))
			return {"yaw": 1.0 - on, "back": not behind if on > 0.02 else behind, "inline": on > 0.6, "drop": 3.0 * (1.0 - on) + 1.0,
				"foot_l": Vector2(-1.0, 0.0), "foot_r": Vector2(1.0, 0.0),
				"arm_l": 1.4 - tilt, "arm_r": 1.4 + tilt, "fore_l": 0.2, "fore_r": 0.2}
	return {}
