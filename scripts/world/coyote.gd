class_name Coyote
extends Wanderer
## A coyote out hunting (Coyotes). It travels at a trot, tail low; stops in
## the grass with its head cocked, listening for a vole, then springs up and
## comes down on it nose and forepaws together (mousing); and when it sees
## you it stops and looks straight back, sizing you up, before it trots on.
## Painted on WildlifeSheet.

## Its trot, as frames: a step, the legs passing, the other step, passing.
const TROT := [0, 1, 2, 1]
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
	return state == "forage" and timer < POUNCE_TIME


func _draw() -> void:
	draw_shadow(22.0)
	var frame: int = TROT[int(steps * 9.0) % TROT.size()]
	var lift := 0.0
	match state:
		"watch":
			frame = LOOK
		"forage":
			frame = LISTEN
			if pouncing():
				frame = POUNCE
				lift = sin(clampf(timer / POUNCE_TIME, 0.0, 1.0) * PI) * POUNCE_HEIGHT
	draw_sheet_frame("coyote", frame, lift)
