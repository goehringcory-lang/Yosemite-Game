extends Node
## Dumps every way out of the Tioga Road / Hetch Hetchy regions as JSON:
## exits (where, size, target, spawn, drive/stop, minutes/miles, seam or
## fade), spawns, and bounds, so the links can be checked both ways.
## Run: godot --headless --path . res://tools/geo/tioga_links_dump.tscn > out.json

const REGIONS := ["big_oak_flat_junction", "crane_flat", "tuolumne_grove", "merced_grove",
	"hetch_hetchy", "white_wolf", "yosemite_creek", "ten_lakes", "tenaya_lake", "may_lake",
	"tuolumne_meadows", "tioga_pass"]


func _ready() -> void:
	await get_tree().process_frame
	var ids: Array = REGIONS.duplicate()
	if OS.get_environment("LINK_REGIONS") != "":
		ids = Array(OS.get_environment("LINK_REGIONS").split(","))
	var out := {}
	var loaded := {}
	for id: String in ids:
		loaded[id] = _load(id)
	for id: String in ids:
		var region: Region = loaded[id]
		if region == null:
			out[id] = null
			continue
		var b := region.get_bounds()
		var info := {"bounds": [b.position.x, b.position.y, b.size.x, b.size.y],
			"hub": region.hub_id, "walk_minutes": region.walk_minutes, "exits": [], "spawns": {}}
		for node in region.find_children("*", "RegionExit", true, false):
			var e := node as RegionExit
			var at := region.to_local(e.global_position)
			var shape := e.get_node_or_null("CollisionShape2D") as CollisionShape2D
			var size := Vector2.ZERO
			if shape and shape.shape is RectangleShape2D:
				size = (shape.shape as RectangleShape2D).size
			var seam := ""
			if e.target_region != "" and Seam.candidates(region).has(e):
				var nb: Region = loaded.get(e.target_region)
				if nb == null:
					nb = _load(e.target_region)
				if nb:
					var s := Seam.make(region, e, nb)
					seam = "seam" if s else "no-seam"
			info["exits"].append({"name": e.name, "path": str(region.get_path_to(e)), "at": [at.x, at.y],
				"size": [size.x, size.y], "label": e.label, "target_region": e.target_region,
				"target_spawn": e.target_spawn, "travel_to": e.travel_to, "drive_to": e.drive_to,
				"stop_region": e.stop_region, "stop_spawn": e.stop_spawn, "closure": e.closure,
				"minutes": e.minutes, "miles": e.miles, "message": e.message, "seam": seam,
				"visible": e.is_visible_in_tree()})
		info["doors"] = []
		for node in region.find_children("*", "", true, false):
			if node is RegionDoor or node is TravelPoint:
				var at := region.to_local((node as Node2D).global_position)
				var d := {"name": node.name, "kind": "door" if node is RegionDoor else "travel", "at": [at.x, at.y], "label": node.label}
				if node is RegionDoor:
					d.merge({"target_region": node.target_region, "target_spawn": node.target_spawn,
						"minutes": node.minutes, "closure": node.closure, "needs_quest": node.needs_quest,
						"needs_hub": node.needs_hub})
				info["doors"].append(d)
		for parent_path in ["Markers", "Map/Spawns", "Spawns", "Entities"]:
			var p := region.get_node_or_null(parent_path)
			if p:
				for c in p.get_children():
					if c is Marker2D and not info["spawns"].has(c.name):
						var at := region.to_local(c.global_position)
						info["spawns"][c.name] = [at.x, at.y]
		info["edge_ways"] = _edge_ways(region)
		out[id] = info
	print("@@JSON@@" + JSON.stringify(out))
	get_tree().quit()


func _load(id: String) -> Region:
	var hub := Park.get_hub(id)
	var path: String = hub.scene_path() if hub else "res://scenes/regions/%s.tscn" % id
	if not ResourceLoader.exists(path):
		return null
	var r: Region = (load(path) as PackedScene).instantiate()
	add_child(r)
	StoryContent.attach(r)
	return r


const Terrain = preload("res://scripts/world/terrain.gd")
const LINE := [Terrain.ROAD, Terrain.PARKING, Terrain.BRIDGE, Terrain.TRAIL, Terrain.PAVED]


## Runs of road/trail tiles on the outermost row or column of the map:
## [side, first tile, last tile, kind].
func _edge_ways(region: Region) -> Array:
	var ground := region.get_ground()
	if ground == null:
		return []
	var used := ground.get_used_rect()
	var runs := []
	for side in ["north", "south", "west", "east"]:
		var n := used.size.x if side in ["north", "south"] else used.size.y
		var start := -1
		var kind := -1
		for i in n + 1:
			var k := -1
			if i < n:
				var c := Vector2i(used.position.x + i, used.position.y) if side == "north" else \
					Vector2i(used.position.x + i, used.end.y - 1) if side == "south" else \
					Vector2i(used.position.x, used.position.y + i) if side == "west" else \
					Vector2i(used.end.x - 1, used.position.y + i)
				if ground.get_cell_source_id(c) >= 0:
					var kk := ground.get_cell_atlas_coords(c).y
					if kk in LINE:
						k = kk
			if k >= 0 and start < 0:
				start = i
				kind = k
			elif k < 0 and start >= 0:
				runs.append([side, start, i - 1, kind])
				start = -1
	return runs
