extends Node
## For every outdoor area, compares where each way out sits in the area
## (as a bearing from the area's middle, through Wayfinding.lonlat_of) with
## where the area it leads to really lies (its regions.json pin). Prints one
## JSON line per exit; geography_test holds the same rule.
## Run: godot --headless --path . res://tools/map/exit_bearings.tscn

func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/park/regions.json"))
	var pins := {}
	for r: Dictionary in data.regions:
		pins[r.id] = Vector2(r.lonlat[0], r.lonlat[1])
	var out := []
	for r: Dictionary in data.regions:
		if r.get("indoors", false):
			continue
		var scene: PackedScene = load("res://scenes/regions/%s.tscn" % r.id)
		var region: Region = scene.instantiate()
		add_child(region)
		var middle := Wayfinding.lonlat_of(region, region.get_bounds().get_center())
		for to: String in r.get("exit_points", {}):
			if not pins.has(to):
				continue
			var at: Array = r.exit_points[to].at
			var spot := Wayfinding.lonlat_of(region, Vector2(at[0], at[1]))
			var d_exit := Wayfinding.meters_between(middle, spot)
			var d_goal := Wayfinding.meters_between(middle, pins[to])
			out.append({"from": r.id, "to": to, "label": r.exit_points[to].get("label", ""),
				"exit_deg": rad_to_deg(d_exit.angle()), "goal_deg": rad_to_deg(d_goal.angle()),
				"exit_m": d_exit.length(), "goal_m": d_goal.length(),
				"off": rad_to_deg(absf(angle_difference(d_exit.angle(), d_goal.angle())))})
		region.queue_free()
		await get_tree().process_frame
	var f := FileAccess.open("user://exit_bearings.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t"))
	f.close()
	print("DONE ", out.size())
	get_tree().quit()
