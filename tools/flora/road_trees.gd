extends Node
## Lists the trees whose picture stands on a road: the tree's foot is on the
## asphalt, or it stands just below the road and its trunk and crown hide a
## tile or more of it (the view looks down from the south, so a tall tree a
## tile or two below a road paints right across it). Looks at each outdoor
## area's own trees and the ones tools/flora/plant.py added (dressing/flora).
##   godot --headless --path . res://tools/flora/road_trees.tscn -- OUT.json [region ids]
## tools/flora/road_trees.py reads OUT.json and takes those trees up.

const Terrain = preload("res://scripts/world/terrain.gd")
## A tree hides the road when its trunk column covers this many pixels of it.
const HIDES := 32


func _ready() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var out_path: String = args.pop_front()
	var found := []
	var dir := DirAccess.open("res://scenes/regions")
	for file in dir.get_files():
		if not file.ends_with(".tscn"):
			continue
		var id := file.get_basename()
		if not args.is_empty() and id not in args:
			continue
		var region: Node = load("res://scenes/regions/" + file).instantiate()
		var ground := region.get_node_or_null("Ground") as TileMapLayer
		if ground == null and region.get_node_or_null("Map"):
			ground = region.get_node("Map").get_node_or_null("Ground") as TileMapLayer
		if ground == null or not _has_road(ground):
			region.free()
			continue
		var groups := [["", region]]
		var flora_path := "res://scenes/regions/dressing/flora/%s.tscn" % id
		if ResourceLoader.exists(flora_path):
			var flora: Node = (load(flora_path) as PackedScene).instantiate()
			groups.append(["flora", flora])
		for g in groups:
			for s: Sprite2D in _trees(g[1]):
				var hit := _covers(s, g[1], ground)
				if hit.is_empty():
					continue
				var owner_node: Node = s.get_parent() if s.get_parent() != g[1] and s.get_parent() is CollisionObject2D else s
				hit["region"] = id
				hit["file"] = g[0]
				hit["node"] = String(g[1].get_path_to(owner_node))
				hit["tex"] = s.texture.resource_path.get_file()
				found.append(hit)
		for g in groups:
			g[1].free()
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(found, " "))
	f.close()
	print("found ", found.size(), " trees on roads")
	get_tree().quit()


func _has_road(ground: TileMapLayer) -> bool:
	for c in ground.get_used_cells():
		if ground.get_cell_atlas_coords(c).y == Terrain.ROAD:
			return true
	return false


func _trees(root: Node) -> Array:
	var out := []
	for n in root.find_children("*", "Sprite2D", true, false):
		var s := n as Sprite2D
		if s.texture and s.visible and s.texture.resource_path.get_file().begins_with("tree_"):
			out.append(s)
	return out


func _pos(n: Node2D, root: Node) -> Vector2:
	var t := Transform2D()
	var cur: Node = n
	while cur != root and cur != null:
		if cur is Node2D:
			t = (cur as Node2D).transform * t
		cur = cur.get_parent()
	return t.origin


func _is_road(ground: TileMapLayer, p: Vector2) -> bool:
	var c := ground.local_to_map(p)
	return ground.get_cell_source_id(c) >= 0 and ground.get_cell_atlas_coords(c).y == Terrain.ROAD


## Where the tree's picture meets the road: its foot on it, or its trunk
## column hiding HIDES pixels or more of it. Empty when it doesn't.
func _covers(s: Sprite2D, root: Node, ground: TileMapLayer) -> Dictionary:
	var at := _pos(s, root)
	var h := float(s.texture.get_height()) / s.vframes * s.scale.y
	var top := at.y + s.offset.y * s.scale.y - (h / 2.0 if s.centered else 0.0)
	var foot := top + h - 6.0
	var x := at.x + s.offset.x * s.scale.x
	if _is_road(ground, Vector2(x, foot)):
		return {"x": x, "y": foot, "why": "foot", "hidden": 0}
	var hidden := 0
	var y := top + 8.0
	while y < foot:
		if _is_road(ground, Vector2(x, y)):
			hidden += 1
		y += 1.0
	if hidden >= HIDES:
		return {"x": x, "y": foot, "why": "hides", "hidden": hidden}
	return {}
