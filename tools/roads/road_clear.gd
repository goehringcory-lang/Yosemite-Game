extends Node
## Lists everything standing on a road or in a volleyball court (tests/road_clear.gd) in every outdoor
## area, with the story laid over it, and plans how to clear each, as JSON
## for tools/roads/road_clear.py:
##   godot --headless --path . res://tools/roads/road_clear.tscn -- /tmp/road_clear.json [areas...]
##   python3 tools/roads/road_clear.py /tmp/road_clear.json
## A plant or a tree on the asphalt is taken up (roads run through a cleared
## strip). Anything else (a sign, lamp, bench, table, wall, bear box, person)
## moves the least way that puts its whole footprint, and a little more, off
## the road onto open ground that isn't a path, water or cliff, and where
## nothing is drawn over it.

const Terrain = preload("res://scripts/world/terrain.gd")
const REGIONS_DIR := "res://scenes/regions/"
## Extra clearance from the road edge for a moved thing, pixels.
const MARGIN := 4
const STEP := 4
const MOST := 96
## Ground a moved thing may not stand on.
const NOT_ON := [Terrain.ROAD, Terrain.PARKING, Terrain.TRAIL, Terrain.PAVED, Terrain.BRIDGE, Terrain.CREEK]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "/tmp/road_clear.json"
	var only := args.slice(1)
	var report := []
	for file in DirAccess.get_files_at(REGIONS_DIR):
		if not file.ends_with(".tscn") or (not only.is_empty() and not only.has(file.get_basename())):
			continue
		var region: Region = (load(REGIONS_DIR + file) as PackedScene).instantiate()
		if region.indoors:
			region.free()
			continue
		add_child(region)
		RoadClear.dress(region)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var g := RoadClear.ground_of(region)
		var trees := HiddenSpots.scenery(region)
		for h: Dictionary in RoadClear.on_road(region) + RoadClear.in_courts(region):
			var entry := _plan(region, g, h, trees)
			report.append(entry)
			print("%s  %s (%s) at %s  %d%%  -> %s %s" % [entry.region, entry.path, entry.tex, h.foot, int(h.share * 100), entry.fix,
				"%+d,%+d" % [entry.get("dx", 0), entry.get("dy", 0)] if entry.fix == "move" else ""])
		region.queue_free()
		await get_tree().process_frame
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(report, "  "))
	print("on roads ", report.size())
	get_tree().quit()


## The scene a node was saved in and its path there: its owner's file, or
## the area's own scene. {} for one a story overlay moved into the area
## (tools/roads/road_clear.py looks for it in the overlays) or that the
## story makes in code.
func _source(region: Region, node: Node) -> Dictionary:
	var own := node.owner
	if own == null:
		return {}
	var src := own.scene_file_path if own != region else region.scene_file_path
	if src == "":
		return {}
	return {"src": src, "in_src": str(own.get_path_to(node))}


func _plan(region: Region, g: Dictionary, h: Dictionary, trees: Array) -> Dictionary:
	var node: Node2D = h.node
	var foot: Vector2 = h.foot
	var tex: String = h.tex
	var entry := {"region": region.region_id, "spot": str(node.name), "path": HiddenSpots.label(node, region),
		"parent": HiddenSpots.label(node.get_parent(), region),
		"class": str(node.get_script().get_global_name()) if node.get_script() else node.get_class(),
		"tex": tex, "x": foot.x, "y": foot.y, "share": snappedf(h.share, 0.01)}
	entry.merge(_source(region, node))
	# A plant or tree the builders or tools/flora/plant.py put down is taken
	# up; one a story overlay places (moved into the area, so it has no
	# owner) belongs to a scene someone laid out, and moves like a prop.
	if entry.has("src") and (tex.begins_with("plant_") or tex.begins_with("tree_") or tex.begins_with("wild_") or tex.begins_with("sapling")):
		entry["fix"] = "remove"
		return entry
	var half: int = h.half + MARGIN
	var tries := []
	for dy in range(-MOST, MOST + 1, STEP):
		for dx in range(-MOST, MOST + 1, STEP):
			if dx != 0 or dy != 0:
				tries.append(Vector2(dx, dy))
	tries.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length_squared() < b.length_squared())
	for d: Vector2 in tries:
		var at := foot + d
		if RoadClear.blocks(region, g, at, half) or RoadClear.blocks(region, g, at + Vector2(0, MARGIN), half):
			continue
		if not _ground_ok(region, at, h.half):
			continue
		if not _open(region, node, at):
			continue
		if node.has_method("interact") and HiddenSpots.cover_at(region, node, at, trees)["cover"] > 0.1:
			continue
		entry["fix"] = "move"
		entry["dx"] = d.x
		entry["dy"] = d.y
		return entry
	entry["fix"] = "none"
	return entry


## True if the ground under a footprint at [param at] is open country: on
## the map, and not a road, path, bridge or water.
func _ground_ok(region: Region, at: Vector2, half: int) -> bool:
	var ground := region.get_ground()
	for p: Vector2 in [at, at + Vector2(-half, 0), at + Vector2(half, 0), at + Vector2(0, -6)]:
		var cell := ground.local_to_map(ground.to_local(region.to_global(p)))
		if ground.get_cell_source_id(cell) == -1:
			return false
		var kind := ground.get_cell_atlas_coords(cell).y
		if kind in NOT_ON or kind in Terrain.SOLID:
			return false
	return true


## True if nothing solid stands where [param node] would stand at [param at]
## (its own collision left out), nor just in front of it.
func _open(region: Region, node: Node2D, at: Vector2) -> bool:
	var space := region.get_world_2d().direct_space_state
	var mine: Array[RID] = []
	for b: Node in [node] + node.find_children("*", "CollisionObject2D", true, false):
		if b is CollisionObject2D:
			mine.append((b as CollisionObject2D).get_rid())
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16, 10)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.collision_mask = 1
	q.exclude = mine
	var base := region.global_transform
	for p: Vector2 in [at + Vector2(0, -4), at + Vector2(0, 14)]:
		q.transform = Transform2D(0, base * p)
		if not space.intersect_shape(q, 1).is_empty():
			return false
	return true
