extends Node
## Lists the pictures in the outdoor areas that don't stand on their spots
## (tests/prop_feet.gd: drawn floating above their sort line, or a plant drawn
## twice on one spot), as JSON, for fixing by hand or by script.
##   godot --headless --path . res://tools/shots/prop_audit.tscn -- /tmp/props.json [areas]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "/tmp/props.json"
	var ids := args.slice(1)
	if ids.is_empty():
		for file in DirAccess.get_files_at("res://scenes/regions"):
			if file.ends_with(".tscn"):
				ids.append(file.get_basename())
	var found := []
	for id in ids:
		var region: Region = load("res://scenes/regions/%s.tscn" % id).instantiate()
		if region.indoors:
			region.free()
			continue
		add_child(region)
		StoryContent.attach(region)
		for f: Dictionary in PropFeet.floating(region):
			var s: Sprite2D = f["sprite"]
			var r: Rect2 = f["rect"]
			found.append({"area": id, "kind": "floating", "node": String(region.get_path_to(s)),
				"tex": s.texture.resource_path, "gap": f["gap"], "x": r.position.x, "y": r.end.y})
		for pair: Array in PropFeet.twins(region):
			found.append({"area": id, "kind": "twin", "node": String(region.get_path_to(pair[0])),
				"twin": String(region.get_path_to(pair[1])), "tex": (pair[0] as Sprite2D).texture.resource_path})
		region.queue_free()
		await get_tree().process_frame
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(found, " "))
	print("%d found -> %s" % [found.size(), out_path])
	get_tree().quit()
