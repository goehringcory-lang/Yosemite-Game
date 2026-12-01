extends Node
## Lists every picture drawn at a spot in an area, bottom to top as far as
## z_index goes, for tracking down where a glitch on screen comes from.
##   WHERE_REGION=may_lake WHERE_AT=1850,660 godot --headless --path . res://tools/shots/what_is_here.tscn
## WHERE_AT is in region pixels; or WHERE_SCREEN=x,y is a pixel of a 960x540
## glitch_sweep picture taken from the arrival spot. WHERE_SEASON (0..3)
## sets the season first.


func _ready() -> void:
	Transition.hold_long_frames = false
	SaveManager.save_path = "user://what_is_here_save.json"
	SaveManager.delete_save()
	if OS.get_environment("WHERE_SEASON") != "":
		GameClock.season = int(OS.get_environment("WHERE_SEASON"))
		GameClock.day = 20
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await world.go_to_region(OS.get_environment("WHERE_REGION"), "arrival")
	for i in 10:
		await get_tree().process_frame
	var p := Vector2.ZERO
	if OS.get_environment("WHERE_SCREEN") != "":
		world.player.global_position = world.region.get_spawn("arrival").global_position
		world._camera().reset_smoothing()
		for i in 10:
			await get_tree().process_frame
		var sxy := OS.get_environment("WHERE_SCREEN").split(",")
		var screen := Vector2(float(sxy[0]), float(sxy[1])) * get_viewport().get_visible_rect().size / Vector2(960, 540)
		p = get_viewport().get_canvas_transform().affine_inverse() * screen
	else:
		var xy := OS.get_environment("WHERE_AT").split(",")
		p = (world.region as Node2D).to_global(Vector2(float(xy[0]), float(xy[1])))
	print("at %s in region pixels" % (world.region as Node2D).to_local(p))
	var hits := []
	for n in world.find_children("*", "CanvasItem", true, false):
		var c := n as CanvasItem
		if not (c is Node2D) or not c.is_visible_in_tree():
			continue
		var r := Rect2()
		if c is Sprite2D and (c as Sprite2D).texture:
			r = (c as Sprite2D).get_rect()
		elif c is TileMapLayer and (c as TileMapLayer).tile_set:
			var t := c as TileMapLayer
			var cell := t.local_to_map(t.to_local(p))
			if t.get_cell_source_id(cell) < 0:
				continue
			r = Rect2(t.map_to_local(cell) - Vector2(t.tile_set.tile_size) / 2.0, Vector2(t.tile_set.tile_size))
		else:
			continue
		if ((c as Node2D).get_global_transform() * r).has_point(p):
			var tex := ""
			if c is Sprite2D:
				tex = (c as Sprite2D).texture.resource_path.get_file()
			hits.append([c.z_index if c.z_as_relative else c.z_index, "%s  z=%d %s %s%s" % [world.get_path_to(c), c.z_index, c.get_class(), tex, "  (material)" if c.material else ""]])
	hits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for h: Array in hits:
		print(h[1])
	get_tree().quit()
