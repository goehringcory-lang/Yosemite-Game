class_name SlackRig
extends RefCounted
## Solves a SlackPose (see slack_pose.gd) into a skeleton: where every joint
## is, in figure space (pixels, origin between the feet on the line, +y down).
##
## The body is built the way a person is: the pelvis hangs on the legs (the
## knees bend to let it drop or sway, solved from the feet up), the spine
## rises from the pelvis and may lean, the shoulders sit on the spine and the
## head on the neck. Arms hang from the shoulders at the angles asked for, or
## reach for hand targets. Lean tips the body from the feet but the feet stay
## on the line (the knees and hips take the difference).
##
##   var j := SlackRig.solve(SlackPose.make({"lean": 0.1, "arm_l": 1.4}))
##   j.head, j.shoulder_l, j.knee_r, j.foot_l ...
##
## "l" and "r" are the person's own sides. [code]near[/code] in the result is
## which side is toward the camera ("l", "r" or "" face-on).

const THIGH := 9.6
const SHIN := 9.4
## Hip to the floor when standing tall, a hair under the legs' full reach so
## the knees are never locked.
const STAND_H := 18.4
const TORSO := 11.0
const NECK := 2.2
const HEAD_R := 6.2
const SHOULDER_HALF := 5.0
const HIP_HALF := 2.5
const UPPER := 6.4
const FORE := 6.0
const HAND := 1.6
## Narrowest the body looks when turned side-on, as a share of face-on.
const MIN_ACROSS := 0.2


static func solve(pose_in: Dictionary) -> Dictionary:
	var p := SlackPose.make(pose_in)
	var yaw := clampf(float(p.yaw), -1.0, 1.0)
	var across_k := maxf(cos(yaw * PI * 0.5), MIN_ACROSS)
	var depth_k := sin(yaw * PI * 0.5)
	var lean := float(p.lean)
	var drop := clampf(float(p.drop), 0.0, 24.0)
	var back: bool = p.back
	var out := {"yaw": yaw, "across_k": across_k, "back": back}
	out["near"] = "" if absf(yaw) < 0.15 else ("r" if yaw > 0.0 else "l")
	# --- pelvis, on the legs; tipped about the feet
	var pelvis := Vector2(float(p.sway), -(STAND_H - drop))
	pelvis = pelvis.rotated(lean * 0.55)
	# the legs only reach so far: sink the pelvis until both feet are reachable
	var reach_len := THIGH + SHIN - 0.2
	for side in ["l", "r"]:
		var ft: Vector2 = p["foot_" + side]
		var hx := pelvis.x + (HIP_HALF * across_k) * (1.0 if side == "l" else -1.0)
		var dx := hx - ft.x
		var room := sqrt(maxf(reach_len * reach_len - dx * dx, 1.0))
		pelvis.y = maxf(pelvis.y, ft.y - room)
	out["pelvis"] = pelvis
	# --- spine
	var spine_a := lean + float(p.torso)
	var up := Vector2(sin(spine_a), -cos(spine_a))
	var across := Vector2(cos(spine_a), sin(spine_a))
	out["spine_a"] = spine_a
	out["up"] = up
	var tilt := float(p.shoulders)
	var sh_across := Vector2(cos(spine_a + tilt), sin(spine_a + tilt))
	var chest := pelvis + up * TORSO
	out["chest"] = chest
	# the person's left is on the screen's right when face-on (front view),
	# mirrored when we see their back
	var left_x := -1.0 if back else 1.0
	var depth := Vector2(0, 0.0)
	for side in ["l", "r"]:
		var sgn := left_x if side == "l" else -left_x
		var far: bool = (side == "l" and yaw > 0.0) or (side == "r" and yaw < 0.0)
		var dz := (-1.0 if far else 1.0) * absf(depth_k) * 0.9
		out["shoulder_" + side] = chest + sh_across * sgn * SHOULDER_HALF * across_k + Vector2(0, dz * -0.4)
		out["hip_" + side] = pelvis + across * sgn * HIP_HALF * across_k + Vector2(0, dz * -0.3)
		out["far_" + side] = far
	out["neck"] = chest + up * (NECK * 0.4)
	var head_a := spine_a + float(p.head)
	out["head_a"] = head_a
	out["head"] = chest + Vector2(sin(head_a), -cos(head_a)) * (NECK + HEAD_R)
	# --- arms
	for side in ["l", "r"]:
		var sgn := left_x if side == "l" else -left_x
		var sh: Vector2 = out["shoulder_" + side]
		var elbow: Vector2
		var hand: Vector2
		if p.get("hand_" + side) != null:
			hand = p["hand_" + side]
			elbow = _two_bone(sh, hand, UPPER, FORE, 1.0 if sgn > 0.0 else -1.0, Vector2(sgn * 0.6, 1.0))
			hand = _reach(sh, hand, UPPER + FORE)
		else:
			var a := float(p["arm_" + side])
			var f := float(p["fore_" + side])
			elbow = sh + Vector2(sgn * sin(a), cos(a)) * UPPER
			var fa := a + f
			hand = elbow + Vector2(sgn * sin(fa), cos(fa)) * FORE
		out["elbow_" + side] = elbow
		out["wrist_" + side] = hand
		out["hand_dir_" + side] = (hand - elbow).normalized()
	# --- legs
	var face := signf(yaw) if absf(yaw) > 0.2 else 0.0
	for side in ["l", "r"]:
		var sgn := left_x if side == "l" else -left_x
		var hip: Vector2 = out["hip_" + side]
		var foot: Vector2 = p["foot_" + side]
		var reach := THIGH + SHIN - 0.15
		if hip.distance_to(foot) > reach:
			foot = hip + (foot - hip).normalized() * reach
		var bias := float(p["knee_" + side])
		# the knee goes the way the body faces, or out to the side face-on
		var pref := Vector2(face if face != 0.0 else sgn * (0.7 + bias * 0.3), -0.1)
		if face != 0.0:
			pref.x += sgn * bias * 0.3
		var knee := _two_bone(hip, foot, THIGH, SHIN, 1.0, pref)
		out["knee_" + side] = knee
		out["foot_" + side] = foot
		var toe_dir := Vector2(face if face != 0.0 else sgn * 0.6, 0.0)
		if p.get("inline", false):
			# end-on: what's left of the shoe's length across the screen
			toe_dir.x = yaw + sgn * 0.12 * (1.0 - absf(yaw))
		out["toe_" + side] = foot + toe_dir * 3.4 + Vector2(0, 0.6)
	out["flex"] = float(p.flex)
	out["gaze"] = p.gaze
	var roll := float(p.roll)
	if absf(roll) > 0.001:
		_roll(out, roll, Vector2(float(out.pelvis.x), 0.0))
	if p.get("plant", "") == "hands":
		var by := -((out.wrist_l as Vector2) + (out.wrist_r as Vector2)) * 0.5
		for key in out.keys():
			if out[key] is Vector2 and not key in ["gaze", "up", "hand_dir_l", "hand_dir_r"]:
				out[key] += by
	return out


