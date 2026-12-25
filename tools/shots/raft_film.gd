extends Node
## Plays a raft trip by keys and takes a still at the end of each step, or
## films it. Needs a window:
##   xvfb-run godot --path . --resolution 1920x1080 res://tools/shots/raft_film.tscn
##   xvfb-run godot --path . --resolution 1920x1080 --fixed-fps 30 \
##       --write-movie /tmp/f/frame.png res://tools/shots/raft_film.tscn
## Environment:
##   RAFT_START  "float" (default), "stand" (at Wade's counter), "beach" (pulled
##               over there) or "swim"
##   RAFT_X      where on the river, in the Valley's one frame (default 6222, the
##               launch at Curry Village; Sentinel Beach is at -1092)
##   RAFT_BANK   "north" or "south", for the beach (default south)
##   RAFT_KEYS   what's held in each step: "left, left run, use, , down". Use is
##               a tap; up and down also move in a menu.
##   RAFT_STEP   seconds a step (default 1)
##   RAFT_MATE   who's along: raft_opal (default), greg, jennie_curry, john_muir
##   RAFT_DAY, RAFT_HOUR   the day of summer (default 12) and the hour (default 12)
##   RAFT_RAIN   how hard it's raining, 0 to 1
##   RAFT_FLOATS how many floats you've done (default 2; 0 is the first)
##   RAFT_CARD   what this trip has put on the River Card so far ("beach, swim":
##               RiverCard.SPOTS)
##   RAFT_TIPS   1 for the lesson cards
##   RAFT_SEED   (default 7)
##   RAFT_OUT    where the stills go (default /tmp/raft_film; "" for none)

const HELD := {"left": "move_left", "right": "move_right", "up": "move_up", "down": "move_down", "run": "run"}

var world: Node


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.has_environment(key) else fallback


func _ready() -> void:
	seed(int(_env("RAFT_SEED", "7")))
	Transition.hold_long_frames = false
	Settings.tips = _env("RAFT_TIPS", "") != ""
	Settings.apply_sharp_text(get_window())
	SaveManager.save_path = "user://raft_film.json"
	SaveManager.delete_save()
	NewGame.reset_all()
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	for i in 3:
		await get_tree().process_frame
	# (the first day's card would sit where the raft's lessons go)
	var first := get_tree().get_first_node_in_group("first_day") as FirstDay
	first.done = PackedStringArray(FirstDay.LESSONS)
	Inventory.add("trail_mix", 3)
	Rafting.floats = int(_env("RAFT_FLOATS", "2"))
	for id in _env("RAFT_CARD", "").split(",", false):
		Rafting.card[id.strip_edges()] = false
	_set_day()
	await _start()
	world._camera().reset_smoothing()
	for i in 20:
		await get_tree().physics_frame
	var out := _env("RAFT_OUT", "/tmp/raft_film")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	var step := float(_env("RAFT_STEP", "1"))
	var keys := _env("RAFT_KEYS", ",,,,").split(",")
	for n in keys.size():
		await _play(keys[n], step)
		if out != "":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [out, n])
		print("%d  %s  %s" % [n, world.region.region_id, Rafting.you_at().round()])
	get_tree().quit()


func _set_day() -> void:
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = int(_env("RAFT_DAY", "12"))
	GameClock.minutes = roundi(float(_env("RAFT_HOUR", "12")) * 60.0)
	Weather.shape_off = true
	Weather.park_today()
	var rain := float(_env("RAFT_RAIN", "0"))
	Weather._today = {"snow": 0.0, "rain": rain, "clouds": maxf(rain, 0.2)}
	GameClock.day_started.emit(GameClock.day, GameClock.season, GameClock.year)


func _start() -> void:
	var how := _env("RAFT_START", "float")
	var x := float(_env("RAFT_X", str(Rafting.LAUNCH.x)))
	var south := _env("RAFT_BANK", "south") == "south"
	var at := Vector2(x, River.lane(x)) if how == "float" else RiverLife.shore(x, south, 19.0)
	if how == "stand":
		at = RaftStand.AT + ValleyAtlas.pos(RaftStand.REGION)
	var minutes := GameClock.minutes
	await world.go_to_region(River.home_of(at), "arrival")
	GameClock.minutes = minutes
	var player: Player = world.player
	var corner := ValleyAtlas.pos(world.region.region_id)
	if how == "stand":
		player.global_position = RaftStand.AT + Vector2(0, 14)
		_face_up(player)
		return
	player.global_position = at - corner
	Rafting.out = true
	Rafting.mate = _env("RAFT_MATE", "raft_opal")
	Rafting.trip = {"bumps": 0, "from": GameClock.minutes}
	Rafting.raft_at = at
	Rafting.raft_heading = PI if how == "float" else (PI * 0.62 if south else -PI * 0.62)
	Rafting._board(player)
	if how == "float":
		return
	for i in 3:
		await get_tree().physics_frame
	Rafting.go_ashore(player, RaftRide.step_out(player, at, -RiverChart.off_bank(at), corner))
	await get_tree().physics_frame
	if Rafting._towel:
		player.global_position = Rafting._towel.position + Vector2(0, 12 if not south else 16)
		_face_up(player)
		if how == "swim":
			await Rafting.go_swimming(player, Rafting._towel.water)


func _face_up(player: Player) -> void:
	player.facing = Vector2i.UP
	player.interaction_area.position = Vector2(0, -24)


## One step: [param keys] held for [param seconds] ("use" tapped).
func _play(keys: String, seconds: float) -> void:
	var held := keys.split(" ", false)
	for key: String in HELD:
		if key in held:
			Input.action_press(HELD[key])
		else:
			Input.action_release(HELD[key])
	for tap: Array in [["use", "interact"], ["up", "ui_up"], ["down", "ui_down"]]:
		if tap[0] in held:
			for down: bool in [true, false]:
				var event := InputEventAction.new()
				event.action = tap[1]
				event.pressed = down
				Input.parse_input_event(event)
	for i in roundi(seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
