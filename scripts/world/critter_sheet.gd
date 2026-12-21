class_name CritterSheet
extends RefCounted
## The small flying and swimming things on assets/sprites/critters.png
## (painted by tools/wildlife/animals/insects.py): 24x24 cells, four to a
## row, one art pixel to a game pixel. Everything with a head faces right.
##
##   butterflies (rows 0 to 8): 0 wings spread, 1 half up, 2 nearly shut,
##                3 shut over its back, standing and sipping
##   dragonflies (9 to 12): 0 wings up, 1 down, 2 perched, wings flat
##   grasshoppers (13 to 15, by hindwing): 0 sitting, 1 and 2 in the air
##   bumblebee (16): two beats of its wings
##   bat (17): four
##   trout leaping (18 to 20): going out, level, going back in
##   trout holding under the water (21): four beats of the tail

const PATH := "res://assets/sprites/critters.png"
const CELL := 24.0
## The middle of an animal in the air, from its cell's top left.
const CENTER := Vector2(12, 12)
## Where a standing one's feet are, from its cell's top left.
const FEET := Vector2(12, 21)

const BUTTERFLIES := 9
const SIP := 3
const DRAGONS := {"darner": 9, "skimmer": 10, "high_darner": 11, "four_spot": 12}
const HOPPERS := {"meadow": 13, "red": 14, "yellow": 15}
const BEE := 16
const BAT := 17
const LEAPERS := {"rainbow_trout": 18, "brown_trout": 19, "brook_trout": 20}
const SHADOW_FISH := 21

static var _sheet: Texture2D = load(PATH) if ResourceLoader.exists(PATH) else null


static func sheet() -> Texture2D:
	if _sheet == null:
		_sheet = load(PATH)
	return _sheet


static func region(row: int, frame := 0) -> Rect2:
	return Rect2(frame * CELL, row * CELL, CELL, CELL)


## Draws [param frame] of [param row] on [param item] with [param pivot] (of
## the cell: CENTER or FEET) at [param at], mirrored when [param facing] is -1.
static func draw(item: CanvasItem, row: int, frame: int, at: Vector2, facing := 1, alpha := 1.0, pivot := CENTER) -> void:
	item.draw_set_transform(at.round(), 0.0, Vector2(facing, 1))
	item.draw_texture_rect_region(sheet(), Rect2(-pivot, Vector2(CELL, CELL)), region(row, frame), Color(1, 1, 1, alpha))
	item.draw_set_transform(Vector2.ZERO)


## The wingbeat of a butterfly at [param time] seconds into it: spread,
## half up, shut, half up.
static func flutter(time: float) -> int:
	return [0, 1, 2, 1][int(time * 14.0) % 4]
