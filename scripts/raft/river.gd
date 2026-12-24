class_name River
extends RefCounted
## The Merced this summer: how high it runs, how fast, what stands in it, and
## when rafts may go. Places are in the Valley's one frame (ValleyAtlas), like
## the chart (RiverChart).
##
## data/raft/river.json holds what stands in the river, and the beaches and
## bridges along it: see [method _load].

const PATH := "res://data/raft/river.json"
## Rafts go only with the Pohono Bridge gage under this many feet at 8 AM (the
## park's own rule, nps.gov/yose/planyourvisit/boating.htm).
const TOO_HIGH := 7.0
## The gage at the height of the melt, and once it's done.
const GAGE_HIGH := 7.2
const GAGE_LOW := 1.7
## How fast the river runs at its usual pace, in px a second: lazy at the end
## of August, quick in early June.
const PACE_LOW := 30.0
const PACE_HIGH := 60.0
## The first raft out and the last, and the last shuttle back (hours).
const FIRST_RAFT := 10.0
const LAST_RAFT := 15.0
const LAST_SHUTTLE := 18.0
## Going round a rock, the water starts to part this many px off it.
const PILLOW := 12.0
## The channel is worked out every so many px (see [method lane]).
const LANE_STEP := 24.0

## What stands in the river. The current parts round a ROCK or a PIER and
## takes a raft with it. It runs straight on through a LOG's branches, and a
## BAR of gravel lets a raft up onto it.
enum Kind { ROCK, LOG, PIER, BAR }


## One thing in the river: round ([member to] the same as [member at]) or long.
class Snag:
	var id := ""
	var kind := Kind.ROCK
	var at := Vector2.ZERO
	var to := Vector2.ZERO
	## Half its width, in px.
	var r := 0.0
	## It only shows with the gage below this (a bar drying out in July).
	var below := 99.0
	## Its picture (RiverDressing), if it has one of its own.
	var art := ""

	func middle() -> Vector2:
		return (at + to) * 0.5

	## The point of it nearest [param p].
	func nearest(p: Vector2) -> Vector2:
		return at if at == to else Geometry2D.get_closest_point_to_segment(p, at, to)


static var _snags: Array[Snag] = []
## Area -> its part of [member _snags].
static var _snags_by_area := {}
static var _data := {}
## The channel worked out so far: column -> y, for the snags of _lane_gage.
static var _lane := {}
static var _lane_gage := -1.0
## A gage to go by in place of today's (tests, pictures), or below 0 for none.
static var pinned_gage := -1.0


static func _load() -> void:
	if not _data.is_empty():
		return
	_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	for entry: Dictionary in _data.snags:
		var snag := Snag.new()
		snag.id = entry.get("id", "")
		snag.kind = Kind[(entry.kind as String).to_upper()]
		snag.at = Vector2(entry.at[0], entry.at[1])
		snag.to = Vector2(entry.to[0], entry.to[1]) if entry.has("to") else snag.at
		snag.r = entry.r
		snag.below = entry.get("below", 99.0)
		snag.art = entry.get("art", "")
		_snags.append(snag)


## The gage at the Pohono Bridge this morning, in feet (or on another day).
static func gage(season := -1, day := -1) -> float:
	if pinned_gage >= 0.0 and season < 0:
		return pinned_gage
	return snappedf(lerpf(GAGE_LOW, GAGE_HIGH, Seasons.snowmelt(season, day)), 0.1)


## The days rafts go, [first, last] as [season, day]: from the first summer
## morning the river's low enough till the rental packs up for the year.
static func open_days() -> Array:
	var first := 1
	while first < GameClock.DAYS_PER_SEASON and gage(GameClock.Season.SUMMER, first) >= TOO_HIGH:
		first += 1
	return [[GameClock.Season.SUMMER, first], [GameClock.Season.SUMMER, GameClock.DAYS_PER_SEASON]]


## 0 for the slow end of August to 1 for the height of the melt.
static func high() -> float:
	return clampf(inverse_lerp(GAGE_LOW, GAGE_HIGH, gage()), 0.0, 1.0)


## The river's usual pace today, in px a second.
static func pace() -> float:
	return lerpf(PACE_LOW, PACE_HIGH, pow(high(), 0.8))


## Everything standing in the river at today's level.
static func snags() -> Array[Snag]:
	_load()
	var level := gage()
	return _snags.filter(func(snag: Snag) -> bool: return level < snag.below)


