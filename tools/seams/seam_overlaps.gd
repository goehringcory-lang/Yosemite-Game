extends Node
## Lists every seam whose neighbour's map, laid out where the seam puts it,
## overlaps this map by more than a seam's overlap (the maps lie over each
## other: one drawn over the other's ground along a hard line), or lies off
## to one side of the edge so the shared stretch is short.
##   godot --headless --path . res://tools/seams/seam_overlaps.tscn


func _ready() -> void:
	var regions := {}
	for file in DirAccess.get_files_at("res://scenes/regions/"):
		if not file.ends_with(".tscn"):
			continue
		var r: Region = (load("res://scenes/regions/" + file) as PackedScene).instantiate()
		if r.indoors:
			r.free()
			continue
		regions[r.region_id if r.region_id != "" else file.get_basename()] = r
	var count := 0
	for id: String in regions:
		var r: Region = regions[id]
		var bounds := r.get_bounds()
		for exit in Seam.candidates(r):
			if not regions.has(exit.target_region):
				continue
			var seam := Seam.make(r, exit, regions[exit.target_region])
			if seam == null:
				continue
			count += 1
			var nb := seam.neighbor_bounds()
			var inter := bounds.intersection(nb)
			var depth := inter.size.y if seam.side.y != 0 else inter.size.x
			var along := inter.size.x if seam.side.y != 0 else inter.size.y
			var flag := ""
			if depth > Seam.OVERLAP + 8.0:
				flag += " DEEP"
			if not inter.has_area() or depth < Seam.OVERLAP - 8.0:
				flag += " GAP"
			print("SEAM %s -> %s via %s side %s overlap %.0f x %.0f%s" % [id, exit.target_region, exit.name, seam.side, depth, along, flag])
	print("seams: ", count)
	get_tree().quit()
