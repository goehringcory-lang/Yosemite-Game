extends Node
## Glitches found sweeping the seasons, night and storms (2026-12-11):
## - snow lying in a high area eases into a lower one laid beside it instead
##   of ending on a straight line down the edge (Fletcher Creek / Vogelsang),
##   and the wet ground of a rainy day fades out toward that snow;
## - the lakes in a region whose creek runs (McGee Lake, the Lyell Fork's
##   upper lake) freeze like any lake, and the running water beside them never;
## - a room's windows show the snow lying outside.
## Run: godot --headless --path . res://tests/season_edges_test.tscn
## Exit code is the number of failed checks. Uses its own save file.

const TERRAIN := preload("res://scripts/world/terrain.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


## The cells of [param ground] on the map whose terrain is one of [param kinds].
func _cells(ground: TileMapLayer, kinds: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell in ground.get_used_cells():
		if cell.x >= 0 and cell.y >= 0 and ground.get_cell_source_id(cell) == ForageSpawner.SOURCE_TERRAIN and ground.get_cell_atlas_coords(cell).y in kinds:
			out.append(cell)
	return out


func _ready() -> void:
	await get_tree().process_frame
	SaveManager.save_path = "user://season_edges_test_save.json"
	SaveManager.delete_save()
	Transition.hold_long_frames = false
	var world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	GameClock.paused = true
	GameClock.year = 2

	# Snow at an edge: late summer, Vogelsang (10,300 ft) still has snow,
	# Fletcher Creek below it none
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 20
	GameClock.minutes = 12 * 60
	await world.go_to_region("fletcher_creek", "arrival")
	for i in 5:
		await get_tree().process_frame
	var here: Region = world.region
	var up: Region = null
	for r: Region in world.laid_neighbors():
		if r.region_id == "vogelsang":
			up = r
	check(up != null, "Vogelsang is laid out beside Fletcher Creek's arrival")
	if up:
		var high := Seasons.snow_now(-1.0, up.region_id, up.hub_id)
		var low := Seasons.snow_now(-1.0, here.region_id, here.hub_id)
		check(high > 0.1 and low < 0.05, "snow lies up at Vogelsang (%.2f), not at Fletcher Creek (%.2f)" % [high, low])
		var mat := (here.get_node("GroundArt") as Sprite2D).material as ShaderMaterial
		check(int(mat.get_shader_parameter("snow_edge_count")) >= 1, "Fletcher Creek's ground eases its snow over its edges")
		var others: PackedFloat32Array = mat.get_shader_parameter("snow_edge_other")
		check(others.size() > 0 and is_equal_approx(others[0], high), "toward Vogelsang's snow (%s)" % [others])
		var up_mat := (up.get_node("GroundArt") as Sprite2D).material as ShaderMaterial
		var up_others: PackedFloat32Array = up_mat.get_shader_parameter("snow_edge_other")
		check(int(up_mat.get_shader_parameter("snow_edge_count")) >= 1 and Array(up_others).has(low), "and Vogelsang's toward Fletcher Creek's")

	# Lakes in a region whose creek runs freeze
	GameClock.season = GameClock.Season.WINTER
	GameClock.day = 40
	for id in ["mcgee_lake", "donohue_pass"]:
		await world.go_to_region(id, "arrival")
		for i in 8:
			await get_tree().process_frame
		var region: Region = world.region
		var ground := region.get_ground()
		var lake := _cells(ground, [TERRAIN.LAKE])
		var creek := _cells(ground, WaterFlow.RUNNING)
		# out by the lake, so its water is in view and drawn
		var middle := Vector2.ZERO
		for cell in lake:
			middle += ground.to_global(ground.map_to_local(cell)) / lake.size()
		world.player.global_position = middle
		world._camera().reset_smoothing()
		for i in 8:
			await get_tree().process_frame
		check(LakeIce.cover(region) >= LakeIce.SOLID, "%s's lake is frozen solid in deep winter (%.2f)" % [id, LakeIce.cover(region)])
		var surface: WaterSurface = null
		for c in world.get_children():
			if c is WaterSurface:
				surface = c
		var mat: ShaderMaterial = surface.material if surface else null
		var ice: Variant = mat.get_shader_parameter("ice") if mat else null
		check(ice != null and float(ice) >= LakeIce.SOLID, "%s's lake is drawn iced (%s)" % [id, ice])
		# by the ground, under whoever walks out on it; and it knows the creek
		var art := (region.get_node("GroundArt") as Sprite2D).material as ShaderMaterial
		check(is_equal_approx(float(art.get_shader_parameter("ice")), float(ice)), "...on the painted ground, as the water's surface has it")
		check(art.get_shader_parameter("has_flow") == true and art.get_shader_parameter("flow_tex") == mat.get_shader_parameter("flow_tex"), "...with the creek kept open")
		# the shader keeps ice off the cells the flow map says run
		var flow: Image = (surface._flow.tex as Texture2D).get_image() if surface and surface._flow else null
		check(flow != null, "%s's creek runs under it" % id)
		if flow:
			var runs := func(cell: Vector2i) -> bool:
				return cell.x >= 0 and cell.y >= 0 and cell.x < flow.get_width() and cell.y < flow.get_height() and flow.get_pixelv(cell).a > 0.1
			check(not lake.any(runs) and creek.all(runs), "%s: only the lake lies still (%d lake cells, %d creek)" % [id, lake.size(), creek.size()])
		var walk := func(cell: Vector2i) -> bool: return LakeIce.is_lake(ground, ground.to_global(ground.map_to_local(cell)))
		check(lake.size() > 20 and lake.all(walk) and not creek.any(walk),
			"%s: the lake can be walked on (%d cells), the running water can't (%d)" % [id, lake.size(), creek.size()])

	# Snow in a room's windows, on a winter day with snow on the Valley floor
	for day in range(1, GameClock.DAYS_PER_SEASON + 1):
		GameClock.day = day
		if Seasons.snow_cover(-1, -1, -1, "geology_hut") > 0.3:
			break
	await world.go_to_region("geology_hut", "arrival")
	for i in 3:
		await get_tree().process_frame
	var windows: Node = world.region.find_child("RoomWindows", true, false)
	if windows == null:
		for c in world.region.get_children():
			if c is RoomWindows:
				windows = c
	check(windows != null, "the Geology Hut has windows")
	if windows:
		var views: Array[VistaPicture] = windows._views
		var snow := Seasons.snow_now()
		var line := func() -> float: return (views[0].material as ShaderMaterial).get_shader_parameter("snow_line")
		check(snow > 0.2 and not views.is_empty() and line.call() < 0.5, "its windows show the winter snow outside (%.2f)" % snow)
		if not views.is_empty():
			views[0].set_light(12.0, GameClock.Season.WINTER)
			views[0].set_snow(0.0)
			check(line.call() > 0.9, "...and none before the first snow")
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)
