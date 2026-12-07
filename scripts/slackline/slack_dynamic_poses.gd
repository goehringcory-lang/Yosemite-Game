class_name SlackDynamicPoses
extends RefCounted
## The body for the dynamic slackline tricks (SlackBounce), as SlackPose
## dictionaries laid over the balancing body. [method apply] takes the pose the
## balance gives and returns it changed for what the bounce is doing: squatting
## into the line, springing off it, tucking, turning in the air, landing on the
## seat or chest, surfing. Where the body is (high in the air, down in the
## line) is not in the pose: the screen moves the figure by SlackBounce.lift()
## and the line's dip.

const FACE_AWAY := 0.75


## [param base] is the balancing pose (SlackBalance.pose()); [param bounce] the
## body. Returns [param base] untouched when nothing dynamic is happening.
static func apply(base: Dictionary, bounce: SlackBounce, t: float) -> Dictionary:
	if not bounce.active and not bounce.surfing():
		return base
	var fd := float(bounce.facing)
	var yaw_walk := absf(float(base.yaw)) * fd if absf(float(base.yaw)) > 0.05 else FACE_AWAY * fd
	var pose := base.duplicate()
	pose["yaw"] = yaw_walk
	pose["foot_l"] = Vector2(-1.8, 0.0)
	pose["foot_r"] = Vector2(1.8, 0.0)
	var squat := clampf(-bounce.y / 9.0, 0.0, 1.4)
	var rise := clampf(bounce.vy / 70.0, -1.0, 1.0)
	var over := {}
	if bounce.surfing():
		over = _surf(bounce, t, pose)
	elif bounce.air:
		over = _air(bounce, pose, fd, rise)
	else:
		over = _contact(bounce, pose, fd, squat, rise)
	for k in over:
		pose[k] = over[k]
	return pose


## Squatting into the webbing: knees bend with the load, arms swing down then
## up as it springs back.
static func _contact(b: SlackBounce, pose: Dictionary, fd: float, squat: float, rise: float) -> Dictionary:
	if b.seat:
		return _seat(b, pose, fd)
	var arm := 0.75 + 0.55 * rise - 0.25 * squat
	return {
		"drop": 1.0 + squat * 9.0,
		"arm_l": arm, "arm_r": arm,
		"fore_l": 0.5 + 0.5 * squat, "fore_r": 0.5 + 0.5 * squat,
		"knee_l": 0.3 * squat, "knee_r": 0.3 * squat,
		"torso": -float(pose.get("lean", 0.0)) * 0.3,
		"flex": 0.25 + 0.3 * squat,
	}


