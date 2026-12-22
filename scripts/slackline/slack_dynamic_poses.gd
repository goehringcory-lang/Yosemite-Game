class_name SlackDynamicPoses
extends RefCounted
## The body while it bounces on the slackline (SlackBounce), as SlackPose
## dictionaries laid over the balancing body: squatting into the line,
## springing off it, turning or tucking in the air, landing on the seat. Where
## the body is (up in the air, down in the line) is not in the pose: the screen
## moves the figure by SlackBounce.lift() and the line's dip.


## [param base] is the balancing pose (SlackBalance.pose()); [param bounce] the
## body. Returns [param base] untouched when nothing is bouncing.
static func apply(base: Dictionary, bounce: SlackBounce) -> Dictionary:
	if not bounce.active:
		return base
	var pose := base.duplicate()
	pose["foot_l"] = Vector2(-0.9, 0.0)
	pose["foot_r"] = Vector2(0.9, 0.0)
	var squat := clampf(-bounce.y / 9.0, 0.0, 1.4)
	var rise := clampf(bounce.vy / 70.0, -1.0, 1.0)
	pose.merge(_air(bounce, pose, rise) if bounce.air else _contact(bounce, squat, rise), true)
	return pose


## Squatting into the webbing: knees bend with the load, arms swing down then
## up as it springs back.
static func _contact(b: SlackBounce, squat: float, rise: float) -> Dictionary:
	if b.seat:
		return {"drop": 18.4, "arm_l": 1.2, "arm_r": 1.2, "fore_l": 0.5, "fore_r": 0.5,
			"foot_l": Vector2(-8.0, 9.0), "foot_r": Vector2(8.0, 9.0), "knee_l": 0.8, "knee_r": 0.8, "flex": 0.35}
	var arm := 0.95 + 0.6 * rise - 0.35 * squat
	return {"drop": 1.0 + squat * 9.0, "arm_l": arm, "arm_r": arm, "fore_l": 0.3 + 0.4 * squat, "fore_r": 0.3 + 0.4 * squat,
		"knee_l": 0.7 * squat, "knee_r": 0.7 * squat, "flex": 0.25 + 0.3 * squat}


static func _air(b: SlackBounce, pose: Dictionary, rise: float) -> Dictionary:
	match b.tuck:
		"jump_turn":
			# away, side-on at the top, and toward you (or back again)
			var p := b.turn_p()
			var first := p < 0.5
			return {"yaw": p * 2.0 if first else (1.0 - p) * 2.0, "back": (b.facing > 0) == first, "drop": 4.0 * sin(p * PI),
				"arm_l": 1.1, "arm_r": 1.1, "fore_l": 1.2, "fore_r": 1.2,
				"foot_l": Vector2(-1.6, -2.5), "foot_r": Vector2(1.6, -2.0), "knee_l": 0.5, "knee_r": 0.5, "flex": 0.3}
		"grab":
			# knees up round the ears, a hand down to each shoe
			var s := sin(clampf(b.tuck_t / maxf(b.tuck_dur, 0.05), 0.0, 1.0) * PI)
			var foot := Vector2(6.0 * s + 1.0, -13.0 * s)
			var p := {"drop": 4.0 * s, "foot_l": Vector2(-foot.x, foot.y), "foot_r": foot, "knee_l": 1.0, "knee_r": 1.0, "torso": 0.0, "flex": 0.4,
				"arm_l": 1.4, "arm_r": 1.4}
			if s > 0.35:
				p["hand_l"] = Vector2(-foot.x - 1.0, foot.y + 0.5)
				p["hand_r"] = foot + Vector2(1.0, 0.5)
			return p
		"butt_bounce":
			if b.stage == "up":
				var u := clampf(b.tuck_t / 0.35, 0.0, 1.0)
				return {"drop": lerpf(12.0, 2.0, u), "arm_l": 1.4, "arm_r": 1.4, "fore_l": 0.4, "fore_r": 0.4,
					"foot_l": Vector2(-lerpf(7.0, 1.0, u), lerpf(3.0, 0.0, u)), "foot_r": Vector2(lerpf(7.0, 1.0, u), lerpf(3.0, 0.0, u)),
					"knee_l": 0.6, "knee_r": 0.6}
			var s := clampf(b.tuck_t / 0.22, 0.0, 1.0)
			return {"drop": 14.0 * s, "arm_l": 1.6, "arm_r": 1.6, "fore_l": 0.4, "fore_r": 0.4,
				"foot_l": Vector2(-8.0 * s, 2.0 * s), "foot_r": Vector2(8.0 * s, 2.0 * s), "knee_l": 0.8 * s, "knee_r": 0.8 * s, "flex": 0.35}
	if b.mounting:
		return {"drop": 3.0, "arm_l": 1.7, "arm_r": 1.7, "fore_l": 0.3, "fore_r": 0.3,
			"foot_l": Vector2(-2.5, -3.0), "foot_r": Vector2(2.5, -2.0), "knee_l": 0.7, "knee_r": 0.7}
	# a plain hop: legs straight, arms thrown up on the way up
	var arm := 1.35 + 0.6 * rise
	var up := clampf(b.y * 0.3, 0.0, 3.0)
	return {"drop": 0.0, "arm_l": arm, "arm_r": arm, "fore_l": 0.3, "fore_r": 0.3, "foot_l": Vector2(-1.4, -up), "foot_r": Vector2(1.4, -up * 0.8)}
