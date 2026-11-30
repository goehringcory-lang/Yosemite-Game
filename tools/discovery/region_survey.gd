extends Node
## Lists, for each outdoor region, its named spots (markers/spawns) and how
## many open cells each forage habitat has, so plants can be given "grows"
## entries near real spots and only on ground they can grow on.
##
##   godot --headless --path . res://tools/discovery/region_survey.tscn
##   SURVEY_REGIONS=lyell_canyon,vogelsang godot --headless ...


func _ready() -> void:
	var wanted := OS.get_environment("SURVEY_REGIONS").split(",", false)
	var ids := PackedStringArray()
	for file in DirAccess.get_files_at("res://scenes/regions/"):
		if file.ends_with(".tscn") and (wanted.is_empty() or file.get_basename() in wanted):
			ids.append(file.get_basename())
	ids.sort()
	for id in ids:
		var region: Region = (load("res://scenes/regions/%s.tscn" % id) as PackedScene).instantiate()
		if region.indoors:
			region.free()
			continue
		add_child(region)
		StoryContent.attach(region)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var spots := PackedStringArray()
		for parent_path in ["Markers", "Map/Spawns", "Spawns"]:
			var parent := region.get_node_or_null(parent_path)
			if parent:
				for child in parent.get_children():
					if child is Marker2D:
						spots.append(str(child.name))
		var hab := ""
		for child in region.entities.get_children():
			if child is ForageSpawner:
				var h: Dictionary = child.habitats()
				for k in h:
					hab += "%s=%d " % [ItemData.Habitat.keys()[k], h[k].size()]
		var places := PackedStringArray()
		for p in region.get_places():
			places.append(p.display_name)
		print("REGION %s | habitats: %s| spots: %s | places: %s" % [id, hab, ",".join(spots), ",".join(places)])
		remove_child(region)
		region.free()
	get_tree().quit()
