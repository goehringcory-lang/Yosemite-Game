extends Node
## Hunts places where the walking world catches the player wrongly, in every
## outdoor area (a region alone, with its story things on, the body laid on
## the map the way the player's is):
##   WALKTHRU  a tree, rock, boulder or log is drawn standing there but you can
##             walk through the spot where it stands (nothing solid at its foot)
##   INVISIBLE a small solid piece (a few 8 px cells) that no picture covers: you
##             are stopped by nothing you can see
##   OVERHANG  a building's or tent's body reaches well past its picture
##   THIN      a rock or log whose body is under half as wide as its picture
## Environment:
##   SNAG_REGIONS  comma-separated region ids (default: every outdoor area)
##   SNAG_DUMP     a folder for a picture of each area with findings
## (A sign's post, a tree's trunk and a gate's hinge are meant to be narrow.)
## Run: godot --headless --path . res://tools/audit/snag_sweep.tscn
## Exit code is the number of findings (capped at 100).

const REGION_DIR := "res://scenes/regions/"
const CELL := 8.0
## Solid pieces up to this many cells that no picture covers are strays.
const STRAY_CELLS := 24
## Pictures that stand on the ground as solid things.
const SOLID := ["tree_", "rock_", "boulder", "log_"]
const TALL := {"tree_": 40.0, "rock_": 28.0, "boulder": 24.0, "log_": 14.0}

## Boulders painted into the ground art, solid on purpose ("area:x,y").
const PAINTED: Array[String] = ["gaylor_lakes:1264,368"]
## Trees drawn with a way through the foot: the middle is open on purpose and
## the collision is on the two legs.
const OPEN_FOOT: Array[String] = ["tree_clothespin.png"]

var body := Rect2()
var mask := 1
var findings := 0
var _marks: Array[Rect2] = []
var counts := {"WALKTHRU": 0, "INVISIBLE": 0, "OVERHANG": 0, "THIN": 0}
var _checked := 0
## Body fixes for tools/audit/snag_fix.py (SNAG_FIX=file): scene, node path,
## collision node, new local x and size.
var _fixes: Array[Dictionary] = []


func find(kind: String, what: String) -> void:
	print("%-9s %s" % [kind, what])
	counts[kind] += 1
	findings += 1


func _ready() -> void:
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	var collision := player.get_node("Collision") as CollisionShape2D
	var size: Vector2 = (collision.shape as RectangleShape2D).size
	body = Rect2(collision.position - size / 2.0, size)
	mask = player.collision_mask
	player.free()
	var ids: Array[String] = []
	for file in DirAccess.get_files_at(REGION_DIR):
		if file.ends_with(".tscn"):
			ids.append(file.get_basename())
	if OS.get_environment("SNAG_REGIONS") != "":
		ids.assign(OS.get_environment("SNAG_REGIONS").split(","))
	ids.sort()
	var areas := 0
	for id in ids:
		var region: Region = (load(REGION_DIR + id + ".tscn") as PackedScene).instantiate()
		if region.indoors:
			region.free()
			continue
		add_child(region)
		StoryContent.attach(region)
		await get_tree().physics_frame
		await get_tree().physics_frame
		areas += 1
		_marks.clear()
		_walk_through(region)
		_strays(region)
		_bodies(region)
		_dump(region)
		region.queue_free()
		await get_tree().process_frame
	if OS.get_environment("SNAG_FIX") != "":
		var f := FileAccess.open(OS.get_environment("SNAG_FIX"), FileAccess.WRITE)
		f.store_string(JSON.stringify(_fixes, "\t"))
		f.close()
	print("\n%d solid-looking pictures checked" % _checked)
	print("looked at %d areas: %s -> %d finding(s)" % [areas, counts, findings])
	get_tree().quit(mini(findings, 100))


func _hit(space: PhysicsDirectSpaceState2D, center: Vector2, size: Vector2) -> Array[Dictionary]:
	var shape := RectangleShape2D.new()
	shape.size = size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = mask
	query.transform = Transform2D(0.0, center)
	var out: Array[Dictionary] = []
	out.assign(space.intersect_shape(query, 8))
	return out


