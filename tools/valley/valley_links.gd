extends Node
## Walks the whole Valley floor as one map, the way World lays it out (the
## ValleyAtlas), and checks how its areas join:
## - EDGE lines: along every edge two atlas areas share, where the player can
##   walk over and where they can't. A "wall" is a stretch where there is
##   open ground on both sides of the edge but no way over it (an invisible
##   wall you can see past); a "oneway" is a stretch you can cross from one
##   side's seam but not the other's (each area lays its own seam).
## - POCKET lines: open ground in an area that no way into the Valley reaches
##   (spawns, shuttle stops, doors) even over the seams: somewhere you can
##   see but never stand, with what is in it.
## Seams are laid as World lays them (Seam.make through each walking edge
## exit, Seam.beside where no exit leads), both areas solid, rims opened.
##   godot --headless --path . res://tools/valley/valley_links.tscn
## LINKS_ONLY=<id,id> limits the EDGE checks to pairs with those areas.
## LINKS_POCKET=<cells> smallest pocket reported (8 px cells, default 150).

const STEP := 8.0
## How far either side of an edge the walk over it is tried.
const BAND := 192.0
## Stretches shorter than this aren't reported. Where a third atlas area
## starts along an edge (Four Mile under Leidig and the Village), the corner
## its map overlaps belongs to its seam, and the near seam stops at its start
## (Seam._shared_span): a 48 px verge you go round by the third area. Opening
## it too ran the Village's south road into Leidig's seam (road_seams_test).
const MIN_RUN := 64.0

var body := Rect2()
var regions := {}
var failures := 0
## [{a, b, side, span: Vector2 (A's coordinates), cross: Array[float]...}]
var edges: Array = []
## Region id -> {Vector2i cell: component id} and component sizes.
var _cells := {}
var _comps := {}
## Union-find over "id:comp" keys.
var _parent := {}
## What each edge found, for tests: "a>b" -> {open, wall, oneway} px.
var summary := {}


## Whether run() also looks for pockets (slower: it walks every area whole).
var pockets := true


func _ready() -> void:
	await run()
	print("LINKS SUMMARY %d problems" % failures)
	get_tree().quit(failures)


func run() -> void:
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	var collision := player.get_node("Collision") as CollisionShape2D
	var size: Vector2 = (collision.shape as RectangleShape2D).size
	body = Rect2(collision.position - size / 2.0, size)
	player.free()
	for id: String in ValleyAtlas.ids():
		var r: Region = (load("res://scenes/regions/%s.tscn" % id) as PackedScene).instantiate()
		r.position = ValleyAtlas.pos(id)
		add_child(r)
		StoryContent.attach(r)
		regions[id] = r
	for i in 3:
		await get_tree().physics_frame
	var only := OS.get_environment("LINKS_ONLY").split(",", false)
	for a: String in regions:
		for b: String in regions:
			if a == b:
				continue
			if not only.is_empty() and not (a in only or b in only):
				continue
			await _check_edge(a, b)
	_check_oneway()
	if not pockets:
		return
	for id: String in regions:
		_flood(id)
	_report_pockets(int(OS.get_environment("LINKS_POCKET")) if OS.get_environment("LINKS_POCKET") != "" else 150)
	if OS.get_environment("LINKS_DUMP") != "":
		_dump(OS.get_environment("LINKS_DUMP"))


## The seams World would lay from [param a] toward [param b] along the edge
## they share: one per walking edge exit of a to b on that edge, or the
## whole-edge Seam.beside where none leads there.
func seams_from(a: String, b: String) -> Array:
	var ra: Region = regions[a]
	var rb: Region = regions[b]
	var bounds := ra.get_bounds()
	var side := Seam.side_beside(bounds, ValleyAtlas.rect_in(a, b))
	if side == Vector2i.ZERO:
		return []
	var found := []
	for exit in Seam.candidates(ra):
		if exit.target_region == b and Seam._side_of(bounds, ra.to_local(exit.global_position), Seam.EXIT_SLACK) == side:
			var s := Seam.make(ra, exit, rb)
			if s:
				found.append(s)
	if found.is_empty():
		var s := Seam.beside(ra, rb)
		if s:
			found.append(s)
	return found


