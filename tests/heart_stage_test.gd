extends Node
## Headless test of the acted heart scenes (HeartStage): James Lamon's two
## play from start to finish, he walks you there and back, you get your legs
## and your gift at the end, your answers are kept, brought up again and
## saved, and at night he asks you back by daylight instead.
## Run: godot --headless --path . res://tests/heart_stage_test.tscn
## Exit code is the number of failed checks. Uses its own save file.

const WHO := "james_lamon"

var failures := 0
var shown: Array[String] = []
var areas: Array[String] = []


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func on_line(_speaker: String, text: String, _mood: String) -> void:
	shown.append(text)


func _ready() -> void:
	SaveManager.save_path = "user://heart_stage_test_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	add_to_group("talkers")
	_check_everyone()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	Engine.time_scale = 8.0
	await world.go_to_region("lamon_homestead", "gate")
	GameClock.season = GameClock.Season.SUMMER

	# at night he doesn't take you off; the heart waits
	Friendship.points[WHO] = 3 * Friendship.POINTS_PER_HEART
	GameClock.minutes = 22 * 60
	await _wait(10)
	await _talk(world, 0)
	check(HeartScenes.ready_for(WHO) == 3 and HeartStage.wait_line(WHO, 3) in shown, "at night he asks you to come by while it's light")

	GameClock.minutes = 10 * 60
	await _wait(30)
	var at: Vector2 = world.player.global_position
	var zoom: Vector2 = (world.player.get_node("Camera") as Camera2D).zoom
	var apples := Inventory.count("dried_apples")
	var scene: Dictionary = HeartScenes.SCENES[WHO][3]
	shown.clear()
	areas.clear()
	await _talk(world, 1)
	check("curry_village" in areas and world.region.region_id == "lamon_homestead", "he walks you to the old orchard and back (%s)" % [areas])
	check(scene.lines[0] in shown and scene.replies[1] in shown and scene.end in shown, "he tells it, answers what you said and says goodbye")
	check(Inventory.count("dried_apples") == apples + 2, "you get the apples")
	check(world.player.can_act and world.player.steer == Vector2.ZERO and not HeartStage.playing, "you have your legs back")
	check(world.player.global_position.distance_to(at) < 40.0, "you're back where you were")
	check((world.player.get_node("Camera") as Camera2D).zoom == zoom and world.hud.opacity == 1.0, "the view and the HUD are as they were")
	var real := _lamon(world)
	check(real != null and real.visible and real.collision_layer != 0, "he's standing about again")
	check(HeartScenes.answer(WHO, 3) == 1 and HeartScenes.ready_for(WHO) == 0, "your answer is kept, the scene seen")

	check(HeartScenes.later_line(WHO) == "", "he doesn't bring it up the same day")
	var key := WHO + ":3"
	Friendship.recalled[key] = Friendship.today() - HeartScenes.RECALL_EVERY
	check(HeartScenes.later_line(WHO) == HeartMemories.MEMORIES[WHO].later3[1], "days later he brings up what you said")
	check(HeartScenes.later_line(WHO) == "", "and not again straight after")

	Friendship.points[WHO] = 5 * Friendship.POINTS_PER_HEART
	shown.clear()
	await _talk(world, 2)
	check(HeartMemories.MEMORIES[WHO].recall[1] in shown, "at 5 hearts he starts from what you said at 3")
	check(HeartScenes.answer(WHO, 5) == 2 and HeartScenes.close(WHO) and world.player.can_act, "the second scene plays through")

	var data: Dictionary = JSON.parse_string(JSON.stringify(Friendship.save_data()))
	Friendship.load_data(data)
	check(HeartScenes.answer(WHO, 3) == 1 and HeartScenes.answer(WHO, 5) == 2, "both answers survive a save")

	await _check_counter(world)

	Engine.time_scale = 1.0
	SaveManager.delete_save()
	print("OK: %d failure(s)" % failures if failures == 0 else "FAILED: %d failure(s)" % failures)
	get_tree().quit(failures)


