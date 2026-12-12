extends Node
## Walks the real World through outdoor areas and photographs the view near
## every edge (where neighbouring areas, the atlas extras and the edge woods
## are laid out), to look for scenery drawn out of place: another area's
## cliff or ground showing over this one, dark slabs, cut-off pictures.
## TOUR=atlas (default) tours the Valley atlas areas; TOUR=all every outdoor
## area; TOUR=id1,id2 just those. STEP (px, default 640) spaces the stops
## along each edge, INSET (default 200) how far in from the edge.
## SPOTS="id:x,y;id:x,y" photographs just those spots in those areas.
## AT="x,y;x,y" photographs just those spots (TOUR names one area), HOUR
## sets the time of day (default 12), SEASON (0..3, default 1) and DAY
## (default 3) the date.
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/tour xvfb-run -a godot --path . res://tools/shots/scenery_tour.tscn


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ids() -> Array[String]:
	var tour := _env("TOUR", "atlas")
	var ids: Array[String] = []
	if tour == "atlas":
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/park/valley_atlas.json"))
		for id: String in data["regions"].keys():
			ids.append(id)
		return ids
	if tour != "all":
		for id in tour.split(","):
			ids.append(id.strip_edges())
		return ids
	for file in DirAccess.get_files_at("res://scenes/regions/"):
		if not file.ends_with(".tscn"):
			continue
		var r: Region = (load("res://scenes/regions/" + file) as PackedScene).instantiate()
		if not r.indoors:
			ids.append(r.region_id if r.region_id != "" else file.get_basename())
		r.free()
	return ids


func _stops(bounds: Rect2, step: float, inset: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var x0 := bounds.position.x + inset
	var x1 := bounds.end.x - inset
	var y0 := bounds.position.y + inset
	var y1 := bounds.end.y - inset
	var nx := maxi(1, int(ceil((x1 - x0) / step)))
	var ny := maxi(1, int(ceil((y1 - y0) / step)))
	for i in nx + 1:
		var x := lerpf(x0, x1, float(i) / nx)
		out.append(Vector2(x, y0))
		out.append(Vector2(x, y1))
	for j in range(1, ny):
		var y := lerpf(y0, y1, float(j) / ny)
		out.append(Vector2(x0, y))
		out.append(Vector2(x1, y))
	if _env("CENTRE", "") != "":
		out.append(bounds.get_center())
	return out


func _ready() -> void:
	SaveManager.save_path = "user://scenery_tour_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := _env("SHOT_DIR", "user://")
	DirAccess.make_dir_recursive_absolute(dir)
	var step := float(_env("STEP", "640"))
	var inset := float(_env("INSET", "200"))
	var hour := int(_env("HOUR", "12"))
	Engine.time_scale = 1.0
	var spots := {}
	if _env("SPOTS", "") != "":
		# SPOTS="id:x,y;id:x,y" photographs just those spots
		for item in _env("SPOTS", "").split(";"):
			var parts := item.split(":")
			if not spots.has(parts[0]):
				spots[parts[0]] = []
			var xy := parts[1].split(",")
			spots[parts[0]].append(Vector2(float(xy[0]), float(xy[1])))
	var ids: Array[String] = []
	for id: String in spots.keys():
		ids.append(id)
	if ids.is_empty():
		ids = _ids()
	for id in ids:
		GameClock.season = int(_env("SEASON", "1"))
		GameClock.day = int(_env("DAY", "3"))
		GameClock.minutes = hour * 60
		await world.go_to_region(id, "arrival")
		if world.region == null or world.region.region_id != id:
			print("TOUR could not reach ", id)
			continue
		GameClock.paused = true
		var bounds: Rect2 = world.region.get_bounds()
		var at: Node = world.region
		var stops := _stops(bounds, step, inset)
		if spots.has(id):
			stops.assign(spots[id])
		elif _env("AT", "") != "":
			stops.clear()
			for xy in _env("AT", "").split(";"):
				var parts := xy.split(",")
				stops.append(Vector2(float(parts[0]), float(parts[1])))
		for p in stops:
			if world.region != at:
				await world.go_to_region(id, "arrival")
				at = world.region
			GameClock.minutes = hour * 60
			GameClock._elapsed = 0.0
			GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
			world.player.global_position = world.region.to_global(p)
			(world.player.get_node("Camera") as Camera2D).reset_smoothing()
			for i in 50:
				await get_tree().physics_frame
			(world.player.get_node("Camera") as Camera2D).reset_smoothing()
			for i in 6:
				await get_tree().process_frame
			var laid: Array = (world.laid_neighbors() as Array).map(func(r: Node) -> String: return str(r.region_id))
			var shot := "%s/%s_%04d_%04d.png" % [dir, id, int(p.x), int(p.y)]
			get_viewport().get_texture().get_image().save_png(shot)
			print("TOUR %s %s in=%s laid=%s" % [shot.get_file(), p, world.region.region_id, laid])
	SaveManager.delete_save()
	get_tree().quit()