func _check_edge(a: String, b: String) -> void:
	var ra: Region = regions[a]
	var rb: Region = regions[b]
	var seams := seams_from(a, b)
	if seams.is_empty():
		return
	var side: Vector2i = seams[0].side
	var bounds := ra.get_bounds()
	var theirs := ValleyAtlas.rect_in(a, b)
	var axis := 1 if side.x != 0 else 0
	var lo := maxf(bounds.position[axis], theirs.position[axis])
	var hi := minf(bounds.end[axis], theirs.end[axis])
	# Where each of a's seams opens the edge.
	var spans: Array[Vector2] = []
	for s: Seam in seams:
		spans.append(s.span)
	# Walk the band once with every seam's rims open (they open one at a
	# time in play, but each span is checked on its own below).
	var crossable := {}
	var open_a := {}
	var open_b := {}
	for s: Seam in seams:
		s.open(ra)
		await get_tree().physics_frame
		var got := _band(ra, rb, side, bounds, Vector2(lo, hi))
		s.close()
		for t: float in got.open_a:
			open_a[t] = true
		for t: float in got.open_b:
			open_b[t] = true
		for t: float in got.cross:
			if t >= s.span.x - STEP and t <= s.span.y + STEP:
				crossable[t] = got.cross[t]
	await get_tree().physics_frame
	var edge := {"a": a, "b": b, "side": side, "lo": lo, "hi": hi, "cross": crossable, "open_a": open_a, "open_b": open_b, "spans": spans}
	edges.append(edge)
	var open_px := 0.0
	var wall_runs := _runs(lo, hi, func(t: float) -> bool: return open_a.has(t) and open_b.has(t) and not crossable.has(t))
	var cross_runs := _runs(lo, hi, func(t: float) -> bool: return crossable.has(t))
	for run in cross_runs:
		open_px += run.y - run.x
	var wall_px := 0.0
	for run in wall_runs:
		if run.y - run.x >= MIN_RUN:
			wall_px += run.y - run.x
	summary["%s>%s" % [a, b]] = {"open": open_px, "wall": wall_px, "cross": cross_runs, "walls": wall_runs}
	var kind := "exit" if seams[0].exit else "beside"
	print("EDGE %s>%s %s side=%s along %d..%d: open %s" % [a, b, kind, side, lo, hi, _fmt(cross_runs)])
	for run in wall_runs:
		if run.y - run.x >= MIN_RUN:
			failures += 1
			print("EDGE WALL %s>%s %d..%d (%d px) open ground both sides, no way over" % [a, b, run.x, run.y, run.y - run.x])


## Each stretch crossable one way should be crossable back: each area lays
## its own seam, and a span one side opens and the other doesn't is a one-way
## door (walk over, turn round, and the edge is shut).
func _check_oneway() -> void:
	for e: Dictionary in edges:
		if e.a > e.b:
			continue
		var back: Dictionary = {}
		for f: Dictionary in edges:
			if f.a == e.b and f.b == e.a:
				back = f
		if back.is_empty():
			failures += 1
			print("EDGE ONEWAY %s>%s: no seam back from %s" % [e.a, e.b, e.b])
			continue
		var axis := 1 if e.side.x != 0 else 0
		var shift: float = ValleyAtlas.delta(e.a, e.b)[axis]
		var theirs := {}
		for t: float in back.cross:
			theirs[snappedf(t + shift, STEP)] = true
		var mine := {}
		for t: float in e.cross:
			mine[snappedf(t, STEP)] = true
		var only_mine := _runs(e.lo, e.hi, func(t: float) -> bool: return mine.has(snappedf(t, STEP)) and not theirs.has(snappedf(t, STEP)))
		var only_theirs := _runs(e.lo, e.hi, func(t: float) -> bool: return theirs.has(snappedf(t, STEP)) and not mine.has(snappedf(t, STEP)))
		for run in only_mine:
			if run.y - run.x >= MIN_RUN:
				failures += 1
				print("EDGE ONEWAY %s>%s %d..%d (%d px): crosses from %s only" % [e.a, e.b, run.x, run.y, run.y - run.x, e.a])
		for run in only_theirs:
			if run.y - run.x >= MIN_RUN:
				failures += 1
				print("EDGE ONEWAY %s>%s %d..%d (%d px): crosses from %s only" % [e.a, e.b, run.x, run.y, run.y - run.x, e.b])


