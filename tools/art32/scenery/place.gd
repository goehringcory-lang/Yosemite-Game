extends Node
## Puts the pictures of data/park/scenery.json into their areas and writes
## scenes/regions/dressing/scenery/<area>.tscn, which Region lays over the
## area's scene. A spot must be on open natural ground a short way off a trail
## (so it gets seen, and blocks nothing), with nothing already standing there,
## and nothing you can use, no door, marker or walker near or behind it.
## The same data and map give the same spots.
##
##   godot --headless --path . res://tools/art32/scenery/place.tscn [-- area ids]
## Run again after moving trails or adding things to an area.

const OUT := "res://scenes/regions/dressing/scenery/"
const ART := "res://assets/sprites/scenery/"
const TILE := 32
# Ground atlas rows (tools/flora/retree.py): what nothing may stand on
const ROAD := 15
const PARKING := 16
const BRIDGE := 17
const TRAIL := 18
const NO_GO := [8, 11, 12, 13, 14, ROAD, PARKING, BRIDGE, TRAIL, 19, 20]
## The solid part at the foot, per picture: width and height.
const SOLID := {
	"rock_erratic": Vector2(72, 24), "rock_split_erratic": Vector2(100, 22), "rock_balanced": Vector2(36, 14),
	"rock_benchmark": Vector2(46, 14), "rock_spring": Vector2(70, 26), "rock_old_camp": Vector2(70, 24),
	"tree_snag_lightning": Vector2(22, 10), "tree_snag_ghosts": Vector2(92, 12), "tree_snag_burnt": Vector2(84, 14),
	"tree_snag_blaze": Vector2(26, 10), "log_fallen_fir": Vector2(180, 20), "log_fallen_sequoia": Vector2(172, 36),
	"log_fallen_rootwad": Vector2(168, 30), "log_fallen_charred": Vector2(118, 16), "log_jackstraw": Vector2(146, 34),
}
## Flat things, drawn under whoever walks past.
const FLAT := ["rock_spring"]

var _images: Dictionary = {}


func _ready() -> void:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/park/scenery.json"))
	var only := Array(OS.get_cmdline_user_args())
	DirAccess.make_dir_recursive_absolute(OUT)
	var short := 0
	for id: String in plan:
		if only.is_empty() or id in only:
			short += await _area(id, plan[id])
	print("scenery: %d not placed" % short)
	get_tree().quit()


