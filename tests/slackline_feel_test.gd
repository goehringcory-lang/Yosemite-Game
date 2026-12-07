extends Node
## Headless test of how the slackline feels (SlacklineFeel): the camera leans in
## on a hard hold and never shows past the picture, Camera moves off keeps it
## still, a save gives a hit-stop that ends, the sounds and rumble cues exist,
## and the screen settles in when it opens.
## Run: godot --headless --path . res://tests/slackline_feel_test.tscn
## Exit code is the number of failed checks.

const DT := 1.0 / 60.0

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	SaveManager.save_path = "user://slackline_feel_test_save.json"
	SaveManager.delete_save()
	Inventory.start_new_game()
	QuestLog.start_new_game()
	Perks.start_new_game()
	test_assets()
	await test_camera()
	await test_hit_stop()
	await test_camera_off()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_assets() -> void:
	for id in ["slack_hum", "slack_pines", "slack_ratchet", "slack_thud", "slack_save", "slack_stick",
			"slack_creak_1", "slack_creak_2", "slack_creak_3", "slack_step_1", "slack_step_2", "slack_step_3",
			"slack_breath_1", "slack_breath_2"]:
		check(ResourceLoader.exists("res://assets/audio/%s.wav" % id), "%s is built" % id)
	for cue in ["wobble", "save", "land", "stuck"]:
		check(Rumble.CUES.has(cue), "rumble cue %s" % cue)
	check(Sound.VARIANTS.get("slack_creak", 0) == 3 and Sound.VARIANTS.get("slack_step", 0) == 3, "creak and step takes are registered")


func _open(seed := 5) -> SlacklineMinigame:
	var game := SlacklineMinigame.new()
	game.setup(seed)
	add_child(game)
	await get_tree().process_frame
	return game


func _run(game: SlacklineMinigame, seconds: float) -> void:
	for i in int(seconds / DT):
		game._process(DT)


func test_camera() -> void:
	Settings.camera_moves = true
	var game := await _open()
	var feel: SlacklineFeel = game._feel
	check(feel.zoom > 1.1, "the screen opens leaning in (zoom %.2f)" % feel.zoom)
	_run(game, 2.0)
	check(is_equal_approx(feel.zoom, 1.0) or absf(feel.zoom - 1.0) < 0.01, "and settles to the whole scene (zoom %.3f)" % feel.zoom)
	game.begin("camp4")
	game.go()
	_run(game, 1.5)
	check(feel.zoom > 1.02 and feel.zoom < 1.08, "walking on, the view follows in a little (zoom %.3f)" % feel.zoom)
	var calm := feel.zoom
	game.state.lean = 0.88
	for i in 90:
		game.state.lean = 0.88
		game._feel.update(DT)
		feel._camera(DT)
	check(feel.zoom > calm + 0.05, "a hard hold leans the view in (%.3f -> %.3f)" % [calm, feel.zoom])
	check(feel.zoom <= SlacklineFeel.ZOOM_MAX + 0.02, "but never past the limit (%.3f)" % feel.zoom)
	# the picture always covers the screen
	var covered := true
	for focus in [Vector2(0, 0), Vector2(480, 270), Vector2(240, 135), Vector2(20, 250)]:
		feel.focus = focus
		var world := Control.new()
		feel.apply(world)
		var tl := world.position
		var br := world.position + SlacklineFeel.SCREEN * world.scale
		covered = covered and tl.x <= 0.0 and tl.y <= 0.0 and br.x >= 479.0 and br.y >= 269.0
		world.free()
	check(covered, "the view never shows past the picture")
	feel.focus = SlacklineFeel.SCREEN / 2.0
	check(feel.to_screen(Vector2(240, 135)).distance_to(SlacklineFeel.SCREEN / 2.0) < 30.0, "callouts map into the zoomed view")
	game.leave()
	await get_tree().process_frame


func test_hit_stop() -> void:
	Settings.camera_moves = true
	var game := await _open()
	game.begin("camp4")
	game.go()
	_run(game, 0.5)
	var feel: SlacklineFeel = game._feel
	check(feel.time_scale() == 1.0, "no hit-stop on an ordinary walk")
	feel.on_event({"kind": "close_call"})
	check(feel.time_scale() < 1.0, "a save slows time a hair")
	_run(game, 0.3)
	check(feel.time_scale() == 1.0, "and it lets go again")
	game.leave()
	await get_tree().process_frame


func test_camera_off() -> void:
	Settings.camera_moves = false
	var game := await _open()
	var feel: SlacklineFeel = game._feel
	game.begin("camp4")
	game.go()
	game.state.lean = 0.9
	_run(game, 1.0)
	check(feel.zoom == 1.0, "Camera moves off keeps the view still")
	feel.on_event({"kind": "trick", "name": "x", "points": 1})
	check(feel.time_scale() == 1.0, "and there is no hit-stop")
	game.leave()
	await get_tree().process_frame
	Settings.camera_moves = true
