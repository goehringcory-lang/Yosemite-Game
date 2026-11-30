extends Node
## Screenshots of the animals each doing what its kind does, where its kind
## lives (Critters' habits, Coyotes): woodpeckers on the Valley's trunks
## over jays, juncos and a gray squirrel; a dipper on its rock in the Merced
## at Happy Isles; marmots, pikas and a hovering bluebird in the high
## country; a coyote mousing in El Capitan Meadow in winter; bats at dusk.
## Each animal is sent in the way the game sends it (Critters._spawn_bird
## and _spawn_squirrel), so a shot only shows what really turns up there.
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/wildlife_habits_shot.tscn
## SHOT_ONLY=valley,river,high,coyote,bats picks some of them.

var world: Node
var dir := ""


func _ready() -> void:
	SaveManager.save_path = "user://wildlife_habits_shot_save.json"
	SaveManager.delete_save()
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	dir = OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	Weather.today()
	var only := OS.get_environment("SHOT_ONLY")
	var shots := {"valley": _valley, "river": _river, "high": _high, "coyote": _coyote, "bats": _bats}
	for key: String in shots:
		if only == "" or key in only.split(","):
			await (shots[key] as Callable).call()
	SaveManager.delete_save()
	get_tree().quit()


func _critters() -> Critters:
	return world.find_children("*", "Critters", true, false)[0]


func _go(region: String, spawn: String, hour: float, season: int) -> Vector2:
	await world.go_to_region(region, spawn)
	for i in 12:
		await get_tree().process_frame
	GameClock.minutes = int(hour * 60)
	GameClock.season = season
	GameClock.paused = true
	GameClock.time_changed.emit(GameClock.hour, GameClock.minutes % 60)
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.2}
	for wanderers: Wanderers in world.find_children("*", "Wanderers", true, false):
		wanderers.set_process(false)
		wanderers._clear()
	var critters := _critters()
	critters.set_process(false)
	critters._birds.clear()
	critters._squirrels.clear()
	critters._flies.clear()
	critters._bats.clear()
	return world.player.global_position


## Sends in [param count] of each of [param kinds] as the game would, then
## lets them settle for [param seconds] with the player standing still.
func _send(kinds: Dictionary, seconds := 2.0) -> void:
	var critters := _critters()
	var view := critters._view()
	var player: Vector2 = world.player.global_position
	for kind: String in kinds:
		var came := 0
		for attempt in 40:
			if came >= int(kinds[kind]):
				break
			if Critters.BIRDS.has(kind):
				came += critters._spawn_bird(kind, view, player)
			elif not critters._spawn_squirrel(kind, view, player).is_empty():
				came += 1
		print("%s: %d of %d" % [kind, came, kinds[kind]])
	for squirrel in critters._squirrels:
		squirrel.age = 10.0
	var steps := int(seconds / 0.05)
	for i in steps:
		for bird in critters._birds:
			critters._update_bird(bird, 0.05, player)
		for squirrel in critters._squirrels:
			critters._update_squirrel(squirrel, 0.05, player, true)
	critters.queue_redraw()


func _valley() -> void:
	await _go("upper_pines", "arrival", 16.0, GameClock.Season.FALL)
	await _send({"white_headed_woodpecker": 1, "acorn_woodpecker": 1, "stellers_jay": 1, "junco": 2, "western_gray_squirrel": 2})
	await _snap("habits_valley")
	await _go("yosemite_village", "cooks_meadow", 8.0, GameClock.Season.SPRING)
	await _send({"robin": 2, "stellers_jay": 1, "junco": 2, "california_ground_squirrel": 1})
	await _snap("habits_meadow")
	await _go("el_portal", "arrival", 10.0, GameClock.Season.SPRING)
	await _send({"quail": 4, "western_fence_lizard": 2, "acorn_woodpecker": 2, "california_ground_squirrel": 1})
	await _snap("habits_el_portal")


func _river() -> void:
	await _go("happy_isles", "isles", 9.0, GameClock.Season.SUMMER)
	await _send({"american_dipper": 2, "stellers_jay": 1}, 1.6)
	await _snap("habits_dipper")


func _high() -> void:
	await _go("vogelsang", OS.get_environment("SHOT_VOGELSANG") if OS.get_environment("SHOT_VOGELSANG") != "" else "vogelsang_pass", 9.0, GameClock.Season.SUMMER)
	await _send({"american_pika": 2, "yellow_bellied_marmot": 2, "alpine_chipmunk": 1, "gray_crowned_rosy_finch": 3, "mountain_bluebird": 1})
	await _snap("habits_vogelsang")
	await _go("tuolumne_meadows", OS.get_environment("SHOT_TUOLUMNE") if OS.get_environment("SHOT_TUOLUMNE") != "" else "meadow", 9.0, GameClock.Season.SUMMER)
	await _send({"mountain_bluebird": 2, "beldings_ground_squirrel": 2, "yellow_bellied_marmot": 1, "lodgepole_chipmunk": 1, "clarks_nutcracker": 1})
	await _snap("habits_tuolumne")


func _coyote() -> void:
	var at := await _go("el_capitan_meadow", "meadow", 8.0, GameClock.Season.WINTER)
	var coyotes: Coyotes = world.find_children("*", "Coyotes", true, false)[0]
	var trotting := coyotes.add_group(at + Vector2(-230, 40), at + Vector2(600, 40))
	trotting.steps = 0.1
	var listening := coyotes.add_group(at + Vector2(-60, -50), at + Vector2(600, -50))
	listening.state = "forage"
	listening.timer = 2.0
	var pouncing := coyotes.add_group(at + Vector2(110, 60), at + Vector2(600, 60))
	pouncing.state = "forage"
	pouncing.timer = Coyote.POUNCE_TIME * 0.5
	var looking := coyotes.add_group(at + Vector2(250, -20), at + Vector2(600, -20))
	looking.state = "watch"
	looking.facing = -1
	var deer: Deer = world.find_children("*", "Deer", true, false)[0]
	var doe := deer.add_group(at + Vector2(-260, -110), at + Vector2(600, -110), Deer.look_for(false, GameClock.Season.WINTER), 1, false)
	doe.state = "watch"
	for animal in coyotes.animals() + deer.animals():
		animal.queue_redraw()
	await _snap("habits_coyote")


func _bats() -> void:
	var at := await _go("leidig_meadow", "meadow", 19.6, GameClock.Season.SUMMER)
	var critters := _critters()
	for offset: Vector2 in [Vector2(-180, -90), Vector2(60, -130), Vector2(210, -30)]:
		critters._bats.append({"pos": at + offset, "dir": 0.4, "time": offset.x * 0.01, "turn": 0.0, "jink": 0.0})
	critters.queue_redraw()
	await _snap("habits_bats")


func _snap(shot_name: String) -> void:
	for i in 8:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, shot_name])
