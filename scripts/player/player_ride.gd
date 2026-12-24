class_name PlayerRide
extends Node2D
## Something the player rides instead of walking (a raft on the Merced, a
## bike). While they're on it ([method Player.start_ride]) it is a child of
## the player, and each tick it moves and draws them in place of the walk.

var player: Player


## Moves the player for this tick and picks how they're drawn.
func tick(_delta: float) -> void:
	pass


## What Use acts on while riding. [param found] is what it would be on foot,
## or null with nothing in reach.
func target(found: Node) -> Node:
	return found


## The player is getting off: put back whatever the ride changed.
func ended() -> void:
	pass
