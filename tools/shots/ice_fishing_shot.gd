extends Node
## Walks out onto a frozen lake, chops a hole and fishes it, with a picture
## at each step (and a note of how far the walk got).
## Needs a window (not --headless). Environment:
##   SHOT_DIR     folder for the PNGs (default user://)
##   SHOT_REGION  region id (default may_lake)
##   SHOT_START   "col,row" of the shore cell to start from (default 7,19)
##   SHOT_SEASON / SHOT_DAY  the date (default winter, 14)
## Run: SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/ice_fishing_shot.tscn


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _frames(12)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_env("SHOT_DIR", "user://"), name])


func _ready() -> void:
	seed(7)
	Transition.hold_long_frames = false
	Wind.enabled = false
	SaveManager.save_path = "user://ice_fishing_shot_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await _frames(2)
	Gear.start_new_game()
	Gear.add(Fishing.ROD)
	GameClock.season = int(_env("SHOT_SEASON", "3"))
	GameClock.day = int(_env("SHOT_DAY", "14"))
	GameClock.paused = true
	GameClock.minutes = 12 * 60
	var weather := {"snow": 0.0, "rain": 0.0, "clouds": 0.25}
	Weather.park_today()
	Weather._today = weather
	await world.go_to_region(_env("SHOT_REGION", "may_lake"), "arrival")
	var region: Region = world.region
	var blocker: TileMapLayer = region.get_node("Blocker")
	var start := _env("SHOT_START", "7,19").split(",")
	var player: Player = world.player
	player.global_position = blocker.to_global(blocker.map_to_local(Vector2i(int(start[0]), int(start[1]))))
	player.facing = Vector2i.RIGHT
	world._camera().reset_smoothing()
	world.hud.visible = false
	world.get_node("LakeIce").refresh()
	await _frames(30)
	var from_x := player.global_position.x
	await _shot("ice_1_shore")
	# walk east, as a player would
	player.can_act = true
	Input.action_press("move_right")
	await _frames(int(_env("SHOT_WALK", "22")))
	Input.action_release("move_right")
	print("WALKED %d px east onto the ice" % int(player.global_position.x - from_x))
	await _shot("ice_2_walked_out")
	var ground := region.get_ground()
	print("on lake: ", LakeIce.is_lake(ground, player.global_position), " mode: ", Fishing.mode(player), " prompt: ", player.fishing.get_prompt())
	# chop
	player.fishing.interact(player)
	await _frames(40)
	await _shot("ice_3_chopping")
	await _frames(60)
	await _shot("ice_4_hole")
	print("holes: ", get_tree().get_nodes_in_group("ice_hole").size(), " prompt: ", player.fishing.get_prompt())
	# fish it
	player.fishing.interact(player)
	await _frames(30)
	await _shot("ice_5_line_down")
	var game: FishingMinigame = null
	for n in get_tree().root.get_children():
		if n is FishingMinigame:
			game = n
	if game:
		game._wait = 0.0
		game.rises = true
		await _frames(20)
		await _shot("ice_6_bite")
		game.line = 0.99
		await _frames(30)
	await _frames(60)
	await _shot("ice_7_caught")
	get_tree().quit()
