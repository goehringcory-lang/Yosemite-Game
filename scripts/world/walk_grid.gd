class_name WalkGrid
extends RefCounted
## Where people can walk in a region, for routes across it: a grid of 16 px
## cells, each open unless a person standing there would touch the map, a
## building or a prop (physics layer 1; people and the player don't count,
## nor what belongs to the area next door, over the two maps' overlap).
## Built once per region, the first time someone asks for a route.
##
##   var grid := WalkGrid.of(region)
##   var points := grid.route(from, to)   # world positions, start excluded

const CELL := 16
## A person's feet (scenes/story/npc.tscn's body shape), slightly fattened so
## routes don't scrape corners.
const FOOT := Vector2(22, 14)
## Where it lies from the point they're standing on.
const FOOT_AT := Vector2(0, -6)

var _astar := AStarGrid2D.new()
var _origin := Vector2.ZERO
## This grid's cell and body sizes (CELL and FOOT unless built finer).
var _cell_size := CELL
var _foot := FOOT
## The region the grid is for. Positions in and out are the world's, and
## the grid is in the region's own pixels: a region isn't always at the
## world's origin (a seam lays it beside the one you're in, and moves the
## one behind you once you cross).
var _region: Region
## How far the grid is built: up to this band of rows, and this column of it.
var _row := 0
var _col := 0
## The people about when it was begun, who are seen through (_actor_rids).
var _actors: Array[RID] = []


## The region's grid, built on first use and kept on the region.
static func of(region: Region) -> WalkGrid:
	if region.has_meta("walk_grid"):
		return region.get_meta("walk_grid")
	# (the rest of the one being built ahead, see warm, or all of a new one)
	var grid: WalkGrid
	if region.has_meta("walk_grid_warming"):
		grid = region.get_meta("walk_grid_warming")
	else:
		grid = WalkGrid.new()
		grid._begin(region)
	grid._finish()
	region.set_meta("walk_grid", grid)
	return grid


## Is [param region]'s grid being built ahead just now (see warm), or about to
## be? Asked for, the rest of it is built at once, so whoever can wait a moment
## does.
static func warming(region: Region) -> bool:
	if region.has_meta("walk_grid"):
		return false
	return region.has_meta("walk_grid_warming") or int(region.get_meta("walk_grid_due", 0)) > Engine.get_process_frames()


## World is going to have [param region]'s grid built ahead: it starts within
## this many frames.
const DUE_FRAMES := 120
static func expect(region: Region) -> void:
	region.set_meta("walk_grid_due", Engine.get_process_frames() + DUE_FRAMES)


## A grid of [param cell] px cells for a body of [param foot] (finer than the
## usual, to find the narrow bridges a player fits over), not kept. For tools.
static func finer(region: Region, cell: int, foot: Vector2) -> WalkGrid:
	var grid := WalkGrid.new()
	grid._cell_size = cell
	grid._foot = foot
	grid._build(region)
	return grid


func _build(region: Region) -> void:
	_begin(region)
	_finish()


## Starts the grid for [param region]: its walls closed, and nothing else
## tested yet.
func _begin(region: Region) -> void:
	_region = region
	var bounds := region.get_bounds()
	_origin = bounds.position
	var cells := Vector2i((bounds.size / _cell_size).ceil())
	_astar.region = Rect2i(Vector2i.ZERO, cells)
	_astar.cell_size = Vector2(_cell_size, _cell_size)
	_astar.offset = _origin + Vector2(_cell_size, _cell_size) / 2.0
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	_actors = _actor_rids(region)
	_close_walls(region)


## Closes the cells that [param region]'s walls and edge (its Blocker) stand on,
## as testing them would: an area laid out round the one you're in has them off
## (World._set_solid), and the grid is kept for when you're there.
func _close_walls(region: Region) -> void:
	for path in ["Blocker", "Map/Blocker"]:
		var walls := region.get_node_or_null(path) as TileMapLayer
		if walls == null:
			continue
		# (the cells whose foot would reach over a tile, from the tile's corner)
		var tile_size := walls.tile_set.tile_size
		var first := region.to_local(walls.global_position) - _astar.offset - FOOT_AT - _foot / 2.0
		var last := first + Vector2(tile_size) + _foot
		for tile in walls.get_used_cells():
			var corner := Vector2(tile * tile_size)
			var from := Vector2i(((corner + first) / _cell_size).ceil())
			var to := Vector2i(((corner + last) / _cell_size).floor())
			_astar.fill_solid_region(Rect2i(from, to - from + Vector2i.ONE))