## Is the player's body clear of [param ra] and [param rb] (only) at [param at]?
func _clear(space: PhysicsDirectSpaceState2D, query: PhysicsShapeQueryParameters2D, at: Vector2, mine: Array) -> bool:
	query.transform = Transform2D(0.0, at + body.get_center())
	for hit in space.intersect_shape(query, 32):
		var collider: Object = hit.collider
		if collider is CharacterBody2D:
			continue
		for r: Node in mine:
			if collider == r or (collider is Node and r.is_ancestor_of(collider)):
				return false
	return true


## Floods the band either side of the shared edge with both areas solid, and
## says, for each step along it, whether there is open ground on a's side,
## on b's side, and whether one reaches the other.
func _band(ra: Region, rb: Region, side: Vector2i, bounds: Rect2, along: Vector2) -> Dictionary:
	var space := ra.get_world_2d().direct_space_state
	var shape := RectangleShape2D.new()
	shape.size = body.size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 1
	var mine := [ra, rb]
	var n := Vector2(side)
	var tangent := Vector2(absf(side.y), absf(side.x))
	var edge_at := Vector2(bounds.end.x if side.x > 0 else bounds.position.x, bounds.end.y if side.y > 0 else bounds.position.y)
	# depth d from -BAND (in a) to +BAND (past a's edge, in b)
	var depths := int(BAND * 2.0 / STEP)
	var steps := int((along.y - along.x) / STEP)
	var open := {}
	for i in steps + 1:
		var t := along.x + i * STEP
		for j in depths + 1:
			var d := -BAND + j * STEP
			var p := ra.to_global(edge_at * n.abs() + tangent * t + n * d)
			if _clear(space, query, p, mine):
				open[Vector2i(i, j)] = true
	# components
	var comp := {}
	var next := 0
	for cell: Vector2i in open:
		if comp.has(cell):
			continue
		var queue: Array[Vector2i] = [cell]
		comp[cell] = next
		while not queue.is_empty():
			var at: Vector2i = queue.pop_back()
			for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var nb: Vector2i = at + step
				if open.has(nb) and not comp.has(nb):
					comp[nb] = next
					queue.append(nb)
		next += 1
	# a's side: the band's inner half, past the 64 px overlap; b's: past a's edge
	var a_lo := 0
	var a_hi := int((BAND - Seam.OVERLAP - STEP) / STEP)
	var b_lo := int((BAND + STEP * 2.0) / STEP)
	var comps_a := {}
	var comps_b := {}
	var open_a := {}
	var open_b := {}
	for i in steps + 1:
		var t := along.x + i * STEP
		for j in range(a_lo, a_hi + 1):
			if open.has(Vector2i(i, j)):
				open_a[t] = true
				comps_a.get_or_add(comp[Vector2i(i, j)], []).append(i)
		for j in range(b_lo, depths + 1):
			if open.has(Vector2i(i, j)):
				open_b[t] = true
				comps_b.get_or_add(comp[Vector2i(i, j)], []).append(i)
	# a step is crossable where open ground on a's side there belongs to a
	# component that also reaches b's side (and vice versa)
	var cross := {}
	for c in comps_a:
		if not comps_b.has(c):
			continue
		# a pair of points that join, for the region graph
		var ia: int = comps_a[c][0]
		var ib: int = comps_b[c][0]
		var pa := ra.to_global(edge_at * n.abs() + tangent * (along.x + ia * STEP) - n * (Seam.OVERLAP + STEP * 4))
		var pb := ra.to_global(edge_at * n.abs() + tangent * (along.x + ib * STEP) + n * (STEP * 4))
		for i: int in comps_a[c] + comps_b[c]:
			cross[along.x + i * STEP] = [pa, pb]
	return {"open_a": open_a, "open_b": open_b, "cross": cross}


