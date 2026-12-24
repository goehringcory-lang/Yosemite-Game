extends Node
## Saves screenshots of the slackline screen at its main moments. Needs a
## window (not --headless). Environment:
##   SHOT_HOURS   comma-separated game hours to shoot at (default 12)
##   SHOT_ONLY    comma-separated moments to shoot (default all): select,
##                ready, walk, tip, pose, handstand, sit, turned, air, fall,
##                result, gust, travel, slip (coming off), caught
##   SHOT_WEATHER clear, overcast, rain or snow (default: today's own)
##   SHOT_REGION  the area for "travel" (default mirror_lake)
##   SHOT_DIR     folder for the PNGs (default user://)
## Run: SHOT_HOURS=12,19,23 godot --path . res://tools/shots/slackline_shot.tscn

const PILOT := preload("res://tests/slack_pilot.gd")
const DT := 1.0 / 60.0


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	SaveManager.save_path = "user://slackline_shot_save.json"
	Inventory.start_new_game()
	QuestLog.start_new_game()
	Perks.start_new_game()
	Gear.owned = {"climbing_shoes": 1, "chalk_bag": 1}
	GameClock.paused = true
	match _env("SHOT_WEATHER", ""):
		"clear":
			SlacklineLight.override = {"clouds": 0.05}
		"overcast":
			SlacklineLight.override = {"clouds": 0.9}
		"rain":
			SlacklineLight.override = {"rain": 0.8, "clouds": 1.0}
		"snow":
			SlacklineLight.override = {"snow": 0.8, "clouds": 1.0}
	var only := _env("SHOT_ONLY", "select,ready,walk,tip,pose,handstand,sit,turned,air,fall,slip,caught,result,gust,travel").split(",")
	for hour in _env("SHOT_HOURS", "12").split(","):
		GameClock.minutes = int(hour) * 60
		for moment in only:
			await _shoot(moment, hour)
	get_tree().quit()


func _shoot(moment: String, hour: String) -> void:
	QuestLog.unlocks.append(SlacklineMinigame.WON)
	Perks.record("slackline_medal_short", 3)
	Perks.record("slackline_best_short", 5240)
	Perks.record("slackline_medal_camp4", 2)
	Perks.record("slackline_best_camp4", 4410)
	Perks.record("slackline_crossings", 4)
	Perks.record(SlackDares.key("camp4", "tree"), 1)
	Settings.tips = false
	var game: SlacklineMinigame = load("res://scripts/slackline/slackline_minigame.gd").new()
	var region := _env("SHOT_REGION", "mirror_lake")
	var rig := SlacklineState.travel_line(20, "Mirror Lake")
	rig["trees"] = ["white fir", "white fir"]
	if moment == "travel":
		game.setup(5, rig, region, "")
	else:
		game.setup(5)
	add_child(game)
	game.set_process(false)
	await get_tree().process_frame
	if moment != "select":
		game.begin("long" if moment == "gust" else ("travel" if moment == "travel" else "camp4"))
	else:
		game._phase_age = 1.0
	match moment:
		"ready":
			_run(game, 0.72)
		"walk", "travel":
			_walk_to(game, 0.3)
		"tip":
			_walk_to(game, 0.42)
			game.state.lean = 0.84
			game.state.lean_speed = 0.35
			game.state.sway = -0.6
			_hold(game, -1.0, 6)
		"pose", "handstand", "sit", "turned":
			_walk_to(game, 0.52)
			_settle(game)
			game.state.start_trick({"pose": "stand", "handstand": "stand", "sit": "low", "turned": "turn"}[moment])
			var deep: int = {"pose": 2, "handstand": 3, "sit": 3, "turned": 2}[moment]
			for i in 900:
				_steady(game)
				if game.state.stuck and game.state.chain.size() < deep:
					game.state.push_on()
				if game.state.chain.size() == deep:
					break
			if moment == "turned":
				game.state.stand_up()
				_run(game, 0.0)
				for i in 70:
					_steady(game)
		"air":
			_walk_to(game, 0.4)
			_settle(game)
			game.state.jump()
			for i in 400:
				if not game.state.bounce.air and absf(game.state.bounce.vy) < 12.0 and game.state.bounce.y < -3.0:
					game.state.jump()
				var b: SlackBounce = game.state.bounce
				if b.air and b.tuck == "" and b.vy > 0.0 and 2.0 * b.vy / SlackBounce.G > 0.45:
					game.state.dynamic_trick(-1)
				_steady(game)
				if game.state.bounce.tuck == "grab" and game.state.bounce.tuck_t > game.state.bounce.tuck_dur * 0.5:
					break
		"slip", "caught":
			_walk_to(game, 0.42)
			game.state.lean = 0.99
			game.state.lean_speed = 1.6
			_hold(game, 0.0, 16)
			if moment == "caught":
				game.state.catch_line()
				for i in 50:
					_steady(game)
		"fall":
			_walk_to(game, 0.42)
			game.state.catches_left = 0
			game.state.lean = 0.99
			game.state.lean_speed = 1.6
			_hold(game, 0.0, 10)
			_run(game, 0.22)
		"result":
			_walk_to(game, 1.0)
			_run(game, 6.0)
		"gust":
			_walk_to(game, 0.45)
			game.state._gust_side = 1.0
			game.state._gust_left = 1.0
			_hold(game, 0.0, 14)
	_tick(game)
	await _frames(4)
	await _save(_env("SHOT_DIR", "user://"), "slackline_%s_%s" % [moment, hour])
	game.queue_free()
	await get_tree().process_frame


## One frame of the screen, without its own keys.
func _tick(game: SlacklineMinigame) -> void:
	var walking := game._phase == SlacklineMinigame.Phase.WALK
	if walking:
		game._phase = SlacklineMinigame.Phase.READY
		game._phase_age = 0.0
		game._process(0.0001)
		game._phase = SlacklineMinigame.Phase.WALK
	for e in game.state.take_events():
		game._on_event(e)
	game._feel.update(DT)
	game._move(DT)
	game._canvas.queue_redraw()


func _run(game: SlacklineMinigame, seconds: float) -> void:
	for i in int(seconds / DT):
		game._process(DT)


func _hold(game: SlacklineMinigame, push: float, frames: int) -> void:
	for i in frames:
		game.state.step(DT, push, 0.0)
		_after(game)


func _after(game: SlacklineMinigame) -> void:
	game._balance.step(DT, game.state, game._ahead())
	for e in game.state.take_events():
		game._on_event(e)
	game._shown_score = game.state.score
	game._time += DT
	game._feel.update(DT)
	game._edges_clock(DT)
	game._popups.assign(game._popups.filter(func(p: Dictionary) -> bool:
		p.age += DT
		return p.age < 1.6))
	game._move(DT)


func _walk_to(game: SlacklineMinigame, far: float) -> void:
	game.go()
	var pilot := PILOT.new(3)
	pilot.delay = 0.2
	while game.state.status == SlacklineState.Status.WALKING and game.state.progress < far:
		pilot.step_quiet(game.state, DT)
		_after(game)


## Lets the line go quiet under a perfectly steady hand.
func _settle(game: SlacklineMinigame) -> void:
	for i in 120:
		_steady(game, true)


func _steady(game: SlacklineMinigame, down := false) -> void:
	game.state.step(DT, clampf(-(game.state.lean * 4.0 + game.state.lean_speed * 1.5), -1.0, 1.0), 0.0, down)
	_after(game)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _save(dir: String, shot: String) -> void:
	await RenderingServer.frame_post_draw
	var path := dir.path_join(shot + ".png")
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))