func _area(id: String, wanted: Array) -> int:
	var path := OUT + id + ".tscn"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var region: Region = (load("res://scenes/regions/%s.tscn" % id) as PackedScene).instantiate()
	add_child(region)
	StoryContent.attach(region)
	for i in 4:
		await get_tree().physics_frame
	var ground := region.get_ground()
	var size := ground.get_used_rect().end
	var kinds := {}
	var trails: Array[Vector2i] = []
	for cell in ground.get_used_cells():
		kinds[cell] = ground.get_cell_atlas_coords(cell).y
		if kinds[cell] == TRAIL:
			trails.append(cell)
	var standing: Array[Rect2] = []
	var trees: Array[Rect2] = []
	var painted: Array[Sprite2D] = []
	var plants: Array[Rect2] = []
	var keep: Array[Rect2] = []
	_survey(region, standing, trees, painted, plants, keep)
	# the High Sierra Camp crews' fires are lit at spots the code holds
	for camp: String in CampLife.PLACES:
		if HighSierraCamps.region_of(camp) == id:
			var fire: Vector2 = CampLife.PLACES[camp].crew_fire
			keep.append(Rect2(region.to_global(fire) - Vector2(120, 100), Vector2(240, 200)))
	for p in _points(id):
		keep.append(Rect2(p - Vector2(56, 48), Vector2(112, 112)))
	var paint := RoadClear.ground_of(region)
	var placed: Array = []
	var missed := 0
	var space := region.get_world_2d().direct_space_state
	for i in wanted.size():
		var item: String = wanted[i]
		var tex: Texture2D = load(ART + item + ".png")
		var w := float(tex.get_width())
		var h := float(tex.get_height())
		var solid: Vector2 = SOLID[item]
		var best := Vector2.INF
		var best_score := -INF
		var y := 192
		while y < size.y * TILE - 160:
			var x := 192
			while x < size.x * TILE - 192:
				var foot := Vector2(x, y)
				x += 24
				var near := 99.0
				for t in trails:
					near = minf(near, (Vector2(t * TILE) + Vector2(16, 16)).distance_to(foot))
					if near < 90.0:
						break
				if near < 90.0:
					continue
				var picture := Rect2(foot.x - w / 2.0, foot.y - h + 4.0, w, h)
				if not _natural(kinds, Rect2(foot.x - w / 2.0 - 24, foot.y - solid.y - 24, w + 48, solid.y + 48)):
					continue
				if not _natural(kinds, picture):
					continue
				# the painted road runs a few pixels past its tiles
				if _on_way(kinds, picture.grow(20)):
					continue
				if not paint.is_empty() and [-40, -20, 0, 20, 40].any(
						func(dx: int) -> bool: return RoadClear.share(paint, foot + Vector2(dx, 0), 12) > 0.0):
					continue
				if standing.any(func(r: Rect2) -> bool: return r.intersects(picture.grow(4))):
					continue
				# a flat thing would be lost among flowers
				if item in FLAT and plants.any(func(r: Rect2) -> bool: return r.intersects(picture)):
					continue
				if trees.any(func(r: Rect2) -> bool: return _clashes(r, picture, foot, solid)):
					continue
				if painted.any(func(b: Sprite2D) -> bool: return _covered(b, picture)):
					continue
				if keep.any(func(r: Rect2) -> bool: return r.intersects(picture.grow(24))):
					continue
				# the same kind of thing far from its twin, anything else apart
				var apart := 2000.0
				var ok := true
				for o: Array in placed:
					var d: float = (o[1] as Vector2).distance_to(foot)
					if d < 300.0:
						ok = false
						break
					apart = minf(apart, d * (0.5 if o[0] == item else 1.0))
				if not ok:
					continue
				var shape := RectangleShape2D.new()
				shape.size = solid + Vector2(64, 64)
				var query := PhysicsShapeQueryParameters2D.new()
				query.shape = shape
				query.transform = Transform2D(0.0, foot - Vector2(0, solid.y / 2.0))
				query.collide_with_areas = true
				query.collision_mask = 0xFFFFFFFF
				if not space.intersect_shape(query, 1).is_empty():
					continue
				# close to a trail is best, then far from the other new things
				var score := -absf((near if near < 99.0 else 500.0) - 170.0) + minf(apart, 900.0) * 0.6 \
						+ float(hash("%s %d %d %d" % [id, i, int(foot.x), int(foot.y)]) % 160)
				if score > best_score:
					best_score = score
					best = foot
			y += 24
		if best == Vector2.INF:
			print("  %s: no room for %s" % [id, item])
			missed += 1
			continue
		placed.append([item, best])
		standing.append(Rect2(best.x - w / 2.0, best.y - h + 4.0, w, h))
	remove_child(region)
	region.free()
	if not placed.is_empty():
		_write(path, placed)
	print("%s: %s" % [id, ", ".join(placed.map(func(o: Array) -> String: return "%s@%d,%d" % [o[0], o[1].x, o[1].y]))])
	return missed


## Whether the tree at [param r] is in the way. In the woods only its trunk
## is: a tree behind shows round the new thing, which may also lie under the
## edge of a crown in front.
func _clashes(r: Rect2, picture: Rect2, foot: Vector2, solid: Vector2) -> bool:
	var trunk := Rect2(r.get_center().x - 14, r.end.y - 24, 28, 24)
	if trunk.intersects(Rect2(foot.x - solid.x / 2.0, foot.y - solid.y, solid.x, solid.y).grow(8)):
		return true
	if r.end.y <= foot.y:
		return false
	var shared := r.grow_individual(-r.size.x * 0.2, -4, -r.size.x * 0.2, -12).intersection(picture)
	return shared.get_area() > picture.get_area() * 0.15


## Whether a big painting (a peak, a cliff, a dome) is painted anywhere under
## [param picture].
func _covered(sprite: Sprite2D, picture: Rect2) -> bool:
	var to_local := sprite.get_global_transform().affine_inverse()
	var rect := sprite.get_rect()
	if not (sprite.get_global_transform() * rect).intersects(picture):
		return false
	if not _images.has(sprite.texture):
		var image := sprite.texture.get_image()
		if image.is_compressed():
			image.decompress()
		_images[sprite.texture] = image
	var img: Image = _images[sprite.texture]
	for j in 5:
		for i in 7:
			var p := to_local * (picture.position + picture.size * Vector2(i / 6.0, j / 4.0))
			if not rect.has_point(p):
				continue
			var uv := Vector2i((p - rect.position) / rect.size * Vector2(img.get_size()))
			if img.get_pixelv(uv.clamp(Vector2i.ZERO, img.get_size() - Vector2i.ONE)).a > 0.5:
				return true
	return false


func _natural(kinds: Dictionary, rect: Rect2) -> bool:
	for cy in range(int(rect.position.y / TILE), int(rect.end.y / TILE) + 1):
		for cx in range(int(rect.position.x / TILE), int(rect.end.x / TILE) + 1):
			var k: int = kinds.get(Vector2i(cx, cy), -1)
			if k < 0 or k in NO_GO:
				return false
	return true


