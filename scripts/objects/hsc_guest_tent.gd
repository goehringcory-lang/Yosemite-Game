class_name HscGuestTent
extends InfoSign
## A guest tent cabin at a High Sierra Camp: white canvas on a plank
## platform, two or four beds with wool blankets, a wood stove. In the camp
## season you can take a bed for the night (HighSierraCamps.stay, which
## sleeps you and wakes you at the camp); out of season the tents are struck
## and the platforms stand bare, so it reads like a sign.

## The camp's id in the High Sierra Camps registry (data/park/high_sierra_camps).
@export var camp_id := ""
## The marker you wake on if the registry isn't there to say.
@export var wake_spot := "camp"
## Said when the camp is closed (out of season).
@export_multiline var closed_text := ""


func _registry() -> Node:
	return get_node_or_null("/root/HighSierraCamps")


func _is_open() -> bool:
	var reg := _registry()
	if reg and reg.has_method("is_open"):
		return reg.is_open(camp_id)
	return GameClock.season == GameClock.Season.SUMMER


func get_prompt() -> String:
	return "Stay: %s" % title if _is_open() else "Look: %s" % title


func interact(player: Player) -> void:
	if not _is_open():
		var reg := _registry()
		if reg and reg.has_method("phase") and reg.phase(camp_id) == reg.SETTING_UP:
			DialogueBox.say_to(player, [{"speaker": "", "text": CampSetupCrew.tent_text(camp_id)}])
			return
		DialogueBox.say_to(player, [{"speaker": "", "text": closed_text if closed_text != "" else text}])
		return
	player.can_act = false
	var box := DialogueBox.open(player)
	var choice := await box.choose(text, ["Stay the night", "Not yet"])
	box.close()
	player.can_act = true
	if choice != 0:
		return
	var reg := _registry()
	if reg and reg.has_method("stay"):
		if reg.stay(camp_id, wake_spot):
			return
		DialogueBox.say_to(player, [{"speaker": "", "text": closed_text if closed_text != "" else text}])
		return
	get_tree().call_group("world", "sleep", false, wake_spot)