## Is the body, standing at [param foot], held by anything (not a person)?
func _held(space: PhysicsDirectSpaceState2D, foot: Vector2) -> bool:
	for hit in _hit(space, foot + body.get_center(), body.size):
		if not hit.collider is NPC:
			return true
	return false


func _walk_through(region: Region) -> void:
	var space := region.get_world_2d().direct_space_state
	for entry: Array in PropFeet.sorted_sprites(region):
		var s: Sprite2D = entry[0]
		var rect: Rect2 = entry[1]
		var file := s.texture.resource_path.get_file()
		var need := 0.0
		for word: String in TALL:
			if file.begins_with(word):
				need = TALL[word]
		if need == 0.0 or file in OPEN_FOOT or rect.size.y < need or rect.size.x < 12.0:
			continue
		_checked += 1
		# the foot: where the picture meets the ground, mid width
		var foot := Vector2(rect.get_center().x, rect.end.y - 2.0)
		# anywhere a body can stand with its feet inside the trunk's width?
		var free := 0
		var tried := 0
		var half := minf(rect.size.x * 0.25, 10.0)
		for dx in [-half, 0.0, half]:
			tried += 1
			if not _held(space, Vector2(foot.x + dx, foot.y)):
				free += 1
		if free == tried:
			find("WALKTHRU", "%s: %s (%s %dx%d) at %s: nothing solid at its foot" % [region.region_id,
					region.get_path_to(s), file, rect.size.x, rect.size.y, foot.round()])


## Solid cells in small separate pieces that no picture covers.
func _strays(region: Region) -> void:
	var space := region.get_world_2d().direct_space_state
	var bounds := region.get_bounds()
	var cols := int(bounds.size.x / CELL)
	var rows := int(bounds.size.y / CELL)
	var solid := {}
	var shape := RectangleShape2D.new()
	shape.size = Vector2.ONE * (CELL - 2.0)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = mask
	for cy in rows:
		for cx in cols:
			query.transform = Transform2D(0.0, bounds.position + (Vector2(cx, cy) + Vector2.ONE * 0.5) * CELL)
			var hits := space.intersect_shape(query, 4)
			for hit in hits:
				if not hit.collider is NPC:
					solid[Vector2i(cx, cy)] = hit.collider
					break
	# pieces (4-neighbour)
	var seen := {}
	var covers := _picture_rects(region)
	for cell: Vector2i in solid:
		if seen.has(cell):
			continue
		var piece: Array[Vector2i] = []
		var stack: Array[Vector2i] = [cell]
		seen[cell] = true
		while not stack.is_empty() and piece.size() <= STRAY_CELLS:
			var c: Vector2i = stack.pop_back()
			piece.append(c)
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + d
				if solid.has(n) and not seen.has(n):
					seen[n] = true
					stack.append(n)
		if piece.size() > STRAY_CELLS or not stack.is_empty():
			# big (cliff, lake, building): mark the rest seen
			while not stack.is_empty():
				stack.pop_back()
			continue
		var box := Rect2(Vector2(piece[0]), Vector2.ZERO)
		for c in piece:
			box = box.merge(Rect2(Vector2(c), Vector2.ONE))
		var world_box := Rect2(bounds.position + box.position * CELL, box.size * CELL)
		var collider: Object = solid[piece[0]]
		if collider is BackcountryCamp or (collider is Node and "sprite_sheet" in collider) or (collider is Node and not (collider as Node).find_children("*", "AnimatedSprite2D", true, false).is_empty()):
			continue
		# a boulder painted into the ground that the body is a box round
		if "%s:%d,%d" % [region.region_id, world_box.get_center().x, world_box.get_center().y] in PAINTED:
			continue
		# a nub on the edge of something big is its rim (the shore, a cliff foot);
		# only a lone piece in open ground is a pillar to bump into
		var near := false
		for c in piece:
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					var n: Vector2i = c + Vector2i(dx, dy)
					if solid.has(n) and not n in piece:
						near = true
		if near:
			continue
		var covered := false
		for r: Rect2 in covers:
			if r.grow(6.0).intersects(world_box):
				covered = true
				break
		if not covered and _looks_open(region, world_box):
			_marks.append(world_box)
			find("INVISIBLE", "%s: %d cell(s) at %s (%s)" % [region.region_id, piece.size(),
					world_box.get_center().round(), region.get_path_to(collider as Node) if collider is Node and region.is_ancestor_of(collider as Node) else str(collider)])


