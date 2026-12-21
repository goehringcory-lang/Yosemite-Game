class_name GreatGrayOwl
extends Wanderer
## A great gray owl (Owls). Wandering or leaving, it glides low over the
## grass with slow beats of its broad wings; foraging, it
## has dropped onto a vole and sits in the grass, turning its face about to
## listen; watching, it looks at you. Painted on WildlifeSheet.

const SIT := 0
const LISTEN := 1
const PLUNGE := 4
const BLINK := 5
## Wingbeats a second: slow and deep.
const BEATS := 1.3
## How high it flies over the grass.
const FLY_HEIGHT := 12.0
## How long the drop onto a vole shows.
const PLUNGE_TIME := 0.5

var _state_was := ""
var _in_state := 0.0



func _init() -> void:
	super()
	eye_color = Color(0, 0, 0, 0) # an owl has no mirror behind its eyes

func _process(delta: float) -> void:
	if state != _state_was:
		_state_was = state
		_in_state = 0.0
	_in_state += delta


func flying() -> bool:
	return state == "wander" or state == "leave"


func _draw() -> void:
	if flying():
		# a soft shadow on the grass under it, the owl a little above
		draw_rect(Rect2(-9, -3, 18, 3), Color(0, 0, 0, 0.12))
		var frame := WildlifeSheet.CYCLE + int(age * BEATS * WildlifeSheet.FLY_FRAMES) % WildlifeSheet.FLY_FRAMES
		WildlifeSheet.draw(self, "great_gray_owl", frame, Vector2(0, -FLY_HEIGHT + 16.0), facing)
		return
	draw_shadow(14.0)
	var frame := SIT
	if state == "forage":
		if _in_state < PLUNGE_TIME:
			frame = PLUNGE
		elif fmod(_in_state, 2.4) > 1.2:
			frame = LISTEN
	if frame == SIT and fmod(age, 3.7) < 0.16:
		frame = BLINK
	WildlifeSheet.draw(self, "great_gray_owl", frame, Vector2.ZERO, facing)
