class_name Bear
extends Wanderer
## A black bear out wandering (Bears), or a cub at its mother's heels.

## The sprites (tools/wildlife/animals): a row per coat (Bears.COATS). First
## the grown bear: eight frames of its walk, four rooting with its nose down,
## one looking at you, two with its nose up, testing the air, and the four of
## its lope. Then a cub: eight walking, one nose down, four loping.
const SHEET := preload("res://assets/sprites/bears.png")
const FRAME := Vector2(52, 36)
const ROOT := 8
const LOOK := 12
const SNIFF := 13
const LOPE := 15
const CUB_WALK := 19
const CUB_NOSE := 27
const CUB_LOPE := 28
const REST_FRAME := 32
const DRINKING := 33
const CUB_REST := 35
const WALK_FRAMES := 8
const LOPE_FRAMES := 4
## Pixels of ground a cycle of each gait covers.
const STRIDE := 13.8
const LOPE_STRIDE := 44.0
const CUB_STRIDE := 9.7
const CUB_LOPE_STRIDE := 30.0
## Faster than this, it lopes.
const LOPE_SPEED := 46.0
## Nose down, it roots about: shoving its nose along, pulling at the ground
## with a paw. Watching you, it lifts its nose to get your scent.
const ROOT_FRAMES := [0, 0, 1, 1, 3, 2, 1, 3]
const SNIFF_EVERY := 2.6
const SNIFF_TIME := 0.9


func _init() -> void:
	super()
	eye_color = Color(1.0, 0.72, 0.4) # amber


func _draw() -> void:
	draw_shadow(16.0 if young else 30.0)
	var frame := 0
	if resting():
		frame = CUB_REST if young else REST_FRAME
	elif drinking() and not young:
		frame = DRINKING + int(age * 2.5) % 2
	elif state == "forage":
		frame = CUB_NOSE if young else ROOT + int(ROOT_FRAMES[int(age * 3.0) % ROOT_FRAMES.size()])
	elif state == "watch":
		if young:
			frame = CUB_WALK + 2
		elif fmod(age, SNIFF_EVERY) < SNIFF_TIME:
			frame = SNIFF + int(age * 6.0) % 2
		else:
			frame = LOOK
	elif pace > LOPE_SPEED:
		frame = (CUB_LOPE if young else LOPE) + stride_frame(CUB_LOPE_STRIDE if young else LOPE_STRIDE, LOPE_FRAMES)
	else:
		frame = CUB_WALK + stride_frame(CUB_STRIDE, WALK_FRAMES) if young else stride_frame(STRIDE, WALK_FRAMES)
	draw_frame(SHEET, cell(frame, coat))


## Frame [param frame] of row [param row] on the sheet.
static func cell(frame: int, row: int) -> Rect2:
	return Rect2(Vector2(frame, row) * FRAME, FRAME)
