extends "res://tools/shots/travelers_shot.gd"
## Screenshots of the ladle shot a High Sierra Camp's crew offers you the
## first time you come into camp (CampCrews.offer_ladle): the offer, the
## reaction to a yes, and the next crew member back to their usual talk.
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/ladle_shot_shot.tscn

const CAMP := "glen_aulin"


func _snap_as(dir: String, shot_name: String) -> void:
	for i in 40:
		await get_tree().process_frame
		for child in get_tree().root.get_children():
			if child is DialogueBox:
				child.reveal_all()
	get_viewport().get_texture().get_image().save_png("%s/ladle_%s.png" % [dir, shot_name])


func _box() -> DialogueBox:
	for child in get_tree().root.get_children():
		if child is DialogueBox and not child.is_queued_for_deletion():
			return child
	return null


func _ready() -> void:
	SaveManager.save_path = "user://ladle_shot_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := _env("SHOT_DIR", "user://")
	Engine.time_scale = 4.0
	await _go(world, HighSierraCamps.region_of(CAMP), HighSierraCamps.marker(CAMP, "dining_tent"), 7 * 60)
	Engine.time_scale = 1.0
	var manager := _walker(world, "hsc_%s_manager" % CAMP)
	var helper := _walker(world, "hsc_%s_housekeeper" % CAMP)
	print("manager ", manager != null, " housekeeper ", helper != null)
	if manager == null or helper == null:
		get_tree().quit(1)
		return
	_frame(world, ["hsc_%s_manager" % CAMP], Vector2(0, 40))
	await get_tree().process_frame
	manager.interact(world.player)
	await _snap_as(dir, "offer")
	print("offer: ", _box() != null and _box()._options.size() == 2)
	_box()._answer = 1 # "Sure, hit me."
	await _snap_as(dir, "yes")
	_box()._answer = 1
	for i in 10:
		await get_tree().process_frame
	print("took it: ", QuestLog.is_unlocked("hsc_ladle_shot_" + CAMP))
	_frame(world, ["hsc_%s_housekeeper" % CAMP], Vector2(0, 40))
	await get_tree().process_frame
	helper.interact(world.player)
	await _snap_as(dir, "after")
	print("next one just talks: ", _box() != null and _box()._options.is_empty())
	SaveManager.delete_save()
	get_tree().quit()
