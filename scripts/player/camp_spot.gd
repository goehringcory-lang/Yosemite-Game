class_name CampSpot
extends Node
## Open ground in front of you, in the evening, with the backpacking pack on:
## the player's fallback target after the fly rod (Player.get_target). Its
## action is "Make camp": a box says what's wrong with the spot by Leave No
## Trace (Backpacking.preview), and you sleep here or not (World.camp_out).

func get_prompt() -> String:
	return "Make camp"


func interact(player: Player) -> void:
	var world := player.get_tree().get_first_node_in_group("world")
	if world == null or world.region == null:
		return
	var at := player.global_position
	Lessons.did("camp", "make")
	var no := Backpacking.refusal(world.region, at)
	if no != "":
		DialogueBox.say_to(player, [{"speaker": "", "text": no}])
		return
	player.can_act = false
	var box := DialogueBox.open(player)
	# a fire is offered only beside a fire ring (Backpacking.choices), so
	# the choices are read by their words, not their place
	var options := Backpacking.choices(world.region, at)
	var choice := await box.choose(Backpacking.preview(world.region, at), options)
	box.close()
	player.can_act = true
	var picked: String = options[choice] if choice >= 0 and choice < options.size() else ""
	if picked == "Sleep here" or picked == Backpacking.FIRE_CHOICE:
		Sound.play("tent_pitch")
		world.camp_out(at, Backpacking.problems(world.region, at, picked == Backpacking.FIRE_CHOICE))
