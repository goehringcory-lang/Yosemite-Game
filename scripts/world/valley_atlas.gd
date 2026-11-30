class_name ValleyAtlas
extends RefCounted
## Where the outdoor areas of one stretch of the park (the Valley floor) sit
## in one shared frame, so they tile as one map: World lays out every area of
## it near the view at once, each where the atlas puts it, so walking about
## nothing appears or goes on screen, and the seams between them line up
## exactly, loops included (see Seam.make).
##
## data/park/valley_atlas.json: {"regions": {region id: {"at": [x, y],
## "bounds": [x, y, w, h]}}}: where each region's own origin sits in the
## shared frame, and its map bounds (Region.get_bounds) in its own pixels,
## known before the region is loaded. Regions not
## listed are joined only by their seams, as before. Keep the listed maps'
## grounds from overlapping, past a seam's own Seam.OVERLAP: tests/valley_atlas_test.
## tools/valley/valley_layout.tscn lays the Valley out by its seams, to start from.

const PATH := "res://data/park/valley_atlas.json"

static var _pos = null
static var _bounds := {}


static func _load() -> void:
	if _pos != null:
		return
	_pos = {}
	if not FileAccess.file_exists(PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if parsed is Dictionary and parsed.get("regions") is Dictionary:
		for id: String in parsed.regions:
			var entry: Dictionary = parsed.regions[id]
			_pos[id] = Vector2(float(entry.at[0]), float(entry.at[1]))
			var b: Array = entry.get("bounds", [0, 0, 0, 0])
			_bounds[id] = Rect2(float(b[0]), float(b[1]), float(b[2]), float(b[3]))


## Is region [param id] placed in the atlas?
static func has(id: String) -> bool:
	_load()
	return _pos.has(id)


## Where [param id]'s origin sits in the shared frame.
static func pos(id: String) -> Vector2:
	_load()
	return _pos.get(id, Vector2.INF)


## Where [param to]'s origin sits in [param from]'s coordinates, or INF if
## either isn't in the atlas.
static func delta(from: String, to: String) -> Vector2:
	_load()
	if not (_pos.has(from) and _pos.has(to)):
		return Vector2.INF
	return _pos[to] - _pos[from]


## [param id]'s map bounds in [param from]'s coordinates (Rect2() if either
## isn't in the atlas), known without loading it.
static func rect_in(from: String, id: String) -> Rect2:
	var at := delta(from, id)
	if at == Vector2.INF:
		return Rect2()
	var rect: Rect2 = _bounds.get(id, Rect2())
	rect.position += at
	return rect


## The regions in the atlas.
static func ids() -> Array:
	_load()
	return _pos.keys()


## Forgets what was read (tests that write their own atlas).
static func reload() -> void:
	_pos = null
	_bounds = {}
