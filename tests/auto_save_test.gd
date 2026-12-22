extends Node
## Headless test of AutoSave (scripts/world/auto_save.gd): it saves at quiet
## moments only, holds off while the player is busy, saves on a finished
## quest and an area change, saves for a quit at any moment but a change of
## area, and keeps within its minimum gap. Also checks that every persist
## autoload gives back the same data after a save and load, so nothing that
## is earned is lost. It uses its own save file and never touches a real save.
## Run: godot --headless --path . res://tests/auto_save_test.tscn
## Exit code is the number of failed checks.

const BASE := "user://auto_save_test.json"

var failures := 0


class FakePlayer:
	extends Node
	var can_act := true


class FakeWorld:
	extends Node
	signal region_changed(region)
	var region := Node.new()
	var player := FakePlayer.new()
	var _busy := false
	var _transitioning := false
	var talking := false

	func _dialogue_open() -> bool:
		return talking


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func clean() -> void:
	for n in range(1, SaveManager.SLOTS + 1):
		SaveManager.delete_slot(n)


func _ready() -> void:
	await get_tree().process_frame
	GameClock.paused = true
	SaveManager.save_path = BASE
	clean()
	AutoSave.enabled_headless = true
	await test_autosave()
	test_round_trip()
	clean()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func make() -> Array:
	var world := FakeWorld.new()
	add_child(world)
	var auto := AutoSave.new(world)
	add_child(auto)
	# GameClock.paused stops the quiet check, so the test unpauses only it
	GameClock.paused = false
	return [world, auto]


func test_autosave() -> void:
	var made := make()
	var world: FakeWorld = made[0]
	var auto: AutoSave = made[1]
	check(not SaveManager.has_save(), "no save to start with")
	# a first save waits a few seconds into the game
	auto._since = 1.0
	auto.request("area")
	await get_tree().process_frame
	check(auto.save_count == 0, "nothing is saved in the first seconds")
	auto._since = 4.0
	await get_tree().process_frame
	check(auto.save_count == 1 and SaveManager.has_save(), "an area change saves once the game has begun")
	check(auto.last_saved_reason == "area", "and says why")
	# the minimum gap
	auto.request("quest")
	await get_tree().process_frame
	check(auto.save_count == 1, "a second save inside the minimum gap waits")
	auto._since = AutoSave.MIN_GAP + 1.0
	await get_tree().process_frame
	check(auto.save_count == 2 and auto.last_saved_reason == "quest", "then goes through")
	# busy moments hold it off
	auto._since = AutoSave.MIN_GAP + 1.0
	world._busy = true
	auto.request("area")
	await get_tree().process_frame
	check(auto.save_count == 2, "no save while the world is changing area")
	world._busy = false
	world.player.can_act = false
	await get_tree().process_frame
	check(auto.save_count == 2, "no save while the player is held (a menu, a climb)")
	world.player.can_act = true
	world.talking = true
	await get_tree().process_frame
	check(auto.save_count == 2, "no save in the middle of a conversation")
	world.talking = false
	await get_tree().process_frame
	check(auto.save_count == 3, "the save happens as soon as it is quiet")
	# a finished quest and an area change both ask
	auto._since = AutoSave.MIN_GAP + 1.0
	world.region_changed.emit(null)
	await get_tree().process_frame
	check(auto.save_count == 4 and auto.last_saved_reason == "area", "World's region_changed asks for a save")
	# the timer
	auto._since = AutoSave.INTERVAL + 1.0
	await get_tree().process_frame
	check(auto.save_count == 5 and auto.last_saved_reason == "timer", "a long stretch of play saves by itself")
	# quitting saves even with a menu open, but not mid-trip
	auto._dirty = true
	world.player.can_act = false
	check(auto.save_for_quit() and auto.last_saved_reason == "quit", "quitting saves even with the pause menu open")
	auto._dirty = true
	world._transitioning = true
	var count := auto.save_count
	check(not auto.save_for_quit() and auto.save_count == count, "but not part-way through a change of area")
	world._transitioning = false
	check(auto.save_for_quit(), "and a quit straight after a save saves again (a new look, picked while paused)")
	var opening := Node.new()
	opening.add_to_group("opening")
	add_child(opening)
	count = auto.save_count
	check(not auto.save_for_quit() and auto.save_count == count, "nor in the middle of the opening")
	opening.free()
	# headless without the switch never saves
	AutoSave.enabled_headless = false
	count = auto.save_count
	auto.request("area")
	auto._since = 100.0
	await get_tree().process_frame
	check(auto.save_count == count, "a headless run without the switch never autosaves")
	AutoSave.enabled_headless = true
	world.queue_free()
	auto.queue_free()
	clean()


## Every persist autoload must give back what it saved, or a thing earned in
## one session is not there in the next.
func test_round_trip() -> void:
	var seen := 0
	for node in get_tree().get_nodes_in_group("persist"):
		if node.get_parent() != get_tree().root or not node.has_method("save_data"):
			continue
		seen += 1
		var first: Dictionary = node.save_data()
		var text := JSON.stringify(first)
		var back = JSON.parse_string(text)
		node.load_data(back)
		var second := JSON.stringify(node.save_data())
		check(second == text, "%s keeps its data through a save and load" % node.name)
	check(seen >= 30, "found the persist autoloads (%d)" % seen)
