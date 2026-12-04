class_name HscBed
extends Node2D
## A guest's bed in a High Sierra Camp tent cabin (HighSierraCamps): put one
## at a cabin's door. In season you can take a bed for the night and wake in
## camp; out of season the cabins are struck and it says so. It draws
## nothing: the cabin itself is the camp's own art.

## The camp's id ("glen_aulin", "vogelsang", ...).
@export var camp_id := ""
## The marker to wake up on; "" for the camp's "camp" marker.
@export var wake_spot := ""
## What it says when the camp is closed; "" for the usual line.
@export_multiline var closed_text := ""


func _camp_name() -> String:
	var info: Dictionary = HighSierraCamps.info(camp_id)
	return str(info.get("short", info.get("name", "the camp")))


func get_prompt() -> String:
	if not HighSierraCamps.is_open(camp_id):
		return "Look at the tent cabin"
	return "Sleep: %s tent cabin" % _camp_name()


func interact(player: Player) -> void:
	if HighSierraCamps.phase(camp_id) == HighSierraCamps.SETTING_UP:
		DialogueBox.say_to(player, [{"speaker": "", "text": CampSetupCrew.tent_text(camp_id)}])
		return
	if not HighSierraCamps.is_open(camp_id):
		var text := closed_text if closed_text != "" else \
				"The canvas is off the frame and the cots are stacked and tied under a tarp. %s is closed for the season; the crew packed out with the last mule string." % _camp_name()
		DialogueBox.say_to(player, [{"speaker": "", "text": text}])
		return
	player.can_act = false
	var box := DialogueBox.open(player)
	var ask := "A canvas tent cabin with a wood stove, a cot made up with clean sheets and wool blankets, and a candle lantern. Stay the night at %s? Dinner's in the dining tent, breakfast at seven." % _camp_name()
	# come for the Guardian's Rounds page after the manager has turned in
	if GuardianRounds.has_crew_talk("hsc_%s_manager" % camp_id) and not GuardianRounds.managers_up():
		ask += " The manager's light is out, but the page will keep till breakfast."
	var choice := await box.choose(ask, ["Stay the night", "Not yet"])
	box.close()
	player.can_act = true
	if choice == 0:
		HighSierraCamps.stay(camp_id, wake_spot)