func _runs(lo: float, hi: float, test: Callable) -> Array[Vector2]:
	var runs: Array[Vector2] = []
	var start := INF
	var t := lo
	while t <= hi:
		var on: bool = test.call(t)
		if on and start == INF:
			start = t
		elif not on and start != INF:
			runs.append(Vector2(start, t))
			start = INF
		t += STEP
	if start != INF:
		runs.append(Vector2(start, hi))
	return runs


func _fmt(runs: Array[Vector2]) -> String:
	if runs.is_empty():
		return "none"
	var parts := []
	for run in runs:
		parts.append("%d..%d" % [run.x, run.y])
	return ", ".join(parts)


## Labels the open ground of [param id] (alone solid) into components.
func _flood(id: String) -> void:
	var r: Region = regions[id]
	var space := r.get_world_2d().direct_space_state
	var shape := RectangleShape2D.new()
	shape.size = body.size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 1
	var bounds := r.get_bounds()
	var cells := {}
	var w := int(bounds.size.x / STEP)
	var h := int(bounds.size.y / STEP)
	for y in h:
		for x in w:
			var p := r.to_global(bounds.position + Vector2(x, y) * STEP + Vector2(STEP, STEP) * 0.5)
			if _clear(space, query, p, [r]):
				cells[Vector2i(x, y)] = -1
	var sizes := {}
	var next := 0
	for cell: Vector2i in cells:
		if cells[cell] != -1:
			continue
		var queue: Array[Vector2i] = [cell]
		cells[cell] = next
		var count := 0
		while not queue.is_empty():
			var at: Vector2i = queue.pop_back()
			count += 1
			for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var nb: Vector2i = at + step
				if cells.has(nb) and cells[nb] == -1:
					cells[nb] = next
					queue.append(nb)
		sizes[next] = count
		next += 1
	_cells[id] = cells
	_comps[id] = sizes


## The component of [param id] at world [param pos] (nearest open cell
## within a few steps), or -1.
func comp_at(id: String, pos: Vector2) -> int:
	var r: Region = regions[id]
	var cells: Dictionary = _cells[id]
	var local := r.to_local(pos) - r.get_bounds().position
	var c := Vector2i((local / STEP).floor())
	for radius in 4:
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var k := c + Vector2i(dx, dy)
				if cells.has(k):
					return cells[k]
	return -1


func _find(k: String) -> String:
	while _parent.get(k, k) != k:
		k = _parent[k]
	return k


func _union(a: String, b: String) -> void:
	_parent[_find(a)] = _find(b)


