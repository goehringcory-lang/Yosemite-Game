extends Node
## One picture of every mini-game screen but climbing and slackline (which
## have their own shots). Needs a window:
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/minigames_shot.tscn
## SHOT_ONLY (comma-separated) picks screens.

const DT := 1.0 / 60.0

var dir := ""


func _ready() -> void:
	seed(7)
	dir = OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	DirAccess.make_dir_recursive_absolute(dir)
	SaveManager.save_path = "user://minigames_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	Inventory.start_new_game()
	QuestLog.start_new_game()
	Perks.start_new_game()
	Gear.start_new_game()
	GameClock.paused = true
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 12 * 60
	var back := ColorRect.new()
	back.color = Color("5c7a3a")
	back.size = Vector2(960, 540)
	add_child(back)
	var only := OS.get_environment("SHOT_ONLY")
	for name in ["cast", "reel", "ice", "cables", "rockwork", "ultimate", "pack", "sandwich", "rescue", "lift", "top", "ski", "tumble"]:
		if only == "" or name in only.split(","):
			await _shoot(name)
	get_tree().quit()


func _shoot(name: String) -> void:
	var screen: Node
	match name:
		"cast", "reel", "ice":
			var game := FishingMinigame.new()
			add_child(game)
			game.set_process(false)
			var fish: Dictionary = Fishing.FISH[0]
			if name == "ice":
				game.start_ice(fish)
			else:
				game.start(fish, 4)
			if name == "cast":
				for i in 30:
					game.step(DT, false)
				game.meter_pos = game.meter_center
				game.press()
				for i in 45:
					game.step(DT, false)
			else:
				game.phase = FishingMinigame.Phase.REEL
				game.fish_at = 0.55
				game.band = 0.4
				game.line = 0.6
				game._show_label()
			game._canvas.queue_redraw()
			screen = game
		"cables":
			var game := CablesMinigame.new()
			add_child(game)
			game.set_process(false)
			game.start("crowded", 4)
			game.board = 3
			game.grip = 0.7
			for i in 40:
				game.step(DT)
			screen = game
		"rockwork":
			var game := RockWork.new()
			add_child(game)
			game.set_process(false)
			game.start(4)
			for i in 40:
				game.step(DT)
			screen = game
		"ultimate":
			var game: Node = load("res://scripts/traditions/ultimate_screen.gd").new()
			game.setup("merced_lake", 3)
			add_child(game)
			await _frames(90)
			game.set_process(false)
			screen = game
		"pack":
			var game := PackScreen.new()
			game.setup(3)
			add_child(game)
			# the first two mules half loaded
			for i in 7:
				game.packing.press()
				game.packing.move(1)
				if i == 3:
					game.packing.cursor = 0
			await _frames(20)
			game.set_process(false)
			screen = game
		"sandwich":
			var game := SandwichScreen.new()
			game.setup(7 * 60, 8 * 60, 3)
			add_child(game)
			await _frames(30)
			game.set_process(false)
			screen = game
		"rescue":
			var lower := RescueLower.new()
			add_child(lower)
			lower.set_process(false)
			lower.start(load("res://data/routes/swan_slab.tres"), load("res://assets/sprites/npcs/visitor_tourist.png"))
			for i in 150:
				lower.step(DT, true)
			if true:
				lower._canvas.queue_redraw()
			screen = lower
		"lift", "top", "ski", "tumble":
			GameClock.minutes = 11 * 60
			GameClock.season = GameClock.Season.WINTER
			# a day with a view
			while Weather.today().get("snow", 0.0) > 0.0 or Weather.today().get("clouds", 0.0) > 0.4:
				GameClock.day += 1
			var game: Node = load("res://scripts/ski/ski_minigame.gd").new()
			game.setup(5)
			add_child(game)
			game.set_process(false)
			if name == "lift":
				game._lift_t = 0.45
			elif name == "top":
				game.at_top()
			else:
				game.at_top()
				game.begin("blue")
				for i in 420:
					game.state.x = game.state.center(game.state.y)
					game.step(DT, 0.0)
				game._cam = Vector2(game.state.x, game.state.y)
				if name == "tumble":
					game.state.status = SkiState.Status.TUMBLE
					game._speech = {"text": "Oof. Snow down my neck.", "age": 0.2}
			game._canvas.queue_redraw()
			game._hud.queue_redraw()
			screen = game
	await _frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
	screen.queue_free()
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
