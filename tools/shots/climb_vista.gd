extends Node
## Saves the view past the climbing wall at several heights side by side, so
## the drop-away can be judged without climbing. No palette snap (the screen's
## snap lets the sky, wall and vista tones through). Environment:
##   VISTA_ROUTES  comma-separated route ids (default the_nose,astroman,snake_dike,cathedral_peak)
##   VISTA_HOURS   comma-separated hours (default 6,12,18,22)
##   VISTA_FEET    comma-separated heights in feet (default 0,300,1500,3000)
##   VISTA_DIR     folder for the PNGs (default user://)
## Run: godot --headless --path . res://tools/shots/climb_vista.tscn
const CROP_X := 300


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	var dir := _env("VISTA_DIR", "user://")
	var feet_list := _env("VISTA_FEET", "0,300,1500,3000").split(",")
	for id in _env("VISTA_ROUTES", "the_nose,astroman,snake_dike,cathedral_peak").split(","):
		var profile: Dictionary = ClimbProfiles.get_profile(id)
		var hours := _env("VISTA_HOURS", "6,12,18,22").split(",")
		var w := 480 - CROP_X
		var sheet := Image.create_empty(w * feet_list.size(), 270 * hours.size(), false, Image.FORMAT_RGBA8)
		for hi in hours.size():
			var pal := ClimbSky.palette(float(hours[hi]))
			for fi in feet_list.size():
				var feet := float(feet_list[fi])
				var land := ClimbLandscape.build(profile, pal, hash(id), 480, true, feet)
				var im := ClimbSky.sky(pal)
				var height := sqrt(clampf(feet / 3000.0, 0.0, 1.0))
				for layer: Dictionary in land.layers:
					var li: Image = (layer.image as Image).duplicate()
					var r := ClimbLandscape.layer_rect(layer, Vector2(li.get_size()), height)
					if Vector2i(r.size) != li.get_size():
						li.resize(int(r.size.x), int(r.size.y), Image.INTERPOLATE_NEAREST)
					im.blend_rect(li, Rect2i(Vector2i.ZERO, li.get_size()), Vector2i(r.position))
				sheet.blit_rect(im, Rect2i(CROP_X, 0, w, 270), Vector2i(fi * w, hi * 270))
		sheet.resize(sheet.get_width() * 2, sheet.get_height() * 2, Image.INTERPOLATE_NEAREST)
		sheet.save_png("%s/vista_%s.png" % [dir, id])
		print("saved ", id)
	get_tree().quit()
