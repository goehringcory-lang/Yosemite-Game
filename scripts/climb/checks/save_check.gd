class_name SaveCheck
extends ClimbCheck
## Your hands slip and the feet cut loose: one last chance to stay on. The
## arrows show which limb to put back on the rock, in order: Left for the left
## foot, Right for the right foot, Up for the hand. Get them all on before
## your grip opens and you hold it; fumble one and you lose time.
##
## You get one a pitch (ClimbState.can_save). It turns a fall into a story.

## Seconds your one hand holds, and what a wrong arrow takes off it.
const SECONDS := 2.6
const FUMBLE := 0.4
## Done with this share of the time left, it's a perfect catch.
const PERFECT_LEFT := 0.5
const MOVES := ["left", "right", "up"]

## The arrows still to press are prompts[done] onward.
var prompts: Array[String] = []
var done := 0
## How long ago the last wrong arrow was, for the shake.
var fumbled := 99.0


## [param room] and [param pace] are the Timing assist's; [param seed] picks
## the order the limbs go back on. The hand always comes last.
func _init(room := 1.0, pace := 1.0, seed := 0) -> void:
	var feet: Array[String] = ["left", "right"]
	if seed % 2 == 1:
		feet.reverse()
	prompts = [feet[0], feet[1], "up"]
	time_total = SECONDS * room / maxf(pace, 0.1)
	time_left = time_total


func step(delta: float, _held: Dictionary) -> void:
	if is_done():
		return
	elapsed += delta
	fumbled += delta
	time_left -= delta
	if time_left <= 0.0:
		_finish("slip", "time")


func press(action: String) -> void:
	if is_done() or not action in MOVES:
		return
	if action != next():
		fumbled = 0.0
		time_left -= FUMBLE
		events.append({"type": "miss"})
		return
	done += 1
	events.append({"type": "limb", "limb": action})
	if done >= prompts.size():
		_finish("perfect" if time_left >= time_total * PERFECT_LEFT else "good", "held")


## The arrow to press now, "" once they're all on.
func next() -> String:
	return prompts[done] if done < prompts.size() else ""


## True once the limb that goes back on with [param action] is on.
func is_on(action: String) -> bool:
	return prompts.find(action) < done
