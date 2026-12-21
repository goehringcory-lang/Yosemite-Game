class_name Coyote
extends Wanderer
## A coyote out hunting (Coyotes). It travels at a trot, tail low; stops in
## the grass with its head cocked, listening for a vole, then springs up and
## comes down on it nose and forepaws together (mousing); and when it sees
## you it stops and looks straight back, sizing you up, before it trots on.
## Painted on WildlifeSheet.

## Pixels of ground its trot and its gallop cover a cycle, and the pace it
## breaks into a gallop at.
const TROT_STRIDE := 18.4
const GALLOP_STRIDE := 54.0
const GALLOP_SPEED := 60.0
const LISTEN := 3
const POUNCE := 4
const LOOK := 5
## How long the pounce lasts, at the end of a listen, and how high it goes.
const POUNCE_TIME := 0.5
const POUNCE_HEIGHT := 9.0


## True while it's in the air over a vole.

func _init() -> void:
	super()
	eye_color = Color(0.95, 0.95, 0.55) # yellow-green

func pouncing() -> bool:
	return state == "forage" and act == "feed" and timer < POUNCE_TIME


func _draw() -> void:
	draw_shadow(22.0)
	var frame := travel_frame(TROT_STRIDE, GALLOP_STRIDE, GALLOP_SPEED)
	var lift := 0.0
	match state:
		"watch":
			frame = LOOK
		"forage":
			frame = LISTEN
			if pouncing():
				frame = POUNCE
				lift = sin(clampf(timer / POUNCE_TIME, 0.0, 1.0) * PI) * POUNCE_HEIGHT
	if idle_frame() >= 0:
		frame = idle_frame()
		lift = 0.0
	draw_sheet_frame("coyote", frame, lift)
