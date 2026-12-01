extends Node
## Photographs every indoor region at SHOT_HOURS (default 12,21).
func _ready() -> void:
	SaveManager.save_path = "user://indoor_tour_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	var dir := OS.get_environment("SHOT_DIR")
	var hours := OS.get_environment("SHOT_HOURS").split(",", false)
	if hours.is_empty(): hours = PackedStringArray(["12", "21"])
	var only := OS.get_environment("SHOT_ROOMS").split(",", false)
	var ids: Array = []
	for f in DirAccess.get_files_at("res://scenes/regions/"):
		if not f.ends_with(".tscn"): continue
		var txt := FileAccess.get_file_as_string("res://scenes/regions/" + f)
		if txt.find("indoors = true") >= 0:
			ids.append(f.get_basename())
	for id: String in ids:
		if not only.is_empty() and not id in only: continue
		await world.go_to_region(id, "arrival")
		for h in hours:
			GameClock.minutes = int(h) * 60
			GameClock.paused = true
			world.hud.visible = false
			for i in 20:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [dir, id, h])
		print("shot ", id)
	get_tree().quit()
