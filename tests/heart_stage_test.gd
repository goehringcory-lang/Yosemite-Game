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
	check(HeartScenes.later_line(WHO) == scene.later[1], "days later he brings up what you said")
	check(HeartScenes.later_line(WHO) == "", "and not again straight after")

	Friendship.points[WHO] = 5 * Friendship.POINTS_PER_HEART
	shown.clear()
	await _talk(world, 2)
	check(HeartScenes.SCENES[WHO][5].recall[1] in shown, "at 5 hearts he starts from what you said at 3")
	check(HeartScenes.answer(WHO, 5) == 2 and HeartScenes.close(WHO) and world.player.can_act, "the second scene plays through")

	var data: Dictionary = JSON.parse_string(JSON.stringify(Friendship.save_data()))
	Friendship.load_data(data)
	check(HeartScenes.answer(WHO, 3) == 1 and HeartScenes.answer(WHO, 5) == 2, "both answers survive a save")

	Engine.time_scale = 1.0
	SaveManager.delete_save()
	print("OK: %d failure(s)" % failures if failures == 0 else "FAILED: %d failure(s)" % failures)
	get_tree().quit(failures)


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
