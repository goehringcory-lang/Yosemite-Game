class_name Pavement
extends RefCounted
## Which of the Valley's ground is paved, just as it's painted: roads, parking
## lots, plazas, bike paths and bridges (data/park/pavement.json, worked out
## from the ground painter by tools/bikes/pavement.py). The painter rounds the
## corners the tile grid takes in steps, so what a bike may ride is asked here
## and not of the tiles.
##
##   Pavement.at("curry_village", spot)   # spot in the area's own pixels

const PATH := "res://data/park/pavement.json"

## The side of one square of the file, in pixels.
static var cell := 4.0
## Area id -> {"w", "h", "bits"} (a bit a square, row by row).
static var _areas: Dictionary = {}


## True if there's any pavement in area [param area_id].
static func has(area_id: String) -> bool:
	return not _area(area_id).is_empty()


## True if [param spot] (in the area's own pixels) is painted as pavement.
static func at(area_id: String, spot: Vector2) -> bool:
	var area := _area(area_id)
	if area.is_empty():
		return false
	var x := floori(spot.x / cell)
	var y := floori(spot.y / cell)
	if x < 0 or y < 0 or x >= area.w or y >= area.h:
		return false
	var i: int = y * area.w + x
	return area.bits[i >> 3] & (1 << (i & 7)) != 0


static func _area(area_id: String) -> Dictionary:
	if _areas.is_empty():
		_load()
	return _areas.get(area_id, {})


static func _load() -> void:
	_areas = {"": {}}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not data is Dictionary:
		push_error("Pavement: can't read " + PATH)
		return
	cell = float(data.cell)
	for id: String in data.areas:
		var entry: Dictionary = data.areas[id]
		var w := int(entry.w)
		var h := int(entry.h)
		var bits := Marshalls.base64_to_raw(entry.bits).decompress(ceili(w * h / 8.0), FileAccess.COMPRESSION_DEFLATE)
		if bits.size() == ceili(w * h / 8.0):
			_areas[id] = {"w": w, "h": h, "bits": bits}
		else:
			push_error("Pavement: can't read %s in %s" % [id, PATH])
