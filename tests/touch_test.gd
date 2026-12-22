extends Node
## Headless test of small things that make the game answer you: a Use pressed
## a moment early, what the controller tells your hands, a sheet and a result
## card that don't vanish under a key you were already pressing, a crux you
## stuck that keeps you on, plants easing in, and a save that says it failed.
## Run: godot --headless --path . res://tests/touch_test.tscn
## Exit code is the number of failed checks.

var failures := 0


## Something to use, as the park's signs and plants are.
class Thing:
	extends Node2D
	var used := 0

	func _init() -> void:
		var area := Area2D.new()
		area.collision_layer = 0xffff
		var shape := CollisionShape2D.new()
		shape.shape = CircleShape2D.new()
		shape.shape.radius = 10.0
		area.add_child(shape)
		add_child(area)

	func interact(_player: Player) -> void:
		used += 1


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	Settings.ensure_loaded()
	Settings.vibration = true
	Rumble.pad = 0
	test_crux_keeps_you_on()
	test_moonwort_hint()
	await test_early_use()
	await test_fade_in()
	await test_find_rumble()
	await test_fresh_sheet()
	await test_slackline_card()
	await test_failed_save()
	Rumble.pad = -1
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event


func test_crux_keeps_you_on() -> void:
	for result: String in ["good", "slip"]:
		var s := ClimbState.new(load("res://data/routes/nutcracker.tres"), 3)
		s.row = 3
		s.pending = {"kind": "timing", "name": "The lip", "window": 0.2}
		s.stamina = 0
		s.resolve_crux(result)
		if result == "good":
			check(s.falls == 0 and s.stamina == 1 and s.row == 3, "a crux stuck with nothing left keeps you on (%d falls, %d left)" % [s.falls, s.stamina])
		else:
			check(s.falls == 1, "missed with nothing left, you still come off")


func test_moonwort_hint() -> void:
	var moonwort: Dictionary = Herbarium.get_plant("upswept_moonwort")
	check("has been restored" in Herbarium.hint(moonwort), "the moonwort's empty page says its meadow must be restored (%s)" % Herbarium.hint(moonwort))
	check(not "restored" in Herbarium.hint(Herbarium.get_plant("bracken_fern")), "other plants' pages don't")


func _player() -> Player:
	var ground := Node2D.new()
	add_child(ground)
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	ground.add_child(player)
	return player


func test_early_use() -> void:
	var player := _player()
	player.global_position = Vector2(4000, 4000)
	var thing := Thing.new()
	thing.position = Vector2(0, 0)
	add_child(thing)
	for i in 3:
		await get_tree().physics_frame
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	player._unhandled_input(press)
	check(thing.used == 0, "pressed with nothing in reach, Use does nothing yet")
	thing.global_position = player.interaction_area.global_position
	for i in 5:
		await get_tree().physics_frame
	check(thing.used == 1, "but it takes as the thing comes in reach, once (%d)" % thing.used)
	thing.position = Vector2.ZERO
	for i in 3:
		await get_tree().physics_frame
	player._unhandled_input(press)
	for i in 15:
		await get_tree().physics_frame
	thing.global_position = player.interaction_area.global_position
	for i in 5:
		await get_tree().physics_frame
	check(thing.used == 1, "a press long before is forgotten (%d)" % thing.used)
	thing.position = Vector2.ZERO
	for i in 3:
		await get_tree().physics_frame
	player._unhandled_input(press)
	player.can_act = false
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.can_act = true
	thing.global_position = player.interaction_area.global_position
	for i in 5:
		await get_tree().physics_frame
	check(thing.used == 1, "and so is one from before a talk or a menu took over (%d)" % thing.used)
	thing.queue_free()
	player.get_parent().queue_free()


func test_fade_in() -> void:
	var spawner := Node2D.new()
	add_child(spawner)
	ForageSpawner.fade_in(spawner)
	check(spawner.modulate.a == 0.0, "new plants start unseen")
	await get_tree().create_timer(ForageSpawner.FADE_IN + 0.15).timeout
	check(is_equal_approx(spawner.modulate.a, 1.0), "and are all there a moment later")
	spawner.queue_free()


func test_find_rumble() -> void:
	var player := _player()
	var sprite := Sprite2D.new()
	sprite.texture = ItemArt.world(ItemDB.get_item("black_oak_acorn").icon)
	add_child(sprite)
	Rumble.last = ""
	PickupPop.spawn(sprite, player)
	check(Rumble.last == "", "a find is felt when it reaches you, not before")
	await get_tree().create_timer(PickupPop.HOP_TIME + PickupPop.FLY_TIME + 0.15).timeout
	check(Rumble.last == "pick", "as it goes in the pack (%s)" % Rumble.last)
	sprite.queue_free()
	player.get_parent().queue_free()


func test_fresh_sheet() -> void:
	var sheet := PressingSheet.open_for(get_tree(), "bracken_fern", [], true)
	await get_tree().process_frame
	sheet._input(_key(KEY_ESCAPE))
	check(PressingSheet.is_open_in(get_tree()), "a sheet that opens by itself stays up under a second tap")
	await get_tree().create_timer(PressingSheet.FRESH_GRACE + 0.1).timeout
	sheet._input(_key(KEY_ESCAPE))
	check(not PressingSheet.is_open_in(get_tree()), "then a key puts it away")
	await get_tree().process_frame
	sheet = PressingSheet.open_for(get_tree(), "bracken_fern")
	await get_tree().process_frame
	sheet._input(_key(KEY_ESCAPE))
	check(not PressingSheet.is_open_in(get_tree()), "one you opened yourself closes at once")
	await get_tree().process_frame


func test_slackline_card() -> void:
	var screen := SlacklineMinigame.new()
	add_child(screen)
	await get_tree().process_frame
	screen.begin("camp4")
	screen.set_process(false)
	screen.state.status = SlacklineState.Status.WALKED
	screen._finish_walk()
	screen._set_phase(SlacklineMinigame.Phase.RESULT)
	var before := screen._phase_age
	screen._input(_key(KEY_SPACE))
	check(screen._phase == SlacklineMinigame.Phase.RESULT and screen._phase_age == before, "the last press of the walk doesn't skip its results")
	screen._phase_age = SlacklineMinigame.RESULT_GRACE + 0.01
	screen._input(_key(KEY_SPACE))
	check(screen._phase_age > SlacklineMinigame.RESULT_GRACE + 0.02, "a press after that does")
	screen.queue_free()
	await get_tree().process_frame


func test_failed_save() -> void:
	var kept := SaveManager.save_path
	var auto := AutoSave.new(null)
	add_child(auto)
	SaveManager.save_path = "user://no_such_folder/save.json"
	print("(the next error is expected: the save can't be written)")
	auto._save("area")
	check(auto.failed and auto._mark.text == AutoSave.FAILED_TEXT, "a save that couldn't be written says so")
	SaveManager.save_path = "user://touch_test_save.json"
	auto._save("area")
	check(not auto.failed and auto._mark.text == AutoSave.MARK_TEXT, "and the next good one says Saved")
	SaveManager.delete_save()
	SaveManager.save_path = kept
	auto.queue_free()
