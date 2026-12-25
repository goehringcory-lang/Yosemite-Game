class_name RideChoice
extends Node2D
## What Use does right now, afloat: pull over, push off, look up, pick
## something out of the water (RaftRide.target sets it). The HUD puts its
## words over this, clear of everyone's heads.

var prompt := ""
var act := Callable()


func offer(what: String, does: Callable) -> RideChoice:
	prompt = what
	act = does
	return self


func get_prompt() -> String:
	return prompt


func interact(_player: Player) -> void:
	if act.is_valid():
		await act.call()
