class_name ThrowCheck
extends ClimbCheck
## A throw: crouch on your feet, spring past a row of holds and catch the big
## one above it. The spring loads for as long as you hold the key; let go with
## the leap long enough to land on the hold (the green). Let go early and you
## come up short; load it too far and your feet blow off.

## Loads this much a second (0 to 1), before the Timing assist.
const LOAD_SPEED := 0.95
## The green sits here for a hold straight above, and further out for one off
## to the side.
const CENTER := 0.64
const CENTER_SIDE := 0.06

## Let go before this and you just stand back up: a slip of the finger.
const CANCEL_BEFORE := 0.12

var charge := 0.0
var center := CENTER
var window := 0.24
var pace := 1.0


func _init(p_window: float, p_pace := 1.0, columns := 0) -> void:
	window = p_window
	pace = p_pace
	center = CENTER + CENTER_SIDE * absi(columns)


func step(delta: float, _held: Dictionary) -> void:
	if is_done():
		return
	elapsed += delta
	charge += LOAD_SPEED * pace * delta
	if charge >= 1.0:
		charge = 1.0
		_finish("slip", "over")


## You leap.
func let_go() -> void:
	if is_done():
		return
	if charge < CANCEL_BEFORE:
		_finish("cancel", "cancel")
		return
	var how := judge(charge, center, window)
	_finish(how, "caught" if how != "slip" else ("short" if charge < center else "over"))


func green_from() -> float:
	return center - window / 2.0


func green_to() -> float:
	return center + window / 2.0