## Builds the grid on, a piece of a band of rows (see _build_rows) at a time,
## until it's done (true) or the clock passes [param until] (usec,
## Time.get_ticks_usec).
const PIECE := 32
func _go_on(until: int) -> bool:
	while _row < _astar.region.size.y:
		_build_rows(_region, _row, _row + BAND, _actors, _col, _col + PIECE)
		_col += PIECE
		if _col >= _astar.region.size.x:
			_col = 0
			_row += BAND
		if Time.get_ticks_usec() >= until:
			break
	return _row >= _astar.region.size.y


## Builds the rest of the grid.
func _finish() -> void:
	if _col > 0:
		_build_rows(_region, _row, _row + BAND, _actors, _col)
		_col = 0
		_row += BAND
	_build_rows(_region, _row, _astar.region.size.y, _actors)
	_row = _astar.region.size.y


## Rows of cells to test at a time (see _build_rows): the 4x4 blocks the
## fast path tests whole start on these.
const BAND := 4


## Tests rows [param from_row] up to [param to_row] (from_row a multiple of
## BAND) for what stands on them, in [param region]'s place in the world now,
## seeing through the people and player in [param actors] (_actor_rids); of
## each, columns [param from_col] (a multiple of BAND too) up to [param to_col]
## (-1: all of it).
func _build_rows(region: Region, from_row: int, to_row: int, actors: Array[RID], from_col := 0, to_col := -1) -> void:
	var to_world := region.get_global_transform() if region.is_inside_tree() else Transform2D.IDENTITY
	var cells := _astar.region.size
	if to_col >= 0:
		cells.x = mini(cells.x, to_col)
	var space := region.get_world_2d().direct_space_state
	var query := PhysicsShapeQueryParameters2D.new()
	query.collision_mask = 1
	query.collide_with_areas = false
	query.exclude = actors
	var base := _astar.offset + FOOT_AT
	var leaf_box := RectangleShape2D.new()
	leaf_box.size = _foot
	# Fast 4x4 -> 1x1 pruning when to_world is pure translation (all regions).
	if to_world.x == Vector2.RIGHT and to_world.y == Vector2.DOWN:
		var world_base := base + to_world.origin
		var box4 := RectangleShape2D.new()
		box4.size = _foot + Vector2(3 * _cell_size + 0.5, 3 * _cell_size + 0.5)
		var edge_box := RectangleShape2D.new()
		for y0 in range(from_row, mini(to_row, cells.y), BAND):
			var h := mini(BAND, cells.y - y0)
			for x0 in range(from_col, cells.x, BAND):
				var w := mini(BAND, cells.x - x0)
				if w == BAND and h == BAND:
					query.shape = box4
				else:
					edge_box.size = _foot + Vector2((w - 1) * _cell_size + 0.5, (h - 1) * _cell_size + 0.5)
					query.shape = edge_box
				query.transform = Transform2D(
					0.0,
					world_base + Vector2((x0 + (w - 1) * 0.5) * _cell_size, (y0 + (h - 1) * 0.5) * _cell_size)
				)
				if space.intersect_shape(query, 1).is_empty():
					continue
				query.shape = leaf_box
				for y in range(y0, y0 + h):
					var wy := world_base.y + y * _cell_size
					for x in range(x0, x0 + w):
						if _astar.is_point_solid(Vector2i(x, y)):
							continue
						query.transform = Transform2D(0.0, Vector2(world_base.x + x * _cell_size, wy))
						if _cell_blocked(space, query):
							_astar.set_point_solid(Vector2i(x, y))
		return
	query.shape = leaf_box
	for y in range(from_row, mini(to_row, cells.y)):
		for x in range(from_col, cells.x):
			if _astar.is_point_solid(Vector2i(x, y)):
				continue
			query.transform = Transform2D(0.0, to_world * (base + Vector2(x, y) * _cell_size))
			if _cell_blocked(space, query):
				_astar.set_point_solid(Vector2i(x, y))


## Builds [param region]'s grid ahead of the first route asked of it, for up to
## [param budget_usec] a frame (as much of that as there is, see SpareTime), and
## keeps it on the region as [method of] would. World starts this as the region
## is laid out beside the one you're in: built at once, it held the frame the
## first person there set off walking for 20-60 ms in a big hub. Gives up if the
## region leaves the tree; [method of] builds the rest at once if asked before
## this is done.
static func warm(region: Region, budget_usec := 2500) -> void:
	if region.has_meta("walk_grid") or region.has_meta("walk_grid_warming") or not region.is_inside_tree():
		return
	var grid := WalkGrid.new()
	# (people who come by meanwhile are seen through anyway: _cell_blocked)
	grid._begin(region)
	region.set_meta("walk_grid_warming", grid)
	while not grid._go_on(SpareTime.until(budget_usec, true)):
		await region.get_tree().process_frame
		if not is_instance_valid(region):
			return
		if not region.is_inside_tree() or region.has_meta("walk_grid"):
			region.remove_meta("walk_grid_warming")
			return
	region.remove_meta("walk_grid_warming")
	region.set_meta("walk_grid", grid)


