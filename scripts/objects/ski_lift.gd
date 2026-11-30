class_name SkiLift
extends InfoSign
## The loading ramp at the bottom of the Eagle chair at Badger Pass: ride up
## and ski down (SkiMinigame), in ski season and lift hours, with skis
## (SkiArea). Placed by Badger Pass's story overlay
## (scenes/story/content/badger_pass.tscn).

const MINIGAME := preload("res://scripts/ski/ski_minigame.gd")

## Runs skied on the last visit (for tests).
var last_runs := 0


func get_prompt() -> String:
	return "Ride: %s" % title


func interact(player: Player) -> void:
	player.can_act = false
	var box := DialogueBox.open(player)
	var closed := SkiArea.closed_reason()
	if closed != "":
		await box.say([{"speaker": "", "text": closed}])
		box.close()
		player.can_act = true
		return
	if not SkiArea.has_skis():
		var why := "No skis, no chair. "
		if Gear.count(SkiArea.SKIS) > 0:
			why += "Yours are on the rack back at camp."
		else:
			why += "The Nordic Center, by the lodge, rents and teaches. Ask Marit Solberg."
		await box.say([{"speaker": "", "text": why}])
		box.close()
		player.can_act = true
		return
	var choice := await box.choose(current_text(), ["Ride up the Eagle chair", "Not now"])
	box.close()
	if choice != 0:
		player.can_act = true
		return
	await ride(player)


## Opens the ski screen and waits for the player to come back down.
func ride(player: Player) -> void:
	var was_paused := GameClock.paused
	GameClock.paused = true
	var minigame: SkiMinigame = MINIGAME.new()
	player.get_tree().root.add_child(minigame)
	ScreenWipe.attach(minigame)
	await minigame.finished
	last_runs = minigame.runs
	var spent := minigame.minutes()
	GameClock.paused = was_paused
	player.can_act = true
	if spent > 0:
		GameClock.advance_minutes(spent)
