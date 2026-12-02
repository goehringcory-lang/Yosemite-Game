extends Node
## Headless test of the story's bookends: the opening (Opening) that walks a
## new game into Lamon's cabin the evening before day one, and the finale's
## pieces (GuardianReveal's montage, the Guardian's theme, the end credits'
## views and numbers).
## Run: godot --headless --path . res://tests/bookends_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	Park.open_world = false
	SaveManager.save_path = "user://bookends_test_save.json"
	SaveManager.delete_save()
	Engine.time_scale = 20.0
	await test_not_in_tests()
	await test_opening_plays()
	await test_opening_skips()
	await test_not_on_a_loaded_game()
	test_theme()
	test_montage()
	test_credits()
	SaveManager.delete_save()
	get_tree().quit(failures)


func _new_world() -> Node:
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child.call_deferred(world)
	await get_tree().process_frame
	await get_tree().process_frame
	return world


func _drop(world: Node) -> void:
	world.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


## Where a new game stands once the opening is over, watched or skipped.
func _check_morning(world: Node, how: String) -> void:
	check(world.region.region_id == Cabin.ROOM_REGION, "%s: you wake in the cabin" % how)
	var bed: Marker2D = world.region.get_spawn(CabinRoom.BED_SPOT)
	check(bed != null and world.player.global_position.distance_to(bed.global_position) < 40.0, "%s: by your bedroll" % how)
	check(GameClock.day == 1 and GameClock.hour == GameClock.DAY_START_HOUR, "%s: on the first morning (day %d, %d:%02d)" % [how, GameClock.day, GameClock.hour, GameClock.minute])
	check(world.player.can_act and world.player.steer == Vector2.ZERO and not GameClock.paused, "%s: and the game is yours" % how)
	check(world.hud.visible and Sound.ambience() == "world" and Sound.scored() == "", "%s: with the HUD and the world's sounds back" % how)
	check(Camp.note_read, "%s: Lamon's note opens by itself" % how)
	var first_day: FirstDay = get_tree().get_first_node_in_group("first_day")
	check(first_day != null and not first_day.done.has("walk") and not first_day.done.has("talk"), "%s: and the first day's lessons start from scratch" % how)
	check(get_tree().get_first_node_in_group("opening") == null, "%s: the opening is gone" % how)


func test_not_in_tests() -> void:
	check(not Opening.should_play(), "a World made without the title screen (tests, shot tools) skips the opening")
	var world := await _new_world()
	check(get_tree().get_first_node_in_group("opening") == null, "so a new game here starts as before")
	check(world.region.region_id == Park.HOME_REGION, "at the homestead")
	await _drop(world)


func test_opening_plays() -> void:
	SaveManager.delete_save()
	Opening.force = true
	var world := await _new_world()
	Opening.force = false
	var opening: Opening = get_tree().get_first_node_in_group("opening")
	check(opening != null and opening.is_playing(), "a new game opens with the arrival")
	check(not world.player.can_act and GameClock.paused and not world.hud.visible, "the player held, the clock stopped, the HUD away")
	check(not Camp.note_read, "the note isn't read yet")
	var saw_tunnel_view := false
	var saw_dusk := false
	var saw_dark_cabin := false
	var read_in_the_dark := false
	var waited := 0.0
	while is_instance_valid(opening) and opening.is_playing() and waited < 20.0:
		await get_tree().process_frame
		waited += get_process_delta_time() / Engine.time_scale
		for child in opening.get_children():
			if child is StoryVista:
				saw_tunnel_view = true
		if world.region.region_id == Park.HOME_REGION and GameClock.hour == 19:
			saw_dusk = true
		if world.region.region_id == Cabin.ROOM_REGION and GameClock.hour == 19:
			saw_dark_cabin = true
			read_in_the_dark = read_in_the_dark or Camp.note_read
	check(saw_tunnel_view, "it shows Tunnel View")
	check(saw_dusk, "then the homestead at dusk")
	check(saw_dark_cabin and not read_in_the_dark, "then the cabin, after dark, too dark to read the note")
	await _until_gone()
	_check_morning(world, "watched")
	await _drop(world)


