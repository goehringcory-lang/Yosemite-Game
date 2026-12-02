extends Node
## Films the living nature round the player (Critters.alarm, SkyLife,
## SmallLife) for before/after clips. One scene per run, picked with
## SHOT_SCENE:
##   alarm    a summer morning in Cook's Meadow: you walk up on a Steller's
##            jay, juncos, robins and a gray squirrel; the jay scolds and the
##            flock goes off in a ripple
##   hawk     a red-tailed hawk circles over feeding birds and ground
##            squirrels in El Capitan Meadow: they freeze, then dive for cover
##   sky      swifts, ravens and a vulture over El Capitan Meadow
##   hoppers  walking through Tuolumne Meadows on a late-summer afternoon
##   water    dragonflies at noon, then trout rising and midges at dusk,
##            on the Merced at Happy Isles
##   night    a summer night in Cook's Meadow (fireflies before,
##            glowworms after)
## Uses no class this change adds by name, so it also runs on the old code
## for the "before" clip. Needs a window and the movie writer:
##   SHOT_SCENE=alarm xvfb-run -a godot --path . --write-movie /tmp/alarm.avi --fixed-fps 20 res://tools/shots/nature_life_shot.tscn
## It prints "FILM_FROM <seconds>": trim the loading before that with
## ffmpeg -ss.

var world: Node


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	SaveManager.save_path = "user://nature_life_shot_save.json"
	SaveManager.delete_save()
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	seed(int(_env("SHOT_SEED", "7")))
	match _env("SHOT_SCENE", "alarm"):
		"alarm":
			await _alarm()
		"hawk":
			await _hawk()
		"sky":
			await _sky()
		"hoppers":
			await _hoppers()
		"water":
			await _water()
		"night":
			await _night()
	SaveManager.delete_save()
	get_tree().quit()


func _node(type: String) -> Node:
	var found := world.find_children("*", type, true, false)
	return found[0] if not found.is_empty() else null


func _go(region: String, spawn: String, hour: float, season: int, offset := Vector2.ZERO) -> void:
	GameClock.season = season
	await world.go_to_region(region, spawn)
	if offset != Vector2.ZERO:
		world.player.global_position += offset
	for i in 10:
		await get_tree().process_frame
	GameClock.minutes = int(hour * 60)
	GameClock.season = season
	GameClock.paused = true
	GameClock.time_changed.emit(GameClock.hour, GameClock.minutes % 60)
	Weather.park_today()
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.15}
	world.hud.visible = false
	for wanderers in world.find_children("*", "Wanderers", true, false):
		wanderers._clear()
		wanderers.set_process(false)
	var critters := _node("Critters")
	critters._birds.clear()
	critters._squirrels.clear()
	critters._flies.clear()
	critters._spawn_timer = 1000.0
	var sky := _node("SkyLife")
	if sky:
		sky._birds.clear()
		sky._timer = 1000.0
	world.player.get_node("Camera").reset_smoothing()
	for i in 20:
		await get_tree().process_frame


func _film_from() -> void:
	print("FILM_FROM %.2f" % (Engine.get_frames_drawn() / 20.0))


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Moves the player by [param by] over [param seconds], walking pace.
func _glide(by: Vector2, seconds: float) -> void:
	var from: Vector2 = world.player.global_position
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += 0.05
		world.player.global_position = from + by * minf(t / seconds, 1.0)
		world.player.velocity = by / seconds


## Walks the player along [param dir] for [param seconds], pressing the keys.
func _walk(dir: String, seconds: float) -> void:
	var steer := {"move_left": Vector2.LEFT, "move_right": Vector2.RIGHT, "move_up": Vector2.UP, "move_down": Vector2.DOWN}
	world.player.can_act = false
	world.player.steer = steer.get(dir, Vector2.RIGHT)
	await _wait(seconds)
	world.player.steer = Vector2.ZERO
	world.player.can_act = true


func _alarm() -> void:
	await _go("yosemite_village", "cooks_meadow", 8.0, GameClock.Season.SUMMER)
	var critters := _node("Critters")
	var p: Vector2 = world.player.global_position
	critters.add_bird("stellers_jay", p + Vector2(150, -10))
	for at: Vector2 in [Vector2(190, 20), Vector2(215, -24), Vector2(240, 8), Vector2(262, 36)]:
		critters.add_bird("junco", p + at)
	critters.add_bird("robin", p + Vector2(300, -14))
	critters.add_bird("robin", p + Vector2(320, 30))
	var squirrel: Dictionary = critters.add_squirrel("western_gray_squirrel", p + Vector2(250, 70))
	squirrel.age = 10.0
	_film_from()
	await _wait(1.5)
	await _glide(Vector2(210, 30), 3.0)
	await _wait(2.5)


func _hawk() -> void:
	await _go("el_capitan_meadow", "meadow", 10.0, GameClock.Season.SUMMER)
	var critters := _node("Critters")
	var p: Vector2 = world.player.global_position
	for at: Vector2 in [Vector2(-160, 40), Vector2(-120, 60), Vector2(120, 50), Vector2(150, 20), Vector2(60, 90)]:
		critters.add_bird("robin" if at.x > 0 else "junco", p + at)
	var ground: Dictionary = critters.add_squirrel("california_ground_squirrel", p + Vector2(-40, 100))
	ground.age = 10.0
	_film_from()
	await _wait(2.0)
	var sky := _node("SkyLife")
	if sky:
		var hawk: Dictionary = sky.send("red_tailed_hawk", sky._view())[0]
		hawk.pos = p + Vector2(-200, 50)
		hawk.vel = Vector2(40, 0)
		hawk.facing = 1
		hawk.turn = 0.3
	await _wait(8.0)


func _sky() -> void:
	await _go("el_capitan_meadow", "meadow", 11.0, GameClock.Season.SUMMER)
	_film_from()
	var sky := _node("SkyLife")
	await _wait(0.5)
	if sky:
		sky.send("white_throated_swift", sky._view())
		sky.send("common_raven", sky._view())
	await _wait(3.5)
	if sky:
		sky.send("turkey_vulture", sky._view())
		sky.send("white_throated_swift", sky._view())
	await _wait(6.0)


func _hoppers() -> void:
	await _go("tuolumne_meadows", _env("SHOT_SPAWN", "meadow"), 14.0, GameClock.Season.SUMMER)
	_film_from()
	await _wait(0.5)
	await _walk(_env("SHOT_DIR", "move_right"), 6.0)
	await _wait(1.0)


func _water() -> void:
	await _go(_env("SHOT_REGION", "happy_isles"), _env("SHOT_SPAWN", "isles"), 13.0, GameClock.Season.SUMMER)
	_film_from()
	await _wait(7.0)
	_debug()
	GameClock.minutes = int(19.4 * 60)
	GameClock.time_changed.emit(GameClock.hour, GameClock.minutes % 60)
	await _wait(9.0)
	_debug()


func _night() -> void:
	await _go(_env("SHOT_REGION", "yosemite_village"), _env("SHOT_SPAWN", "cooks_meadow"), 22.5, GameClock.Season.SUMMER)
	# glowworms are rare: look about until a couple are found
	var small := _node("SmallLife")
	if small:
		for i in 80:
			small._try_glow(small._view())
	_film_from()
	await _wait(9.0)


func _debug() -> void:
	if OS.get_environment("SHOT_DEBUG") == "":
		return
	var small := _node("SmallLife")
	if small:
		print("small ", small.counts(), " dragons_out ", small.dragons_out(), " rising ", small.rising(world.region), " midges ", small.midges_out(), " wind ", Wind.strength_now(), " F ", Climate.temperature_f())
