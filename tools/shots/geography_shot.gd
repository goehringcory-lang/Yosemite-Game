extends Node
## Park-map pictures for the geography pass: the player standing at a real
## spot in an area, with the park map open and zoomed on it (Tioga Pass at
## the entrance station, the Gaylor Lakes beside it; White Wolf; the
## Mariposa Grove), so a before/after pair shows where the map puts you.
## Needs a window (not --headless). Environment:
##   SHOT_DIR    folder for the PNGs (default user://)
##   SHOT_SCALE  integer upscale (default 2)
##   SHOT_TAG    added to the file names (e.g. before, after)
## Run: SHOT_DIR=/tmp/shots xvfb-run godot --path . res://tools/shots/geography_shot.tscn

## [region, spawn marker to stand on, file name]
const SPOTS := [
	["tioga_pass", "entrance_station", "tioga_pass"],
	["mcgee_lake", "glen_aulin", "mcgee_lake"],
	["white_wolf", "arrival", "white_wolf"],
	["mariposa_grove", "grizzly_giant", "mariposa_grove"],
]


func _snap(dir: String, scale: int, shot_name: String) -> void:
	for i in 10:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	if scale > 1:
		image.resize(image.get_width() * scale, image.get_height() * scale, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/%s.png" % [dir, shot_name])


func _ready() -> void:
	SaveManager.save_path = "user://geography_shot_save.json"
	SaveManager.delete_save()
	Park.open_world = true
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 14
	GameClock.minutes = 11 * 60
	GameClock.paused = true
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var scale := int(OS.get_environment("SHOT_SCALE")) if OS.get_environment("SHOT_SCALE") != "" else 2
	var tag := OS.get_environment("SHOT_TAG")
	MapFog.start_new_game()
	for spot: Array in SPOTS:
		var spawn: String = spot[1]
		await world.go_to_region(spot[0], spawn if world_has_spawn(spot[0], spawn) else "arrival")
		for i in 6:
			await get_tree().process_frame
		MapFog.reveal(Wayfinding.lonlat_of(world.region, world.region.to_local(world.player.global_position)), 9000.0)
		world.open_map()
		var map: ParkMap = world.park_map
		map._tab = ParkMap.Tab.PARK
		map._cursor_at = ParkAtlas.geo_to_map(Wayfinding.lonlat_of(world.region, world.region.to_local(world.player.global_position)), ParkMap.PARK_MAP.get_size())
		map._set_zoom(3)
		map._select(spot[0])
		map._refresh()
		await _snap(dir, scale, "%s%s" % [spot[2], ("_" + tag) if tag != "" else ""])
		map.close()
		for i in 6:
			await get_tree().process_frame
	get_tree().quit()


func world_has_spawn(region_id: String, spawn: String) -> bool:
	var text := FileAccess.get_file_as_string("res://scenes/regions/%s.tscn" % region_id)
	return text.contains('[node name="%s" type="Marker2D" parent="Markers"' % spawn)
