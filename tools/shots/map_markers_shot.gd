extends Node
## Saves screenshots of the park map's place markers (MapMarkers): the
## Valley at the opening zoom with gathered badges, the closest zoom with
## badges moved aside onto their own spots and one hovered, the legend with its filters, the map with
## only climbs shown, and the high country.
## Needs a window (not --headless). Environment:
##   SHOT_DIR    folder for the PNGs (default user://)
##   SHOT_SCALE  integer upscale (default 2)
## Run: SHOT_DIR=/tmp/shots godot --path . res://tools/shots/map_markers_shot.tscn


func _snap(dir: String, scale: int, shot_name: String) -> void:
	for i in 10:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	if scale > 1:
		image.resize(image.get_width() * scale, image.get_height() * scale, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/markers_%s.png" % [dir, shot_name])


func _visit(id: String) -> void:
	var at := MapFog.region_lonlat(id)
	MapFog.visited[id] = {"name": MapFog.region_name(id), "hub": QuestTarget.hub_of(id), "lonlat": [at.x, at.y]}
	MapFog.reveal(at, 1200.0)


func _ready() -> void:
	SaveManager.save_path = "user://map_markers_shot_save.json"
	SaveManager.delete_save()
	MapMarkers._loaded = true
	MapMarkers.shown = {}
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.minutes = 11 * 60
	GameClock.paused = true
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var scale := int(OS.get_environment("SHOT_SCALE")) if OS.get_environment("SHOT_SCALE") != "" else 2
	await world.go_to_region("curry_village", "arrival")
	MapFog.start_new_game()
	# a few weeks' wandering: most of the Valley, up to Glacier Point and Tuolumne
	for id: String in ["yosemite_village", "curry_village", "the_ahwahnee", "mirror_lake", "el_capitan_meadow", "four_mile_trailhead",
			"happy_isles", "upper_pines", "housekeeping_camp", "leidig_meadow", "bridalveil_fall", "tunnel_view", "lamon_homestead",
			"tenaya_creek", "glacier_point", "taft_point", "tuolumne_meadows", "tenaya_lake", "may_lake", "glen_aulin", "cathedral_lakes"]:
		_visit(id)
	for id: String in ["village_parking", "curry_parking", "happy_isles", "mirror_lake", "upper_pines", "four_mile", "el_cap_meadow",
			"bridalveil", "tunnel_view", "glacier_point", "sentinel_dome", "taft_point", "tuolumne_vc", "dog_lake", "cathedral_lakes",
			"glen_aulin", "may_lake_trailhead", "may_lake", "olmsted_point", "tenaya_beach"]:
		Trailheads.register(id, false)
	QuestLog.mark_event(Guidebook.ABILITY)
	QuestLog.record_climb("swan_slab")
	QuestLog.record_climb("nutcracker")
	Vistas.survey("tunnel_view")
	world.open_map()
	var map: ParkMap = world.park_map
	map._tab = ParkMap.Tab.PARK
	var valley := Vector2(-119.585, 37.742)
	map._cursor_at = ParkAtlas.geo_to_map(valley, ParkMap.PARK_MAP.get_size())
	map._set_zoom(ParkMap.ZOOM_OPEN)
	await _snap(dir, scale, "valley")
	# hover a gathered badge
	for marker: Dictionary in map._markers:
		if marker.kind == "cluster":
			map._cursor_at = ParkAtlas.geo_to_map(marker.lonlat, ParkMap.PARK_MAP.get_size())
			break
	map._hover_nearest()
	map._refresh()
	await _snap(dir, scale, "cluster")
	map._set_zoom(ParkMap.ZOOM_MAX)
	for marker: Dictionary in map._markers:
		if marker.kind == "climb" and marker.id == "the_nose":
			map._cursor_at = ParkAtlas.geo_to_map(marker.lonlat, ParkMap.PARK_MAP.get_size()) + marker.get("fan", Vector2.ZERO) / float(map._zoom)
	map._follow_cursor()
	map._hover_nearest()
	map._refresh()
	await _snap(dir, scale, "closest")
	map._cursor_at = ParkAtlas.geo_to_map(valley, ParkMap.PARK_MAP.get_size())
	map._set_zoom(ParkMap.ZOOM_OPEN)
	map._open_legend()
	map._legend.row = MapMarkers.rank_of("climb")
	map._legend.queue_redraw()
	await _snap(dir, scale, "legend")
	for entry: Dictionary in MapMarkers.KINDS:
		MapMarkers.shown[entry.kind] = entry.kind == "climb"
	map._on_filters_changed()
	map._legend.queue_redraw()
	await _snap(dir, scale, "only_climbs")
	MapMarkers.shown = {}
	map._legend.close()
	map._cursor_at = ParkAtlas.geo_to_map(Vector2(-119.42, 37.85), ParkMap.PARK_MAP.get_size())
	map._set_zoom(2)
	await _snap(dir, scale, "high_country")
	get_tree().quit()
