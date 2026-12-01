extends Node
## Paints the ground of the areas that keep their own high-country painter
## (tools/hubs/tuolumne_ground.gd: Tuolumne Meadows, Tenaya Lake) as it
## would look with no road on it, from the area's Ground tile layer, at the
## painter's 16px scale. own_roads.py takes the ground from it where the old
## blurred road bulged past the traced one.
##   godot --headless --path . res://tools/art32/ground32/paint_bare.tscn -- OUT_DIR [--keep]
## --keep paints the roads too (to check it reproduces the committed ground).
## --untrail also takes the trails up (own_trails.py: the ground under them).

const Terrain = preload("res://scripts/world/terrain.gd")
const TuolumneGround = preload("res://tools/hubs/tuolumne_ground.gd")
## Each area and the seed its builder painted it with.
const SEEDS := {"tuolumne_meadows": 1889, "tenaya_lake": 1851}
## What a road tile becomes: the nearest tile of natural ground.
const KEEP := [Terrain.ROAD, Terrain.PARKING, Terrain.BRIDGE, Terrain.PAVED, Terrain.BUILT, Terrain.TRAIL]


func _ready() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var out_dir: String = args.pop_front()
	var keep := "--keep" in args
	var untrail := "--untrail" in args
	for id: String in SEEDS:
		var region: Node = load("res://scenes/regions/%s.tscn" % id).instantiate()
		var layer := region.get_node("Ground") as TileMapLayer
		var used := layer.get_used_rect()
		var w := used.end.x
		var h := used.end.y
		var kind := PackedInt32Array()
		kind.resize(w * h)
		for y in h:
			for x in w:
				var cell := Vector2i(x, y)
				kind[y * w + x] = layer.get_cell_atlas_coords(cell).y if layer.get_cell_source_id(cell) >= 0 else 0
		region.free()
		if not keep:
			kind = _unroad(kind, w, h, [Terrain.TRAIL] if untrail else [Terrain.ROAD])
		var painter = TuolumneGround.new()
		painter.smooth_granite = true
		var im: Image = painter.paint(kind, w, h, SEEDS[id])
		im.save_png(out_dir.path_join("ground_%s.png" % id))
		print("painted ", id)
	get_tree().quit()


## Road tiles take the kind of the nearest tile that isn't a road, lot, walk,
## trail, bridge or water, spreading out a ring at a time.
func _unroad(kind: PackedInt32Array, w: int, h: int, lift: Array) -> PackedInt32Array:
	var out := kind.duplicate()
	var todo: Array[int] = []
	for i in out.size():
		if out[i] in lift:
			out[i] = -1
			todo.append(i)
	while not todo.is_empty():
		var got := {}
		var left: Array[int] = []
		for i in todo:
			var x := i % w
			var y := i / w
			var found := -1
			for d: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
				var nx := x + d.x
				var ny := y + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var k := out[ny * w + nx]
				if k >= 0 and k not in KEEP and k not in [Terrain.RIVER, Terrain.LAKE, Terrain.CREEK, Terrain.FALLS, Terrain.CLIFF, Terrain.TALUS, Terrain.SCREE]:
					found = k
					break
			if found >= 0:
				got[i] = found
			else:
				left.append(i)
		if got.is_empty():
			for i in left:
				out[i] = Terrain.SUBALPINE
			break
		for i: int in got:
			out[i] = got[i]
		todo = left
	return out