## Opaque boxes of everything drawn in the area apart from the ground art.
func _picture_rects(region: Region) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for node in region.find_children("*", "Sprite2D", true, false):
		var s := node as Sprite2D
		if s.texture == null or s.name == "GroundArt" or not s.visible:
			continue
		var to_region := HiddenSpots.pos_in(s, region)
		if not to_region.origin.is_finite():
			continue
		out.append(to_region * PropFeet.drawn_rect(s))
	# tile pictures (trees and shrubs laid as tiles)
	for node in region.find_children("*", "TileMapLayer", true, false):
		var layer := node as TileMapLayer
		if layer.name == "Blocker" or layer.name == "Ground" or not layer.visible or layer.tile_set == null:
			continue
		var size := Vector2(layer.tile_set.tile_size)
		for cell in layer.get_used_cells():
			out.append(Rect2(layer.to_global(layer.map_to_local(cell)) - size / 2.0, size).grow(size.x))
	return out


## A picture of the ground with the findings boxed in red (SNAG_DUMP).
func _dump(region: Region) -> void:
	var dir := OS.get_environment("SNAG_DUMP")
	if dir == "" or _marks.is_empty():
		return
	var art := region.get_node_or_null("GroundArt") as Sprite2D
	if art == null or art.texture == null:
		return
	var img := art.texture.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGB8)
	for m in _marks:
		var r := Rect2i(Vector2i(m.position - art.global_position), Vector2i(m.size))
		var edge := 2
		img.fill_rect(Rect2i(r.position - Vector2i(edge, edge), Vector2i(r.size.x + 2 * edge, edge)), Color.RED)
		img.fill_rect(Rect2i(r.position + Vector2i(-edge, r.size.y), Vector2i(r.size.x + 2 * edge, edge)), Color.RED)
		img.fill_rect(Rect2i(r.position - Vector2i(edge, 0), Vector2i(edge, r.size.y)), Color.RED)
		img.fill_rect(Rect2i(r.position + Vector2i(r.size.x, 0), Vector2i(edge, r.size.y)), Color.RED)
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png("%s/%s.png" % [dir, region.region_id])


var _art_cache := {}


## Whether the ground picture under [param box] shows walkable-looking
## ground (not water, not rock face): it is mostly neither teal/blue nor
## grey stone, and the pieces beside it are not either.
func _looks_open(region: Region, box: Rect2) -> bool:
	var art := region.get_node_or_null("GroundArt") as Sprite2D
	if art == null or art.texture == null:
		return true
	if not _art_cache.has(region.region_id):
		var img := art.texture.get_image()
		if img.is_compressed():
			img.decompress()
		_art_cache[region.region_id] = img
	var img: Image = _art_cache[region.region_id]
	var land := 0
	var total := 0
	var r := Rect2i(Vector2i(box.position - art.global_position), Vector2i(box.size)).grow(3)
	for y in range(r.position.y, r.end.y, 2):
		for x in range(r.position.x, r.end.x, 2):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var c := img.get_pixel(x, y)
			total += 1
			var water := c.b > c.r + 0.08 and c.g > c.r
			var stone := absf(c.r - c.g) < 0.05 and absf(c.g - c.b) < 0.07
			if not water and not stone:
				land += 1
	return total > 0 and land * 2 > total


