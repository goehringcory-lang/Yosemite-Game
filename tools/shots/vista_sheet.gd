extends Node
## Saves every painted view's whole panorama (assets/vistas/<id>, shown by
## VistaPicture) as one wide PNG each, lit for an hour and a season: the
## quick way to look at the art. Needs a window (not --headless).
##   xvfb-run -a godot --path . res://tools/shots/vista_sheet.tscn -- /tmp/sheets [id ...]
##   SHEET_HOUR=18.6 SHEET_SEASON=2 ...   (the hour; 0 spring .. 3 winter)
##   SHEET_CLOUDS=0.8 SHEET_RAIN=1 ...    (the weather)
##   SHEET_SKY=12 ...                     (degrees of sky to show above the picture)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "user://"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var only := args.slice(1)
	var hour := _env("SHEET_HOUR", 15.5)
	var season := int(_env("SHEET_SEASON", 1.0))
	var weather := {"clouds": _env("SHEET_CLOUDS", 0.3), "rain": _env("SHEET_RAIN", 0.0), "snow": _env("SHEET_SNOW", 0.0)}
	var ids: Array = []
	for name in DirAccess.get_directories_at(VistaPicture.DIR):
		if only.is_empty() or name in only:
			ids.append(name)
	ids.sort()
	for id: String in ids:
		if not VistaPicture.has_view(id):
			continue
		var m := VistaPicture.facts(id)
		var sky := int(_env("SHEET_SKY", 0.0) * float(m.vpx))
		var size := Vector2i(int(m.size[0]), int(m.size[1]) + sky)
		var viewport := SubViewport.new()
		viewport.size = size
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(viewport)
		var pic := VistaPicture.new()
		pic.size = Vector2(size)
		viewport.add_child(pic)
		pic.show_view(id)
		pic.set_light(hour, season, weather)
		pic.set_camera(Vector2(0, sky), VistaPicture.TEXELS)
		pic.freeze(40.0)
		for i in 3:
			await get_tree().process_frame
		var path := "%s/%s.png" % [dir, id]
		viewport.get_texture().get_image().save_png(path)
		print("sheet ", path, " ", size)
		viewport.queue_free()
		await get_tree().process_frame
	get_tree().quit()


func _env(name: String, fallback: float) -> float:
	var v := OS.get_environment(name)
	return float(v) if v != "" else fallback
