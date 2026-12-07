extends Node
## One whole run on the slackline screen as a player would see it, for checking
## that the pieces (body, footwork, webbing, light, scenery, camera, tricks,
## bounce, edges) work together: step up, walk, a static trick, bounce and a
## jump 180, walk on, reach the far tree. Drives the real SlacklineMinigame
## with key presses and a steady-hand pilot; full frames, halved, go to
## CLIP_OUT/NNNN.png.
##   CLIP_OUT=/tmp/play xvfb-run -a godot --path . --fixed-fps 30 res://tools/shots/slackline_play_clip.tscn
##   ffmpeg -framerate 30 -i /tmp/play/%04d.png -pix_fmt yuv420p play.mp4
## HOUR (default 17) and LINE (default camp4) pick the moment and line.

var _out := ""
var _n := 0
var _mini: SlacklineMinigame


func _ready() -> void:
	SaveManager.save_path = "user://slackline_play_clip_save.json"
	SaveManager.delete_save()
	Inventory.start_new_game()
	QuestLog.start_new_game()
	Perks.start_new_game()
	Gear.owned = {"climbing_shoes": 1, "chalk_bag": 1}
	var hour := OS.get_environment("HOUR")
	GameClock.minutes = (int(hour) if hour != "" else 17) * 60
	GameClock.paused = true
	_out = OS.get_environment("CLIP_OUT") if OS.get_environment("CLIP_OUT") != "" else "user://play"
	DirAccess.make_dir_recursive_absolute(_out)
	var line := OS.get_environment("LINE") if OS.get_environment("LINE") != "" else "camp4"
	_mini = SlacklineMinigame.new()
	_mini.setup(11)
	add_child(_mini)
	await get_tree().process_frame
	_mini.begin(line)
	Lessons.stop("slackline")
	await _frames(70)
	_mini.go()
	await _frames(90)
	# a static trick
	_mini.state._trick_rest = 0.0
	_mini.state._trick_from = 0.0
	_press("interact")
	await _frames(int(float(_mini.state.trick.get("time", 2.0)) * 30.0) + 30)
	# bounce: start, then pump each time the line is at the bottom
	_mini._jump()
	var pumped := 0
	var turned := false
	for i in 150:
		var b := _mini.state.bounce
		if b.active and not b.air and b.vy < 0.0 and b.y > 1.0 and i % 4 == 0:
			_mini._jump()
			pumped += 1
		if b.active and b.air and pumped >= 3 and not turned:
			_press("interact")
			turned = true
		await _frames(1)
	await _frames(60)
	# walk on to the far tree
	for i in 900:
		if _mini._phase != SlacklineMinigame.Phase.WALK:
			break
		await _frames(1)
	await _frames(120)
	print("PLAY done: phase=%d status=%d progress=%.2f score=%d tricks=%d" % [_mini._phase, _mini.state.status, _mini.state.progress, _mini.state.score, _mini.state.tricks_landed])
	get_tree().quit()


func _press(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	_mini._input(ev)


func _frames(count: int) -> void:
	for i in count:
		if _mini._phase == SlacklineMinigame.Phase.WALK:
			var push := clampf(-(_mini.state.lean * 2.5 + _mini.state.lean_speed * 0.8), -1.0, 1.0)
			Input.action_release("move_left")
			Input.action_release("move_right")
			Input.action_press("move_right" if push > 0.0 else "move_left", absf(push))
		else:
			Input.action_release("move_left")
			Input.action_release("move_right")
		await get_tree().process_frame
		var image := get_viewport().get_texture().get_image()
		image.resize(image.get_width() / 2, image.get_height() / 2, Image.INTERPOLATE_NEAREST)
		image.save_png("%s/%04d.png" % [_out, _n])
		_n += 1
