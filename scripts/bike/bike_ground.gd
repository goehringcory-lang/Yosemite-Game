class_name BikeGround
extends RefCounted
## Where bikes go in the Valley: on pavement (roads, parking lots, plazas, the
## paved bike paths and the bridges), never on dirt trails, meadows or through
## the camps, as in the real park. It goes by the ground as it's painted
## (Pavement), so what looks paved is what you can ride. Your own yard at the
## homestead is the one place you can ride where you like.
##
##   BikeGround.rideable(world, at)                # at is a global position
##   BikeGround.way_ahead(world, at, dir, 64.0)    # bends with the path
##   BikeGround.nearest(world, at)                 # onto the pavement

const Terrain := preload("res://scripts/world/terrain.gd")
const SOURCE_TERRAIN := 1
## How far over the pavement's edge the middle of the bike may be, in pixels:
## wheels cut a corner.
const VERGE := 7.0
## A path closed to the bike you're on is closed this far beside it too.
const SHOULDER := 8.0
## The turns tried either side to follow a bend, in degrees, nearest first.
## The widest are only for going round something that stands in the way.
const BENDS := [0.0, 12.0, 24.0, 36.0, 48.0, 60.0, 72.0, 84.0, 96.0]
## How finely the way ahead is looked over, in pixels.
const STEP := 14.0
## Going round something, no farther aside than this may the way on be open
## again: past a post, a person or a planter, but not along a wall.
const ASIDE := 64.0

## True while the bike you're on is the Bike Share's: some paths are closed to
## those (BikePaths, "own_only").
static var share := false


## True if [param region] is one bikes go in at all: the Valley floor's.
static func in_reach(region: Region) -> bool:
	return region != null and not region.indoors and ValleyAtlas.has(region.region_id)


## True if [param at] (in [param region]'s own pixels) is on pavement a bike
## may ride.
static func paved(region: Region, at: Vector2) -> bool:
	if region.region_id == Park.HOME_REGION:
		# (what stands there, and the creek, stop a bike as they stop you)
		var ground := region.get_ground()
		return ground != null and ground.get_cell_source_id(Vector2i((at / 32.0).floor())) >= 0
	return Pavement.at(region.region_id, at) and not (share and is_closed(BikePaths.at(region.region_id, at, SHOULDER)))


## True if [param path] (BikePaths.at) isn't for the bike you're on.
static func is_closed(path: Dictionary) -> bool:
	return share and path.get("own_only", false)


## The path [param at] (global) that's closed to the bike you're on, or {}.
static func closed_path(world: Node, at: Vector2) -> Dictionary:
	var region: Region = world.region
	if not in_reach(region):
		return {}
	var path := BikePaths.at(region.region_id, region.to_local(at))
	return path if is_closed(path) else {}


## True if a bike can be at [param at] (global), within [param verge] pixels
## of pavement in any area laid out there. Past the edge of what is laid out,
## it goes by the last ground before the edge, so a road running on into an
## area still loading isn't a dead end.
static func rideable(world: Node, at: Vector2, verge := VERGE) -> bool:
	if _on(world, at):
		return true
	if verge <= 0.0:
		return false
	return _on(world, at + Vector2(verge, 0.0)) or _on(world, at - Vector2(verge, 0.0)) \
			or _on(world, at + Vector2(0.0, verge)) or _on(world, at - Vector2(0.0, verge))


static func _on(world: Node, at: Vector2) -> bool:
	var region: Region = world.region
	if not in_reach(region):
		return false
	var here := region.to_local(at)
	var bounds := region.get_bounds()
	var inside := bounds.has_point(here)
	if inside and paved(region, here):
		return true
	var beside := false
	for other: Region in world.laid_neighbors():
		var there := other.to_local(at)
		if other.get_bounds().has_point(there):
			beside = true
			if in_reach(other) and paved(other, there):
				return true
	if inside or beside:
		return false
	return paved(region, here.clamp(bounds.position, bounds.end - Vector2.ONE))


