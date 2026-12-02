extends SceneTree
## Draws the LeConte Memorial Lodge (leconte_art.gd) and saves a 4x preview
## on meadow green, beside the player for scale, to docs/leconte_preview.png.
##   godot --headless --path . -s res://tools/hubs/preview_leconte_art.gd
## (then `python3 tools/art32/upgrade.py --fresh` on the leconte_* files)
const LeConteArt = preload("res://tools/hubs/leconte_art.gd")


func _init() -> void:
	LeConteArt.new().save_leconte()
	var lodge := Image.load_from_file(ProjectSettings.globalize_path(LeConteArt.OUT + "leconte_lodge.png"))
	var sheet := Image.create_empty(lodge.get_width() + 12, lodge.get_height() + 8, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("5d7a43"))
	sheet.blend_rect(lodge, Rect2i(Vector2i.ZERO, lodge.get_size()), Vector2i(6, 4))
	sheet.resize(sheet.get_width() * 4, sheet.get_height() * 4, Image.INTERPOLATE_NEAREST)
	sheet.save_png(ProjectSettings.globalize_path("res://docs/leconte_preview.png"))
	quit()
