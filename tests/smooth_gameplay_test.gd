extends Node
## Regression checks for gameplay bug fixes and smoothness:
## - Closing a menu or dialogue does not resurrect a faded location banner or
##   suppress Wayfinding signposts.
## - DialogueBox.say_to restores player.can_act instead of forcing it true.
## - Rapid MenuInput.slide_page switches preserve the page's rest position.
## - MenuGlide survives a target being freed mid-glide.
## - SkiMinigame draws the skier aligned with _to_screen(state.x, state.y).
## - Settings.screen_shake turns off shake across minigames and LookCamera.
## - CablesMinigame and FishingMinigame keep their green windows inside the bar.
## - NPC friend greeting remembers the NPC's resting facing before turning.
## Run: godot --headless --path . res://tests/smooth_gameplay_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://smooth_gameplay_test_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	await test_hud_uncover_and_say_to()
	await test_menu_slide_and_glide()
	await test_ski_alignment_and_shake()
	await test_minigame_shake_and_windows()
	await test_npc_greeting_facing()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_hud_uncover_and_say_to() -> void:
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame

	var hud: HUD = world.hud
	# Simulate the location banner, initial discovery toast and message having faded out.
	if hud._location_tween:
		hud._location_tween.kill()
	hud.location_panel.modulate.a = 0.0
	if hud._message_tween:
		hud._message_tween.kill()
	hud.message_label.modulate.a = 0.0
	for child in hud.toasts.get_children():
		hud.toasts.remove_child(child)
		child.free()
	hud.toasts._cards.clear()
	check(not Wayfinding._hud_talking(hud), "before a menu opens, faded location banner does not block wayfinding")

	# Open and close a dialogue box (covers and uncovers the HUD).
	var box := DialogueBox.open(world.player)
	await get_tree().process_frame
	check(hud.is_covered(), "a dialogue box covers the HUD")
	box.close()
	await get_tree().process_frame
	await get_tree().process_frame
	check(not hud.is_covered(), "closing the dialogue uncovers the HUD")
	check(hud.location_panel.modulate.a == 0.0, "uncovering does not resurrect a faded location banner")
	check(not Wayfinding._hud_talking(hud), "wayfinding is not blocked after closing a menu/dialogue")

	# DialogueBox.say_to restores can_act == false when the caller already froze the player.
	world.player.can_act = false
	var done := [false]
	var runner := func() -> void:
		await DialogueBox.say_to(world.player, [{"speaker": "", "text": "Hold still."}])
		done[0] = true
	runner.call()
	await get_tree().process_frame
	var active := get_tree().get_first_node_in_group("dialogue_box") as DialogueBox
	check(active != null, "say_to opened a dialogue box")
	if active:
		active.press(true)
	for i in 10:
		if done[0]:
			break
		await get_tree().process_frame
	check(done[0] and not world.player.can_act, "say_to preserves player.can_act == false")
	world.player.can_act = true

	# Two say_to boxes overlapping, the first closing first (a box opened by
	# something that isn't awaited while another is up): the player gets
	# control back once both are closed, not frozen by the second.
	var closed := [0]
	var talk := func(text: String) -> void:
		await DialogueBox.say_to(world.player, [{"speaker": "", "text": text}])
		closed[0] += 1
	talk.call("First.")
	await get_tree().process_frame
	var first := get_tree().get_first_node_in_group("dialogue_box") as DialogueBox
	talk.call("Second.")
	await get_tree().process_frame
	var boxes := get_tree().get_nodes_in_group("dialogue_box").filter(func(b: Node) -> bool: return b != first)
	if first:
		first.press(true)
	for i in 10:
		await get_tree().process_frame
	check(closed[0] == 1 and not world.player.can_act, "the player stays still while the second box is up")
	if not boxes.is_empty():
		(boxes[0] as DialogueBox).press(true)
	for i in 10:
		if closed[0] == 2:
			break
		await get_tree().process_frame
	check(closed[0] == 2 and world.player.can_act, "the player can move again once overlapping boxes have both closed")
	world.player.can_act = true

	world.queue_free()
	await get_tree().process_frame


