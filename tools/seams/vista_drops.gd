extends Node
## Writes data/park/vista_drops.json: for each overlook's drop (a Sprite2D
## with assets/shaders/vista.gdshader, where the marker colour shows the far
## view), the box the marker covers in the texture's own pixels, and for
## every cliff painting at a map's top (z -8, drawn from its top-left), how
## far down anything is drawn, in all and by its left and right ends (where
## another map may lie beside it). SeamBackdrop and the vista shader read these
## instead of fetching the pictures back from the graphics card.
## Run: godot --headless --path . res://tools/seams/vista_drops.tscn

const OUT := "res://data/park/vista_drops.json"
const DEFAULT_MARKER := Color(0.137, 0.337, 0.475)


func _ready() -> void:
	var drops := {}
	var drawn := {}
	var tops := {}
	var ends := {}
	var sides := {}
	var end := int(SeamBackdrop.JOINT)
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
			var wide := mini(end, img.get_width())
			ends[path] = [Vector2i(0, 0), Vector2i(img.get_width() - wide, 0)].map(func(at: Vector2i) -> int:
				var part := img.get_region(Rect2i(at, Vector2i(wide, img.get_height()))).get_used_rect()
				return part.end.y if part.has_area() else 0)
			var mat := art.material as ShaderMaterial
			if mat == null or mat.shader == null or not mat.shader.resource_path.ends_with("vista.gdshader"):
				continue
			var marker: Variant = mat.get_shader_parameter("marker")
			var m: Color = marker if marker is Color else DEFAULT_MARKER
			var lo := Vector2i(img.get_width(), img.get_height())
			var hi := Vector2i(-1, -1)
			var deep := [0, 0]
			# where along its top, right, bottom and left the marker reaches
			# the picture's own edge
			var rim := [Vector2i(99999, 0), Vector2i(99999, 0), Vector2i(99999, 0), Vector2i(99999, 0)]
			for y in img.get_height():
				for x in img.get_width():
					var c := img.get_pixel(x, y)
					if c.a > 0.5 and Vector3(c.r - m.r, c.g - m.g, c.b - m.b).length() < 0.03:
						lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
						hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
						if x < wide:
							deep[0] = y + 1
						if x >= img.get_width() - wide:
							deep[1] = y + 1
						for k in 4:
							if [y < 8, x >= img.get_width() - 8, y >= img.get_height() - 8, x < 8][k]:
								var along := x if k % 2 == 0 else y
								rim[k] = Vector2i(mini(rim[k].x, along), maxi(rim[k].y, along + 1))
			if hi.x >= 0:
				drops[path] = [lo.x, lo.y, hi.x + 1, hi.y + 1]
				ends[path] = deep
				sides[path] = rim.map(func(part: Vector2i) -> Array: return [part.x, part.y] if part.y > part.x else [0, 0])
				print("%s: %s marker %s" % [file, path, drops[path]])
		r.free()
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify({"_note": "Written by tools/seams/vista_drops.tscn: drops = the far view's marker box per overlook drop texture [x0, y0, x1, y1] (texture px); drawn = how far down each map-top cliff painting has anything drawn (px); tops = where one clear at the top starts (px); ends = as drawn, by its left and right ends alone (the marker's, for an overlook's); sides = where the marker reaches a drop texture's top, right, bottom and left edge (from and to along each).", "drops": drops, "drawn": drawn, "ends": ends, "sides": sides, "tops": tops}, "\t", true) + "\n")
	f.close()
	get_tree().quit()
