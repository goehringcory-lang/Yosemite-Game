extends "res://tests/exit_access_test.gd"
## Rim reach audit: in each area, walks out from the arrival spot (as
## exit_access_test does) and lists every thing you can press (viewers,
## signs, registers, caches...) and every spot marker that the walk can't get to.
##   RIM_IDS=a,b godot --headless --path . res://tools/audit/rim_reach.tscn

func _ready() -> void:
	_read_player()
	var ids := OS.get_environment("RIM_IDS").split(",", false)
	for region_id in ids:
		var region: Region = (load(REGIONS_DIR + region_id + ".tscn") as PackedScene).instantiate()
		add_child(region)
		StoryContent.attach(region)
		await get_tree().physics_frame
		await get_tree().physics_frame
		await get_tree().physics_frame
		var start := _start(region)
		var walked := _walk(region, start)
		var joined := true
		while joined:
			joined = false
			for door in region.find_children("*", "RegionDoor", true, false):
				if door.target_region == region_id and _can_use(door, walked):
					var there := region.get_spawn(door.target_spawn)
					if there and not _near_walked(there.global_position, walked):
						walked.merge(_walk(region, there))
						joined = true
		var n := 0
		for node in region.find_children("*", "", true, false):
			if node is Node2D and node.has_method("interact") and not node is RegionExit:
				n += 1
				if not _can_use(node, walked):
					print("REACH %s: can't use %s (%s) at %s" % [region_id, node.name, node.get_class() if node.get_script() == null else node.get_script().resource_path.get_file(), node.global_position])
		var markers := region.get_node_or_null("Markers")
		if markers:
			for m in markers.get_children():
				if m is Marker2D and not _near_walked(m.global_position, walked):
					print("REACH %s: spot %s at %s is off the walk" % [region_id, m.name, m.global_position])
		print("AREA %s: %d things checked" % [region_id, n])
		remove_child(region)
		region.queue_free()
	get_tree().quit(0)
