extends Node
## Frames of the slackline's edge moments, for checking them by eye: stepping
## up from the tree, a near-fall save, being thrown off, stepping off on
## purpose, and reaching the far tree. Drives the real SlacklineMinigame with
## key presses and a steady-hand pilot; frames go to CLIP_OUT/<scene>/NNNN.png,
## cropped round the person.
##   CLIP_OUT=/tmp/clip xvfb-run -a godot --path . --fixed-fps 30 res://tools/shots/slack_edges_clip.tscn
##   ffmpeg -framerate 30 -i /tmp/clip/mount/%04d.png -vf scale=iw*3:ih*3:flags=neighbor mount.mp4
## SCENES=mount,save,thrown,stepped,finish picks some. LINE=short|camp4|long.

const CROP := Vector2i(180, 120)

var _out := ""
var _n := 0
var _mini: SlacklineMinigame
var _pilot := false
var _crop_at := Vector2.ZERO


func _ready() -> void:
	SaveManager.save_path = "user://slack_edges_clip_save.json"
	SaveManager.delete_save()
	Inventory.start_new_game()
	QuestLog.start_new_game()
	Perks.start_new_game()
	GameClock.minutes = 10 * 60
	GameClock.paused = true
	_out = OS.get_environment("CLIP_OUT") if OS.get_environment("CLIP_OUT") != "" else "user://clip"
	var scenes := (OS.get_environment("SCENES") if OS.get_environment("SCENES") != "" else "mount,save,thrown,stepped,finish").split(",")
	var line := OS.get_environment("LINE") if OS.get_environment("LINE") != "" else "camp4"
	for scene in scenes:
		_mini = SlacklineMinigame.new()
		_mini.setup(7)
		add_child(_mini)
		await get_tree().process_frame
		_mini._phase = SlacklineMinigame.Phase.SELECT
		_n = 0
		DirAccess.make_dir_recursive_absolute("%s/%s" % [_out, scene])
		_mini.begin(line)
		Lessons.stop("slackline")
		match scene:
			"mount":
				await _frames(60 + 75, true, scene)
			"save":
				_mini.go()
				await _frames(40, true, scene)
				_mini.state.lean = 0.82
				_mini.state.lean_speed = 0.7
				await _frames(75, true, scene)
			"thrown":
				_mini.go()
				await _frames(40, true, scene)
				_mini.state.lean = 0.93
				_mini.state.lean_speed = 1.8
				await _frames(100, false, scene)
			"stepped":
				_mini.go()
				await _frames(45, true, scene)
				var ev := InputEventAction.new()
				ev.action = "ui_cancel"
				ev.pressed = true
				Input.parse_input_event(ev)
				await _frames(105, false, scene)
			"finish":
				_mini.go()
				await _frames(10, true, scene)
				_mini.state.progress = 0.9
				await _frames(150, true, scene)
		_release()
		_mini.leave()
		await get_tree().process_frame
	get_tree().quit()


func _frames(count: int, pilot: bool, scene: String) -> void:
	for i in count:
		if pilot and _mini._phase == SlacklineMinigame.Phase.WALK:
			var push := clampf(-(_mini.state.lean * 2.5 + _mini.state.lean_speed * 0.8), -1.0, 1.0)
			Input.action_release("move_left")
			Input.action_release("move_right")
			Input.action_press("move_right" if push > 0.0 else "move_left", absf(push))
		else:
			_release()
		await get_tree().process_frame
		_snap(scene)


func _release() -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")


func _snap(scene: String) -> void:
	var image := get_viewport().get_texture().get_image()
	# the screen is 480x270 drawn scaled up to the window
	var kk := float(image.get_width()) / 480.0
	var crop := Vector2i(Vector2(CROP) * kk)
	# follow the person: feet on the line, or where they've landed
	var foot := _mini.feet()
	if _mini._phase == SlacklineMinigame.Phase.FALL or (_mini._phase == SlacklineMinigame.Phase.RESULT and _mini.state.status == SlacklineState.Status.FELL):
		# (older versions have no SlacklineEdges: then just look down)
		if _mini.get("_fall_age") != null:
			foot.x += float(_edge_fall_x())
		foot.y = SlacklineArt.GROUND_Y
	# a steady frame that eases after the person
	_crop_at = _crop_at.lerp(foot, 0.15) if _n > 0 else foot
	var at := Vector2i((_crop_at + Vector2(0, -36)) * kk) - crop / 2
	at = at.clamp(Vector2i.ZERO, image.get_size() - crop)
	image.get_region(Rect2i(at, crop)).save_png("%s/%s/%04d.png" % [_out, scene, _n])
	_n += 1


func _edge_fall_x() -> float:
	var edges: GDScript = load("res://scripts/slackline/slackline_edges.gd")
	return float(edges.fall(_mini.get("_fall_age"), _mini.get("_fall_ctx")).offset.x)
