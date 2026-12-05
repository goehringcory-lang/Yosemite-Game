extends Node
## Short clips of the rewards pass (feel when you act): things handed over
## flying in from the giver, the "Quest complete" stamp, the purse bump, the
## push-off into a run, wading into water, Use on a small thing, and a menu
## press. One part per run (SHOT_PART), HUD showing. Needs a window.
## Environment:
##   SHOT_PART     give | run | wade | menu (default give)
##   SHOT_REGION   region id (default yosemite_village)
##   SHOT_SPAWN    spawn (default arrival)
##   SHOT_HOUR     game hour (default 10)
##   SHOT_OFFSET   "x,y" to move the player first (optional)
##   SHOT_FRAMES   frames before quitting (default 150)
## xvfb-run -a godot --path . --fixed-fps 30 --write-movie /tmp/give.avi res://tools/shots/reward_shot.tscn


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


var world: Node
var player: Player


func _ready() -> void:
	SaveManager.save_path = "user://reward_shot_save.json"
	SaveManager.delete_save()
	Wind.enabled = false
	Settings.arrival_titles = false
	seed(7)
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.season = 1
	GameClock.day = 5
	GameClock.minutes = int(float(_env("SHOT_HOUR", "10")) * 60.0)
	GameClock.paused = true
	await world.go_to_region(_env("SHOT_REGION", "yosemite_village"), _env("SHOT_SPAWN", "arrival"))
	GameClock.paused = true
	player = world.player
	var shift := OS.get_environment("SHOT_OFFSET").split(",")
	if shift.size() == 2:
		player.global_position += Vector2(float(shift[0]), float(shift[1]))
		player.get_node("Camera").reset_smoothing()
	# no first-day cards or lessons over the clip
	for card in get_tree().get_nodes_in_group("hud_keep_clear"):
		card.visible = false
	Settings.tips = false
	await get_tree().create_timer(0.6).timeout
	match _env("SHOT_PART", "give"):
		"give":
			await _give()
		"run":
			await _run()
		"wade":
			await _wade()
		"menu":
			await _menu()
	get_tree().quit()


func _where() -> void:
	print("SCREEN ", player.get_global_transform_with_canvas().origin)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _face(dir: Vector2i) -> void:
	player.facing = dir
	player.interaction_area.position = Vector2(dir) * 24.0


## Facing someone, they hand over three things, then the quest stamp.
func _give() -> void:
	var talker: Node2D = null
	var best := INF
	var people: Array = world.region.find_children("*", "NPC", true, false)
	if people.is_empty():
		people = get_tree().get_nodes_in_group("talkers")
	for n: Node2D in people:
		var d := n.global_position.distance_to(player.global_position)
		if d < best:
			best = d
			talker = n
	if talker:
		talker.set_process(false)
		talker.set_physics_process(false)
		player.global_position = talker.global_position + Vector2(0, float(_env("SHOT_GAP", "26")))
		_face(Vector2i.UP)
		await _frames(2)
		print("talker ", talker.name, " at ", talker.global_position, " target ", player.get_target())
	player.get_node("Camera").reset_smoothing()
	await _frames(20)
	for id: String in ["california_blackberry", "hazelnut", "chanterelle"]:
		if ItemDB.get_item(id):
			Inventory.add(id)
		else:
			Inventory.add("lamon_apple")
	await _frames(60)
	var quest: QuestData = QuestLog.QUESTS[0]
	world.hud._on_quest_done(quest)
	await _frames(int(_env("SHOT_FRAMES", "150")))


## Standing, then breaking into a run to the right, and pulling up.
func _run() -> void:
	player.get_node("Camera").reset_smoothing()
	await _frames(15)
	_where()
	Input.action_press("run")
	Input.action_press("move_right")
	await _frames(30)
	Input.action_release("move_right")
	Input.action_release("run")
	await _frames(20)
	Input.action_press("run")
	Input.action_press("move_left")
	await _frames(30)
	Input.action_release("move_left")
	Input.action_release("run")
	await _frames(30)


## Walks into the nearest water from a few steps back.
func _wade() -> void:
	var feet: Footfall = null
	for child in player.get_children():
		if child is Footfall:
			feet = child
	var origin := player.global_position
	var found := Vector2.INF
	for r in range(16, 600, 8):
		for k in 32:
			var at := origin + Vector2.from_angle(TAU * k / 32.0) * r
			if feet.surface_at(at) == "step_splash":
				found = at
				break
		if found != Vector2.INF:
			break
	if found == Vector2.INF:
		print("no water near")
		return
	print("water at ", found)
	# step back from the water the way we came, and walk straight in
	var back := (origin - found).normalized()
	var axis := Vector2(signf(back.x), 0) if absf(back.x) > absf(back.y) else Vector2(0, signf(back.y))
	player.global_position = found + axis * 60.0
	player.get_node("Camera").reset_smoothing()
	var action := "move_left" if axis.x > 0 else "move_right" if axis.x < 0 else "move_up" if axis.y > 0 else "move_down"
	await _frames(15)
	_where()
	Input.action_press(action)
	await _frames(70)
	Input.action_release(action)
	await _frames(30)


## The pause menu: down a row, press, back.
func _menu() -> void:
	var menu := get_tree().get_first_node_in_group("pause_menu")
	menu.open()
	await _frames(20)
	for step in 3:
		_tap("ui_down")
		await _frames(8)
	_tap("ui_accept")
	await _frames(30)
	_tap("ui_cancel")
	await _frames(20)
	_tap("ui_accept")
	await _frames(30)


func _tap(action: StringName) -> void:
	var down := InputEventAction.new()
	down.action = action
	down.pressed = true
	Input.parse_input_event(down)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
