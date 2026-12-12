extends Node
## Bugs a real player found that the scripted playthrough didn't (thread
## "Hunt bugs by playing the game", found with tools/fuzz/chaos_play and
## chaos_minigames):
## - Beverly Johnson's "Ten Days Alone" asked for the pinyon pine nuts only
##   two quests give, which can be eaten, cooked or spoil first, while her
##   reminder sent you to Tuolumne, where only whitebark pine nuts grow. She
##   takes those too now.
## - Start (or Esc on the ski run, which had no pause at all) pauses a
##   minigame under the Paused card; before, nothing did.
## Run: godot --headless --path . res://tests/real_player_test.tscn
## Exit code is the number of failed checks. Uses its own save and settings.

const SETTINGS_PATH := "user://real_player_test.cfg"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	Settings.path = SETTINGS_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))
	Settings.load_settings()
	Settings.reset_defaults()
	Settings.tips = false
	SaveManager.save_path = "user://real_player_test_save.json"
	SaveManager.delete_save()
	test_johnson_pine_nuts()
	await test_minigame_pause()
	SaveManager.delete_save()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_johnson_pine_nuts() -> void:
	NewGame.reset()
	QuestLog.completed.append("harding_summit")
	QuestLog.active["johnson_solo"] = 0
	var step := QuestLog.current_step(QuestLog.get_quest("johnson_solo"))
	check(not QuestLog.is_step_done(step), "Johnson's pine nuts: not done with an empty pack")
	Inventory.add("whitebark_pine_nuts", 3)
	Inventory.add("pine_nuts", 1)
	check(QuestLog.is_step_done(step), "three whitebark nuts from Tuolumne and one traded nut make four")
	var reserved := Barter.reserved()
	check(int(reserved.get("whitebark_pine_nuts", 0)) == 4 and int(reserved.get("pine_nuts", 0)) == 4,
		"traders leave both kinds of pine nut in your pack while she asks (%s)" % reserved)
	check(Barter.reserved_note("whitebark_pine_nuts") != "", "the Backpack says the whitebark nuts are wanted")
	Inventory.add("whitebark_pine_nuts", 2)
	QuestLog.talk_to("beverly_johnson")
	check(QuestLog.active.get("johnson_solo", -1) == 1, "handing them over moves her quest on")
	check(Inventory.count("pine_nuts") == 0 and Inventory.count("whitebark_pine_nuts") == 2,
		"she takes her own pine nuts first, then whitebark, four in all (%d pinyon, %d whitebark left)" % [Inventory.count("pine_nuts"), Inventory.count("whitebark_pine_nuts")])
	var whitebark := ItemDB.get_item("whitebark_pine_nuts")
	check(whitebark.is_forageable_in(GameClock.Season.SUMMER) or whitebark.is_forageable_in(GameClock.Season.FALL),
		"whitebark pine nuts can be gathered when the Tioga Road is open")
	NewGame.reset()


func _key(code: Key, pressed := true) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = pressed
	return key


func _pad(index: JoyButton, pressed := true) -> InputEventJoypadButton:
	var button := InputEventJoypadButton.new()
	button.button_index = index
	button.pressed = pressed
	return button


func _send(down: InputEvent, up: InputEvent) -> void:
	Input.parse_input_event(down)
	Input.flush_buffered_events()
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	await get_tree().process_frame
	await get_tree().process_frame


func test_minigame_pause() -> void:
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var away := get_tree().get_first_node_in_group("look_away") as LookAway
	var pause := get_tree().get_first_node_in_group("pause_menu") as PauseMenu
	var player: Player = world.player

	# out walking, Start still opens the pause menu
	await _send(_pad(JOY_BUTTON_START), _pad(JOY_BUTTON_START, false))
	check(pause.is_open() and not away.is_holding(), "out walking, Start opens the pause menu, not the Paused card")
	await _send(_pad(JOY_BUTTON_START), _pad(JOY_BUTTON_START, false))
	check(not pause.is_open() and player.can_act, "and Start closes it again")

	# the ski run: Esc used to do nothing at all mid-run
	var lift := SkiLift.new()
	world.region.add_child(lift)
	player.can_act = false
	lift.ride(player)
	await get_tree().process_frame
	var ski := get_tree().get_first_node_in_group(LookAway.GAME_SCREEN) as SkiMinigame
	check(ski != null, "the ski screen counts as a game screen")
	if ski:
		ski.at_top()
		ski.begin()
		check(ski._phase == SkiMinigame.Phase.SKI, "skiing down")
		await _send(_key(KEY_ESCAPE), _key(KEY_ESCAPE, false))
		check(away.is_holding() and get_tree().paused, "Esc mid-run holds the hill still under the Paused card")
		var y := ski.state.y
		for i in 5:
			await get_tree().process_frame
		check(ski.state.y == y, "and the skier doesn't move while it's up")
		await _send(_key(KEY_E), _key(KEY_E, false))
		check(not away.is_holding() and not get_tree().paused, "a press carries on")
		await _send(_pad(JOY_BUTTON_START), _pad(JOY_BUTTON_START, false))
		check(away.is_holding() and not pause.is_open(), "Start on a minigame holds it too, and doesn't open the pause menu over it")
		away.carry_on()
		ski.leave()
		await get_tree().process_frame
		await get_tree().process_frame
		check(player.can_act and not GameClock.paused, "leaving the ski screen hands the player back with the clock running")

	# the fishing screen isn't attached by ScreenWipe; it joins the group itself
	var fishing := FishingMinigame.new()
	get_tree().root.add_child(fishing)
	fishing.start(Fishing.get_fish("rainbow_trout"), -1, {})
	await get_tree().process_frame
	await _send(_pad(JOY_BUTTON_START), _pad(JOY_BUTTON_START, false))
	check(away.is_holding(), "Start holds a cast still too")
	away.carry_on()
	fishing.queue_free()
	await get_tree().process_frame

	# the journal still closes on Start (it isn't a game screen)
	player.can_act = true
	GameClock.paused = false
	var journal := get_tree().get_first_node_in_group("journal") as Journal
	if journal:
		journal.open()
		await get_tree().process_frame
		await _send(_pad(JOY_BUTTON_START), _pad(JOY_BUTTON_START, false))
		check(not journal.is_open() and not away.is_holding(), "Start closes the journal, no Paused card")
	get_tree().paused = false
	world.queue_free()
	await get_tree().process_frame
