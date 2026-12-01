extends Node
## Photographs the finale: the looking-glass in the Guardian's cave as it
## fills the screen (GuardianReveal: the herbarium sheet with your face in
## the cut-away and your name on the label, then the sightings' montage),
## the crowd coming in behind you, and the end credits rolling over the
## valley's views. Needs a window (not --headless).
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/finale_shot.tscn
##   SHOT_EVERY=2 ...  (a frame every 2 s of the reveal)

const SEEN := ["partner_apron", "robbins_clean", "johnson_astroman", "harding_summit", "salathe_steel", "muir_glacier"]


func _ready() -> void:
	SaveManager.save_path = "user://finale_shot_save.json"
	SaveManager.delete_save()
	Opening.off = true
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var every := float(OS.get_environment("SHOT_EVERY")) if OS.get_environment("SHOT_EVERY") != "" else 3.0
	PlayerLook.set_player_name("Sam")
	GameClock.season = GameClock.Season.FALL
	GameClock.day = 12
	GameClock.year = 2
	GameClock.minutes = 15 * 60
	for sighting: Dictionary in GuardianSearch.SIGHTINGS:
		if not QuestLog.completed.has(sighting.quest):
			QuestLog.completed.append(sighting.quest)
	for character: CharacterData in QuestLog.CHARACTERS + QuestLog.STAFF:
		Friendship.talked[character.id] = true
	var moments: StoryMoments = get_tree().get_first_node_in_group("story_moments")
	moments.seen = PackedStringArray(SEEN)
	moments.waiting = PackedStringArray()
	QuestLog.active[QuestLog.FINALE_QUEST] = 0
	await world.go_to_region("guardian_cave", "door")
	await get_tree().create_timer(1.0).timeout
	var mirror: GuardianMirror = world.region.find_child("GuardianMirror", true, false)
	world.player.global_position = mirror.global_position + Vector2(0, 40)
	world.player.facing = Vector2i.UP
	await get_tree().create_timer(0.5).timeout
	_save(dir, "finale_0_cave")
	mirror.interact(world.player)
	# press on through the talk; shoot as it goes
	var t := 0.0
	var next_shot := 0.0
	var next_press := 1.6
	var n := 0
	while world.region.region_id == "guardian_cave" and t < 240.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= next_shot:
			_save(dir, "finale_t%03d" % n)
			n += 1
			next_shot += every
		if t >= next_press:
			next_press += 1.6
			var box := get_tree().get_first_node_in_group("dialogue_box")
			if box and get_tree().get_first_node_in_group("guardian_reveal") == null:
				_press("ui_accept")
	print("Cave took %.1f s" % t)
	# the credits (after the supper, in the game)
	var roll := EndCredits.roll(get_tree())
	for at: float in [4.0, 16.0, 30.0]:
		await get_tree().create_timer(at - (0.0 if at == 4.0 else 0.0)).timeout
		_save(dir, "finale_credits_%02d" % int(at))
	roll._scroll = roll._end - 40.0
	roll._view_left = 0.0
	roll._views = [roll._views.back()] if not roll._views.is_empty() else []
	await get_tree().create_timer(5.0).timeout
	_save(dir, "finale_credits_end")
	get_tree().quit()


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	var release := InputEventAction.new()
	release.action = action
	Input.parse_input_event(release)


func _save(dir: String, name: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
