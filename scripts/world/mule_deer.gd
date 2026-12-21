class_name MuleDeer
extends Wanderer
## A mule deer out grazing (Deer), or a spotted fawn at its mother's heels.
## Startled, it goes off in great bounds.

## The sprites (tools/wildlife/animals): a row per look (Deer.LOOKS). First
## the grown deer: eight frames of its walk, three grazing (nose down,
## reaching, an ear flicked back), three looking at you (ears out, one
## cocked, tail up), the four of its bound (gathered, pushing off, in the
## air, landing) and one standing. Then a spotted fawn: eight walking, one
## nosing the grass, and the four of its bound.
const SHEET := preload("res://assets/sprites/deer.png")
const FRAME := Vector2(56, 52)
const GRAZE := 8
const LOOK := 11
const BOUND := 14
const FAWN_WALK := 19
const FAWN_NOSE := 27
const FAWN_BOUND := 28
const WALK_FRAMES := 8
const BED := 32
const DRINKING := 33
const FAWN_BED := 35
## Pixels of ground a cycle of the walk covers.
const STRIDE := 14.8
const FAWN_STRIDE := 10.0
## Faster than this, it bounds.
const BOUND_SPEED := 80.0
## Grazing, it reaches for the next bite and now and then flicks an ear
## back; watching you, it cocks an ear, or flicks its tail up.
const FLICK_EVERY := 1.7
const FLICK_TIME := 0.35


func _init() -> void:
	super()
	eye_color = Color(0.88, 1.0, 0.8) # a pale green-white


func bounding() -> bool:
	return pace > BOUND_SPEED and (state == "leave" or state == "wander")


func _draw() -> void:
	var beat := int(age / FLICK_EVERY)
	var flick := fmod(age, FLICK_EVERY) < FLICK_TIME
	var frame := 0
	var lift := 0.0
	if bounding():
		# all four feet leave and land together. Gathered on the ground, then
		# up and over; the shadow shrinks under it as it rises.
		var phase := fposmod(steps * 2.2, PI) / PI
		var air := clampf((phase - 0.14) / 0.86, 0.0, 1.0)
		frame = 0 if phase < 0.14 else (1 if phase < 0.38 else (2 if phase < 0.76 else 3))
		frame += FAWN_BOUND if young else BOUND
		lift = (18.0 if young else 28.0) * air * (1.0 - air)
	elif resting():
		frame = FAWN_BED if young else BED
	elif drinking() and not young:
		frame = DRINKING + int(age * 2.5) % 2
	elif young:
		if state == "forage":
			frame = FAWN_NOSE
		elif state == "watch":
			frame = FAWN_WALK + 2
		else:
			frame = FAWN_WALK + stride_frame(FAWN_STRIDE, WALK_FRAMES)
	elif state == "forage":
		frame = GRAZE + (2 if flick else beat % 2)
	elif state == "watch":
		frame = LOOK + ((1 + beat % 2) if flick else 0)
	else:
		frame = stride_frame(STRIDE, WALK_FRAMES)
	GroundShadow.oval(self, Vector2.ZERO, (12.0 if young else 22.0) + lift * 0.4, 1.0 - lift * 0.07)
	draw_frame(SHEET, cell(frame, coat), lift)


## Frame [param frame] of row [param row] on the sheet.
static func cell(frame: int, row: int) -> Rect2:
	return Rect2(Vector2(frame, row) * FRAME, FRAME)
