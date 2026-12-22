extends Control
## A contact sheet of the slackliner rig (SlackRig + SlackPainter): poses in a
## row on a line, big next to a 1x strip. Needs a window (not --headless).
##   SHEET_OUT   png path (default user://slack_rig_sheet.png)
##   SHEET=a|b   which set of poses
## Run: xvfb-run godot --path . res://tools/shots/slack_rig_sheet.tscn

const POSES_A := [
	{"name": "stand"},
	{"name": "tip right", "lean": 0.18, "sway": 2.0, "torso": -0.12, "arm_l": 0.5, "arm_r": 1.9, "fore_l": 0.3, "fore_r": 0.6, "head": -0.1, "drop": 2.0},
	{"name": "walk step", "yaw": 0.75, "arm_l": 1.2, "arm_r": 1.45, "fore_l": 0.5, "fore_r": 0.4, "foot_l": Vector2(-5, 0), "foot_r": Vector2(5, -2.5), "drop": 1.2},
	{"name": "crouch", "drop": 8.0, "arm_l": 1.1, "arm_r": 1.1, "fore_l": 0.9, "fore_r": 0.9, "foot_l": Vector2(-3.5, 0), "foot_r": Vector2(3.5, 0), "knee_l": 0.5, "knee_r": 0.5},
	{"name": "wobble", "lean": 0.32, "sway": 3.0, "torso": -0.3, "arm_l": 2.6, "arm_r": 0.4, "fore_l": 0.7, "fore_r": 0.2, "head": -0.2, "drop": 4.0, "flex": 1.0, "foot_r": Vector2(4.5, -3.0)},
	{"name": "back", "back": true, "arm_l": 1.5, "arm_r": 1.5, "fore_l": 0.3, "fore_r": 0.3},
]
## The slackline's poses, from behind.
const POSES_B := ["one_foot", "foot_plant", "handstand", "drop_knee", "kneel_free", "sit", "buddha", "exposure", "turnaround"]

var _figs: Array[SlackFigure] = []
var _poses: Array = []


func _ready() -> void:
	_poses = POSES_A
	if OS.get_environment("SHEET") == "b":
		_poses = POSES_B.map(func(id: String) -> Dictionary:
			var pose := SlackTrickPoses.held(id, 1.2, 0.0, SlackBalance.new().pose())
			pose["name"] = id
			return pose)
	for p in _poses:
		var f := SlackFigure.new()
		add_child(f)
		_figs.append(f)
	get_window().size = Vector2i(1920, 1080)
	await get_tree().process_frame
	await get_tree().process_frame
	for i in _poses.size():
		_figs[i].show_pose(SlackPose.make(_poses[i]))
	for i in 4:
		await get_tree().process_frame
	queue_redraw()
	for i in 3:
		await get_tree().process_frame
	var out := OS.get_environment("SHEET_OUT") if OS.get_environment("SHEET_OUT") != "" else "user://slack_rig_sheet.png"
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()


func _draw() -> void:
	var s := size / Vector2(480, 270)
	draw_rect(Rect2(Vector2.ZERO, Vector2(480, 270)), Color("a8c6d8"))
	draw_rect(Rect2(0, 200, 480, 70), Color("6d8a4a"))
	var n := _poses.size()
	for i in n:
		var x := 30.0 + i * 50.0
		var line_y := 150.0
		draw_line(Vector2(x - 26, line_y), Vector2(x + 26, line_y), Color("15141c"), 3.0)
		draw_line(Vector2(x - 26, line_y), Vector2(x + 26, line_y), Color("d8a63b"), 1.5)
		_figs[i].draw_at(self, Vector2(x, line_y))
		draw_string(ThemeDB.fallback_font, Vector2(x - 20, 190), str(_poses[i].name), HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color.WHITE)
