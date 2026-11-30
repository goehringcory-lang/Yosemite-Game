extends "res://tools/shots/ladle_shot_shot.gd"
## Screenshots of the Guardian's Rounds (GuardianRounds): a High Sierra
## Camp's manager handing over the page the Guardian left, the page itself,
## and the line you write at its foot. Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots SHOT_CAMP=vogelsang xvfb-run -a godot --path . res://tools/shots/guardian_rounds_shot.tscn


func _ready() -> void:
	SaveManager.save_path = "user://guardian_rounds_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var camp := _env("SHOT_CAMP", "vogelsang")
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := _env("SHOT_DIR", "user://")
	QuestLog.completed.append_array(["harding_summit", "muir_cathedral"])
	QuestLog.active[GuardianRounds.QUEST] = 0
	# the ladle shot would come first on a first visit: say it's been offered
	QuestLog.unlocks.append("hsc_ladle_" + camp)
	Engine.time_scale = 4.0
	await _go(world, HighSierraCamps.region_of(camp), HighSierraCamps.marker(camp, "camp"), 14 * 60)
	Engine.time_scale = 1.0
	var manager := _walker(world, "hsc_%s_manager" % camp)
	if manager == null:
		print("no manager")
		get_tree().quit(1)
		return
	_frame(world, ["hsc_%s_manager" % camp], Vector2(0, 40))
	await get_tree().process_frame
	manager.interact(world.player)
	for shot in ["ask", "rule", "hand", "page", "line", "got"]:
		await _snap_as(dir, "rounds_%s_%s" % [camp, shot])
		var box := _box()
		if box == null:
			break
		box.press()
	print("page: ", GuardianRounds.has_page(camp))
	SaveManager.delete_save()
	get_tree().quit()
