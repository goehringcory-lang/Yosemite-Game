extends Node
## Saves screenshots of the Badger Pass ski screen at its main moments: the
## ride up the Eagle chair, picking a run at the top, skiing the green and the
## blue (under the lift), a tumble, and the results card. Needs a window (not
## --headless). Environment:
##   SHOT_HOURS   comma-separated game hours to shoot at (default 11)
##   SHOT_ONLY    comma-separated moments (default all): lift, top, green,
##                blue, black, tumble, result
##   SHOT_DIR     folder for the PNGs (default user://)
## Run: SHOT_DIR=/tmp/shots godot --path . res://tools/shots/ski_shot.tscn

const DT := 1.0 / 60.0


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	SaveManager.save_path = "user://ski_shot_save.json"
	Inventory.start_new_game()
	QuestLog.start_new_game()
	Perks.start_new_game()
	GameClock.paused = true
	GameClock.season = GameClock.Season.WINTER
	for hour in _env("SHOT_HOURS", "11").split(","):
		GameClock.minutes = int(hour) * 60
		for moment in _env("SHOT_ONLY", "lift,top,green,blue,black,tumble,result").split(","):
			await _shoot(moment, hour)
	get_tree().quit()


func _shoot(moment: String, hour: String) -> void:
	if moment == "top":
		QuestLog.active["fiore_slow_zone"] = 0
		Perks.record("ski_medal_green", 3)
		Perks.record("ski_best_green", 3120)
		Perks.record("ski_medal_blue", 1)
		Perks.record("ski_best_blue", 940)
	var game: SkiMinigame = load("res://scripts/ski/ski_minigame.gd").new()
	game.setup(11)
	add_child(game)
	await get_tree().process_frame
	match moment:
		"lift":
			game._lift_t = 0.45
			game.set_process(false)
			game._canvas.queue_redraw()
			await _frames(4)
		"top":
			game.at_top()
			game._chosen = 1
			await _frames(10)
		"green", "blue", "black", "tumble":
			game.begin("green" if moment == "tumble" else moment)
			_ski_to(game, 0.35 if moment != "tumble" else 0.5)
			if moment == "tumble":
				game.state._tumble("tree")
				game.state.down_for = 1.0
				game._on_event({"kind": "tumble"})
				for i in 20:
					game._fx.update(DT)
			game.set_process(false)
			game._canvas.queue_redraw()
			await _frames(4)
		"result":
			game.begin("blue")
			_ski_to(game, 1.0)
			game._phase_age = 4.0
			await _frames(4)
	_save(_env("SHOT_DIR", "user://"), "ski_%s_%s" % [moment, hour])
	game.queue_free()
	Perks.start_new_game()
	await get_tree().process_frame


## Skis [param game]'s run with the autopilot down to [param to] (0..1).
func _ski_to(game: SkiMinigame, to: float) -> void:
	var s := game.state
	for i in int(300.0 / DT):
		var steer := s.autopilot()
		game.step(DT, steer)
		game._fx.update(DT)
		if s.progress() >= to or game._phase != SkiMinigame.Phase.SKI:
			break


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _save(dir: String, tag: String) -> void:
	var image := get_viewport().get_texture().get_image()
	image.save_png("%s/%s.png" % [dir, tag])
