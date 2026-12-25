class_name BikeNetwork
extends RefCounted
## Everywhere a bike can go on the Valley floor (BikeGround), laid out as one
## grid over all the areas of the ValleyAtlas, to find the way from one place
## to another by bike. tests/bikes_test.gd checks with it that every rack can
## be ridden to, and tools/perf/bike_ride.gd plans its ride with it.
##
##   var net := BikeNetwork.new()                 # reads every Valley area
##   net.way("curry_village", at, "leidig_meadow", there)   # atlas pixels
##
## Only the ground says where a bike goes here: what stands on it (posts,
## parked cars) is steered round, or cleared by tests/road_clear.gd.

const REGIONS_DIR := "res://scenes/regions/"
const CELL := 16
## Riding by the pavement's edge, or through a parking lot, costs this many
## times as much as down the middle of a road.
const BY_EDGE := 2.5
const IN_LOT := 6.0

var grid := AStarGrid2D.new()
var _corner := Vector2.ZERO


## Reads the ground of every area in the atlas, for the Bike Share's bikes
## ([param share]) or for one of your own.
func _init(share := true) -> void:
	var all := Rect2()
	for id: String in ValleyAtlas.ids():
		var rect := ValleyAtlas.rect_in(id, id)
		rect.position += ValleyAtlas.pos(id)
		all = rect if not all.has_area() else all.merge(rect)
	_corner = all.position
	grid.region = Rect2i(Vector2i.ZERO, Vector2i((all.size / CELL).ceil()))
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = _corner + Vector2(CELL, CELL) / 2.0
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region, true)
	var was := BikeGround.share
	BikeGround.share = share
	var regions: Array[Region] = []
	for id: String in ValleyAtlas.ids():
		var region: Region = (load(REGIONS_DIR + id + ".tscn") as PackedScene).instantiate()
		_read(region)
		regions.append(region)
	for region in regions:
		_widen(region)
		region.free()
	BikeGround.share = was
	for y in range(1, grid.region.size.y - 1):
		for x in range(1, grid.region.size.x - 1):
			var cell := Vector2i(x, y)
			if not grid.is_point_solid(cell) and (grid.is_point_solid(cell + Vector2i.UP) or grid.is_point_solid(cell + Vector2i.DOWN)
					or grid.is_point_solid(cell + Vector2i.LEFT) or grid.is_point_solid(cell + Vector2i.RIGHT)):
				grid.set_point_weight_scale(cell, maxf(BY_EDGE, grid.get_point_weight_scale(cell)))


## Opens the cells whose pavement a bike reaches by its verge
## (BikeGround.VERGE), beside those already open.
func _widen(region: Region) -> void:
	var at := ValleyAtlas.pos(region.region_id)
	var bounds := region.get_bounds()
	var first := cell_at(at + bounds.position)
	var last := cell_at(at + bounds.end - Vector2.ONE)
	var beside: Array[Vector2i] = []
	for y in range(maxi(first.y, 1), mini(last.y, grid.region.size.y - 2) + 1):
		for x in range(maxi(first.x, 1), mini(last.x, grid.region.size.x - 2) + 1):
			var cell := Vector2i(x, y)
			if grid.is_point_solid(cell) and not (grid.is_point_solid(cell + Vector2i.LEFT) and grid.is_point_solid(cell + Vector2i.RIGHT)
					and grid.is_point_solid(cell + Vector2i.UP) and grid.is_point_solid(cell + Vector2i.DOWN)):
				beside.append(cell)
	for cell in beside:
		var spot := grid.get_point_position(cell) - at
		for off: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var probe := spot + off * BikeGround.VERGE
			if bounds.has_point(probe) and BikeGround.paved(region, probe):
				grid.set_point_solid(cell, false)
				break


func _read(region: Region) -> void:
	var ground := region.get_ground()
	var bounds := region.get_bounds()
	var at := ValleyAtlas.pos(region.region_id)
	var y := bounds.position.y + CELL / 2.0
	while y < bounds.end.y:
		var x := bounds.position.x + CELL / 2.0
		while x < bounds.end.x:
			var spot := Vector2(x, y)
			if BikeGround.paved(region, spot):
				var cell := cell_at(at + spot)
				grid.set_point_solid(cell, false)
				var tile := Vector2i((spot / 32.0).floor())
				if ground.get_cell_atlas_coords(tile).y == BikeGround.Terrain.PARKING:
					grid.set_point_weight_scale(cell, IN_LOT)
			x += CELL
		y += CELL


## The grid's cell at [param at] in the atlas's frame.
func cell_at(at: Vector2) -> Vector2i:
	return Vector2i(((at - _corner) / CELL).floor())


## The rideable cell nearest [param at] (atlas frame) within [param reach]
## pixels, or (-1, -1).
func near(at: Vector2, reach := 64.0) -> Vector2i:
	var middle := cell_at(at)
	var best := Vector2i(-1, -1)
	var least := reach
	var out := ceili(reach / CELL)
	for y in range(-out, out + 1):
		for x in range(-out, out + 1):
			var cell := middle + Vector2i(x, y)
			if grid.region.has_point(cell) and not grid.is_point_solid(cell):
				var off := grid.get_point_position(cell).distance_to(at)
				if off < least:
					least = off
					best = cell
	return best


## The way to ride from [param from] in area [param from_id] to [param to] in
## [param to_id] (each in its area's own pixels), in the atlas's frame; empty
## if there is none.
func way(from_id: String, from: Vector2, to_id: String, to: Vector2) -> PackedVector2Array:
	var a := near(ValleyAtlas.pos(from_id) + from)
	var b := near(ValleyAtlas.pos(to_id) + to)
	if a.x < 0 or b.x < 0:
		return PackedVector2Array()
	return grid.get_point_path(a, b)