## A solid piece with one picture: its body against what's drawn. A body
## reaching well past the picture is a wall of nothing; a body much narrower
## than a wide picture lets you walk into its painted base.
func _bodies(region: Region) -> void:
	for node in region.find_children("*", "StaticBody2D", true, false):
		var b := node as StaticBody2D
		if not (b.collision_layer & mask) or not region.is_ancestor_of(b):
			continue
		var pics: Array[Rect2] = []
		for s in b.find_children("*", "Sprite2D", true, false):
			var sp := s as Sprite2D
			if sp.texture != null and sp.visible:
				pics.append(HiddenSpots.pos_in(sp, region) * PropFeet.drawn_rect(sp))
		if pics.is_empty():
			continue
		var drawn := pics[0]
		for r in pics:
			drawn = drawn.merge(r)
		var hull := Rect2()
		var first := true
		for c in b.find_children("*", "CollisionShape2D", false, false):
			var cs := c as CollisionShape2D
			if cs.disabled or cs.shape == null:
				continue
			var r := HiddenSpots.pos_in(cs, region) * cs.shape.get_rect()
			hull = r if first else hull.merge(r)
			first = false
		if first or drawn.size.x < 8.0:
			continue
		var over := maxf(maxf(drawn.position.x - hull.position.x, hull.end.x - drawn.end.x), hull.end.y - drawn.end.y)
		var rock_like := _rock_like(b)
		if over > 12.0:
			_fit(region, b, drawn, 4.0, false)
			find("OVERHANG", "%s: %s body sticks out %d px past its picture (body %s, picture %s)" % [
					region.region_id, region.get_path_to(b), over, Rect2i(hull), Rect2i(drawn)])
		elif rock_like and drawn.size.x >= 64.0 and hull.size.x < drawn.size.x * 0.5:
			_fit(region, b, drawn, 0.0, true)
			find("THIN", "%s: %s body is %d px wide under a %d px wide picture" % [
					region.region_id, region.get_path_to(b), hull.size.x, drawn.size.x])


func _rock_like(b: Node) -> bool:
	for s in b.find_children("*", "Sprite2D", true, false):
		var t := (s as Sprite2D).texture
		if t and (t.resource_path.get_file().begins_with("rock_") or t.resource_path.get_file().begins_with("log_") or t.resource_path.get_file().begins_with("boulder")):
			return true
	return false


## Records how to bring each collision of [param b] in line with the picture:
## clamped to it (plus [param margin]) or, with [param widen], widened to 80%
## of its width about its middle.
func _fit(region: Region, b: StaticBody2D, drawn: Rect2, margin: float, widen: bool) -> void:
	if b.scale != Vector2.ONE or b.rotation != 0.0 or b.owner == null or b.owner.scene_file_path == "":
		return
	for c in b.find_children("*", "CollisionShape2D", false, false):
		var cs := c as CollisionShape2D
		if cs.disabled or not cs.shape is RectangleShape2D or cs.rotation != 0.0 or cs.scale != Vector2.ONE:
			continue
		var size: Vector2 = (cs.shape as RectangleShape2D).size
		var r := Rect2(HiddenSpots.pos_in(cs, region).origin - size / 2.0, size)
		var x0 := r.position.x
		var x1 := r.end.x
		var y1 := r.end.y
		if widen:
			var w := drawn.size.x * 0.8
			x0 = drawn.get_center().x - w / 2.0
			x1 = x0 + w
		else:
			x0 = maxf(x0, drawn.position.x - margin)
			x1 = minf(x1, drawn.end.x + margin)
			y1 = minf(y1, drawn.end.y + margin)
		if x1 - x0 < 4.0 or y1 - r.position.y < 4.0:
			continue
		var new_size := Vector2(x1 - x0, y1 - r.position.y)
		var centre := Vector2((x0 + x1) / 2.0, (r.position.y + y1) / 2.0)
		var local := centre - HiddenSpots.pos_in(cs.get_parent(), region).origin
		_fixes.append({"scene": b.owner.scene_file_path, "body": str(b.owner.get_path_to(b)),
				"shape": String(cs.name), "x": snappedf(local.x, 0.01), "y": snappedf(local.y, 0.01),
				"w": snappedf(new_size.x, 0.01), "h": snappedf(new_size.y, 0.01)})