## True if [param at] (global) is on a bridge's planks.
static func on_boards(world: Node, at: Vector2) -> bool:
	var region: Region = world.region
	if region == null or region.get_ground() == null:
		return false
	var cell := Vector2i((region.to_local(at) / 32.0).floor())
	return region.get_ground().get_cell_atlas_coords(cell).y == Terrain.BRIDGE and region.get_ground().get_cell_source_id(cell) == SOURCE_TERRAIN


## True if the way from [param at] along [param dir] is rideable for
## [param reach] pixels.
static func clear(world: Node, at: Vector2, dir: Vector2, reach: float) -> bool:
	var along := STEP
	while along < reach:
		if not rideable(world, at + dir * along):
			return false
		along += STEP
	return rideable(world, at + dir * reach)


## How many pixels are rideable from [param at] along [param dir], up to
## [param most].
static func room(world: Node, at: Vector2, dir: Vector2, most: float) -> float:
	var along := 0.0
	while along < most:
		if not rideable(world, at + dir * (along + 4.0)):
			return along
		along += 4.0
	return most


## The way to steer from [param at] to keep to the pavement while meaning to
## go [param want]: straight on where that is clear for [param reach] pixels,
## else the nearest turn that is (up to [param most] degrees), of two alike
## the one nearer [param heading]. Vector2.ZERO where there is none. With
## [param body], it also steers round whatever solid stands on the pavement in
## the next [param far] pixels, turning farther for it if it has to, as long
## as there's a way past.
static func way_ahead(world: Node, at: Vector2, want: Vector2, reach: float, heading := Vector2.ZERO, most := 72.0,
		body: PhysicsBody2D = null, far := 0.0) -> Vector2:
	var side := 1.0
	if heading != Vector2.ZERO and want.cross(heading) < 0.0:
		side = -1.0
	var bumpy := Vector2.ZERO
	for bend: float in BENDS:
		if bend > most and bumpy == Vector2.ZERO:
			break
		for s: float in [side, -side]:
			var way := want.rotated(deg_to_rad(bend * s))
			if clear(world, at, way, reach):
				if body == null or not _blocked(world, body, at, way, reach, far):
					if bend <= most or _leads_past(world, body, at, want, way, reach):
						return way
				elif bumpy == Vector2.ZERO:
					bumpy = way
			if bend == 0.0:
				break
	return bumpy


## True if going aside along [param way], the way on toward [param want] is
## soon open again.
static func _leads_past(world: Node, body: PhysicsBody2D, at: Vector2, want: Vector2, way: Vector2, reach: float) -> bool:
	var aside := 8.0
	while aside <= ASIDE:
		var off := way * aside
		if not rideable(world, at + off):
			return false
		if clear(world, at + off, want, reach) and not body.test_move(body.global_transform.translated(off), want * reach):
			return true
		aside += 8.0
	return false


## True if something solid stands in [param body]'s way along [param way],
## as far as that is pavement and no farther than [param far] pixels.
static func _blocked(world: Node, body: PhysicsBody2D, at: Vector2, way: Vector2, reach: float, far: float) -> bool:
	var along := reach
	while along < far and rideable(world, at + way * (along + STEP)):
		along += STEP
	return body.test_move(body.global_transform, way * along)


## The way to steer from [param at] (global) to ride along a bike path there,
## meaning to go [param want] (BikePaths.lane), or Vector2.ZERO.
static func lane(world: Node, at: Vector2, want: Vector2, ahead: float, most: float) -> Vector2:
	var region: Region = world.region
	if not in_reach(region):
		return Vector2.ZERO
	var here := region.to_local(at)
	if not closed_path(world, at).is_empty():
		return Vector2.ZERO
	return BikePaths.lane(region.region_id, here, want, ahead, most)


## The nearest pavement to [param at] (global) within [param reach] pixels, or
## Vector2.INF.
static func nearest(world: Node, at: Vector2, reach := 96.0) -> Vector2:
	if _on(world, at):
		return at
	var out := 8.0
	while out <= reach:
		var spots := ceili(TAU * out / 12.0)
		for i in spots:
			var spot := at + Vector2.from_angle(TAU * i / spots) * out
			if _on(world, spot):
				return spot
		out += 8.0
	return Vector2.INF
