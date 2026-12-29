class_name WinterRim
extends Node2D
## Glacier Point in winter. The road is shut past Badger Pass and lies under
## the snow, so there are no cars in the lot and nobody at the rim, and the
## gift shop is the Glacier Point Ski Hut: another name over the door, skis
## against the wall, wood stacked and a fire going.
##
## A node of this in the area's story overlay
## (scenes/story/content/glacier_point.tscn) puts the summer things away for
## the winter and brings them back in spring. Its own children are the winter
## things. The road is Park.SEASONAL "glacier_point_road"; the people keep to
## their own seasons (NPC.not_in_winter, CharacterData.winters_at_early_home,
## TrailPassers.EMPTY_IN_WINTER); the doors to theirs (BuildingDoor.opens).

const ROAD := "glacier_point_road"
## The areas the shut road runs through.
const ALONG_THE_ROAD := ["glacier_point", "bridalveil_creek"]
## What goes in the area's Entities for the winter, by how its name starts,
## and beside them.
const SUMMER_THINGS := ["Car", "SnackStand"]
const SUMMER_GLOWS := ["SnackStandGlow", "RestroomsGlow"]


static func is_winter() -> bool:
	return GameClock.season == GameClock.Season.WINTER


## True where the road lies under the snow, unploughed.
static func buried_road(region_id: String) -> bool:
	return region_id in ALONG_THE_ROAD and not Park.is_open(ROAD)


func _ready() -> void:
	GameClock.day_started.connect(refresh.unbind(3))
	refresh()


## Back from a region World kept aside: the season may have turned.
func _enter_tree() -> void:
	if is_node_ready():
		refresh()


func refresh() -> void:
	var winter := is_winter()
	for child in get_children():
		_show(child, winter)
	var region := _region()
	if region == null:
		return
	for thing in region.entities.get_children():
		if SUMMER_THINGS.any(func(start: String) -> bool: return str(thing.name).begins_with(start)):
			_show(thing, not winter)
	for glow: String in SUMMER_GLOWS:
		if region.has_node(glow):
			_show(region.get_node(glow), not winter)


func _region() -> Region:
	var node := get_parent()
	while node != null and not node is Region:
		node = node.get_parent()
	return node as Region


## Shown and solid, or neither.
func _show(thing: Node, on: bool) -> void:
	if thing is CanvasItem:
		thing.visible = on
	for body: Node in [thing] + thing.find_children("*", "CollisionObject2D", true, false):
		if not body is CollisionObject2D:
			continue
		if not body.has_meta("layer"):
			body.set_meta("layer", body.collision_layer)
		body.set_deferred("collision_layer", int(body.get_meta("layer")) if on else 0)
