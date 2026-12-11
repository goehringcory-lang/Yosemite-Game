extends Node
## Saves screenshots of setting a destination on the park map: the route
## drawn along the trails with its distance and time, a waypoint dropped on
## bare map, and the Places list. Before/after: SHOT_STRAIGHT=1 draws the old
## straight area-to-area line instead (for comparison pictures only).
## Needs a window (not --headless). Environment:
##   SHOT_DIR    folder for the PNGs (default user://)
##   SHOT_SCALE  integer upscale (default 2)
## Run: SHOT_DIR=/tmp/shots godot --path . res://tools/shots/map_route_shot.tscn


func _snap(dir: String, scale: int, shot_name: String) -> void:
	for i in 10:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	if scale > 1:
		image.resize(image.get_width() * scale, image.get_height() * scale, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/route_%s.png" % [dir, shot_name])
	print("saved route_%s" % shot_name)


func _ready() -> void:
	SaveManager.save_path = "user://map_route_shot_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.minutes = 11 * 60
	GameClock.paused = true
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var scale := int(OS.get_environment("SHOT_SCALE")) if OS.get_environment("SHOT_SCALE") != "" else 2
	MapFog.start_new_game()
	for id: String in ["el_capitan_meadow", "yosemite_village", "mirror_lake", "happy_isles", "little_yosemite_valley", "half_dome",
			"glacier_point", "tenaya_lake", "tuolumne_meadows", "cathedral_lakes", "glen_aulin", "curry_village"]:
		await world.go_to_region(id, "arrival")
		for i in 4:
			await get_tree().process_frame
		MapFog.walk(world.region, world.region.to_local(world.player.global_position))
	TravelNet.warm()
	TravelNet.settle(true)
	MapFog.add_stamp("fish", Vector2(-119.555, 37.733))
	MapFog.add_stamp("tent", Vector2(-119.36, 37.875))
	await get_tree().create_timer(0.3).timeout
	# 1: following Half Dome from Curry Village, up the Mist Trail
	MapFog.track({"kind": "area", "id": "half_dome", "label": "Half Dome", "lonlat": MapFog.region_lonlat("half_dome"), "region": "half_dome"})
	world.open_map()
	var map: ParkMap = world.park_map
	map._tab = ParkMap.Tab.PARK
	map._cursor_at = ParkAtlas.geo_to_map(Vector2(-119.555, 37.738), ParkMap.PARK_MAP.get_size())
	map._set_zoom(4)
	map._hover_nearest()
	map._refresh()
	await _snap(dir, scale, "half_dome")
	# 2: a waypoint dropped on bare map, up past Glacier Point
	map._cursor_at = ParkAtlas.geo_to_map(Vector2(-119.585, 37.718), ParkMap.PARK_MAP.get_size())
	map._hover_nearest()
	map._set_waypoint()
	map._set_zoom(3)
	map._hover_nearest()
	map._refresh()
	await _snap(dir, scale, "waypoint")
	# 3: the Places list, on Glen Aulin
	map._unhandled_input(_action("quests"))
	for i in map._places.rows.size():
		if str(map._places.rows[i].id) == "glen_aulin":
			map._places.cursor = i
			map._places._keep_in_view()
			map._places.hovered.emit(map._places.rows[i])
			break
	map._set_zoom(2)
	map._places.queue_redraw()
	await _snap(dir, scale, "places")
	map._unhandled_input(_action("interact"))
	map._set_zoom(1)
	map._hover_nearest()
	map._refresh()
	await _snap(dir, scale, "glen_aulin_whole_park")
	map.close()
	get_tree().quit()


func _action(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event
