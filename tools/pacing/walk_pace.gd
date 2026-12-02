extends Node
## Measures how long walking each outdoor area takes against the game clock:
## its size, the real seconds to cross it walking and running, the clock
## minutes that crossing costs (the clock's own pace plus any corridor
## Region.walk_minutes), and the real metres that stand behind it where the
## map knows its scale. Plus every timed trail door and road exit.
##   godot --headless --path . res://tools/pacing/walk_pace.tscn
## Writes user://walk_pace.json (and prints its path); read it with
## tools/pacing/walk_pace.py.

const REGION_DIR := "res://scenes/regions/"


func _ready() -> void:
	await get_tree().process_frame
	var out := {
		"seconds_per_tick": GameClock.seconds_per_tick, "minutes_per_tick": GameClock.MINUTES_PER_TICK,
		"walk_speed": Player.SPEED, "run_boost": Player.RUN_BOOST, "areas": [],
	}
	var files := Array(DirAccess.get_files_at(REGION_DIR))
	files.sort()
	for file: String in files:
		file = file.trim_suffix(".remap")
		if not file.ends_with(".tscn"):
			continue
		var scene := load(REGION_DIR + file) as PackedScene
		if scene == null:
			continue
		var r := scene.instantiate()
		if not r is Region or r.indoors:
			r.free()
			continue
		var ground: TileMapLayer = r.get_node_or_null("Map/Ground")
		if ground == null:
			ground = r.get_node_or_null("Ground")
		var size := Vector2.ZERO
		if ground and ground.tile_set:
			size = Vector2(ground.get_used_rect().size * ground.tile_set.tile_size)
		var map := r.get_node_or_null("Map")
		var mpt := 0.0
		if map and "meters_per_tile" in map and map.get("meters_per_tile") != null:
			mpt = float(map.get("meters_per_tile"))
		var ways := []
		for node in _all(r):
			var s: Script = node.get_script()
			if s == null:
				continue
			var kind := s.resource_path.get_file()
			if kind in ["region_door.gd", "region_exit.gd"] and int(node.get("minutes")) > 0:
				ways.append({"kind": kind.get_basename(), "name": node.name, "to": str(node.get("target_region")),
					"minutes": int(node.get("minutes")), "miles": float(node.get("miles")) if "miles" in node else 0.0})
		var id: String = r.region_id if r.region_id != "" else file.get_basename()
		var origin := Vector2.ZERO
		if ground:
			origin = Vector2(ground.get_used_rect().position * ground.tile_set.tile_size)
		out.areas.append({"id": id, "hub": r.hub_id, "x": origin.x, "y": origin.y,
			"w": size.x, "h": size.y, "walk_minutes": r.walk_minutes, "meters_per_tile": mpt, "ways": ways,
			"sights": _sights(r, id)})
		r.free()
	var f := FileAccess.open("user://walk_pace.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "  "))
	f.close()
	print("WROTE " + ProjectSettings.globalize_path("user://walk_pace.json"))
	get_tree().quit()


## Things to stop for in [param r], [[x, y, kind]] in its pixels: named
## places, off-trail spots, people and things to use from its story overlays,
## hidden finds, rock notes, registers and sketch spots.
func _sights(r: Region, id: String) -> Array:
	var out := []
	var nodes := _all(r)
	for dir in ["res://scenes/story/content/", "res://scenes/story/dressing/"]:
		var path: String = dir + id + ".tscn"
		if ResourceLoader.exists(path):
			var overlay := (load(path) as PackedScene).instantiate()
			r.add_child(overlay)
			nodes.append_array(_all(overlay))
	for n in nodes:
		if not n is Node2D:
			continue
		var at: Vector2 = r.to_local((n as Node2D).global_position) if n.is_inside_tree() else _pos_in(r, n)
		if n is Place and n.radius > 0.0:
			out.append([at.x, at.y, "place"])
		elif n is Marker2D and String(n.name).begins_with("wild_"):
			out.append([at.x, at.y, "wild"])
		elif n is NPC:
			out.append([at.x, at.y, "person"])
		elif n.has_method("interact") and not n.get_script().resource_path.get_file() in ["region_exit.gd", "region_door.gd", "building_door.gd", "info_sign.gd"]:
			out.append([at.x, at.y, "thing"])
	for pair in [["finds", "finds"], ["rock_notes", "notes"], ["challenges", "registers"], ["challenges", "sketches"]]:
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/park/%s.json" % pair[0]))
		for e: Dictionary in data.get(pair[1], []):
			if e.get("region", "") == id and e.get("pos") is Array:
				out.append([float(e.pos[0]), float(e.pos[1]), pair[0]])
	return out


func _pos_in(r: Region, n: Node2D) -> Vector2:
	var at := n.position
	var p := n.get_parent()
	while p and p != r:
		if p is Node2D:
			at = (p as Node2D).transform * at
		p = p.get_parent()
	return at


func _all(n: Node) -> Array:
	var out := [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out
