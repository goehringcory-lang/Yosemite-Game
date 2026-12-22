extends Node
## Saves a picture of each thing that happens live on the climbing screen:
## every crux as it plays on the wall (ClimbCruxStage), a throw, the last
## chance to hang on, and the wall's moments (WallMoments). Needs a window.
## Environment:
##   LIVE_ONLY    comma-separated names to shoot (default all): timing, foot,
##                rhythm, mash, dyno, throw, leap, land, save, swing, layback, clip,
##                booty, rock, gust, tuck, loose, swifts, frog, lizard, aim
##   LIVE_HOUR    game hour (default 10)
##   LIVE_DIR     folder for the PNGs (default user://)
## Run: LIVE_DIR=/tmp/live xvfb-run godot --path . res://tools/shots/climb_live_shot.tscn

const ALL := "timing,foot,rhythm,mash,dyno,throw,leap,land,save,swing,layback,clip,booty,rock,gust,tuck,loose,swifts,frog,lizard,aim"
const ROUTES := {"foot": "snake_dike", "lizard": "snake_dike", "swing": "the_nose", "clip": "firefall_slab", "swifts": "the_nose", "layback": "the_nose"}


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	Settings.apply_sharp_text(get_window()) # as the game starts
	GameClock.paused = true
	GameClock.minutes = int(_env("LIVE_HOUR", "10")) * 60
	for what in _env("LIVE_ONLY", ALL).split(","):
		await _shoot(what)
	get_tree().quit()


func _shoot(what: String) -> void:
	var route: RouteData = load("res://data/routes/%s.tres" % ROUTES.get(what, "nutcracker"))
	Gear.owned = {"climbing_shoes": 1, "chalk_bag": 1, "harness": 1, "quickdraw": 6, "rope": 1, "cam": 8}
	Inventory.items.clear()
	Inventory.add("trail_mix", 2)
	var game: ClimbMinigame = load("res://scenes/climb/climb_minigame.tscn").instantiate()
	game.setup(route, 4)
	game.state.conditions = WallWeather.CALM.duplicate()
	add_child(game)
	game.skip_intro()
	game._scout_t = -1.0
	game._pitch_age = 99.0
	game._banner_age = 99.0
	var s := game.state
	game.moments.plan.clear()
	# Up the line a few rows, a piece in every other one.
	while s.row < 4:
		for d in [0, -1, 1]:
			if int(s.line.get(s.row + 1, -1)) == s.col + d:
				s.interactive = false
				s.move(d)
				s.interactive = true
				break
		if s.row % 2 == 0:
			s.protection_row = s.row
			s.protection.append({"cell": Vector2i(s.col, s.row), "kind": "cam", "hw": "cam", "quality": "good", "color": CamSizes.color(s.row % 4), "name": "Cam"})
	s.stamina = 62
	s.message = ""
	s.take_events()
	game.moments.take_events()
	game.moments.active = {}
	game._shown = Vector2(s.col, s.row)
	game._view_row = s.row
	game._move_t = 1.0
	game._toast_age = 99.0
	for i in 3:
		await get_tree().process_frame
	_set_up(game, what)
	for i in 12:
		_hold(game, what)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_env("LIVE_DIR", "user://").path_join("live_%s.png" % what))
	for a in ["move_down", "assist"]:
		Input.action_release(a)
	game.queue_free()
	await get_tree().process_frame


func _set_up(game: ClimbMinigame, what: String) -> void:
	var s := game.state
	var cell := Vector2i(s.col, s.row)
	match what:
		"timing", "foot", "rhythm", "mash", "dyno", "swing", "layback", "clip", "booty":
			var kind: String = "timing" if what == "foot" else what
			s.pending = {"kind": kind, "name": {"foot": "The blank step", "rhythm": "Harding Slot", "mash": "The mantel", "swing": "King Swing", "layback": "The layback"}.get(what, "Fingerlocks"),
				"window": 0.26, "row": s.row, "cell": cell, "index": 1, "count": 2, "need": 9}
			game._start_crux()
			game._crux_grace = 99.0
		"throw", "leap", "land":
			for d in [1, -1, 0]:
				if s.can_throw(d):
					s.start_throw(d)
					game._start_crux()
					break
			if what != "throw" and game._crux.has("check"):
				game._ease_stage(1.0)
				(game._crux.check as ThrowCheck).charge = (game._crux.check as ThrowCheck).center
				game._leap_now()
		"save":
			s.peel("crux")
			game._after_action(Vector3i(s.col, s.row, s.pitch))
			game._crux_grace = 99.0
		"rock", "gust", "swifts", "frog", "lizard", "loose":
			game.moments.start(what, s)
		"tuck":
			game.moments.start("rock", s)
			Input.action_press("move_down")
		"aim":
			Input.action_press("assist")


func _hold(game: ClimbMinigame, what: String) -> void:
	var c := game._crux
	match what:
		"timing", "foot":
			c.pos = 0.72
			c.center = 0.6
		"rhythm":
			c.done = 3
			c.left_next = false
		"mash":
			c.done = 4
		"dyno":
			c.holding = true
			c.charge = 0.55
			c.center = 0.68
		"throw":
			(c.check as ThrowCheck).charge = 0.52
		"leap":
			game._move_t = 0.5
			game._hitstop = 1.0
		"land":
			if game._move_kind == "leap":
				game._move_t = 0.999
			game._hitstop = 0.0
			game._land_age = 0.12
		"save":
			(c.check as SaveCheck).time_left = 1.7
			(c.check as SaveCheck).done = 1
		"swing":
			(c.check as SwingCheck).angle = 0.62
			(c.check as SwingCheck).speed = 1.2
		"layback":
			(c.check as LaybackCheck).tension = 0.5
			(c.check as LaybackCheck).steps = 2
		"clip":
			(c.check as ClipCheck).pos = 0.45
		"booty":
			(c.check as BootyCheck).pos = 0.3
			(c.check as BootyCheck).knocks = 1
		"rock":
			game.moments.active.t = 1.75
		"tuck":
			game.moments.active.t = 0.9
		"gust":
			game.moments.active.t = 1.6
		"loose":
			game.moments.active.t = 1.2
		"swifts":
			game.moments.active.t = 0.8
