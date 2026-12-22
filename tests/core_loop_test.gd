extends Node
## One game played from the start through everything there is to do: walk,
## gather, press a plant, climb a route, walk the slackline, save (part-way
## through a climb too) and load it all back. Each activity is started from
## the thing in the world a player uses, and left the way a player leaves it,
## so this catches one that never hands the player back.
## The rules of each have their own tests; this checks they join up.
## Run: godot --headless --path . res://tests/core_loop_test.tscn
## Exit code is the number of failed checks.

const DT := 1.0 / 60.0
const CLIMB_REGION := "el_capitan_meadow"
const ROUTE := "nutcracker"
const LINE_REGION := "yosemite_village"

var failures := 0
var world: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://core_loop_test_save.json"
	SaveManager.delete_save()
	NewGame.reset_all()
	Settings.timing = Settings.Timing.STANDARD
	Settings.hold_taps = false
	Settings.climb_moves = Settings.ClimbMoves.REACH
	AutoSave.enabled_headless = true
	await _open_world()
	await test_walk()
	await test_gather()
	await test_press()
	await test_climb()
	await test_slackline()
	await test_load()
	AutoSave.enabled_headless = false
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _open_world() -> void:
	world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child.call_deferred(world)
	for i in 3:
		await get_tree().process_frame


func _enter(region: String, spawn: String) -> void:
	world._enter_region(region, spawn)
	for i in 3:
		await get_tree().process_frame


## True when the player has been handed back: free to move, the clock running
## and nothing left over the world.
func _is_free() -> bool:
	return world.player.can_act and not GameClock.paused and not get_tree().paused


func _tap(screen: Node, action: String) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		screen._input(event)


func _find_screen(is_it: Callable) -> Node:
	for i in 30:
		for node in get_tree().root.get_children():
			if is_it.call(node) and not node.is_queued_for_deletion():
				return node
		await get_tree().process_frame
	return null


func test_walk() -> void:
	var player: Player = world.player
	var start := player.global_position
	Input.action_press("move_right")
	for i in 20:
		await get_tree().physics_frame
	Input.action_release("move_right")
	check(player.global_position.x > start.x, "you can walk")


func test_gather() -> void:
	var found: Array[Forageable] = []
	for node in world.forage.get_children():
		if node is Forageable and not node.is_queued_for_deletion():
			found.append(node)
	check(not found.is_empty(), "there's something to gather at home")
	if found.is_empty():
		return
	var id: String = found[0].item.id
	var before := Inventory.count(id)
	found[0].interact(world.player)
	await get_tree().create_timer(1.0).timeout
	check(Inventory.count(id) == before + 1, "gathering it puts it in the pack (%s)" % id)
	check(_is_free(), "and you can walk on")


func test_press() -> void:
	QuestLog.unlocks.append(Herbarium.ABILITY)
	var plants: Array[Node] = world.region.find_children("*", "PlantSpecimen", true, false)
	if plants.is_empty():
		await _enter(LINE_REGION, "camp_4")
		plants = get_tree().root.find_children("*", "PlantSpecimen", true, false)
	check(not plants.is_empty(), "there's a plant to press")
	if plants.is_empty():
		return
	var plant: PlantSpecimen = plants[0]
	plant.interact(world.player)
	await get_tree().process_frame
	check(Herbarium.has(plant.plant_id), "pressing it fills its page (%s)" % plant.plant_id)
	var sheet := await _find_screen(func(n: Node) -> bool: return n is PressingSheet)
	check(sheet != null, "and shows you the sheet")
	await get_tree().create_timer(1.0).timeout
	if is_instance_valid(sheet):
		var key := InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.pressed = true
		sheet._input(key)
	await get_tree().create_timer(0.5).timeout
	check(not PressingSheet.is_open_in(get_tree()) and _is_free(), "a key puts it away and you can walk on")


