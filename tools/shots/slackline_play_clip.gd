extends Node
## A whole walk on the slackline screen as a player would see it: up onto the
## line, stepping along, soft knees when it swings, poses pushed further, a
## bounce and a jump, and the far tree. A pilot (tests/slack_pilot.gd) works the
## real keys of the real SlacklineMinigame. Every frame goes to
## CLIP_OUT/NNNN.jpg at the window's size, so run it at 960x540, one pixel of
## art to one of picture, and let ffmpeg double it.
##   CLIP_OUT=/tmp/play xvfb-run -a godot --path . --resolution 960x540 --fixed-fps 30 res://tools/shots/slackline_play_clip.tscn
##   ffmpeg -framerate 30 -i /tmp/play/%04d.jpg -vf scale=1920:-1:flags=neighbor -pix_fmt yuv420p play.mp4
## Environment: HOUR (default 17); LINE (default camp4); SEED (default 5);
## CHAINS, the poses to go for (default stand,low,turn); DEEP, how far into each
## (default 3); BOUNCE=1 to bounce on the way; FALL=1 to stop balancing halfway; CATCH=1 to do
## that once and catch the line.

const PILOT := preload("res://tests/slack_pilot.gd")
const DT := 1.0 / 30.0

var _out := ""
var _n := 0
var _mini: SlacklineMinigame
var _pilot: SlackPilot


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	SaveManager.save_path = "user://slackline_play_clip_save.json"
	SaveManager.delete_save()
	Inventory.start_new_game()
	QuestLog.start_new_game()
	Perks.start_new_game()
	QuestLog.unlocks.append(SlacklineMinigame.WON)
	Perks.record("slackline_crossings", 3)
	Gear.owned = {"climbing_shoes": 1, "chalk_bag": 1}
	SlacklineLight.override = {"clouds": 0.1}
	Settings.tips = false
	Settings.prompts = Settings.Prompts.KEYBOARD
	GameClock.minutes = int(_env("HOUR", "17")) * 60
	GameClock.paused = true
	_out = _env("CLIP_OUT", "user://play")
	DirAccess.make_dir_recursive_absolute(_out)
	_pilot = PILOT.new(int(_env("SEED", "5")))
	_pilot.delay = 0.13
	_pilot.chains.assign(Array(_env("CHAINS", "stand,low,turn").split(",", false)))
	_pilot.deep = int(_env("DEEP", "3"))
	_mini = SlacklineMinigame.new()
	_mini.setup(int(_env("SEED", "5")))
	add_child(_mini)
	await get_tree().process_frame
	_mini.begin(_env("LINE", "camp4"))
	var bounced := _env("BOUNCE", "0") != "1"
	var jumped := 0
	while _mini._phase in [SlacklineMinigame.Phase.READY, SlacklineMinigame.Phase.WALK] and _n < 3000:
		var s := _mini.state
		if _mini._phase == SlacklineMinigame.Phase.WALK:
			var far := s.progress
			if s.slip > 0.0:
				_hold({"down": _env("CATCH", "0") == "1" and s.slip < SlacklineState.SLIP_TIME * 0.45})
			elif _env("CATCH", "0") == "1" and s.caught == 0 and far > 0.3:
				_hold({"push": signf(s.lean)})
			elif _env("FALL", "0") == "1" and far > 0.45:
				_hold({})
			elif not bounced and far > 0.62 and not s.posing() and (s.bounce.active or s.can_trick()):
				# start it, pump at the bottom of each dip, jump twice, let it settle
				var b := s.bounce
				_hold({"push": _pilot.decide(s, DT).push})
				if not b.active and jumped == 0 or b.active and not b.air and b.y < -2.0 and absf(b.vy) < 22.0 and jumped < 2:
					_press("slack_jump")
				elif b.air and b.tuck == "" and b.vy > 38.0 and jumped < 2 and s.trick.is_empty():
					if jumped == 1:
						Input.action_press("move_up")
					_press("interact")
					Input.action_release("move_up")
					if not s.trick.is_empty():
						jumped += 1
				elif not b.active and jumped > 0:
					bounced = true
			else:
				_play(_pilot.decide(s, DT))
		await _frame()
	_hold({})
	for i in 130:
		await _frame()
	print("PLAY done: status=%d progress=%.2f score=%d tricks=%s frames=%d" % [_mini.state.status, _mini.state.progress, _mini.state.score, _mini._trick_summary(), _n])
	get_tree().quit()


## Holds the keys for what the pilot wants, and presses E or Up for a pose.
func _play(d: Dictionary) -> void:
	_hold(d)
	match d.act:
		"further":
			_press("interact")
		"up":
			_press("move_up")
		"low", "stand", "turn":
			_hold({"push": d.push, "down": d.act == "low", "walk": 1.0 if d.act == "stand" else 0.0})
			_press("interact")
			if _mini.state.posing():
				_pilot.started()


func _hold(d: Dictionary) -> void:
	var want := {"move_left": d.get("push", 0.0) < 0.0, "move_right": d.get("push", 0.0) > 0.0, "move_up": d.get("walk", 0.0) > 0.0, "move_down": d.get("down", false)}
	for a: String in want:
		if want[a]:
			Input.action_press(a)
		else:
			Input.action_release(a)


func _press(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	_mini._input(ev)


func _frame() -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [_out, _n], 0.95)
	_n += 1
	await get_tree().process_frame
