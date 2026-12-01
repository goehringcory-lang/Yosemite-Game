extends Node
## Saves screenshots of the first-try lesson card (Lessons) over each
## activity screen: fishing (back cast, then the reel), skiing, the slackline,
## volleyball, the Half Dome cables and the rescue lower. Needs a window (not
## --headless). Environment:
##   SHOT_ONLY  comma-separated moments (default all): fishing, reel, skiing,
##              slackline, volleyball, cables, lower
##   SHOT_PAD   1 to show the gamepad's buttons
##   SHOT_DIR   folder for the PNGs (default user://)
## Run: SHOT_DIR=/tmp/shots godot --path . res://tools/shots/lessons_shot.tscn

const DT := 1.0 / 60.0


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	get_window().size = Vector2i(960, 540)
	Settings.tips = true
	Settings.prompts = Settings.Prompts.GAMEPAD if _env("SHOT_PAD", "") == "1" else Settings.Prompts.KEYBOARD
	Perks.start_new_game()
	GameClock.paused = true
	GameClock.minutes = 11 * 60
	for moment in _env("SHOT_ONLY", "fishing,reel,skiing,slackline,volleyball,cables,lower").split(","):
		await _shoot(moment)
	get_tree().quit()


func _shoot(moment: String) -> void:
	Lessons.start_new_game()
	var node: Node
	match moment:
		"fishing", "reel":
			var game := FishingMinigame.new()
			add_child(game)
			Lessons.begin("fishing")
			game.start({"id": "rainbow_trout", "fight": 0.3}, 4)
			game.set_process(false)
			if moment == "reel":
				Lessons.did("fishing", "back")
				Lessons.did("fishing", "forward")
				Lessons._finishing = ""
				game.phase = FishingMinigame.Phase.REEL
				game.fish_at = 0.55
				game.band = 0.35
				game.line = 0.5
				game._show_label()
			else:
				game._grace = 0.0
				for i in 30:
					game.step(DT, false)
			node = game
		"skiing":
			GameClock.season = GameClock.Season.WINTER
			var ski: SkiMinigame = load("res://scripts/ski/ski_minigame.gd").new()
			ski.setup(11)
			add_child(ski)
			await get_tree().process_frame
			ski.begin("green")
			for i in 90:
				ski.step(DT, ski.state.autopilot() * 0.0)
			ski.set_process(false)
			node = ski
		"slackline":
			var line: SlacklineMinigame = load("res://scripts/slackline/slackline_minigame.gd").new()
			line.setup(5)
			add_child(line)
			await get_tree().process_frame
			line.begin("camp4")
			line.go()
			node = line
		"volleyball":
			var screen := VolleyballScreen.new()
			screen.setup([{"name": "Dutch", "look": VolleyballCourt.look_of("hsc_merced_lake_manager")},
				{"name": "Theo", "look": VolleyballCourt.look_of("hsc_merced_lake_housekeeper")}],
				{"name": "Annie Cole", "look": VolleyballCourt.look_of("hsc_merced_lake_cook", true)}, 11)
			add_child(screen)
			screen.set_process(false)
			node = screen
		"cables":
			var cables: CablesMinigame = load("res://scripts/world/cables_minigame.gd").new()
			add_child(cables)
			Lessons.begin("cables")
			cables.start("quiet", 3)
			cables.set_process(false)
			for i in 40:
				cables.step(DT)
			node = cables
		"lower":
			var lower := RescueLower.new()
			add_child(lower)
			lower.set_process(false)
			lower.start(load("res://data/routes/swan_slab.tres"), load("res://assets/sprites/npcs/visitor_tourist.png"))
			Lessons.begin("lower")
			for i in 40:
				lower.step(DT, true)
			node = lower
	# let the card fade in
	for i in 40:
		await get_tree().process_frame
	if node.has_method("queue_redraw"):
		node.queue_redraw()
	var canvas: Variant = node.get("_canvas")
	if canvas is CanvasItem:
		(canvas as CanvasItem).queue_redraw()
	await RenderingServer.frame_post_draw
	var tag := "lesson_%s%s" % [moment, "_pad" if _env("SHOT_PAD", "") == "1" else ""]
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_env("SHOT_DIR", "user://"), tag])
	node.queue_free()
	await get_tree().process_frame
