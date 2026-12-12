extends Node
## Writes data/park/vista_drops.json: for each overlook's drop (a Sprite2D
## with assets/shaders/vista.gdshader, where the marker colour shows the far
## view), the box the marker covers in the texture's own pixels, and for
## every cliff painting at a map's top (z -8, drawn from its top-left), how
## far down anything is drawn. SeamBackdrop and the vista shader read these
## instead of fetching the pictures back from the graphics card.
## Run: godot --headless --path . res://tools/seams/vista_drops.tscn

const OUT := "res://data/park/vista_drops.json"
const DEFAULT_MARKER := Color(0.137, 0.337, 0.475)


func _ready() -> void:
	var drops := {}
	var drawn := {}
	var tops := {}
	for file in DirAccess.get_files_at("res://scenes/regions/"):
		if not file.ends_with(".tscn"):
			continue
		var r: Node = (load("res://scenes/regions/" + file) as PackedScene).instantiate()
		for child in r.get_children():
			var art := child as Sprite2D
			if art == null or art.texture == null or art.centered or art.z_index != -8 or art.position.y > 0.5:
				continue
			var path := art.texture.resource_path
			var img := Image.load_from_file(ProjectSettings.globalize_path(path))
			if img == null:
				continue
			var used := img.get_used_rect()
			drawn[path] = used.end.y if used.has_area() else img.get_height()
			# a painting along a map's foot (a rim's drop) is clear above it
			if used.has_area() and used.position.y > 0:
				tops[path] = used.position.y
			var mat := art.material as ShaderMaterial
			if mat == null or mat.shader == null or not mat.shader.resource_path.ends_with("vista.gdshader"):
				continue
			var marker: Variant = mat.get_shader_parameter("marker")
			var m: Color = marker if marker is Color else DEFAULT_MARKER
			var lo := Vector2i(img.get_width(), img.get_height())
			var hi := Vector2i(-1, -1)
			for y in img.get_height():
				for x in img.get_width():
					var c := img.get_pixel(x, y)
					if c.a > 0.5 and Vector3(c.r - m.r, c.g - m.g, c.b - m.b).length() < 0.03:
						lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
						hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
			if hi.x >= 0:
				drops[path] = [lo.x, lo.y, hi.x + 1, hi.y + 1]
				print("%s: %s marker %s" % [file, path, drops[path]])
		r.free()
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify({"_note": "Written by tools/seams/vista_drops.tscn: drops = the far view's marker box per overlook drop texture [x0, y0, x1, y1] (texture px); drawn = how far down each map-top cliff painting has anything drawn (px); tops = where one clear at the top starts (px).", "drops": drops, "drawn": drawn, "tops": tops}, "\t", true) + "\n")
	f.close()
	get_tree().quit()
