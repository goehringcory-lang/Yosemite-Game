class_name RiverChart
extends RefCounted
## The Merced from Stoneman Bridge to Sentinel Beach as a raft feels it: where
## the painted water ends, which way it runs and how fast, and what the bank is
## made of. Everything is asked for in the Valley's one frame (ValleyAtlas), so
## the river runs on across the areas' edges.
##
## tools/raft/river_chart.py works it out from the painted grounds and says
## what is in the picture. Run it again whenever one of those is painted again.

const PATH := "res://data/raft/river_chart.png"
## One texel is this many px, and the first one's corner is at ORIGIN.
const CELL := 4.0
const ORIGIN := Vector2(-2096, 1440)
## What the river's usual pace is in the picture.
const PACE := 50.0
## What a bank is made of.
enum Bank { GRASS, SAND, ROCK }

static var _data := PackedByteArray()
static var _wide := 0
## Rows in each of the chart's two halves.
static var _tall := 0


static func _load() -> void:
	if _wide > 0:
		return
	var image: Image = load(PATH)
	image = image.duplicate()
	image.convert(Image.FORMAT_RGB8)
	_wide = image.get_width()
	_tall = image.get_height() / 2
	_data = image.get_data()


## The stretch of the Valley's frame the chart covers.
static func bounds() -> Rect2:
	_load()
	return Rect2(ORIGIN, Vector2(_wide, _tall) * CELL)


## The current at [param at]: which way it runs, 1 long at the river's usual
## pace, longer in the narrows and shorter in the pools.
static func current(at: Vector2) -> Vector2:
	var v := _between(at, 0)
	return Vector2(v.x - 128.0, v.y - 128.0) / PACE


## How far [param at] is from the bank in px: above 0 out on the water, below
## 0 on dry land.
static func to_bank(at: Vector2) -> float:
	return _between(at, 0).z - 128.0


## The way off the nearest bank and out toward the middle, 1 long (zero where
## it's as far to either side).
static func off_bank(at: Vector2) -> Vector2:
	var step := CELL * 1.5
	var way := Vector2(to_bank(at + Vector2(step, 0)) - to_bank(at - Vector2(step, 0)),
			to_bank(at + Vector2(0, step)) - to_bank(at - Vector2(0, step)))
	return way.normalized()


## What the bank nearest [param at] is: a Bank.
static func bank(at: Vector2) -> Bank:
	_load()
	var cell := _cell(at)
	return _data[((_tall + cell.y) * _wide + cell.x) * 3] as Bank


## How much of the bank within reach of [param at] is sand, 0 to 1.
static func sand(at: Vector2) -> float:
	return _between(at, 1).y / 255.0


## How wide the river is at [param at], in px.
static func width(at: Vector2) -> float:
	return _between(at, 1).z


static func _cell(at: Vector2) -> Vector2i:
	var p := (at - ORIGIN) / CELL
	return Vector2i(clampi(floori(p.x), 0, _wide - 1), clampi(floori(p.y), 0, _tall - 1))


## The chart's three numbers at [param at] in its top (0) or bottom (1) half,
## blended between the texels round it.
static func _between(at: Vector2, half: int) -> Vector3:
	_load()
	var p := (at - ORIGIN) / CELL - Vector2(0.5, 0.5)
	var x := clampi(floori(p.x), 0, _wide - 2)
	var y := clampi(floori(p.y), 0, _tall - 2)
	var fx := clampf(p.x - x, 0.0, 1.0)
	var fy := clampf(p.y - y, 0.0, 1.0)
	var i := ((half * _tall + y) * _wide + x) * 3
	var below := i + _wide * 3
	var top := Vector3(_data[i], _data[i + 1], _data[i + 2]).lerp(
			Vector3(_data[i + 3], _data[i + 4], _data[i + 5]), fx)
	var low := Vector3(_data[below], _data[below + 1], _data[below + 2]).lerp(
			Vector3(_data[below + 3], _data[below + 4], _data[below + 5]), fx)
	return top.lerp(low, fy)
