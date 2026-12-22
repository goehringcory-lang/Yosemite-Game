extends Node
## A picture of every new landmark where it stands, for checking them by eye.
## Needs a window. SHOT_DIR, SHOT_SEASON (0 spring .. 3 winter), SHOT_REGIONS.
##   SHOT_DIR=/tmp/s xvfb-run -a godot --path . res://tools/art32/scenery/shot.tscn


func _ready() -> void:
	var dir := OS.get_environment("SHOT_DIR")
	if OS.get_environment("SHOT_SEASON") != "":
		GameClock.season = int(OS.get_environment("SHOT_SEASON"))
		GameClock.day = 20
	var ids := OS.get_environment("SHOT_REGIONS").split(",", false)
	if ids.is_empty():
		for f in DirAccess.get_files_at("res://scenes/regions/dressing/scenery"):
			if f.ends_with(".tscn"):
				ids.append(f.get_basename())
	var viewport := SubViewport.new()
	viewport.size = Vector2i(360, 240)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var camera := Camera2D.new()
	viewport.add_child(camera)
	for id in ids:
		var region: Region = load("res://scenes/regions/%s.tscn" % id).instantiate()
		viewport.add_child(region)
		StoryContent.attach(region)
		var i := 0
		for body in region.entities.get_node("Scenery").get_children():
			var sprite: Sprite2D = body.get_node("Sprite")
			camera.position = body.position + Vector2(0, sprite.offset.y)
			for k in 8:
				await get_tree().process_frame
			viewport.get_texture().get_image().save_png("%s/%s__%d_%s.png" % [dir, id, i, sprite.texture.resource_path.get_file().get_basename()])
			i += 1
		viewport.remove_child(region)
		region.free()
	get_tree().quit()
