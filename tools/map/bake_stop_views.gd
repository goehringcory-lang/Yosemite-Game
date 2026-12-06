extends Node
## Bakes the little pictures the Valley map shows of each shuttle stop: the
## game itself, on a clear summer noon, around the spot the shuttle lets you
## off, so the map can show where you're about to go.
## Writes assets/map/stops/<map point id>.png (twice ParkMap.STOP_VIEW_SIZE),
## one per ShuttleStop.STOPS entry, named by the matching point in the Valley
## map's yosemite_valley_view.json, and stops.json: where on each picture the
## shuttle lets you off (0..1 across and down; the map pins it). Rerun after
## an area around a stop changes.
## Needs a window (not --headless):
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . res://tools/map/bake_stop_views.tscn
## STOP_ONLY=camp_4,curry_village bakes just those. STOP_ZOOM sets how far
## out the camera pulls back (default 0.5, so 1920x1080 of the world).

const OUT := "res://assets/map/stops"
const VIEW := "res://assets/map/areas/yosemite_valley_view.json"


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	SaveManager.save_path = "user://bake_stop_views_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	Engine.time_scale = 1.0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var only: PackedStringArray = _env("STOP_ONLY", "").split(",", false)
	var zoom := float(_env("STOP_ZOOM", "0.5"))
	var view: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(VIEW))
	var spots_path := OUT + "/stops.json"
	var spots: Dictionary = {}
	if FileAccess.file_exists(spots_path):
		spots = JSON.parse_string(FileAccess.get_file_as_string(spots_path))
	for point: Dictionary in view.points:
		var stop_name: String = point.get("stop", "")
		if stop_name == "" or (not only.is_empty() and not point.id in only):
			continue
		var stop: Dictionary = {}
		for s: Dictionary in ShuttleStop.STOPS:
			if s.name == stop_name:
				stop = s
		if stop.is_empty():
			push_error("no shuttle stop named %s" % stop_name)
			continue
		await world.go_to_region(stop.region, stop.spawn)
		world.hud.visible = false
		GameClock.season = GameClock.Season.SUMMER
		GameClock.day = 10
		GameClock.minutes = 12 * 60
		GameClock.paused = true
		Weather.park_today()
		Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.1}
		GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
		var camera: Camera2D = world._camera()
		camera.zoom = Vector2(zoom, zoom)
		# the view would stop at the map's edges, which a pulled-back camera
		# reaches sooner; let it center on the stop
		for i in 90:
			await get_tree().process_frame
		camera.reset_smoothing()
		for i in 30:
			await get_tree().process_frame
		# where the player stands on screen is where the shuttle lets you off;
		# the map draws its own pin there, so the player is hidden
		var size := get_viewport().get_visible_rect().size
		var on_screen: Vector2 = world.player.get_global_transform_with_canvas().origin / size
		world.player.visible = false
		for i in 3:
			await get_tree().process_frame
		var image := get_viewport().get_texture().get_image()
		world.player.visible = true
		spots[point.id] = [snappedf(on_screen.x, 0.001), snappedf(on_screen.y, 0.001)]
		image.resize(ParkMap.STOP_VIEW_SIZE.x * 2, ParkMap.STOP_VIEW_SIZE.y * 2, Image.INTERPOLATE_LANCZOS)
		var path := "%s/%s.png" % [OUT, point.id]
		image.save_png(ProjectSettings.globalize_path(path))
		camera.zoom = Vector2.ONE
		print("%s -> %s (%s/%s)" % [point.id, path, stop.region, stop.spawn])
	var file := FileAccess.open(ProjectSettings.globalize_path(spots_path), FileAccess.WRITE)
	var keys := spots.keys()
	keys.sort()
	var sorted := {}
	for key: String in keys:
		sorted[key] = spots[key]
	file.store_string(JSON.stringify(sorted, "\t") + "\n")
	file.close()
	SaveManager.delete_save()
	get_tree().quit()
