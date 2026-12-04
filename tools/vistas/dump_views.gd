extends Node
## Writes every viewer's and vista's view (its bearings and what there is to
## name in it) to tools/vistas/cache/views.json, for the vista painter
## (tools/vistas/bake.py), which works out where each landmark really sits.
##   godot --headless --path . res://tools/vistas/dump_views.tscn


func _ready() -> void:
	var out := {}
	for id: String in BinocularView.VIEWS:
		out[id] = _entry(BinocularView.VIEWS[id], [])
	for vista: Dictionary in Vistas.all():
		if vista.has("panorama"):
			out["vista_" + str(vista.id)] = _entry(vista.panorama, vista.get("lonlat", []))
		elif out.has(str(vista.get("view", ""))) and vista.has("lonlat"):
			out[str(vista.view)]["lonlat"] = vista.lonlat
	var f := FileAccess.open("res://tools/vistas/cache/views.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t"))
	f.close()
	print("wrote %d views" % out.size())
	get_tree().quit()


func _entry(view: Dictionary, lonlat: Array) -> Dictionary:
	var targets := []
	for t: Dictionary in view.targets:
		targets.append({"id": t.id, "name": t.get("name", ""), "bearing": t.bearing, "mi": t.get("mi", 0.0),
			"floor": t.has("floor") or t.has("floor_river"), "fall": str(t.get("k", "")).contains("fall")})
	return {"title": view.title, "from": view.from, "to": view.to, "wrap": view.get("wrap", 180.0), "lonlat": lonlat,
		"targets": targets}
