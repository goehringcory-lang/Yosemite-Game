extends Node
## Films a climb played by keys alone (tests/climb_live_bot.gd), with every
## crux, throw, save and wall moment as a player meets them. Needs a window:
##   xvfb-run godot --path . --fixed-fps 30 --write-movie /tmp/f/frame.png \
##       res://tools/shots/climb_play_film.tscn
## Environment:
##   PLAY_ROUTE    route id (default nutcracker)
##   PLAY_SEED     the wall and the player (default 5)
##   PLAY_PITCH    pitch to start on (default 0)
##   PLAY_SECONDS  how long to film (default 30)
##   PLAY_HOUR     game hour (default 11)
##   PLAY_ERROR    how far off the player's timing is, in seconds
##   PLAY_CRUXES   cruxes to play on the first moves, "swing,layback", in order
##   PLAY_MOMENTS  what the wall does, "3:rock,5:gust" (row:kind) on that pitch
##   PLAY_OFF      row to come off at (a save), -1 = never


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	var route: RouteData = load("res://data/routes/%s.tres" % _env("PLAY_ROUTE", "nutcracker"))
	Gear.owned = {"climbing_shoes": 1, "chalk_bag": 1, "harness": 1, "quickdraw": 8, "rope": 1, "cam": 8}
	for id: String in route.required_gear:
		Gear.owned[id] = maxi(int(Gear.owned.get(id, 0)), int(route.required_gear[id]))
	Inventory.items.clear()
	Inventory.add("trail_mix", 3)
	Inventory.add("acorn_cake", 4)
	GameClock.paused = true
	GameClock.minutes = int(_env("PLAY_HOUR", "11")) * 60
	var run := int(_env("PLAY_SEED", "5"))
	seed(run)
	var game: ClimbMinigame = load("res://scenes/climb/climb_minigame.tscn").instantiate()
	game.setup(route, run)
	game.state.conditions = WallWeather.CALM.duplicate()
	game.state.pitch = int(_env("PLAY_PITCH", "0"))
	game.state._start_pitch()
	add_child(game)
	await get_tree().process_frame
	game.skip_intro()
	game._scout_t = -1.0
	if _env("PLAY_MOMENTS", "") != "":
		game.moments.plan.clear()
		for part in _env("PLAY_MOMENTS", "").split(","):
			game.moments.plan[int(part.get_slice(":", 0))] = part.get_slice(":", 1)
	var bot := ClimbLiveBot.new(run)
	bot.error = float(_env("PLAY_ERROR", "0.04"))
	bot.beat = 0.35
	var cruxes := Array(_env("PLAY_CRUXES", "").split(",", false))
	var off_at := int(_env("PLAY_OFF", "-1"))
	for i in int(float(_env("PLAY_SECONDS", "30")) * 30.0):
		var s := game.state
		if game._phase == ClimbMinigame.Phase.CLIMB and game._move_t >= 1.0 and game.reaching == null and s.status == ClimbState.Status.CLIMBING:
			var before := Vector3i(s.col, s.row, s.pitch)
			if off_at >= 0 and s.row >= off_at:
				off_at = -1
				s.peel("spent")
				game._after_action(before)
			elif s.row >= 1 and not cruxes.is_empty() and i % 45 == 0:
				s.pending = {"kind": cruxes.pop_front(), "name": "The move", "window": 0.25, "row": s.row, "cell": Vector2i(s.col, s.row), "index": 1, "count": 1, "tries": 0}
				game._start_crux()
		bot.step(game, 1.0 / 30.0)
		await get_tree().process_frame
	get_tree().quit()
