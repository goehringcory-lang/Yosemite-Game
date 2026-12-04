extends Node
## Paints every vista's and every viewer's whole panorama (sky, skyline,
## floor and foreground, as VistaView lays them) into one wide PNG each, with
## no window: the quick way to look at the art.
##   godot --headless --path . res://tools/shots/vista_sheet.tscn -- /tmp/sheets [id ...]
##   SHEET_HOUR=18.6 SHEET_SEASON=2 ...   (the hour; 0 spring .. 3 winter)
##   SHEET_TILT=0.6 ...                   (looking down, as the viewers can)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "user://"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var only := args.slice(1)
	var hour := float(OS.get_environment("SHEET_HOUR")) if OS.get_environment("SHEET_HOUR") != "" else 15.5
	var season := int(OS.get_environment("SHEET_SEASON")) if OS.get_environment("SHEET_SEASON") != "" else 1
	var views := {}
	for id: String in BinocularView.VIEWS:
		views[id] = BinocularView.VIEWS[id]
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/park/vistas.json"))
	var list: Array = data.vistas if data is Dictionary else data
	for v: Dictionary in list:
		if v.has("panorama"):
			views[str(v.id)] = v.panorama
	for id: String in views:
		if not only.is_empty() and id not in only:
			continue
		var view: Dictionary = views[id]
		var t0 := Time.get_ticks_msec()
		var pal := VistaArt.enrich(ClimbSky.palette(hour), season)
		var scale := BinocularView.make_scale(view)
		var painted := BinocularView.paint(view, pal, hour, scale)
		var ms := Time.get_ticks_msec() - t0
		var tilt := float(OS.get_environment("SHEET_TILT")) if OS.get_environment("SHEET_TILT") != "" else float(view.get("tilt", 0.12))
		var w := ceili(scale[-1])
		var out := Image.create_empty(w, 230, false, Image.FORMAT_RGBA8)
		var top := 30
		var sky: Image = painted.sky
		out.blit_rect(sky, Rect2i(0, 0, w, sky.get_height()), Vector2i(0, roundi(BinocularView.SKY_TOP - tilt * BinocularView.SKY_TILT) - top))
		var layers: Array = painted.land.layers
		for l in layers.size():
			var im: Image = layers[l].image
			var y := roundi(-ClimbLandscape.PAD + BinocularView.LAYER_DROP[l] - tilt * BinocularView.LAYER_TILT[l])
			out.blend_rect(im, Rect2i(0, 0, w, im.get_height()), Vector2i(0, y - top))
		var rim: Image = painted.rim
		out.blend_rect(rim, Rect2i(0, 0, w, rim.get_height()), Vector2i(0, roundi(BinocularView.RIM_Y - tilt * BinocularView.RIM_TILT) - VistaArt.HEAD - top))
		out.resize(w * 2, 460, Image.INTERPOLATE_NEAREST)
		out.save_png("%s/%s.png" % [dir, id])
		print("%s: %d px wide, painted in %d ms" % [id, w, ms])
	get_tree().quit()
