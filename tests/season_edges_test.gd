extends Node
## Glitches found sweeping the seasons, night and storms (2026-12-11):
## - snow lying in a high area eases into a lower one laid beside it instead
##   of ending on a straight line down the edge (Fletcher Creek / Vogelsang),
##   and the wet ground of a rainy day fades out toward that snow;
## - the lakes lying still in a region whose creek runs (McGee Lake, the
##   Lyell Fork's upper lake) freeze like any lake, and only they do;
## - a room's windows show the snow lying outside.
## Run: godot --headless --path . res://tests/season_edges_test.tscn
## Exit code is the number of failed checks. Uses its own save file.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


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

	# Still lakes in a running creek's region freeze
	GameClock.season = GameClock.Season.WINTER
	GameClock.day = 40
	for id in ["mcgee_lake", "donohue_pass"]:
		await world.go_to_region(id, "arrival")
		for i in 8:
			await get_tree().process_frame
		var region: Region = world.region
		# out by the lake, so its water is in view and drawn
		world.player.global_position = region.to_global(RiverFlow.still_zones(id)[0].get_center())
		world._camera().reset_smoothing()
		for i in 8:
			await get_tree().process_frame
		check(LakeIce.cover(region) >= LakeIce.SOLID, "%s's lake is frozen solid in deep winter (%.2f)" % [id, LakeIce.cover(region)])
		var surface: WaterSurface = null
		for c in world.get_children():
			if c is WaterSurface:
				surface = c
		var mat: ShaderMaterial = surface.material if surface else null
		var runs: Variant = mat.get_shader_parameter("river_runs") if mat else null
		var still: Variant = mat.get_shader_parameter("still_count") if mat else null
		var ice: Variant = mat.get_shader_parameter("ice") if mat else null
		check(runs == true and still == 1 and ice != null and float(ice) >= LakeIce.SOLID,
			"%s's water draws its creek running and its lake iced (%s %s %s)" % [id, runs, still, ice])
		var zone: Rect2 = RiverFlow.still_zones(id)[0]
		var ground := region.get_ground()
		var lake_cells := 0
		var creek_cells := 0
		for cell in ground.get_used_cells():
			if ground.get_cell_source_id(cell) != ForageSpawner.SOURCE_TERRAIN or ground.get_cell_atlas_coords(cell).y != preload("res://scripts/world/terrain.gd").LAKE:
				continue
			var at := ground.to_global(ground.map_to_local(cell))
			if zone.has_point(region.to_local(at)):
				lake_cells += int(LakeIce.is_lake(ground, at))
			else:
				creek_cells += int(LakeIce.is_lake(ground, at))
		check(lake_cells > 20 and creek_cells == 0, "%s: the lake can be walked on (%d cells), the running water can't (%d)" % [id, lake_cells, creek_cells])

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
		var panes: Array = windows._panes
		var snow := Seasons.snow_now()
		check(snow > 0.2 and not panes.is_empty() and is_equal_approx(float((panes[0].material as ShaderMaterial).get_shader_parameter("snow")), snappedf(snow, 0.02)),
			"its glass shows the winter snow outside (%.2f)" % snow)
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)
