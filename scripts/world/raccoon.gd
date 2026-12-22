class_name Raccoon
extends Wanderer
## A raccoon out at night (Raccoons): it ambles along with its humped back,
## stops to feel about for food, washes it at the water, and sits up to look
## at you. Painted on WildlifeSheet.

## Pixels of ground its walk and its lope cover a cycle, and the pace it
## breaks into a lope at.
const WALK_STRIDE := 10.0
const LOPE_STRIDE := 30.0
const LOPE_SPEED := 46.0
const NOSE := 3
const LOOK := 4
const SIT := 5
const NOSE_AGAIN := 6


func _init() -> void:
	super()
	eye_color = Color(1.0, 0.95, 0.6) # a bright yellow


func _draw() -> void:
	draw_shadow(20.0)
	var frame := travel_frame(WALK_STRIDE, LOPE_STRIDE, LOPE_SPEED)
	match state:
		"watch":
			frame = SIT if timer > 0.9 else LOOK
		"forage":
			frame = NOSE if fmod(age, 0.8) < 0.4 else NOSE_AGAIN
	if drinking():
		# washing, both hands going
		frame = WildlifeSheet.DRINK if fmod(age, 0.6) < 0.3 else WildlifeSheet.EXTRA
	elif resting():
		frame = WildlifeSheet.REST
	draw_sheet_frame("raccoon", frame)