func _report_pockets(min_cells: int) -> void:
	# joins over the edges
	for e: Dictionary in edges:
		for t in e.cross:
			var pair: Array = e.cross[t]
			var ca := comp_at(e.a, pair[0])
			var cb := comp_at(e.b, pair[1])
			if ca >= 0 and cb >= 0:
				_union("%s:%d" % [e.a, ca], "%s:%d" % [e.b, cb])
	# ways in: every landing spot, every door or exit you can come back out of
	var root := "IN"
	var landings := _landing_spots()
	for id: String in regions:
		var r: Region = regions[id]
		for spawn_name: String in landings.get(id, {}):
			var spawn := r.get_spawn(spawn_name if spawn_name != "" else "arrival")
			if spawn:
				var c := comp_at(id, spawn.global_position)
				if c >= 0:
					_union("%s:%d" % [id, c], root)
	for id: String in regions:
		var r: Region = regions[id]
		var sizes: Dictionary = _comps[id]
		var cells: Dictionary = _cells[id]
		var boxes := {}
		for cell: Vector2i in cells:
			var c: int = cells[cell]
			if sizes[c] < min_cells or _find("%s:%d" % [id, c]) == _find(root):
				continue
			var box: Rect2 = boxes.get(c, Rect2(Vector2(cell), Vector2.ZERO))
			boxes[c] = box.expand(Vector2(cell))
		for c: int in boxes:
			var box: Rect2 = boxes[c]
			var px := Rect2(r.get_bounds().position + box.position * STEP, (box.size + Vector2.ONE) * STEP)
			var inside := []
			for node in r.find_children("*", "", true, false):
				if (node is Place or node is RegionExit or node is RegionDoor or node.has_method("interact")) and node is Node2D:
					var at := r.to_local((node as Node2D).global_position)
					if px.has_point(at) and comp_at(id, node.global_position) == c:
						inside.append(node.name)
			print("POCKET %s %d cells at %d,%d %dx%d px: %s" % [id, sizes[c], px.position.x, px.position.y, px.size.x, px.size.y, ", ".join(inside) if inside else "-"])


func _landing_spots() -> Dictionary:
	var spots := {}
	var add := func(region_id: String, spot: String) -> void:
		spots.get_or_add(region_id, {})[spot if spot != "" else "arrival"] = true
	for file in DirAccess.get_files_at("res://scenes/regions/"):
		if not file.ends_with(".tscn"):
			continue
		var region_id := file.get_basename()
		for path in ["res://scenes/regions/" + file, StoryContent.path_for(region_id), StoryContent.doors_path_for(region_id)]:
			if not ResourceLoader.exists(path):
				continue
			var scene: Node = (load(path) as PackedScene).instantiate()
			for node in scene.find_children("*", "", true, false):
				if (node is RegionExit or node is RegionDoor) and node.target_region != "":
					add.call(node.target_region, node.target_spawn)
				if node is RegionExit and node.stop_region != "":
					add.call(node.stop_region, node.stop_spawn)
				if node is BuildingDoor and node.exit_spawn != "":
					add.call(region_id, node.exit_spawn)
			scene.free()
	for stop: Dictionary in ShuttleStop.STOPS:
		add.call(stop.region, stop.spawn)
	add.call(Park.HOME_REGION, Park.HOME_SPAWN)
	for id in regions:
		add.call(id, "arrival")
	return spots


## Writes <dir>/<id>.png: the area's ground at half size, open ground the
## Valley's ways in reach tinted green, pockets red.
func _dump(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	for id: String in regions:
		var r: Region = regions[id]
		var bounds := r.get_bounds()
		var img := Image.create(int(bounds.size.x), int(bounds.size.y), false, Image.FORMAT_RGBA8)
		img.fill(Color(0.1, 0.1, 0.1))
		for name in ["GroundArt", "GroundPainting"]:
			var g := r.get_node_or_null(name) as Sprite2D
			if g and g.texture:
				var src := g.texture.get_image()
				if src.is_compressed():
					src.decompress()
				src.convert(Image.FORMAT_RGBA8)
				var at := g.position - (g.texture.get_size() * 0.5 if g.centered else Vector2.ZERO) - bounds.position
				img.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i(at))
				break
		var cells: Dictionary = _cells[id]
		for cell: Vector2i in cells:
			var reached := _find("%s:%d" % [id, cells[cell]]) == _find("IN")
			var tint := Color(0, 1, 0, 0.25) if reached else Color(1, 0, 0, 0.55)
			var rect := Rect2i(cell * int(STEP), Vector2i(int(STEP), int(STEP)))
			var patch := Image.create(rect.size.x, rect.size.y, false, Image.FORMAT_RGBA8)
			patch.fill(tint)
			img.blend_rect(patch, Rect2i(Vector2i.ZERO, rect.size), rect.position)
		img.resize(img.get_width() / 2, img.get_height() / 2)
		img.save_png(dir.path_join(id + ".png"))
