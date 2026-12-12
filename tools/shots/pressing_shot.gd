extends Node
## Photographs the Press Book's herbarium sheets (PressingSheet), one per
## plant, over the game at Curry Village. Needs a window (not --headless).
## Environment:
##   SHOT_DIR     folder for the PNGs (default user://)
##   SHOT_PLANTS  comma-separated plant ids (default: all of them)
##   SHOT_BOOK    1 to also shoot the Press Book tab with a sheet's plant chosen
## Run: SHOT_DIR=/tmp/shots xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . res://tools/shots/pressing_shot.tscn


func _ready() -> void:
	SaveManager.save_path = "user://pressing_shot_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await _frames(2)
	GameClock.minutes = 11 * 60
	GameClock.season = GameClock.Season.SUMMER
	GameClock.paused = true
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	await world.go_to_region("curry_village", "arrival")
	await _frames(12)
	world.hud.message_label.modulate.a = 0.0
	QuestLog.unlocks.append(Herbarium.ABILITY)
	var ids: Array[String] = []
	var wanted := OS.get_environment("SHOT_PLANTS")
	for plant: Dictionary in Herbarium.PLANTS:
		if wanted == "" or plant.id in wanted.split(","):
			ids.append(plant.id)
			Herbarium.pressed[plant.id] = {"where": "Cook's Meadow", "date": "Summer 12, Year 1"}
	Herbarium.changed.emit()
	if OS.get_environment("SHOT_BOOK") == "1":
		var journal: Journal = get_tree().get_first_node_in_group("journal")
		journal.open(Journal.Tab.PRESS)
		await _frames(10)
		_save(dir, "press_book_tab")
		journal.close()
	for id in ids:
		var sheet := PressingSheet.open_for(get_tree(), id, ids)
		await _frames(14)
		_save(dir, "pressing_%s" % id)
		sheet.queue_free()
		await _frames(2)
	get_tree().quit()


func _save(dir: String, shot_name: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, shot_name])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
