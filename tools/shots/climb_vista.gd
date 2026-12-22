extends Node
## Saves the view past the climbing wall at several heights side by side, so
## the drop-away can be judged without climbing. Environment:
##   VISTA_ROUTES  comma-separated route ids (default the_nose,astroman,snake_dike,cathedral_peak)
##   VISTA_HOURS   comma-separated hours (default 6,12,18,22)
##   VISTA_DIR     folder for the PNGs (default user://)
## Run: godot --headless --path . res://tools/shots/climb_vista.tscn
const CROP_X := 600
const HEIGHTS := [0.0, 0.4, 1.0]


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	var dir := _env("VISTA_DIR", "user://")
	for id in _env("VISTA_ROUTES", "the_nose,astroman,snake_dike,cathedral_peak").split(","):
		var profile: Dictionary = ClimbProfiles.get_profile(id)
		var hours := _env("VISTA_HOURS", "6,12,18,22").split(",")
		var size := ClimbVista.SCREEN
		var w := size.x - CROP_X
		var sheet := Image.create_empty(w * HEIGHTS.size(), size.y * hours.size(), false, Image.FORMAT_RGBA8)
		for hi in hours.size():
			var pal := ClimbVista.palette(ClimbSky.palette(float(hours[hi])), GameClock.season)
			var before := Time.get_ticks_msec()
			var layers: Array = ClimbVista.build(profile, pal, hash(id)).layers
			layers.append(ClimbVista.near_trees(profile.get("ground", ""), pal, hash(id)))
			var sky := ClimbVista.sky(pal, hash(id))
			print("%s %s:00 %d ms" % [id, hours[hi], Time.get_ticks_msec() - before])
			for fi in HEIGHTS.size():
				var im := sky.duplicate() as Image
				for layer: Dictionary in layers:
					var li: Image = layer.image
					im.blend_rect(li, Rect2i(Vector2i.ZERO, li.get_size()), Vector2i(0, int(ClimbVista.layer_y(layer, HEIGHTS[fi]) * 2.0)))
				sheet.blit_rect(im, Rect2i(CROP_X, 0, w, size.y), Vector2i(fi * w, hi * size.y))
		sheet.save_png("%s/vista_%s.png" % [dir, id])
	get_tree().quit()