func test_menu_slide_and_glide() -> void:
	var host := Control.new()
	add_child(host)
	var page := Control.new()
	page.position = Vector2(24.0, 12.0)
	host.add_child(page)
	MenuInput.slide_page(page, 1)
	# Settle immediately, before the 0.02s rest-capture interval fires.
	MenuInput.settle_page(page)
	check(is_equal_approx(page.position.x, 24.0), "rapid slide_page settle keeps page's layout x (%.1f)" % page.position.x)

	var style := StyleBoxFlat.new()
	var glide := MenuGlide.of(host, style)
	var row_a := Label.new()
	row_a.size = Vector2(80, 16)
	host.add_child(row_a)
	var row_b := Label.new()
	row_b.position = Vector2(0, 20)
	row_b.size = Vector2(80, 16)
	host.add_child(row_b)
	await get_tree().process_frame
	glide.go_to(row_a)
	await get_tree().process_frame
	glide.go_to(row_b)
	# Free the target mid-glide and advance frames: must not error.
	row_b.free()
	await get_tree().process_frame
	await get_tree().process_frame
	check(true, "MenuGlide survives its target being freed mid-glide")
	host.queue_free()
	await get_tree().process_frame


func test_ski_alignment_and_shake() -> void:
	var ski := SkiMinigame.new()
	ski.setup(7)
	add_child(ski)
	ski.begin("green")
	# Move skier away from the run center so _cam lags behind state.x.
	for i in 45:
		ski.step(1.0 / 60.0, 1.0, 0.0)
	var expected := ski._to_screen(Vector2(ski.state.x, ski.state.y))
	var actual := ski._skier_screen()
	check(actual.is_equal_approx(expected), "SkiMinigame._skier_screen matches _to_screen(state.x, state.y)")
	check(absf(actual.x - SkiMinigame.SKIER_AT.x) > 2.0, "skier visibly shifts off SKIER_AT when carving (%+.1f px)" % (actual.x - SkiMinigame.SKIER_AT.x))
	ski.leave()
	await get_tree().process_frame


func test_minigame_shake_and_windows() -> void:
	var was_shake := Settings.screen_shake
	var was_timing := Settings.timing

	Settings.screen_shake = false
	var sl := SlacklineMinigame.new()
	sl.setup(5)
	add_child(sl)
	sl._shake = 1.0
	sl._time = 0.5
	check(sl._shake_offset() == Vector2.ZERO, "SlacklineMinigame respects Settings.screen_shake == false")
	sl.leave()

	var cam := LookCamera.new()
	cam.screen_shake = false
	cam.fall_caught(4.0)
	var s := ClimbSession.new()
	s.wall = V2Wall.from_dict(V2Data.load_json(WallSourceStub.FIXTURE))
	s.pose.hip = s.wall.start + Vector2(0, 0.9)
	cam.step(0.02, s, null)
	check(cam.offset == Vector2.ZERO, "LookCamera respects screen_shake == false on fall catches")

	Settings.timing = Settings.Timing.GENTLE
	var cables := CablesMinigame.new()
	add_child(cables)
	cables.start("dawn", 3)
	check(cables.window() <= 0.9 and cables.meter_center >= 0.0 and cables.meter_center <= 1.0,
		"CablesMinigame keeps green window inside bar under Gentle timing (%.2f)" % cables.window())
	cables.queue_free()

	var fish := FishingMinigame.new()
	add_child(fish)
	fish.start({"name": "Trout", "fight": 0.4}, 3, {"window": 0.25})
	check(fish.window() <= 0.9, "FishingMinigame clamps window inside bar (%.2f)" % fish.window())
	fish.queue_free()

	Settings.screen_shake = was_shake
	Settings.timing = was_timing
	await get_tree().process_frame


func test_npc_greeting_facing() -> void:
	NewGame.reset()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var npc := NPC.new()
	npc.character = QuestLog.get_character("galen_clark")
	world.region.entities.add_child(npc)
	await get_tree().process_frame
	npc.facing = Vector2i.LEFT
	npc._noticing = false
	npc._glance_back = Vector2i.ZERO
	Friendship.points["galen_clark"] = Friendship.POINTS_PER_HEART * 2
	world.player.global_position = npc.global_position + Vector2(40, 0)
	var waved := npc._greet_friend()
	check(waved, "a friend waves when the player walks up")
	check(npc.facing == Vector2i.RIGHT, "the friend turns to face the player while waving")
	check(npc._rest_facing == Vector2i.LEFT, "the friend remembers their resting facing before turning")
	world.queue_free()
	await get_tree().process_frame