## Everything the data has, under water today or not.
static func all_snags() -> Array[Snag]:
	_load()
	return _snags


## The ones that stand in [param region_id].
static func snags_in(region_id: String) -> Array:
	_load()
	if _snags_by_area.is_empty():
		for snag in _snags:
			(_snags_by_area.get_or_add(home_of(snag.middle()), []) as Array).append(snag)
	return _snags_by_area.get(region_id, [])


## The Valley area [param at] belongs to: the one it lies deepest in, where
## two overlap. "" for none.
static func home_of(at: Vector2) -> String:
	var best := ""
	var most := 0.0
	for id: String in ValleyAtlas.ids():
		var box := Rect2(ValleyAtlas.pos(id), ValleyAtlas.rect_in(id, id).size)
		var deep := minf(minf(at.x - box.position.x, box.end.x - at.x), minf(at.y - box.position.y, box.end.y - at.y))
		if deep > most:
			most = deep
			best = id
	return best


## The current at [param at] in px a second, parting round the rocks and piers
## in [param near].
static func current(at: Vector2, near: Array[Snag], usual: float) -> Vector2:
	var flow := RiverChart.current(at) * usual
	for snag in near:
		if snag.kind != Kind.ROCK and snag.kind != Kind.PIER:
			continue
		var off := at - snag.nearest(at)
		var a := snag.r + PILLOW
		var far := maxf(off.length(), a * 0.8)
		if far > a * 4.0:
			continue
		var out := off.normalized()
		flow -= (2.0 * flow.dot(out) * out - flow) * (a * a) / (far * far)
	return flow


## The y of the best way down at [param x]: the middle of the widest water
## between the banks and whatever stands in it. The rafts nobody at the keys
## is steering keep to it.
static func lane(x: float) -> float:
	var level := gage()
	if level != _lane_gage:
		_lane_gage = level
		_lane.clear()
	var column := roundi(x / LANE_STEP)
	if not _lane.has(column):
		_lane[column] = _widest(column * LANE_STEP)
	return _lane[column]


static func _widest(x: float) -> float:
	var box := RiverChart.bounds()
	var near := snags().filter(func(snag: Snag) -> bool:
		return x > minf(snag.at.x, snag.to.x) - 50.0 - snag.r and x < maxf(snag.at.x, snag.to.x) + 50.0 + snag.r)
	var best := 0.0
	var best_y := box.get_center().y
	var from := 0.0
	var free := false
	for y in range(int(box.position.y), int(box.end.y), 6):
		var p := Vector2(x, y)
		var clear := RiverChart.to_bank(p) > 3.0
		if clear:
			for snag: Snag in near:
				# as near as it comes over the raft's own length
				var close := Vector2(clampf(snag.nearest(p).x, x - 34.0, x + 34.0), y)
				if snag.nearest(close).distance_to(close) < snag.r + 3.0:
					clear = false
					break
		if clear and not free:
			from = y
		elif free and not clear and y - from > best:
			best = y - from
			best_y = (y + from) * 0.5
		free = clear
	return best_y


## The beaches with names: {"id", "name", "south": which bank, "x": [from, to]}.
static func beaches() -> Array:
	_load()
	return _data.get("beaches", [])


## The named beach at [param at], or {} for sand nobody named.
static func beach_at(at: Vector2) -> Dictionary:
	var south := RiverChart.off_bank(at).y < 0.0
	for beach: Dictionary in beaches():
		if at.x >= float(beach.x[0]) - 30.0 and at.x <= float(beach.x[1]) + 30.0 and beach.south == south:
			return beach
	return {}


static func bridges() -> Array:
	_load()
	return _data.get("bridges", [])


## What there is to look up at from the water: {"id", "name", "x": [from, to]}
## (RaftSights has the views).
static func sights() -> Array:
	_load()
	return _data.get("sights", [])


## Where whoever's along has something to say: {"id", "x"}, on the way down.
static func places() -> Array:
	_load()
	return _data.get("places", [])


## Why no raft goes out now, in the stand's words, or "" when they're going.
static func closed_reason() -> String:
	if GameClock.season != GameClock.Season.SUMMER:
		return "season"
	if gage() >= TOO_HIGH:
		return "high"
	if Storm.electric() or Storm.rain() > 0.35:
		return "storm"
	var hour := GameClock.minutes / 60.0
	if hour < FIRST_RAFT:
		return "early"
	if hour >= LAST_RAFT:
		return "late"
	return ""
