extends Node
## Saves screenshots of the slackline camera: the screen settling in, the
## walk, a hard hold leaning the view in, and the drop. Needs a window.
##   SHOT_DIR   folder for the PNGs (default user://)
## Run: godot --path . res://tools/shots/slackline_feel_shot.tscn

const DT := 1.0 / 60.0


func _ready() -> void:
	SaveManager.save_path = "user://slackline_feel_shot_save.json"
	Inventory.start_new_game()
	QuestLog.start_new_game()
	Perks.start_new_game()
	GameClock.paused = true
	GameClock.minutes = 12 * 60
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var game := SlacklineMinigame.new()
	game.setup(5)
	add_child(game)
	await _frames(4)
	_save(dir, "1_opening")
	await _frames(70)
	game.begin("camp4")
	game.go()
	game.state.progress = 0.3
	for i in 60:
		game.state.lean = 0.1
		game.state.lean_speed = 0.0
		await _frames(1)
	_save(dir, "2_walk")
	for i in 70:
		game.state.lean = 0.86
		game.state.lean_speed = 0.0
		await _frames(1)
	_save(dir, "3_hard_hold")
	game.state.lean = 1.0
	game.state.status = SlacklineState.Status.FELL
	game.state.fell_to = 1
	game._on_event({"kind": "fell", "side": 1})
	await _frames(50)
	_save(dir, "4_drop")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _save(dir: String, tag: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/slackline_feel_%s.png" % [dir, tag])
