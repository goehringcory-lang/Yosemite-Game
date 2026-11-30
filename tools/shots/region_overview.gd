extends Node
## One picture of each whole outdoor area (ground, cliffs, trees and its story
## overlay, no player or day/night tint), shrunk, for auditing the art of
## many areas at once: flat ground, empty corners, bare cliffs.
## Needs a window. Environment:
##   SHOT_DIR      folder for the PNGs (default user://)
##   SHOT_REGIONS  comma-separated region ids (default: every outdoor area)
##   SHOT_SHRINK   how many times smaller to save (default 2)
##   SHOT_ABOVE    pixels above the map to include, for cliffs (default 600)
##   SHOT_SEASON   optional season (0 spring .. 3 winter), SHOT_DAY its day
## Run: SHOT_DIR=/tmp/over xvfb-run -a godot --path . res://tools/shots/region_overview.tscn


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	var dir := _env("SHOT_DIR", "user://")
	var shrink := int(_env("SHOT_SHRINK", "2"))
	var above := float(_env("SHOT_ABOVE", "600"))
	if OS.get_environment("SHOT_SEASON") != "":
		GameClock.season = int(OS.get_environment("SHOT_SEASON"))
		GameClock.day = int(_env("SHOT_DAY", "20"))
	var ids: PackedStringArray = OS.get_environment("SHOT_REGIONS").split(",", false)
	if ids.is_empty():
		for file in DirAccess.get_files_at("res://scenes/regions"):
			if file.ends_with(".tscn"):
				ids.append(file.get_basename())
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var camera := Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	viewport.add_child(camera)
	for id in ids:
		var region: Region = load("res://scenes/regions/%s.tscn" % id).instantiate()
		if region.indoors:
			region.free()
			continue
		viewport.add_child(region)
		StoryContent.attach(region)
		var bounds := region.get_bounds()
		bounds.position.y -= above
		bounds.size.y += above
		viewport.size = Vector2i(bounds.size)
		camera.position = bounds.position
		for i in 8:
			await get_tree().process_frame
		var image := viewport.get_texture().get_image()
		image.resize(image.get_width() / shrink, image.get_height() / shrink, Image.INTERPOLATE_BILINEAR)
		image.save_png("%s/%s.png" % [dir, id])
		print("%s %s" % [id, bounds.size])
		region.queue_free()
		await get_tree().process_frame
	get_tree().quit()