func _on_way(kinds: Dictionary, rect: Rect2) -> bool:
	for cy in range(int(rect.position.y / TILE), int(rect.end.y / TILE) + 1):
		for cx in range(int(rect.position.x / TILE), int(rect.end.x / TILE) + 1):
			if kinds.get(Vector2i(cx, cy), -1) in [ROAD, PARKING, BRIDGE]:
				return true
	return false


## The pictures already standing (their rects), and the places to keep clear:
## everything you can use, doors, markers and whoever is there.
func _survey(node: Node, standing: Array[Rect2], trees: Array[Rect2], painted: Array[Sprite2D], plants: Array[Rect2],
		keep: Array[Rect2]) -> void:
	if node is Sprite2D and (node as Sprite2D).visible and (node as Sprite2D).texture != null:
		var s := node as Sprite2D
		var r := s.get_global_transform() * s.get_rect()
		var file := s.texture.resource_path.get_file()
		# not the ground or the tufts lying flat on it, and low plants may grow
		# up round the new thing
		var low := (file.begins_with("plant_") or file.begins_with("wild_")) and r.size.y < 64.0
		if low:
			plants.append(r)
		elif s.name != "GroundArt" and s.z_index >= 0 and r.get_area() > 700.0:
			if r.get_area() > 40000.0:
				painted.append(s)
			elif file.begins_with("tree_") and r.size.y >= 90.0:
				trees.append(r)
			else:
				standing.append(r)
	if node is AnimatedSprite2D and (node as AnimatedSprite2D).visible:
		keep.append(Rect2((node as Node2D).global_position - Vector2(40, 60), Vector2(80, 90)))
	if node is Marker2D or node is Area2D:
		var p := (node as Node2D).global_position
		keep.append(Rect2(p - Vector2(40, 48), Vector2(80, 96)))
	for child in node.get_children():
		_survey(child, standing, trees, painted, plants, keep)


## Spots the park's data files name in this area (finds, vistas, walkers...).
func _points(id: String) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var dir := "res://data/park/"
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".json") and file != "scenery.json":
			_dig(JSON.parse_string(FileAccess.get_file_as_string(dir + file)), id, false, out)
	return out


func _dig(v: Variant, id: String, mine: bool, out: Array[Vector2]) -> void:
	if v is Dictionary:
		var here: bool = mine or id in (v as Dictionary).values()
		if here and v.has("x") and v.has("y") and (v["x"] is float):
			out.append(Vector2(v["x"], v["y"]))
		if here and v.get("pos") is Array and v["pos"].size() == 2:
			out.append(Vector2(v["pos"][0], v["pos"][1]))
		for k: Variant in v:
			_dig(v[k], id, mine or str(k) == id, out)
	elif v is Array:
		if mine and v.size() == 2 and v[0] is float and v[1] is float:
			out.append(Vector2(v[0], v[1]))
		for item: Variant in v:
			_dig(item, id, mine, out)


func _write(path: String, placed: Array) -> void:
	var names: Array = []
	for o: Array in placed:
		if o[0] not in names:
			names.append(o[0])
	var lines := PackedStringArray(["[gd_scene format=3]", ""])
	for n: String in names:
		lines.append('[ext_resource type="Texture2D" path="%s%s.png" id="%s"]' % [ART, n, n])
	lines.append("")
	for n: String in names:
		lines.append_array(['[sub_resource type="RectangleShape2D" id="%s"]' % n, "size = Vector2(%d, %d)" % [SOLID[n].x, SOLID[n].y], ""])
	lines.append_array(['[node name="Scenery" type="Node2D"]', "y_sort_enabled = true", ""])
	var count := 0
	for o: Array in placed:
		var n: String = o[0]
		var foot: Vector2 = o[1]
		var tex: Texture2D = load(ART + n + ".png")
		var solid: Vector2 = SOLID[n]
		var label := n.to_pascal_case() + str(count)
		count += 1
		# a flat thing sorts from its top edge, so people walk in front of it
		var lift := solid.y if n in FLAT else 0.0
		lines.append_array(['[node name="%s" type="StaticBody2D" parent="."]' % label, "position = Vector2(%d, %d)" % [foot.x, foot.y - lift],
				"collision_mask = 0", "", '[node name="Sprite" type="Sprite2D" parent="%s"]' % label, 'texture = ExtResource("%s")' % n,
				"offset = Vector2(0, %d)" % int(4 - tex.get_height() / 2.0 + lift), "",
				'[node name="Collision" type="CollisionShape2D" parent="%s"]' % label, "position = Vector2(0, %d)" % int(lift - solid.y / 2.0),
				'shape = SubResource("%s")' % n, ""])
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(lines))
