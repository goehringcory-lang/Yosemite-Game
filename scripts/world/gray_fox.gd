class_name GrayFox
extends Wanderer
## A gray fox out at night (GrayFoxes). It travels at a light trot, tail out
## straight behind; stops to nose in the leaf litter for beetles, mice and
## fallen fruit; and when it sees you it stops and looks straight back
## before it slips away. Painted on WildlifeSheet.

## Pixels of ground its trot and its gallop cover a cycle, and the pace it
## breaks into a gallop at.
const TROT_STRIDE := 14.7
const GALLOP_STRIDE := 44.0
const GALLOP_SPEED := 48.0
const NOSE := 3
const LOOK := 4


func _init() -> void:
	super()
	eye_color = Color(0.75, 1.0, 0.55) # greenish-gold


func _draw() -> void:
	draw_shadow(18.0)
	var frame := travel_frame(TROT_STRIDE, GALLOP_STRIDE, GALLOP_SPEED)
	match state:
		"watch":
			frame = LOOK
		"forage":
			frame = NOSE
	if idle_frame() >= 0:
		frame = idle_frame()
	draw_sheet_frame("gray_fox", frame)
