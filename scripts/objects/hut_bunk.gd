class_name HutBunk
extends Node2D
## A bunk you can take for the night in a winter hut (WinterHuts). It stands
## at the foot of a bunk that is part of the room, and draws nothing itself.

## The hut's id in WinterHuts.HUTS.
@export var hut := ""
## The marker to wake up on.
@export var wake_spot := "bunk"


func get_prompt() -> String:
	return "Sleep: %s" % str(WinterHuts.HUTS[hut].short) if WinterHuts.is_open() else "Look at the bunk"


func interact(player: Player) -> void:
	if not WinterHuts.is_open():
		DialogueBox.say_to(player, [{"speaker": "", "text": "The mattresses are rolled and tied for the season. The bunks are for winter."}])
		return
	player.can_act = false
	var box := DialogueBox.open(player)
	var choice := await box.choose(str(WinterHuts.HUTS[hut].ask), ["Stay the night", "Not yet"])
	box.close()
	player.can_act = true
	if choice == 0:
		WinterHuts.stay(hut, wake_spot)
