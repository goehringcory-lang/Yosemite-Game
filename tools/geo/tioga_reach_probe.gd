extends Node
## Walks each Tioga Road / Hetch Hetchy area from its arrival spot (the
## player's body on an 8 px grid, as exit_access_test does) and lists the
## painted roads and trails you can see but not walk onto, and the spawns
## nobody can walk to. REACH_DUMP=dir writes a picture of each walk.
## Run: godot --headless --path . res://tools/geo/tioga_reach_probe.tscn

const Terrain = preload("res://scripts/world/terrain.gd")
const LINE := [Terrain.ROAD, Terrain.PARKING, Terrain.BRIDGE, Terrain.TRAIL, Terrain.PAVED]
const REGIONS := ["big_oak_flat_junction", "crane_flat", "tuolumne_grove", "merced_grove",
	"hetch_hetchy", "white_wolf", "yosemite_creek", "ten_lakes", "tenaya_lake", "may_lake",
	"tuolumne_meadows", "tioga_pass"]
const STEP := 8.0
var body := Rect2()


func _ready() -> void:
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	var collision := player.get_node("Collision") as CollisionShape2D
	var size: Vector2 = (collision.shape as RectangleShape2D).size
	body = Rect2(collision.position - size / 2.0, size)
	player.free()
	var ids: Array = REGIONS.duplicate()
	if OS.get_environment("LINK_REGIONS") != "":
		ids = Array(OS.get_environment("LINK_REGIONS").split(","))
	for id: String in ids:
		var hub := Park.get_hub(id)
		var path: String = hub.scene_path() if hub else "res://scenes/regions/%s.tscn" % id
		var region: Region = (load(path) as PackedScene).instantiate()
		add_child(region)
		StoryContent.attach(region)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var start := region.get_spawn("arrival")
		var walked := _walk(region, start)
		_report(id, region, walked)
		region.queue_free()
		await get_tree().process_frame
	get_tree().quit()


func _report(id: String, region: Region, walked: Dictionary) -> void:
	var ground := region.get_ground()
	var used := ground.get_used_rect()
	var tile := 32
	# Way tiles no walked point stands on (feet anywhere in the tile).
	var lost := {}
	var ways := 0
	for y in range(used.position.y, used.end.y):
		for x in range(used.position.x, used.end.x):
			var c := Vector2i(x, y)
			if ground.get_cell_source_id(c) < 0 or not (ground.get_cell_atlas_coords(c).y in LINE):
				continue
			ways += 1
			var hit := false
			for sy in 4:
				for sx in 4:
					var g := Vector2i(x * 4 + sx, y * 4 + sy)
					# feet = body bottom; walked keys are body origins
					if walked.has(g) or walked.has(g - Vector2i(0, int(body.end.y / STEP))):
						hit = true
			if not hit:
				lost[c] = ground.get_cell_atlas_coords(c).y
	# Group into pieces.
	var seen := {}
	var pieces := []
	for c: Vector2i in lost:
		if seen.has(c):
			continue
		var stack := [c]
		seen[c] = true
		var cells := []
		while not stack.is_empty():
			var a: Vector2i = stack.pop_back()
			cells.append(a)
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = a + d
				if lost.has(n) and not seen.has(n):
					seen[n] = true
					stack.append(n)
		pieces.append(cells)
	pieces.sort_custom(func(a, b): return a.size() > b.size())
	print("== %s: %d way tiles, %d not walkable-to, %d pieces" % [id, ways, lost.size(), pieces.size()])
	for p in pieces:
		if p.size() < 3:
			continue
		var r := Rect2i(p[0], Vector2i.ONE)
		var kinds := {}
		for c: Vector2i in p:
			r = r.expand(c).expand(c + Vector2i.ONE)
			kinds[Terrain.NAMES[lost[c]]] = true
		print("   piece %d tiles kinds=%s tiles %s px %s" % [p.size(), kinds.keys(), r, Rect2(r.position * tile, r.size * tile)])
	for parent_path in ["Markers", "Map/Spawns", "Spawns", "Entities"]:
		var p := region.get_node_or_null(parent_path)
		if p:
			for c in p.get_children():
				if c is Marker2D:
					var at := Vector2i((region.to_local(c.global_position) / STEP).round())
					var ok := false
					for dy in range(-3, 4):
						for dx in range(-3, 4):
							if walked.has(at + Vector2i(dx, dy)):
								ok = true
					if not ok:
						print("   spawn %s at %s not walkable-to" % [c.name, region.to_local(c.global_position)])
	var dump := OS.get_environment("REACH_DUMP")
	if dump != "":
		var w := used.end.x * 4
		var h := used.end.y * 4
		var img := Image.create(w, h, false, Image.FORMAT_RGB8)
		for y in used.end.y:
			for x in used.end.x:
				var c := Vector2i(x, y)
				var k := ground.get_cell_atlas_coords(c).y if ground.get_cell_source_id(c) >= 0 else 0
				var col := Color(0.25, 0.3, 0.25)
				if k in Terrain.SOLID:
					col = Color(0.15, 0.15, 0.2)
				if k in LINE:
					col = Color(0.8, 0.7, 0.4) if not lost.has(c) else Color(1, 0, 0)
				img.fill_rect(Rect2i(x * 4, y * 4, 4, 4), col)
		for g: Vector2i in walked:
			var px := Vector2i(g.x, g.y)
			if px.x >= 0 and px.y >= 0 and px.x < w and px.y < h:
				var o := img.get_pixelv(px)
				img.set_pixelv(px, o.lerp(Color(0.3, 0.6, 1.0), 0.5))
		img.save_png("%s/%s.png" % [dump, id])


func _walk(region: Region, start: Marker2D) -> Dictionary:
	var space := region.get_world_2d().direct_space_state
	var shape := RectangleShape2D.new()
	shape.size = body.size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 1
	var bounds := region.get_bounds()
	var walked := {}
	var queue: Array[Vector2i] = []
	var first := Vector2i((start.global_position / STEP).round())
	for radius in range(0, 4):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var at := first + Vector2i(dx, dy)
				query.transform = Transform2D(0.0, Vector2(at) * STEP + body.get_center())
				if queue.is_empty() and space.intersect_shape(query, 1).is_empty():
					walked[at] = true
					queue.append(at)
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = at + step
			var pos := Vector2(next) * STEP
			if walked.has(next) or not bounds.has_point(pos):
				continue
			query.transform = Transform2D(0.0, pos + body.get_center())
			if space.intersect_shape(query, 1).is_empty():
				walked[next] = true
				queue.append(next)
	return walked