func test_climb() -> void:
	await _enter(CLIMB_REGION, "default")
	var start: ClimbStart
	for node in get_tree().root.find_children("*", "ClimbStart", true, false):
		if node.route.id == ROUTE:
			start = node
	check(start != null, "%s starts in %s" % [ROUTE, CLIMB_REGION])
	if start == null:
		return
	Gear.owned = {"climbing_shoes": 1, "chalk_bag": 1, "harness": 1, "quickdraw": 8, "rope": 1, "cam": 8}
	for id: String in start.route.required_gear:
		Gear.owned[id] = maxi(int(Gear.owned.get(id, 0)), int(start.route.required_gear[id]))
	Inventory.add("trail_mix", 4)
	Inventory.add("acorn_cake", 4)
	GameClock.minutes = 9 * 60
	var over := [false]
	start.climb_finished.connect(func(_route: RouteData, _ok: bool) -> void: over[0] = true)
	seed(5)
	start.climb(world.player)
	var game: ClimbMinigame = await _find_screen(func(n: Node) -> bool: return n is ClimbMinigame)
	check(game != null, "the climb opens")
	if game == null:
		return
	game.set_process(false)
	game.state.conditions = WallWeather.CALM.duplicate()
	game.skip_intro()
	game._scout_t = -1.0
	var bot := ClimbLiveBot.new(5)
	var t := 0.0
	var saved := false
	while game.state.status == ClimbState.Status.CLIMBING and t < 240.0:
		bot.step(game, DT)
		game._process(DT)
		t += DT
		if int(t / DT) % 30 == 0:
			await get_tree().process_frame
		if not saved and t > 10.0:
			saved = true
			await _check_save_on_the_wall()
	bot.hold(game, [])
	check(game.state.status == ClimbState.Status.TOPPED_OUT, "you top out (%.0f s)" % t)
	# the last moments of the climb, then its results, read and closed
	for i in 1200:
		if not is_instance_valid(game) or game.is_queued_for_deletion():
			break
		game._process(DT)
		if game._phase == ClimbMinigame.Phase.RESULT:
			_tap(game, "interact")
		if i % 30 == 0:
			await get_tree().process_frame
	for i in 10:
		await get_tree().process_frame
	check(over[0], "the results close and the climb is over")
	check(QuestLog.has_climbed(ROUTE), "it's ticked in the guidebook")
	# whatever people have to say about it, and the walk off to the top
	for i in 1200:
		if _is_free() and not world._busy and not world._transitioning and not world._dialogue_open():
			break
		for box in get_tree().root.find_children("*", "DialogueBox", true, false):
			_tap_dialogue()
		await get_tree().process_frame
	check(_is_free(), "and you're back in the park, free to walk")
	check(GameClock.minutes > 9 * 60, "with the day gone by (%s)" % GameClock.minutes)


func _tap_dialogue() -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = "interact"
		event.pressed = down
		Input.parse_input_event(event)


## Quitting part-way up a wall keeps the game: it comes back at the foot.
func _check_save_on_the_wall() -> void:
	var auto: AutoSave = get_tree().get_first_node_in_group("auto_save")
	check(auto.save_for_quit(), "quitting part-way up saves the game")
	var nodes: Dictionary = SaveManager._read_slot_data(SaveManager.slot).get("data", {}).get("nodes", {})
	check(nodes.get("World", {}).get("region", "") == CLIMB_REGION, "at the foot of the route (%s)" % nodes.get("World", {}).get("region", ""))


func test_slackline() -> void:
	await _enter(LINE_REGION, "camp_4")
	GameClock.minutes = 12 * 60
	var spot: SlacklineSpot
	for node in get_tree().root.find_children("SlacklineInfo", "", true, false):
		if node is SlacklineSpot:
			spot = node
	check(spot != null, "there's a slackline at Camp 4")
	if spot == null:
		return
	world.player.can_act = false
	spot.walk(world.player)
	var screen: SlacklineMinigame = await _find_screen(func(n: Node) -> bool: return n is SlacklineMinigame)
	check(screen != null and screen.begin("camp4"), "the line can be walked")
	if screen == null:
		return
	screen.set_process(false)
	screen._phase = SlacklineMinigame.Phase.WALK
	var s := screen.state
	for i in int(200.0 / DT):
		s.step(DT, clampf(-(s.lean * 2.5 + s.lean_speed * 0.8), -1.0, 1.0))
		for e in s.take_events():
			screen._on_event(e)
		if s.status != SlacklineState.Status.WALKING:
			break
	check(s.status == SlacklineState.Status.WALKED if "WALKED" in SlacklineState.Status else s.progress >= 1.0, "a steady walk gets across")
	await get_tree().process_frame
	screen.leave()
	for i in 10:
		await get_tree().process_frame
	check(_is_free(), "and leaving hands you back")
	check(GameClock.minutes > 12 * 60, "with some of the day gone")


func test_load() -> void:
	SaveManager.save_game()
	var minutes := GameClock.minutes
	var items := Inventory.items.duplicate()
	var pressed := Herbarium.pressed.keys()
	var region: String = world.region.region_id
	world.free()
	NewGame.reset_all()
	check(not QuestLog.has_climbed(ROUTE) and Herbarium.count() == 0, "a fresh start has none of it")
	await _open_world()
	check(world.region.region_id == region, "loading brings you back where you were (%s)" % world.region.region_id)
	check(absi(int(GameClock.minutes) - int(minutes)) <= 10, "at the time you left")
	check(Inventory.items == items, "with what you were carrying")
	check(QuestLog.has_climbed(ROUTE), "the climb still ticked")
	check(Herbarium.pressed.keys() == pressed and not pressed.is_empty(), "the plant still pressed")
	check(_is_free(), "and free to walk")