static func _air(b: SlackBounce, pose: Dictionary, fd: float, rise: float) -> Dictionary:
	match b.tuck:
		"jump_turn":
			var p := b.turn_p()
			# face-on at the half, back the other way at the end; knees up a touch
			var yaw := float(pose.yaw) * cos(p * PI)
			return {"yaw": yaw, "drop": 3.0 * sin(p * PI), "arm_l": 1.5, "arm_r": 1.5, "fore_l": 0.3, "fore_r": 0.3,
				"foot_l": Vector2(-2.5, -3.0), "foot_r": Vector2(2.5, -2.5), "knee_l": 0.5, "knee_r": 0.5, "flex": 0.3}
		"butt_bounce":
			if b.stage == "up":
				var u := clampf(b.tuck_t / 0.35, 0.0, 1.0)
				return {"drop": lerpf(10.0, 2.0, u), "arm_l": 1.2, "arm_r": 1.2, "fore_l": 0.5, "fore_r": 0.5,
					"foot_l": Vector2(fd * lerpf(7.0, 1.5, u), -lerpf(4.0, 1.0, u)), "foot_r": Vector2(fd * lerpf(4.0, -1.5, u), -lerpf(3.0, 1.0, u)),
					"knee_l": 0.6, "knee_r": 0.6, "torso": -fd * 0.12 * (1.0 - u)}
			var s := clampf(b.tuck_t / 0.22, 0.0, 1.0)
			return {"drop": lerpf(0.0, 12.0, s), "arm_l": 1.4, "arm_r": 1.4, "fore_l": 0.5, "fore_r": 0.5,
				"foot_l": Vector2(fd * 7.0 * s, -4.0 * s), "foot_r": Vector2(fd * 4.0 * s, -3.0 * s),
				"knee_l": 0.8 * s, "knee_r": 0.8 * s, "torso": -fd * 0.2 * s, "flex": 0.35}
		"chest_bounce":
			if b.stage == "up":
				var u := clampf(b.tuck_t / 0.35, 0.0, 1.0)
				return {"roll": lerpf(fd * 1.45, 0.0, u), "drop": lerpf(8.0, 1.0, u), "arm_l": 1.6, "arm_r": 1.6,
					"fore_l": 0.4, "fore_r": 0.4, "foot_l": Vector2(-2.0, -3.0 * (1.0 - u)), "foot_r": Vector2(2.0, -2.0 * (1.0 - u)),
					"flex": 0.4}
			var s := clampf(b.tuck_t / maxf(b.tuck_dur * 0.85, 0.05), 0.0, 1.0)
			return {"roll": fd * 1.45 * s, "drop": 8.0 * s, "arm_l": 1.7, "arm_r": 1.7, "fore_l": 0.3, "fore_r": 0.3,
				"foot_l": Vector2(-2.0, -3.0 * s), "foot_r": Vector2(2.0, -2.0 * s), "flex": 0.4}
	if b.mounting:
		return {"drop": 2.0, "arm_l": 1.3, "arm_r": 1.3, "fore_l": 0.4, "fore_r": 0.4,
			"foot_l": Vector2(-3.0, -3.0), "foot_r": Vector2(3.0, -2.0), "knee_l": 0.5, "knee_r": 0.5}
	# a plain hop: legs straight, toes pointed, arms thrown up on the way up
	var arm := 1.0 + 0.5 * rise
	return {"drop": 0.0, "arm_l": arm, "arm_r": arm, "fore_l": 0.4, "fore_r": 0.4,
		"foot_l": Vector2(-1.8, -clampf(b.y * 0.35, 0.0, 4.0)), "foot_r": Vector2(1.8, -clampf(b.y * 0.3, 0.0, 3.5)),
		"knee_l": 0.15, "knee_r": 0.15}


## Landed on the seat or the chest: the body is on the line.
static func _seat(b: SlackBounce, pose: Dictionary, fd: float) -> Dictionary:
	if b.tuck == "chest_bounce":
		return {"roll": fd * 1.45, "drop": 8.0, "arm_l": 1.9, "arm_r": 1.9, "fore_l": 0.2, "fore_r": 0.2,
			"foot_l": Vector2(-2.0, -3.0), "foot_r": Vector2(2.0, -2.0), "flex": 0.5}
	return {"drop": 18.4, "arm_l": 1.1, "arm_r": 1.1, "fore_l": 0.5, "fore_r": 0.5,
		"foot_l": Vector2(fd * 9.0, -1.0), "foot_r": Vector2(fd * 6.0, 0.0), "knee_l": 0.8, "knee_r": 0.8,
		"torso": -fd * 0.08, "flex": 0.35}


## Surfing: wide knees-bent stance, hips swinging with the line, arms wide.
static func _surf(b: SlackBounce, t: float, pose: Dictionary) -> Dictionary:
	var sw := b.swing / SlackBounce.SURF_PX
	return {"drop": 7.0 + 1.5 * absf(sw), "sway": sw * 4.0, "lean": sw * 0.05, "torso": -sw * 0.1,
		"arm_l": 1.35 - sw * 0.3, "arm_r": 1.35 + sw * 0.3, "fore_l": 0.3, "fore_r": 0.3,
		"foot_l": Vector2(-5.5, 0.0), "foot_r": Vector2(5.5, 0.0), "knee_l": 0.7, "knee_r": 0.7, "flex": 0.35}
