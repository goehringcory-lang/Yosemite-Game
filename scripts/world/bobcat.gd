class_name Bobcat
extends Wanderer
## A bobcat out hunting (Bobcats). Walking, it pads along; foraging, it
## crouches low and creeps, then pounces at the end; watching, it freezes
## and looks straight at you. Painted on WildlifeSheet.

## Pixels of ground its walk and its gallop cover a cycle, and the pace it
## breaks into a gallop at.
const WALK_STRIDE := 13.5
const GALLOP_STRIDE := 46.0
const GALLOP_SPEED := 44.0
const STALK := 3
const LOOK := 4
const POUNCE := 5
## How long the pounce lasts, at the end of a stalk.
const POUNCE_TIME := 0.35



func _init() -> void:
	super()
	eye_color = Color(0.8, 1.0, 0.45) # green-gold

func _draw() -> void:
	draw_shadow(22.0)
	var frame := travel_frame(WALK_STRIDE, GALLOP_STRIDE, GALLOP_SPEED)
	var lift := 0.0
	match state:
		"watch":
			frame = LOOK
		"forage":
			# creeping up on a vole, a slow step at a time, then the spring
			frame = STALK if fmod(age, 1.6) < 0.8 else WildlifeSheet.EXTRA
			if timer < POUNCE_TIME and act == "feed":
				frame = POUNCE
				lift = sin(clampf(timer / POUNCE_TIME, 0.0, 1.0) * PI) * 6.0
	if idle_frame() >= 0:
		frame = idle_frame()
		lift = 0.0
	draw_sheet_frame("bobcat", frame, lift)
