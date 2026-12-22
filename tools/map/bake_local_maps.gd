extends Node
## Bakes the local map of every outdoor area: the game itself on a clear
## summer noon, the whole area seen from above in one picture, so the map's
## "Here" tab shows the real layout of the place you're standing in (paths,
## buildings, water, woods) with its exits, trailheads and people marked on
## top by LocalMap.
## Writes assets/map/local/<region id>.webp (at most twice LocalMap.BOX, the
## area's own shape) and assets/map/local/local.json: the part of the area
## each picture shows, in the area's own pixels ({id: [x, y, w, h]}), so the
## map can put markers on it. Rerun for an area after it changes; the map
## falls back to the park map for an area with no picture.
## Needs a window (not --headless):
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . res://tools/map/bake_local_maps.tscn
## LOCAL_ONLY=merced_lake,clouds_rest bakes just those.

const OUT := "res://assets/map/local"


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	SaveManager.save_path = "user://bake_local_maps_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	Trailheads.enabled = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	Engine.time_scale = 1.0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var only: PackedStringArray = _env("LOCAL_ONLY", "").split(",", false)
	var index_path := OUT + "/local.json"
	var index: Dictionary = {}
	if FileAccess.file_exists(index_path):
		index = JSON.parse_string(FileAccess.get_file_as_string(index_path))
	var ids: Array = LocalMap.outdoor_areas()
	for id: String in ids:
		if not only.is_empty() and not id in only:
			continue
		var shown := await _bake(world, id)
		if shown.size != Vector2.ZERO:
			index[id] = [shown.position.x, shown.position.y, shown.size.x, shown.size.y]
			# written as it goes, so a long bake stopped partway keeps what it did
			_write_index(index_path, index)
	SaveManager.delete_save()
	get_tree().quit()


func _write_index(path: String, index: Dictionary) -> void:
	var file := FileAccess.open(ProjectSettings.globalize_path(path), FileAccess.WRITE)
	var keys := index.keys()
	keys.sort()
	var sorted := {}
	for key: String in keys:
		sorted[key] = index[key]
	file.store_string(JSON.stringify(sorted, "\t") + "\n")
	file.close()


## Bakes one area; returns the part of it the picture shows (empty if none).
func _bake(world: Node, id: String) -> Rect2:
	# late summer: the high country's snow has gone by then
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 24
	GameClock.minutes = 12 * 60
	GameClock.paused = true
	await world.go_to_region(id, "arrival")
	var region: Region = world.region
	if region == null or region.region_id != id:
		push_error("could not go to %s" % id)
		return Rect2()
	world.hud.visible = false
	# the autosave's "Saved" mark is on its own layer
	for mark: CanvasLayer in get_tree().get_nodes_in_group("auto_save"):
		mark.visible = false
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 24
	GameClock.minutes = 12 * 60
	Weather.park_today()
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.0}
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
	var bounds := region.get_bounds()
	var size := get_viewport().get_visible_rect().size
	var zoom := minf(size.x / bounds.size.x, size.y / bounds.size.y) * 0.98
	# a camera of our own: the player's is steered every frame (SmoothMotion,
	# the view's limits and lead)
	var camera := Camera2D.new()
	world.add_child(camera)
	camera.zoom = Vector2(zoom, zoom)
	camera.position_smoothing_enabled = false
	camera.make_current()
	world.player.visible = false
	for i in 70:
		camera.global_position = region.to_global(bounds.get_center())
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	var to_canvas := region.get_global_transform_with_canvas()
	var scale := Vector2(image.get_size()) / size
	var top_left := to_canvas * bounds.position * scale
	var bottom_right := to_canvas * bounds.end * scale
	var crop := Rect2i(Vector2i(top_left.round()), Vector2i((bottom_right - top_left).round()))
	crop = crop.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	image = image.get_region(crop)
	var fit := minf(LocalMap.BOX.x * 2.0 / image.get_width(), LocalMap.BOX.y * 2.0 / image.get_height())
	var out := Vector2i((Vector2(image.get_size()) * fit).round())
	image.resize(out.x, out.y, Image.INTERPOLATE_LANCZOS)
	# lossy WebP: a dozen-odd times smaller than PNG for a picture like this
	var path := "%s/%s.webp" % [OUT, id]
	image.save_webp(ProjectSettings.globalize_path(path), true, 0.88)
	world.player.visible = true
	camera.queue_free()
	world._camera().make_current()
	print("%s -> %s %s (bounds %s)" % [id, path, out, bounds])
	return bounds

