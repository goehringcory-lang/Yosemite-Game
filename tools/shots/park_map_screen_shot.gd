extends Node
## Saves screenshots of every state of the map screen (ParkMap), for
## before/after pictures of its look and layout: looking round the park at
## the opening zoom, the whole park, a hub picked, choosing a trip at a
## kiosk, the stamp picker, the Valley area map, choosing a shuttle stop, and
## a hub without an illustrated map.
## Needs a window (not --headless). Environment:
##   SHOT_DIR    folder for the PNGs (default user://)
##   SHOT_SCALE  integer upscale (default 2)
##   SHOT_ONLY   comma-separated shot names to save (default all)
## Run: SHOT_DIR=/tmp/shots godot --path . res://tools/shots/park_map_screen_shot.tscn

var _dir := "user://"
var _scale := 2
var _only: PackedStringArray = []


func _snap(shot_name: String) -> void:
	for i in 10:
		await get_tree().process_frame
	if not _only.is_empty() and not shot_name in _only:
		return
	var image := get_viewport().get_texture().get_image()
	if _scale > 1:
		image.resize(image.get_width() * _scale, image.get_height() * _scale, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/parkmap_%s.png" % [_dir, shot_name])


func _ready() -> void:
	SaveManager.save_path = "user://park_map_screen_shot_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.minutes = 11 * 60
	GameClock.paused = true
	if OS.get_environment("SHOT_DIR") != "":
		_dir = OS.get_environment("SHOT_DIR")
	if OS.get_environment("SHOT_SCALE") != "":
		_scale = int(OS.get_environment("SHOT_SCALE"))
	if OS.get_environment("SHOT_ONLY") != "":
		_only = OS.get_environment("SHOT_ONLY").split(",")
	MapFog.start_new_game()
	for id: String in ["el_capitan_meadow", "yosemite_village", "the_ahwahnee", "mirror_lake", "tenaya_lake", "tuolumne_meadows", "glacier_point", "curry_village"]:
		await world.go_to_region(id, "arrival")
		for i in 4:
			await get_tree().process_frame
		MapFog.walk(world.region, world.region.to_local(world.player.global_position))
	MapFog.add_stamp("fish", Vector2(-119.555, 37.733))
	MapFog.add_stamp("flower", Vector2(-119.50, 37.80))
	MapFog.add_stamp("tent", Vector2(-119.36, 37.875))
	MapFog.track({"kind": "area", "id": "tenaya_lake", "label": "Tenaya Lake", "lonlat": MapFog.region_lonlat("tenaya_lake"), "region": "tenaya_lake"})
	var map: ParkMap = world.park_map
	# looking round: it opens on the Area tab in the Valley; the Park tab at its opening zoom
	world.open_map()
	await _snap("area_valley")
	map._tab = ParkMap.Tab.PARK
	map._refresh()
	await _snap("park_open")
	map._set_zoom(1)
	await _snap("park_whole")
	map._select("tuolumne_meadows")
	map._set_zoom(2)
	await _snap("park_hub")
	map._set_zoom(ParkMap.ZOOM_MAX)
	map._cursor_at = ParkAtlas.geo_to_map(Vector2(-119.555, 37.733), ParkMap.PARK_MAP.get_size())
	map._set_zoom(ParkMap.ZOOM_MAX)
	map._picking = true
	map._pick = 2
	map._refresh()
	await _snap("park_picker")
	map._picking = false
	map.close()
	await get_tree().process_frame
	world.open_travel_map("glacier_point")
	await _snap("travel")
	map.close()
	await get_tree().process_frame
	world.open_shuttle_map("Curry Village")
	await _snap("shuttle")
	map.close()
	await world.go_to_region("tuolumne_meadows", "arrival")
	for i in 4:
		await get_tree().process_frame
	world.open_map()
	map._tab = ParkMap.Tab.AREA
	map._refresh()
	await _snap("area_tuolumne")
	get_tree().quit()
