class_name LookAhead
extends RefCounted
## Gets a pitch ready before you reach it, on a thread of its own: builds its
## wall, paints it (LookWallPaint) and makes the textures. Painting a pitch as
## it came up held the screen still for a tenth of a second or more; now that
## happens while you read the route card or climb the pitch below.
##
##   ahead.prepare(source, route, pitch, seed)   # as the pitch below starts
##   paint = ahead.take(wall, seed)              # when it comes up
##
## The wall and the paint come out the same as they would have on the spot,
## and [method take] hands back nothing if they aren't for the wall it's given.

var _thread: Thread
var _wanted := []
var _paint := {}
var _painted_for := 0


## Starts on [param pitch] of [param route], unless it's already begun.
func prepare(source: WallSource, route: RouteData, pitch: int, seed_value: int) -> void:
	# Only the routes' own walls: they are the same every time they're built.
	if route == null or not source is RouteWall or pitch >= source.pitch_count(route):
		return
	var wanted := [route.id, pitch, seed_value]
	if wanted == _wanted:
		return
	finish()
	_wanted = wanted
	_paint = {}
	var walls := source as RouteWall
	_thread = Thread.new()
	_thread.start(func() -> void:
		var wall := walls.prebuild(route, pitch)
		var paint := LookWallPaint.paint(wall, seed_value)
		paint["textures"] = textures(paint)
		_painted_for = key(wall, seed_value)
		_paint = paint, Thread.PRIORITY_LOW)


## The paint for [param wall] if that's what was prepared (waiting for the
## last of it if need be), else {}.
func take(wall: V2Wall, seed_value: int) -> Dictionary:
	if _wanted != [wall.route_id, wall.pitch, seed_value]:
		return {}
	finish()
	var out := _paint
	_paint = {}
	_wanted = []
	return out if not out.is_empty() and _painted_for == key(wall, seed_value) else {}


## Waits for the thread. Call before letting go of this.
func finish() -> void:
	if _thread:
		_thread.wait_to_finish()
		_thread = null


## The paint's pictures as textures, by name.
static func textures(paint: Dictionary) -> Dictionary:
	var out := {}
	for name: String in paint:
		if paint[name] is Image:
			out[name] = ImageTexture.create_from_image(paint[name])
	return out


## A number for everything about [param wall] that shows in its paint.
static func key(wall: V2Wall, seed_value: int) -> int:
	var facts := [seed_value, wall.route_id, wall.pitch, wall.size, wall.style, wall.start, wall.top, wall.info.get("belay", "")]
	for h in wall.holds:
		facts.append_array([h.id, h.pos, h.kind, h.size, h.pull, h.hand])
	for c in wall.cracks:
		facts.append_array([c.id, c.points, c.widths, c.flare, c.constrictions])
	for z in wall.zones:
		facts.append_array([z.id, z.kind, z.rect])
	return hash(facts)