func _cell_blocked(space: PhysicsDirectSpaceState2D, query: PhysicsShapeQueryParameters2D) -> bool:
	var hits := space.intersect_shape(query, 1)
	if hits.is_empty():
		return false
	if _in_the_way(hits[0].collider):
		return true
	# Rare fallback: something to see through, and maybe more behind it.
	for hit: Dictionary in space.intersect_shape(query, 16):
		if _in_the_way(hit.collider):
			return true
	return false


## Does [param body] stand in people's way here for good? Not somebody who
## came by since the grid was begun, nor what belongs to the area next door.
func _in_the_way(body: Object) -> bool:
	return not (body is NPC or body is Player) and _region.is_ancestor_of(body as Node)


static func _actor_rids(region: Region) -> Array[RID]:
	var rids: Array[RID] = []
	var seen := {}
	if region.is_inside_tree():
		var tree := region.get_tree()
		for group in ["talkers", "persist", Footprints.GROUP]:
			for node in tree.get_nodes_in_group(group):
				if node is NPC or node is Player:
					var rid: RID = (node as CollisionObject2D).get_rid()
					if not seen.has(rid):
						seen[rid] = true
						rids.append(rid)
	if region.entities:
		for i in region.entities.get_child_count():
			var child := region.entities.get_child(i)
			if child is NPC or child is Player:
				var rid: RID = (child as CollisionObject2D).get_rid()
				if not seen.has(rid):
					seen[rid] = true
					rids.append(rid)
	return rids


func _cell(pos: Vector2) -> Vector2i:
	return Vector2i(((_local(pos) - _origin) / _cell_size).floor())


## [param pos] from the world into the region's own pixels, and back.
func _local(pos: Vector2) -> Vector2:
	return _region.to_local(pos) if _region and _region.is_inside_tree() else pos


func _global(pos: Vector2) -> Vector2:
	return _region.to_global(pos) if _region and _region.is_inside_tree() else pos


## True if [param pos] is on open ground.
func is_open(pos: Vector2) -> bool:
	var cell := _cell(pos)
	return _astar.is_in_boundsv(cell) and not _astar.is_point_solid(cell)


## The open cell nearest [param pos] (searching outward a few cells), as a
## world position; [param pos] itself if nothing is open nearby.
func nearest_open(pos: Vector2, reach := 12) -> Vector2:
	var cell := _cell(pos)
	if _astar.is_in_boundsv(cell) and not _astar.is_point_solid(cell):
		return pos
	for ring in range(1, reach + 1):
		var best := Vector2i(-1, -1)
		var best_d := INF
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var c := cell + Vector2i(dx, dy)
				if _astar.is_in_boundsv(c) and not _astar.is_point_solid(c):
					var d := Vector2(dx, dy).length_squared()
					if d < best_d:
						best = c
						best_d = d
		if best_d < INF:
			return _global(_astar.offset + Vector2(best) * _cell_size)
	return pos


## The way from [param from] to [param to] over open ground, as the turning
## points to walk through (straight runs merged), ending at [param to] or the
## open ground nearest it. Empty if there's no way.
func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var start := _cell(nearest_open(from))
	var goal_pos := nearest_open(to)
	var goal := _cell(goal_pos)
	if not (_astar.is_in_boundsv(start) and _astar.is_in_boundsv(goal)):
		return PackedVector2Array()
	# (the middles of the cells on the way, in the region's own pixels)
	var cells := _astar.get_point_path(start, goal)
	if cells.is_empty():
		return PackedVector2Array()
	# Pull the string: from each corner, go as far as a straight line stays
	# on open ground.
	var out := PackedVector2Array()
	var here := _local(from)
	var i := 0
	while i < cells.size() - 1:
		var j := cells.size() - 1
		while j > i + 1 and not _clear(here, cells[j]):
			j -= 1
		here = cells[j]
		out.append(_global(here))
		i = j
	if out.is_empty() or out[out.size() - 1].distance_to(goal_pos) > 1.0:
		out.append(goal_pos)
	return out


## True if a straight walk from [param a] to [param b] (in the region's own
## pixels) stays on open ground.
func _clear(a: Vector2, b: Vector2) -> bool:
	var steps := ceili(a.distance_to(b) / (_cell_size / 2.0))
	for s in range(1, steps + 1):
		var cell := Vector2i(((a.lerp(b, float(s) / steps) - _origin) / _cell_size).floor())
		if not _astar.is_in_boundsv(cell) or _astar.is_point_solid(cell):
			return false
	return true