func test_opening_skips() -> void:
	SaveManager.delete_save()
	Opening.force = true
	var world := await _new_world()
	Opening.force = false
	var opening: Opening = get_tree().get_first_node_in_group("opening")
	for i in 20:
		await get_tree().process_frame
	_press("ui_cancel")
	check(opening == null or not is_instance_valid(opening) or opening._skipped, "Esc skips the opening")
	await _until_gone()
	_check_morning(world, "skipped")
	SaveManager.save_game()
	await _drop(world)


func test_not_on_a_loaded_game() -> void:
	Opening.force = true
	var world := await _new_world()
	Opening.force = false
	check(get_tree().get_first_node_in_group("opening") == null, "a loaded game never plays the opening")
	await _drop(world)


func test_theme() -> void:
	check(ResourceLoader.exists("res://assets/audio/%s.wav" % Sound.ARRIVAL_MUSIC)
		and ResourceLoader.exists("res://assets/audio/%s.wav" % Sound.GUARDIAN_MUSIC), "the Guardian's theme is built, in both settings")
	Sound.score(Sound.GUARDIAN_MUSIC)
	check(Sound.music_choice() == Sound.GUARDIAN_MUSIC, "a scene's piece plays over the time of day's")
	Sound.score("")
	check(Sound.music_choice() != Sound.GUARDIAN_MUSIC, "and gives the music back")


func test_montage() -> void:
	var moments: StoryMoments = StoryMoments.new()
	get_tree().root.add_child(moments)
	for quest_id: String in ["partner_apron", "harding_summit", "robbins_clean", "enid_rim"]:
		QuestLog.completed.append(quest_id)
	moments.seen = PackedStringArray(["harding_summit", "partner_apron"])
	var shown := GuardianReveal.montage()
	var order: Array = shown.views.map(func(v: Dictionary) -> String: return v.quest)
	check(order == ["partner_apron", "harding_summit"], "the montage shows the sightings you saw, in the story's order (%s)" % [order])
	check(shown.views.all(func(v: Dictionary) -> bool: return v.short == GuardianMirror.SHORT[v.quest]), "each with its short words")
	check(Array(shown.rest).has(GuardianMirror.SHORT["robbins_clean"]) and Array(shown.rest).has(GuardianMirror.SHORT["enid_rim"]),
		"the ones you didn't see go on one line")
	check(GuardianReveal._sentence("the headlamp on the Nose") == "The headlamp on the Nose.", "as sentences")
	moments.seen = PackedStringArray(StoryMoments.MOMENTS.keys())
	for quest_id: String in StoryMoments.MOMENTS:
		QuestLog.completed.append(quest_id)
	check(GuardianReveal.montage().views.size() <= GuardianReveal.MONTAGE_MAX, "never more than %d views" % GuardianReveal.MONTAGE_MAX)
	moments.queue_free()


func test_credits() -> void:
	PlayerLook.set_player_name("Sam")
	var lines := EndCredits.lines()
	var guardian := lines.find(["guardian", "Sam"])
	check(guardian > 0 and lines[guardian - 1] == ["heading", "The Guardian of Yosemite"], "the credits name you as the Guardian of Yosemite")
	check(lines.has(["heading", "Your time in the Valley"]) and EndCredits.stats()[0].ends_with("in the Valley"), "and count your time in the valley")
	check(lines.back() == ["last", EndCredits.LAST_LINE], "and still end on the thank-you")
	var views := EndCredits.views()
	check(views.front().title == "Tunnel View" and views.back().title == "Tunnel View" and float(views.back().hour) < 8.0,
		"they roll over Tunnel View at dusk first and at sunrise last")
	check(views.all(func(v: Dictionary) -> bool: return v.picture_only and not v.has("lines")), "with no words on the views")
	check(not GuardianMirror.closing_lines().back().text.contains("You finished with"), "the closing words leave the numbers to the credits")


## Waits for the opening to finish fading in on the morning, and go.
func _until_gone() -> void:
	for i in 600:
		if get_tree().get_first_node_in_group("opening") == null:
			return
		await get_tree().process_frame


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	var release := InputEventAction.new()
	release.action = action
	Input.parse_input_event(release)
	Input.flush_buffered_events()