## Rotates the whole solved body by [param roll] about [param pivot] (lying
## down, sunbathing): every joint, and the angles the painter uses.
static func _roll(j: Dictionary, roll: float, pivot: Vector2) -> void:
	for key in j.keys():
		var v = j[key]
		if v is Vector2 and key != "gaze" and not str(key).begins_with("hand_dir") and key != "up":
			j[key] = pivot + (v - pivot).rotated(roll)
	j["up"] = (j["up"] as Vector2).rotated(roll)
	j["spine_a"] = float(j["spine_a"]) + roll
	j["head_a"] = float(j["head_a"]) + roll
	for side in ["l", "r"]:
		j["hand_dir_" + side] = (j["hand_dir_" + side] as Vector2).rotated(roll)


## The middle joint of a two-bone limb from [param a] to [param t] whose bend
## points toward [param prefer] (a direction).
static func _two_bone(a: Vector2, t: Vector2, l1: float, l2: float, _side: float, prefer: Vector2) -> Vector2:
	var d := t - a
	var dist := clampf(d.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.01)
	var dir := d.normalized() if d.length() > 0.001 else Vector2.DOWN
	var x := (dist * dist + l1 * l1 - l2 * l2) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - x * x, 0.0))
	var perp := Vector2(-dir.y, dir.x)
	if perp.dot(prefer) < 0.0:
		perp = -perp
	return a + dir * x + perp * h


static func _reach(a: Vector2, t: Vector2, max_len: float) -> Vector2:
	var d := t - a
	if d.length() > max_len:
		return a + d.normalized() * max_len
	return t
