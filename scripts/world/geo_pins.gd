class_name GeoPins
extends RefCounted
## Where a hand-laid area's spots really are on the Earth, for areas drawn
## out of true: Tenaya Lake is laid out like the Valley scenes, its far side
## (the lake, Olmsted Point's rim, the canyon) at the top though it really
## lies south of the Tioga Road, and the May Lake Road leaves its bottom edge
## going north. Without pins, Wayfinding.lonlat_of reads an area as
## north-up around its geo anchor, which puts those spots on the wrong side
## of the road on the park map and turns the edge signs around.
##
## data/park/geo_pins.json lists, per region, a few spots: pixel position
## (in the region) and real longitude/latitude. Between and around them a
## best-fit affine map (which can mirror) carries the rest, nudged so each
## pin lands exactly on its spot. Both ways: pixel -> lonlat (the map, the
## fog, the pin) and lonlat -> pixel (where a far landmark or a tracked
## stamp lies on screen, in the area's own picture).

const DATA := "res://data/park/geo_pins.json"

static var _pins := {}
static var _fits := {}
static var _loaded := false


static func has_pins(region_id: String) -> bool:
	_load()
	return _pins.has(region_id)


## The real spot of the pin called [param name] in [param region_id] (the
## place an area is named for), or Vector2.INF.
static func named_spot(region_id: String, name: String) -> Vector2:
	_load()
	for pin: Dictionary in _pins.get(region_id, []):
		if str(pin.get("name", "")) == name:
			return pin.lonlat
	return Vector2.INF


## Longitude/latitude of [param at] (pixels) in [param region_id].
static func lonlat_of(region_id: String, at: Vector2) -> Vector2:
	var fit: Dictionary = _fit(region_id)
	return _apply(fit.forward, fit.forward_rest, fit.pixels, at)


## Pixel in [param region_id] for [param lonlat].
static func local_of(region_id: String, lonlat: Vector2) -> Vector2:
	var fit: Dictionary = _fit(region_id)
	# fit in meters around the first pin, so the two axes weigh alike
	var meters := _meters(fit.origin, lonlat)
	var at := _apply(fit.back, fit.back_rest, fit.meters, meters)
	# then walk it in until lonlat_of gives the lonlat back, so the two
	# ways agree exactly
	var step: Transform2D = fit.back
	for i in 40:
		var miss := meters - _meters(fit.origin, lonlat_of(region_id, at))
		if miss.length() < 0.01:
			break
		at += step.basis_xform(miss)
	return at


## Is this area drawn with north toward the bottom of the screen (its far
## side, at the top, really lying south)?
static func north_is_down(region_id: String) -> bool:
	var fit: Dictionary = _fit(region_id)
	# where a step north (meters, +y) goes in pixels
	return (fit.back as Transform2D).basis_xform(Vector2(0, 1)).y > 0.0


## The pins of [param region_id]: [{at (px), lonlat}].
static func pins(region_id: String) -> Array:
	_load()
	return _pins.get(region_id, [])


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(DATA):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Could not read %s" % DATA)
		return
	for id: String in data.get("regions", {}):
		var list: Array = []
		for pin: Dictionary in data.regions[id]:
			list.append({"name": str(pin.get("name", "")), "at": Vector2(pin.at[0], pin.at[1]), "lonlat": Vector2(pin.lonlat[0], pin.lonlat[1])})
		if list.size() >= 3:
			_pins[id] = list


static func _fit(region_id: String) -> Dictionary:
	_load()
	if _fits.has(region_id):
		return _fits[region_id]
	var list: Array = _pins[region_id]
	var origin: Vector2 = list[0].lonlat
	var pixels: Array[Vector2] = []
	var meters: Array[Vector2] = []
	var lonlats: Array[Vector2] = []
	for pin: Dictionary in list:
		pixels.append(pin.at)
		lonlats.append(pin.lonlat)
		meters.append(_meters(origin, pin.lonlat))
	var forward := _affine(pixels, lonlats)
	var back := _affine(meters, pixels)
	var fit := {
		"origin": origin, "pixels": pixels, "meters": meters,
		"forward": forward, "forward_rest": _rests(forward, pixels, lonlats),
		"back": back, "back_rest": _rests(back, meters, pixels),
	}
	_fits[region_id] = fit
	return fit


static func _meters(origin: Vector2, lonlat: Vector2) -> Vector2:
	var per_lon := 111320.0 * cos(deg_to_rad(origin.y))
	return Vector2((lonlat.x - origin.x) * per_lon, (lonlat.y - origin.y) * 111320.0)


## Least-squares affine map from [param from] to [param to].
static func _affine(from: Array[Vector2], to: Array[Vector2]) -> Transform2D:
	# normal equations for [x y 1] -> u and -> v
	var m := [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0], [0.0, 0.0, 0.0]]
	var bu := [0.0, 0.0, 0.0]
	var bv := [0.0, 0.0, 0.0]
	for i in from.size():
		var r := [from[i].x, from[i].y, 1.0]
		for a in 3:
			for b in 3:
				m[a][b] += r[a] * r[b]
			bu[a] += r[a] * to[i].x
			bv[a] += r[a] * to[i].y
	var u := _solve3(m, bu)
	var v := _solve3(m, bv)
	return Transform2D(Vector2(u[0], v[0]), Vector2(u[1], v[1]), Vector2(u[2], v[2]))


static func _solve3(m: Array, b: Array) -> Array:
	var det := _det3(m)
	var out := [0.0, 0.0, 0.0]
	if absf(det) < 1e-12:
		return out
	for c in 3:
		var mc := [m[0].duplicate(), m[1].duplicate(), m[2].duplicate()]
		for r in 3:
			mc[r][c] = b[r]
		out[c] = _det3(mc) / det
	return out


static func _det3(m: Array) -> float:
	return m[0][0] * (m[1][1] * m[2][2] - m[1][2] * m[2][1]) \
		- m[0][1] * (m[1][0] * m[2][2] - m[1][2] * m[2][0]) \
		+ m[0][2] * (m[1][0] * m[2][1] - m[1][1] * m[2][0])


static func _rests(t: Transform2D, from: Array[Vector2], to: Array[Vector2]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in from.size():
		out.append(to[i] - t * from[i])
	return out


## The affine map, plus each pin's leftover blended in by inverse distance
## squared, so pins land exactly and far away the affine map carries on.
static func _apply(t: Transform2D, rests: Array[Vector2], from: Array[Vector2], at: Vector2) -> Vector2:
	var base := t * at
	var sum := Vector2.ZERO
	var weights := 0.0
	var scale := 0.0
	for p: Vector2 in from:
		scale = maxf(scale, p.distance_to(from[0]))
	# the leftovers fade out well past the pins
	var reach := maxf(scale, 1.0)
	for i in from.size():
		var d2 := at.distance_squared_to(from[i])
		if d2 < 1e-6:
			return base + rests[i]
		var w := 1.0 / d2
		sum += rests[i] * w
		weights += w
	var fade := 1.0 / (1.0 + pow(_nearest(from, at) / reach, 2.0))
	return base + sum / weights * fade


static func _nearest(from: Array[Vector2], at: Vector2) -> float:
	var best := INF
	for p: Vector2 in from:
		best = minf(best, p.distance_to(at))
	return best
