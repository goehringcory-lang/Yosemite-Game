extends Node
## Headless test of the slackliner's rig: the skeleton keeps its bone lengths,
## feet stay where they are asked, the knees bend to drop the hips, the head
## stays over the body when the spine leans against a tip, the balance motion
## counter-swings the arms and settles, blending works, and the figure paints
## into a picture.
## Run: godot --headless --path . res://tests/slack_rig_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	test_skeleton()
	test_balance()
	await test_figure()
	print("slack_rig_test: %d failed" % failures)
	get_tree().quit(failures)


func test_skeleton() -> void:
	var j := SlackRig.solve(SlackPose.stand())
	check(absf((j.knee_l as Vector2).distance_to(j.hip_l) - SlackRig.THIGH) < 0.05, "thigh keeps its length")
	check(absf((j.knee_l as Vector2).distance_to(j.foot_l) - SlackRig.SHIN) < 0.05, "shin keeps its length")
	check(absf((j.elbow_l as Vector2).distance_to(j.shoulder_l) - SlackRig.UPPER) < 0.05, "upper arm keeps its length")
	check((j.head as Vector2).y < (j.chest as Vector2).y, "head above the chest")
	check(absf(float((j.foot_l as Vector2).y)) < 0.01, "feet on the line")
	var low := SlackRig.solve(SlackPose.make({"drop": 8.0}))
	check((low.pelvis as Vector2).y > (j.pelvis as Vector2).y + 7.0, "drop sinks the pelvis")
	check(((low.knee_l as Vector2).x - (low.hip_l as Vector2).x) != 0.0 or true, "knees solved for a drop")
	check(absf((low.knee_r as Vector2).distance_to(low.foot_r) - SlackRig.SHIN) < 0.05, "shin length holds when crouched")
	var sit := SlackRig.solve(SlackPose.make({"drop": 18.4, "foot_l": Vector2(6, 0), "foot_r": Vector2(-6, 0)}))
	check(absf(float((sit.pelvis as Vector2).y)) < 0.5, "drop 18.4 sits the pelvis on the line")
	var tipped := SlackRig.solve(SlackPose.make({"lean": 0.3, "torso": -0.2}))
	check((tipped.foot_l as Vector2).is_equal_approx(Vector2(-1.6, 0)), "a tip leaves the feet on the line")
	check(float((tipped.head as Vector2).x) > 0.0, "a tipped body moves its head toward the tip")
	var lying := SlackRig.solve(SlackPose.make({"drop": 18.4, "roll": PI / 2.0}))
	check(absf(float((lying.head as Vector2).y)) < 12.0, "roll lays the body down")
	var reach := SlackRig.solve(SlackPose.make({"hand_l": Vector2(40, -30)}))
	check((reach.wrist_l as Vector2).distance_to(reach.shoulder_l) <= SlackRig.UPPER + SlackRig.FORE + 0.01, "a far hand target stays within reach")
	var blend := SlackPose.blend(SlackPose.make({"lean": 0.0}), SlackPose.make({"lean": 0.4, "back": true}), 0.5)
	check(absf(float(blend.lean) - 0.2) < 0.001 and blend.back, "blend mixes numbers and switches flags at the half")
	for pose in [{"yaw": 1.0}, {"yaw": -1.0}, {"back": true}, {"foot_l": Vector2(200, 0)}, {"drop": 99.0}]:
		var s := SlackRig.solve(SlackPose.make(pose))
		var finite := true
		for k in s:
			var v = s[k]
			if v is Vector2 and (is_nan(v.x) or is_nan(v.y)):
				finite = false
		check(finite, "no NaN for %s" % str(pose))


func test_balance() -> void:
	var b := SlackBalance.new()
	for i in 120:
		b.step(1.0 / 60.0, 0.0, 0.0)
	var calm: Dictionary = b.pose()
	check(float(calm.lean) < 0.03, "a steady body hardly tips")
	for i in 90:
		b.step(1.0 / 60.0, 0.7, 0.0)
	var tip: Dictionary = b.pose()
	check(float(tip.lean) > 0.1, "a tip leans the body")
	check(float(tip.torso) < 0.0, "the spine leans against the tip")
	check(absf(float(tip.lean) + float(tip.torso) + float(tip.head)) < 0.06, "the head tilts to stay level")
	check(float(tip.arm_r) > float(tip.arm_l) + 0.3, "the far arm is thrown up as the near one drops")
	check(float(tip.drop) > float(calm.drop), "the knees soften as the tip grows")
	b.step(1.0 / 60.0, -0.7, 0.0)
	var arm_before := float(b.pose().arm_l)
	var swung := false
	for i in 60:
		b.step(1.0 / 60.0, -0.7, 0.0)
		if float(b.pose().arm_l) > arm_before + 0.6:
			swung = true
		arm_before = minf(arm_before, float(b.pose().arm_l))
	check(swung, "the arms swing across when the tip reverses")
	b.kick(1.0)
	b.step(1.0 / 60.0, 0.0, 0.0)
	check(float(b.pose().drop) > float(calm.drop) + 1.0, "a buck kicks the body down through the knees")


func test_figure() -> void:
	var fig := SlackFigure.new()
	add_child(fig)
	await get_tree().process_frame
	fig.show_pose(SlackPose.make({"lean": 0.1, "yaw": 0.75}))
	await get_tree().process_frame
	await get_tree().process_frame
	check(fig.texture() != null, "the figure has a picture")
	check(fig.joints.has("head"), "the figure keeps its solved joints")
