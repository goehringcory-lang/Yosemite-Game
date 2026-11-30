extends Node
## Lists the things you can use (climb starts, doors, signs, finds, people)
## that scenery is drawn over (tests/hidden_spots.gd), and how to uncover
## each, as JSON for tools/flora/clear_spots.py:
##   godot --headless --path . res://tools/flora/clear_spots.tscn -- /tmp/hidden.json [areas...]
##   python3 tools/flora/clear_spots.py /tmp/hidden.json
## Low plants in front of a spot are taken out. A tree or rock isn't (the
## ground under it has its shadow painted in): the spot moves instead, the
## least way that leaves it clear and still standing on open ground.

const REGIONS_DIR := "res://scenes/regions/"
## A move must leave the face at most this covered.
const CLEAR := 0.1
const STEP := 8
const MOST := 96


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "/tmp/hidden.json"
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
		StoryContent.attach(region)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var trees := HiddenSpots.scenery(region)
		for h: Dictionary in HiddenSpots.hidden(region):
			var entry := _plan(region, h, trees)
			report.append(entry)
			print("%s  %s (%s) at %s  %d%%  -> %s" % [entry.region, entry.spot, entry.what, h.foot, int(h.cover * 100), entry.fix])
		region.queue_free()
		await get_tree().process_frame
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(report, "  "))
	print("hidden ", report.size())
	get_tree().quit()


static func is_low(sprite: Sprite2D) -> bool:
	var file := sprite.texture.resource_path.get_file()
	return file.begins_with("plant_") or file.begins_with("wild_") or file.begins_with("garden_") or file.contains("fern") or file.contains("flower")


func _describe(region: Region, sprite: Sprite2D) -> Dictionary:
	var item := HiddenSpots.sort_item(sprite, region)
	var src := ""
	var n: Node = item
	while n and n != region:
		if n.scene_file_path != "" and (n != item or n.get_parent() == region):
			src = n.scene_file_path
			break
		n = n.get_parent()
	if src == "":
		src = region.scene_file_path
	var p := HiddenSpots.pos_in(item, region).origin
	return {"name": str(item.name), "path": HiddenSpots.label(item, region), "parent": HiddenSpots.label(item.get_parent(), region),
		"tex": sprite.texture.resource_path, "src": src, "x": p.x, "y": p.y}


func _plan(region: Region, h: Dictionary, trees: Array) -> Dictionary:
	var spot: Node2D = h.spot
	var foot: Vector2 = h.foot
	var entry := {"region": region.region_id, "spot": str(spot.name), "path": HiddenSpots.label(spot, region),
		"parent": HiddenSpots.label(spot.get_parent(), region), "class": str(spot.get_script().get_global_name()) if spot.get_script() else spot.get_class(),
		"what": Player.prompt_for(spot), "x": foot.x, "y": foot.y, "cover": snappedf(h.cover, 0.01),
		"by": (h.by as Array).map(func(s: Sprite2D) -> Dictionary: return _describe(region, s))}
	# Low plants: take them out, if that's enough.
	var low: Array = (h.by as Array).filter(func(s: Sprite2D) -> bool: return is_low(s))
	if not low.is_empty() and HiddenSpots.cover_at(region, spot, foot, trees, low)["cover"] <= CLEAR:
		entry["fix"] = "remove"
		entry["remove"] = low.map(func(s: Sprite2D) -> Dictionary: return _describe(region, s))
		return entry
	# Otherwise the spot moves: nearest first, sideways and up before down.
	var tries := []
	for dy in range(-MOST, MOST + 1, STEP):
		for dx in range(-MOST, MOST + 1, STEP):
			if dx != 0 or dy != 0:
				tries.append(Vector2(dx, dy))
	tries.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.length_squared() * (1.5 if a.y > 0 else 1.0) < b.length_squared() * (1.5 if b.y > 0 else 1.0))
	for d: Vector2 in tries:
		var at := foot + d
		if HiddenSpots.cover_at(region, spot, at, trees, low)["cover"] > CLEAR:
			continue
		if not _open(region, spot, at):
			continue
		entry["fix"] = "move"
		entry["dx"] = d.x
		entry["dy"] = d.y
		if not low.is_empty():
			entry["remove"] = low.map(func(s: Sprite2D) -> Dictionary: return _describe(region, s))
		return entry
	entry["fix"] = "none"
	return entry


## True if a spot standing at [param at] (region pixels) is on open ground,
## and there's open ground below it to stand on and use it from.
func _open(region: Region, spot: Node2D, at: Vector2) -> bool:
	var space := region.get_world_2d().direct_space_state
	var mine: Array[RID] = []
	for b: Node in [spot] + spot.find_children("*", "CollisionObject2D", true, false):
		if b is CollisionObject2D:
			mine.append((b as CollisionObject2D).get_rid())
	var shape := RectangleShape2D.new()
	shape.size = Vector2(20, 12)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.collision_mask = 1
	q.exclude = mine
	var base := region.global_transform
	for p: Vector2 in [at + Vector2(0, -4), at + Vector2(0, 18)]:
		q.transform = Transform2D(0, base * p)
		if not space.intersect_shape(q, 1).is_empty():
			return false
	# not into the water or off the map
	var ground := region.get_ground()
	if ground:
		var cell := ground.local_to_map(ground.to_local(region.to_global(at + Vector2(0, 18))))
		if ground.get_cell_source_id(cell) == -1:
			return false
	return true
