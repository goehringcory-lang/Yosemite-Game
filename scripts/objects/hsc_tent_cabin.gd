class_name HscTentCabin
extends StaticBody2D
## A guest tent cabin at a High Sierra Camp: four cots, a wood stove and a
## washbasin under the canvas. In the camp's season you can take a cot for
## the night (HighSierraCamps.stay, which sleeps you and wakes you in camp);
## out of season the camp is shut and the tent is laced closed.

## The camp's id in data/park/high_sierra_camps/.
@export var camp_id := "glen_aulin"
## The tent's number, painted on its plate.
@export var number := 1
## Where you wake if the camps registry isn't there to say.
@export var wake_spot := "camp"
## The camp's name for the prompts.
@export var camp_name := "Glen Aulin"


func get_prompt() -> String:
	return "Look in: Tent %d" % number


func interact(player: Player) -> void:
	var camps := get_node_or_null("/root/HighSierraCamps")
	var open := true
	if camps and camps.has_method("is_open"):
		open = camps.is_open(camp_id)
	if not open and camps and camps.phase(camp_id) == camps.SETTING_UP:
		DialogueBox.say_to(player, [{"speaker": "", "text": CampSetupCrew.tent_text(camp_id)}])
		return
	if not open:
		DialogueBox.say_to(player, [{"speaker": "", "text": "Tent %d is laced shut, its cots stacked and the stove cold. The %s camp only opens in the short summer, when the snow is gone and the mules can get through." % [number, camp_name]}])
		return
	player.can_act = false
	var box := DialogueBox.open(player)
	var note := "Tent %d: four cots with wool blankets, a little wood stove, a washbasin and a candle lantern. The river is loud through the canvas. Take a cot for the night?" % number
	var choice := await box.choose(note, ["Stay the night", "Not yet"])
	box.close()
	player.can_act = true
	if choice != 0:
		return
	if camps and camps.has_method("stay"):
		if not camps.stay(camp_id):
			DialogueBox.say_to(player, [{"speaker": "", "text": "The camp's full up tonight. The crew points you to the backpackers' camp up on the granite."}])
		return
	get_tree().call_group("world", "sleep", false, wake_spot)
