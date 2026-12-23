class_name RoomLight
extends CanvasModulate
## Evening indoors, on High graphics: as the day outside fades the room dims
## to a warm low light, and its lamps, stoves and hearths (NightLights, from
## LampLights, and the painted wall lamps RoomWindows lights) come up and
## light the floor and the furniture round them, with real glow (AirGlow) in
## the air. By day the window light (SunLight) falls from the back of the
## room. Outdoors DayNight tints the world instead, and on Low graphics rooms
## stay evenly lit as painted.
##
## A room with lamps goes darker at night than one without, so the pools of
## lamplight read against the dark; a room with none keeps a softer dim, as
## if lit from overhead, so it never goes murky.

## The room's light at full night, before its lamps, in a room with none.
const NIGHT := Color(0.62, 0.56, 0.52)
## The same, in a room lit by lamps, stoves or a hearth.
const NIGHT_LAMPLIT := Color(0.46, 0.41, 0.4)
## How many lights it takes for the full lamplit dark (fewer go part way).
const LAMPS_FOR_DARK := 3

## 0 by day and outdoors, up to 1 at night indoors: how far the lamps inside
## are up (NightLight and AirGlow read it).
static var level := 0.0
## What the room is multiplied by now (white by day, outdoors and on Low):
## the view out of a window divides it back out (RoomWindows).
static var tint := Color.WHITE

## This room's colour at full night (NIGHT, NIGHT_LAMPLIT or between).
var night := NIGHT
var _tint: CanvasModulate
var _region: Node


func _ready() -> void:
	name = "RoomLight"
	visible = false
	if get_parent().has_signal("region_changed"):
		get_parent().connect("region_changed", _on_region_changed)
	Camp.changed.connect(_on_camp_changed)


func _process(_delta: float) -> void:
	if _tint == null:
		_tint = get_parent().get_node_or_null("DayNight") as CanvasModulate
	var indoors := _tint != null and not _tint.visible
	level = 1.0 - Sun.daylight() if indoors and LitSprites.active() else 0.0
	visible = level > 0.01
	color = Color.WHITE.lerp(night, level)
	tint = color if visible else Color.WHITE


## How dark [param region] goes at night: by how many lights it has.
static func night_for(region: Node) -> Color:
	if region == null or not region.get("indoors"):
		return NIGHT
	var lights := 0
	for light in region.find_children("*", "PointLight2D", true, false):
		if _counts(light, region):
			lights += 1
	return NIGHT.lerp(NIGHT_LAMPLIT, clampf(float(lights) / LAMPS_FOR_DARK, 0.0, 1.0))


## A light the room really has: not the player's own headlamp or lantern,
## and not one on a thing that isn't there yet (a cabin piece not yet given).
static func _counts(light: Node, region: Node) -> bool:
	var cur := light.get_parent()
	while cur != null and cur != region:
		if cur is Player:
			return false
		if cur.has_method("is_shown") and not cur.call("is_shown"):
			return false
		cur = cur.get_parent()
	return true


func _on_region_changed(region: Node) -> void:
	_region = region
	night = night_for(region)


## A keeper's gift can light the room (the cabin's hearth): count again.
func _on_camp_changed() -> void:
	if is_instance_valid(_region):
		night = night_for(_region)


func _exit_tree() -> void:
	level = 0.0
	tint = Color.WHITE
