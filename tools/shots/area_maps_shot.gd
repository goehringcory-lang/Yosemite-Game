extends Node
## Screenshots of the local maps and travel screens: the Valley area map,
## the shuttle picker, the drive (travel) map, the local map of areas away
## from the Valley, and the trailhead trip planner.
## Needs a window (not --headless). Environment:
##   SHOT_DIR    folder for the PNGs (default user://)
##   SHOT_TAG    name prefix (default "area")
##   SHOT_ONLY   comma list of shot names to take
## Run: xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . res://tools/shots/area_maps_shot.tscn

var _dir := "user://"
var _tag := "area"
var _only: PackedStringArray = []


func _snap(shot_name: String) -> void:
	for i in 12:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	image.resize(960, 540, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/%s_%s.png" % [_dir, _tag, shot_name])
	print("shot ", shot_name)


func _want(shot_name: String) -> bool:
	return _only.is_empty() or shot_name in _only


func _ready() -> void:
	SaveManager.save_path = "user://area_maps_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	_dir = OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	_tag = OS.get_environment("SHOT_TAG") if OS.get_environment("SHOT_TAG") != "" else "area"
	_only = OS.get_environment("SHOT_ONLY").split(",", false)
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 11 * 60
	GameClock.paused = true
	for id: String in Trailheads.all().map(func(p: Dictionary) -> String: return p.id):
		Trailheads.register(id, false)
	var map: ParkMap = world.park_map
	if _want("valley"):
		await world.go_to_region("yosemite_village", "arrival")
		world.open_map()
		await _snap("valley")
		if map._has_local:
			map._tab = ParkMap.Tab.LOCAL
			map._refresh()
			await _snap("valley_here")
			map._local.step(Vector2.RIGHT)
			map._local.step(Vector2.RIGHT)
			map._refresh()
			await _snap("valley_here_pick")
		map.close()
	if _want("shuttle"):
		await world.go_to_region("yosemite_village", "arrival")
		world.open_shuttle_map("Yosemite Village")
		await _snap("shuttle")
		map.close()
	if _want("drive"):
		await world.go_to_region("yosemite_village", "arrival")
		world.open_travel_map("")
		await _snap("drive")
		map.close()
	if _want("follow"):
		await world.go_to_region("merced_lake", "arrival")
		MapFog.track({"kind": "area", "id": "vogelsang", "label": "Vogelsang", "lonlat": MapFog.region_lonlat("vogelsang"), "region": "vogelsang"})
		world.open_map()
		await _snap("follow")
		map.close()
		MapFog.untrack()
	for id: String in ["tuolumne_meadows", "merced_lake", "glacier_point", "clouds_rest"]:
		if not _want(id):
			continue
		await world.go_to_region(id, "arrival")
		world.open_map()
		await _snap(id)
		if map._tab == ParkMap.Tab.PARK:
			map._tab = ParkMap.Tab.AREA
			map._refresh()
			await _snap(id + "_tab")
		map.close()
	if _want("planner"):
		await world.go_to_region("yosemite_village", "arrival")
		var start: Dictionary = Trailheads.points_in("yosemite_village")[0] if not Trailheads.points_in("yosemite_village").is_empty() else Trailheads.all()[0]
		Trailheads.plan_trip(world.player, start.id, true)
		await _snap("planner")
		if map._trip != null:
			for i in 3:
				map._trip.step(Vector2.UP)
			map._trip_focus()
			map._refresh()
			await _snap("planner_pick")
			map._set_zoom(1)
			map._trip_focus()
			await _snap("planner_far")
			map.close()
	get_tree().quit()
