extends Node
## Pictures of Ranger Hodges's blaze line (Blazes) from a real World: you at
## a government blaze in Lyell Canyon reading it, a herder's carving, the
## board at the ranger station and the one at Wawona, the park map with the
## old patrol drawn through its pins, and the cabin wall with the Army's map
## and the framed rubbings. Needs a window.
##   SHOT_DIR    folder for the PNGs (default user://)
##   SHOT_SCALE  integer upscale (default 2)
## Run: xvfb-run -a godot --path . res://tools/shots/blazes_shot.tscn


func _snap(dir: String, scale: int, shot_name: String) -> void:
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 20
	GameClock.minutes = 11 * 60
	for i in 12:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	if scale > 1:
		image.resize(image.get_width() * scale, image.get_height() * scale, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/blazes_%s.png" % [dir, shot_name])
	print("shot ", shot_name)


func _ready() -> void:
	SaveManager.save_path = "user://blazes_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	Settings.arrival_titles = false
	MapMarkers._loaded = true
	MapMarkers.shown = {}
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var scale := int(OS.get_environment("SHOT_SCALE")) if OS.get_environment("SHOT_SCALE") != "" else 2
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	for i in 30:
		await get_tree().process_frame
	GameClock.paused = true
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 20
	GameClock.minutes = 11 * 60
	QuestLog.completed.append_array(["partner_apron", "hodges_patrol_log", "hodges_pack_setup"])
	QuestLog.active[Blazes.FIRST] = 0
	# at the first blaze in Lyell Canyon, looking
	await _at_blaze(world, "blaze_lyell_lower")
	await _snap(dir, scale, "lyell_walk_up")
	await _look(world, "blaze_lyell_lower")
	await _snap(dir, scale, "lyell_look")
	world.hud.info_panel.visible = false
	# a herder's carving, once Hodges has told you what they are
	QuestLog.active.erase(Blazes.FIRST)
	QuestLog.completed.append(Blazes.FIRST)
	QuestLog.active[Blazes.SHEEP] = 0
	await _at_blaze(world, "carving_echo")
	await _look(world, "carving_echo")
	await _snap(dir, scale, "carving_look")
	world.hud.info_panel.visible = false
	# the whole line done
	QuestLog.active.erase(Blazes.SHEEP)
	QuestLog.completed.append_array([Blazes.SHEEP, Blazes.PATROL])
	QuestLog.unlocks.append(Blazes.RUBBINGS)
	for blaze: Dictionary in Blazes.all():
		if Blazes.lonlat_of(blaze.id) == Vector2.INF:
			Blazes.found[blaze.id] = {"day": "1/1/1", "lonlat": _lonlat_of(blaze)}
	MapFog.reveal_path(Blazes.route_lonlats(), Blazes.ROUTE_SKETCH, MapFog.SKETCHED)
	QuestLog.changed.emit()
	Camp.changed.emit()
	for board_region: String in Blazes.BOARDS:
		var entry: Dictionary = Blazes.BOARDS[board_region]
		world._enter_region(board_region, "")
		await get_tree().physics_frame
		world.player.global_position = world.region.to_global(entry.pos + Vector2(0, 26))
		world.player.facing = Vector2i.UP
		world._settle_view()
		var board := world.region.entities.get_node_or_null(str(entry.name)) as PatrolBoard
		if board:
			board.interact(world.player)
		await _snap(dir, scale, "board_%s" % board_region)
		world.hud.info_panel.visible = false
	# the park map over the high country
	for id: String in ["tuolumne_meadows", "lyell_canyon", "vogelsang", "fletcher_creek", "merced_lake", "echo_creek",
			"upper_long_meadow", "sunrise_camp", "clouds_rest", "tenaya_lake", "snow_creek", "cathedral_lakes"]:
		var at := MapFog.region_lonlat(id)
		MapFog.visited[id] = {"name": MapFog.region_name(id), "hub": QuestTarget.hub_of(id), "lonlat": [at.x, at.y]}
	world.open_map()
	var map: ParkMap = world.park_map
	map._tab = ParkMap.Tab.PARK
	map._cursor_at = ParkAtlas.geo_to_map(Vector2(-119.43, 37.79), ParkMap.PARK_MAP.get_size())
	map._set_zoom(2)
	map._refresh()
	await _snap(dir, scale, "map")
	map.close()
	# the cabin wall
	world._enter_region(Cabin.ROOM_REGION, "")
	await get_tree().physics_frame
	world.player.global_position = world.region.to_global(Vector2(360, 200))
	world._settle_view()
	world.hud.visible = false
	await _snap(dir, scale, "cabin")
	get_tree().quit()


func _at_blaze(world: Node, id: String) -> void:
	var blaze := Blazes.get_blaze(id)
	world._enter_region(str(blaze.region), "")
	await get_tree().physics_frame
	# beside the tree, so the mark on the trunk shows
	world.player.global_position = world.region.to_global(Vector2(blaze.pos[0], blaze.pos[1]) + Vector2(22, 8))
	world.player.facing = Vector2i.LEFT
	world._settle_view()
	for i in 6:
		await get_tree().physics_frame


func _look(world: Node, id: String) -> void:
	var spot := world.region.entities.get_node_or_null("Blaze_" + id) as BlazeSpot
	if spot:
		spot.interact(world.player)
	await get_tree().create_timer(0.6).timeout


## Where a blaze stands on the map, as looking at it would pin it.
func _lonlat_of(blaze: Dictionary) -> Array:
	var region: Region = (load("res://scenes/regions/%s.tscn" % blaze.region) as PackedScene).instantiate()
	add_child(region)
	var at := Wayfinding.lonlat_of(region, Vector2(blaze.pos[0], blaze.pos[1]))
	remove_child(region)
	region.free()
	return [at.x, at.y]
