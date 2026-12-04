class_name GrayFox
extends Wanderer
## A gray fox out at night (GrayFoxes). It travels at a light trot, tail out
## straight behind; stops to nose in the leaf litter for beetles, mice and
## fallen fruit; and when it sees you it stops and looks straight back
## before it slips away. Painted on WildlifeSheet.

## Its trot, as frames: a step, the legs passing, the other step, passing.
const TROT := [0, 1, 2, 1]
const NOSE := 3
const LOOK := 4


func _init() -> void:
	super()
	eye_color = Color(0.75, 1.0, 0.55) # greenish-gold


func _draw() -> void:
	draw_shadow(18.0)
	var frame: int = TROT[int(steps * 9.0) % TROT.size()]
	match state:
		"watch":
			frame = LOOK
		"forage":
			frame = NOSE
	draw_sheet_frame("gray_fox", frame)