## A friend behind a shop counter takes you aside too.
func _check_counter(world: Node) -> void:
	await world.go_to_region("curry_mountain_shop", "door")
	GameClock.minutes = 10 * 60
	await _wait(20)
	var counter: Vendor = null
	for node in get_tree().get_nodes_in_group("talkers"):
		if node is Vendor and node.shop.talk_target == "mountain_shop":
			counter = node
	Friendship.points["mountain_shop"] = 3 * Friendship.POINTS_PER_HEART
	world.player.global_position = counter.global_position + Vector2(0, 24)
	var zoom: Vector2 = (world.player.get_node("Camera") as Camera2D).zoom
	counter.interact(world.player)
	var acted := false
	var began := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 60000:
		await get_tree().process_frame
		acted = acted or HeartStage.playing
		var box: DialogueBox = null
		for node in get_tree().get_nodes_in_group("dialogue_box"):
			if not node.is_queued_for_deletion():
				box = node
		if box:
			box.reveal_all()
			box.press()
		elif acted and not HeartStage.playing:
			break
	await _wait(5)
	check(acted and HeartScenes.answer("mountain_shop", 3) == 0 and counter.visible and counter.collision_layer != 0, "Marty acts his out from behind the counter and goes back")
	check(world.player.can_act and (world.player.get_node("Camera") as Camera2D).zoom == zoom, "and the view is as it was")


## Every friend with heart scenes has both staged, a line for after dark,
## memories of each answer, and only gestures that do something.
func _check_everyone() -> void:
	var words: Array = HeartStage.GESTURES.keys() + HeartStage.WORKING.keys() + HeartStage.EMOTES \
			+ HeartStage.YOUR_POSES.keys() + ["", "up", "you_up", "glance", "pause", "sit", "stand", "you_sit"]
	var missing: Array[String] = []
	for id: String in HeartScenes.SCENES:
		for level: int in HeartScenes.LEVELS:
			if not HeartStage.has(id, level):
				missing.append("%s: no stage at %d" % [id, level])
				continue
			var stage: Dictionary = HeartStages.STAGES[id][level]
			if HeartStage.wait_line(id, level) == "" or stage.get("invite", "") == "":
				missing.append("%s: nothing to say at %d" % [id, level])
			if stage.has("beats"):
				continue
			if stage.react.size() != 3 or stage.get("do", []).size() != 3:
				missing.append("%s: gestures at %d" % [id, level])
			for gestures: String in stage.react + stage.get("do", []):
				for word in gestures.split(",", false):
					if not word in words:
						missing.append("%s: what is '%s'?" % [id, word])
		var memories: Dictionary = HeartMemories.MEMORIES.get(id, {})
		for key in ["recall", "later3", "later5"]:
			if memories.get(key, []).size() != 3:
				missing.append("%s: %s" % [id, key])
	check(missing.is_empty(), "everyone's scenes are staged and remembered %s" % [missing])


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame


func _lamon(world: Node) -> NPC:
	for node in world.region.find_children("*", "NPC", true, false):
		if node.character and node.character.id == WHO:
			return node
	return null


## Talks to him and presses through whatever follows, picking [param pick].
func _talk(world: Node, pick: int) -> void:
	var npc := _lamon(world)
	world.player.global_position = npc.global_position + Vector2(0, 30)
	world._settle_view()
	await _wait(10)
	npc.interact(world.player)
	for i in 20000:
		await get_tree().process_frame
		if world.region and not world.region.region_id in areas:
			areas.append(world.region.region_id)
		var box: DialogueBox = null
		for node in get_tree().get_nodes_in_group("dialogue_box"):
			if not node.is_queued_for_deletion():
				box = node
		if box:
			box.reveal_all()
			if not box._options.is_empty():
				box._cursor = pick
			box.press()
		elif not HeartStage.playing and world.player.can_act:
			return
	check(false, "the talk ends")
