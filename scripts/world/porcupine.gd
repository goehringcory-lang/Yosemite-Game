class_name Porcupine
extends Wanderer
## A porcupine (Porcupines): it waddles along, stops to nibble, and when you
## come near turns its back with its quills up and its tail lashing.
## Painted on WildlifeSheet.

const WADDLE := [0, 1, 2, 1]
const NIBBLE := 3
const LOOK := 4
const QUILLS := 5


func _init() -> void:
	super()
	eye_color = Color(1.0, 0.62, 0.35) # a dull orange-red


func _draw() -> void:
	draw_shadow(18.0)
	var frame: int = WADDLE[int(steps * 5.0) % WADDLE.size()]
	var sway := 0.0
	match state:
		"watch":
			# back turned, quills up, the tail lashing side to side
			frame = QUILLS if timer < 2.2 else LOOK
			sway = sin(age * 9.0) * 1.0 if frame == QUILLS else 0.0
		"forage":
			frame = NIBBLE
	draw_sheet_frame("porcupine", frame, 0.0, sway, frame == QUILLS)
