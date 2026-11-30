extends SceneTree
## Draws Wahhoga's sprites (wahhoga_art.gd) and lays them out on packed earth
## with the Indian Village's umacha and chuckah in docs/wahhoga_preview.png.
##   godot --headless --path . -s res://tools/hubs/preview_wahhoga_art.gd
## (then `python3 tools/art32/upgrade.py --fresh` on the wahhoga_* files)
const WahhogaArt = preload("res://tools/hubs/wahhoga_art.gd")


func _init() -> void:
	WahhogaArt.new().save_wahhoga()
	var sheet := Image.create_empty(250, 64, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("a4824e"))
	var x := 6
	for sprite_name: String in WahhogaArt.WAHHOGA_FILES:
		var im := Image.load_from_file(ProjectSettings.globalize_path(WahhogaArt.OUT + sprite_name + ".png"))
		sheet.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, 58 - im.get_height()))
		x += im.get_width() + 4
	sheet.resize(sheet.get_width() * 3, sheet.get_height() * 3, Image.INTERPOLATE_NEAREST)
	sheet.save_png(ProjectSettings.globalize_path("res://docs/wahhoga_preview.png"))
	quit()
