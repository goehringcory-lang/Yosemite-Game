class_name Bighorn
extends Wanderer
## A Sierra Nevada bighorn ram (Bighorns). It picks its way along, stops to
## graze with its head down, and stares at you when you come near. Leaving
## in a hurry, it springs up and away. Painted on WildlifeSheet.

const WALK := [0, 1, 2, 1]
const GRAZE := 3
const LOOK := 4
const SPRING := 5


func _init() -> void:
	super()
	eye_color = Color(0.95, 1.0, 0.7)


func _draw() -> void:
	draw_shadow(22.0)
	var frame: int = WALK[int(steps * 7.0) % WALK.size()]
	var lift := 0.0
	match state:
		"watch":
			frame = LOOK
		"forage":
			frame = GRAZE
		"leave":
			if speed > 100.0:
				# bounding off: up on its hind legs every other stride
				frame = SPRING if int(steps * 3.0) % 2 == 0 else 0
				lift = absf(sin(steps * 3.0 * PI / 2.0)) * 5.0
	draw_sheet_frame("bighorn_sheep", frame, lift)
