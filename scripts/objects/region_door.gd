class_name RegionDoor
extends StaticBody2D
## A gate or trail into another region, such as the Lamon Homestead.
## Interact to go there.

## Every door there is.
const GROUP := "region_doors"

@export var label := ""
@export var target_region := ""
@export var target_spawn := ""
## How long the walk takes, in game minutes. 0 for a gate.
@export var minutes := 0
## A seasonal closure in Park.SEASONAL (like "four_mile_trail") that shuts
## this way in winter. Empty if it's always open. The high country's
## ("tioga_road") opens to cross-country skis (SkiTouring).
@export var closure := ""
## A quest id: the way is only open once that quest is under way or done
## (the gap in the talus, which Clark sends you to at the very end).
@export var needs_quest := ""
## A hub id: the way is only open once that hub is unlocked (the trails up
## to Glacier Point open when you've climbed the Apron).
@export var needs_hub := ""
## Shown instead of going in while the way is locked.
@export_multiline var locked_text := ""


func _init() -> void:
	add_to_group(GROUP)


## Is the way open yet (its quest under way, its hub unlocked)?
## A story lock (needs_quest) holds even in the open world: the gap in the
## talus stays shut until Clark sends you in at the very end.
func is_unlocked() -> bool:
	if needs_quest != "" and not (QuestLog.active.has(needs_quest) or QuestLog.is_completed(needs_quest)):
		return false
	return Park.open_world or needs_hub == "" or Park.is_hub_unlocked(needs_hub)


func get_prompt() -> String:
	if not is_unlocked():
		return "Look at %s" % label
	return "Go to %s" % label


func interact(_player: Player) -> void:
	if not is_unlocked():
		get_tree().call_group("hud", "show_message", locked_text)
		Sound.play("ui_back", -6.0)
		return
	var world := get_tree().get_first_node_in_group("world")
	var leaving: bool = world != null and world.has_method("snow_lets_you_out") and world.call("snow_lets_you_out", target_region)
	if not SkiTouring.way_open(closure) and not leaving:
		get_tree().call_group("hud", "show_message", SkiTouring.shut_text(closure))
		Sound.play("ui_back", -6.0)
		return
	# Like driving, you must arrive by 1 AM.
	if minutes > 0 and GameClock.is_too_late_for(minutes):
		get_tree().call_group("hud", "show_message", "It's too late to start on the trail tonight.")
		Sound.play("ui_back", -6.0)
		return
	# a gate swings on its hinge; a trail's own steps are the trip's (TripSounds)
	if minutes == 0:
		Sound.play("door", -8.0, 0.06, 0.8)
	get_tree().call_group("world", "go_to_region", target_region, target_spawn, minutes, {"title": _trail_name(), "on_foot": true})


## "Mist Trail and Panorama Trail" from "Mist Trail and Panorama Trail, up to
## Glacier Point": the way's own name.
func _trail_name() -> String:
	return label.get_slice(",", 0).strip_edges()
