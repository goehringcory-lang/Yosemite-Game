class_name Bighorn
extends Wanderer
## A Sierra Nevada bighorn ram (Bighorns). It picks its way along, stops to
## graze with its head down, and stares at you when you come near. Leaving
## in a hurry, it springs up and away. Painted on WildlifeSheet.

## Pixels of ground its walk and its bound cover a cycle, and the pace it
## goes bounding off at.
const WALK_STRIDE := 12.3
const BOUND_STRIDE := 42.0
const BOUND_SPEED := 48.0
const GRAZE := 3
const LOOK := 4


func _init() -> void:
	super()
	eye_color = Color(0.95, 1.0, 0.7)


func _draw() -> void:
	draw_shadow(22.0)
	var frame := WildlifeSheet.CYCLE + stride_frame(WALK_STRIDE, WildlifeSheet.WALK_FRAMES)
	var lift := 0.0
	match state:
		"watch":
			frame = LOOK
		"forage":
			frame = GRAZE
		"leave":
			if pace > BOUND_SPEED:
				# bounding off: up on its hind legs, over, and down
				frame = WildlifeSheet.GALLOP + stride_frame(BOUND_STRIDE, 3)
				lift = sin(fposmod(travelled / BOUND_STRIDE, 1.0) * PI) * 5.0
	if idle_frame() >= 0:
		frame = idle_frame()
		lift = 0.0
	draw_sheet_frame("bighorn_sheep", frame, lift)
