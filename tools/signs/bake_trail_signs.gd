extends SceneTree
## Paints every sign in data/park/trail_signs.json with TrailSignArt to
## assets/sprites/trail_signs/<area>__<node>.png. Then run
## tools/signs/apply_trail_signs.py to point the scenes at them.
##   godot --headless --path . --script tools/signs/bake_trail_signs.gd

const Art := preload("res://scripts/world/trail_sign_art.gd")
const DATA := "res://data/park/trail_signs.json"
const OUT := "res://assets/sprites/trail_signs/"


func _init() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var count := 0
	for sign: Dictionary in data.signs:
		var img: Image = Art.image(PackedStringArray(sign.lines), str(sign.get("header", "")))
		var file := "%s__%s.png" % [str(sign.scene).replace("/", "_"), sign.node]
		img.save_png(ProjectSettings.globalize_path(OUT + file))
		count += 1
	print("baked %d trail signs" % count)
	quit()
