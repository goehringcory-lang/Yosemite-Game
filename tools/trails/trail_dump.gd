extends Node
## Writes what tools/trails/trails.py needs about each outdoor area to a JSON
## file per area: the terrain grid, the blocked cells, every way out (exits,
## trail doors), and the seams joining it to the next map.
##   godot --headless --path . res://tools/trails/trail_dump.tscn -- OUT_DIR [region ids]


func _ready() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var out_dir: String = args.pop_front() if not args.is_empty() else ProjectSettings.globalize_path("user://trails")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var ids: Array[String] = []
	for file in DirAccess.get_files_at("res://scenes/regions/"):
		if file.ends_with(".tscn"):
			ids.append(file.get_basename())
	var cache := {}
	for id in ids:
		if not args.is_empty() and id not in args:
			continue
		var region := _load(id, cache)
		if region == null or region.indoors:
			continue
		var ground := region.get_ground()
		if ground == null:
			continue
		var used := ground.get_used_rect()
		var w := used.end.x
		var h := used.end.y
		var kinds := []
		var blocked := []
		var blocker := region.get_node_or_null("Blocker") as TileMapLayer
		for y in h:
			for x in w:
				var cell := Vector2i(x, y)
				kinds.append(ground.get_cell_atlas_coords(cell).y if ground.get_cell_source_id(cell) >= 0 else 0)
				blocked.append(1 if blocker and blocker.get_cell_source_id(cell) >= 0 else 0)
		var exits := []
		for node in region.find_children("*", "RegionExit", true, false):
			var e := node as RegionExit
			var rect := _rect(e, region)
			var item := {
				"name": String(e.name), "label": e.label, "target_region": e.target_region,
				"target_spawn": e.target_spawn, "minutes": e.minutes, "drive_to": e.drive_to,
				"travel_to": e.travel_to, "stop_region": e.stop_region, "message": e.message,
				"open_hour": e.open_hour, "close_hour": e.close_hour,
				"rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y],
				"path": String(region.get_path_to(e)),
			}
			if e.target_region != "" and e.target_region in ids:
				var other := _load(e.target_region, cache)
				if other and not other.indoors:
					var seam := Seam.make(region, e, other)
					if seam and e in Seam.candidates(region):
						item["seam"] = {"offset": [seam.offset.x, seam.offset.y], "side": [seam.side.x, seam.side.y],
							"point": [seam.point.x, seam.point.y], "span": [seam.span.x, seam.span.y]}
			exits.append(item)
		var doors := []
		for node in region.find_children("*", "RegionDoor", true, false):
			var d := node as RegionDoor
			var p := region.to_local(d.global_position)
			doors.append({"name": String(d.name), "label": d.label, "target_region": d.target_region,
				"minutes": d.minutes, "x": p.x, "y": p.y, "path": String(region.get_path_to(d))})
		var markers := {}
		for m in region.find_children("*", "Marker2D", true, false):
			var p := region.to_local((m as Marker2D).global_position)
			markers[String(m.name)] = [p.x, p.y]
		var data := {"id": id, "w": w, "h": h, "tile": ground.tile_set.tile_size.x, "kinds": kinds,
			"blocked": blocked, "exits": exits, "doors": doors, "markers": markers}
		var f := FileAccess.open(out_dir.path_join(id + ".json"), FileAccess.WRITE)
		f.store_string(JSON.stringify(data))
		f.close()
		print("dumped ", id, " ", exits.size(), " exits ", doors.size(), " doors")
	get_tree().quit()


func _load(id: String, cache: Dictionary) -> Region:
	if cache.has(id):
		return cache[id]
	var scene := load("res://scenes/regions/%s.tscn" % id) as PackedScene
	var region := scene.instantiate() as Region if scene else null
	if region:
		add_child(region)
		region.visible = false
		region.process_mode = Node.PROCESS_MODE_DISABLED
	cache[id] = region
	return region


func _rect(e: RegionExit, region: Region) -> Rect2:
	var at := region.to_local(e.global_position)
	for child in e.get_children():
		var cs := child as CollisionShape2D
		if cs and cs.shape is RectangleShape2D:
			var size := (cs.shape as RectangleShape2D).size
			return Rect2(at + cs.position - size / 2.0, size)
	return Rect2(at - Vector2(16, 16), Vector2(32, 32))
