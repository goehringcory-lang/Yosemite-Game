class_name Porcupine
extends Wanderer
## A porcupine (Porcupines): it waddles along, stops to nibble, and when you
## come near turns its back with its quills up and its tail lashing.
## Painted on WildlifeSheet.

## Pixels of ground a cycle of its waddle covers.
const WADDLE_STRIDE := 7.5
const NIBBLE := 3
const CHEW := 6
const LOOK := 4
const QUILLS := 5


func _init() -> void:
	super()
	eye_color = Color(1.0, 0.62, 0.35) # a dull orange-red


func _draw() -> void:
	draw_shadow(18.0)
	var frame := WildlifeSheet.CYCLE + stride_frame(WADDLE_STRIDE, WildlifeSheet.WALK_FRAMES)
	var sway := 0.0
	var turned := false
	match state:
		"watch":
			# back turned, quills up, the tail lashing side to side
			frame = QUILLS if timer < 2.2 else LOOK
			sway = sin(age * 9.0) * 1.0 if frame == QUILLS else 0.0
		"forage":
			frame = NIBBLE if fmod(age, 0.7) < 0.35 else CHEW
	if frame == QUILLS:
		turned = true
		if int(age * 7.0) % 2 == 1:
			frame = WildlifeSheet.EXTRA
	if idle_frame() >= 0:
		frame = idle_frame()
	draw_sheet_frame("porcupine", frame, 0.0, sway, turned)
