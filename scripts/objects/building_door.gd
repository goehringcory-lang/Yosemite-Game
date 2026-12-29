class_name BuildingDoor
extends RegionDoor
## The front door of a building you can go into, or a door between two of its
## rooms. Unlike a gate it has no picture of its own (the building is drawn
## with its door) and nothing solid: face the door and interact to go in.
## The building's doors are placed by tools/hubs/build_interiors.gd in
## scenes/story/doors/<region>.tscn.

## Opening hours, in 24-hour time, from [member open_hour] up to (not
## including) [member close_hour]. The defaults never close.
@export_range(0, 24) var open_hour := 0
@export_range(0, 24) var close_hour := 24
## The spot outside this door, when it isn't the one the room's way out leads
## to (a building's second door into the same lobby): leaving the room puts
## you back here, by the door you came in.
@export var exit_spawn := ""
## The part of the year this door is a way in. The ski huts take guests in
## winter (WinterHuts); Glacier Point's snack stand becomes one of them, so
## one doorstep has two doors and only one of them there at a time.
enum Opens { ALL_YEAR, WINTER, NOT_WINTER }
@export var opens := Opens.ALL_YEAR

## Standing in front of a door, the door wins over the building's own sign
## (see Player.get_target).
var interact_priority := 1


func _ready() -> void:
	if opens != Opens.ALL_YEAR:
		GameClock.day_started.connect(func(_day: int, _season: int, _year: int) -> void: _refresh_season())
		_refresh_season()


## Back from a region World kept aside, perhaps in another season.
func _enter_tree() -> void:
	if opens != Opens.ALL_YEAR and is_node_ready():
		_refresh_season()


func in_season() -> bool:
	return opens == Opens.ALL_YEAR or (opens == Opens.WINTER) == WinterHuts.is_open()


## Out of season there is no door to reach, only the building's own sign.
func _refresh_season() -> void:
	var reach := get_node_or_null("Hitbox") as Area2D
	if reach:
		reach.set_deferred("collision_layer", 4 if in_season() else 0)


func get_prompt() -> String:
	if not is_unlocked():
		return "Look at %s" % label
	return "Enter: %s" % label


func is_open_now() -> bool:
	return GameClock.hour >= open_hour and GameClock.hour < close_hour


func interact(player: Player) -> void:
	if is_unlocked() and not is_open_now():
		get_tree().call_group("hud", "show_message", "%s is closed. It's open from %s to %s." % [label,
			RegionExit._clock_text(open_hour), RegionExit._clock_text(close_hour)])
		Sound.play("ui_back", -6.0)
		return
	if is_unlocked():
		get_tree().call_group("world", "remember_door", self)
		if not target_region.contains("cave"):
			Sound.play("door", -4.0, 0.06)
	super.interact(player)
