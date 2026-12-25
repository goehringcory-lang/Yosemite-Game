class_name RiverThing
extends Node2D
## Something on the river that belongs to no one area: another raft, a hat, a
## family of ducks (RiverCompany and RiverLife look after them). It goes by its
## place in the Valley's one frame, and stands in the Entities of the area it's
## in, so it sorts with the rafts and the trees there.

## This near you (anywhere in view) it stands in your own area, to sort with
## your raft and the trees round it.
const BESIDE := 640.0

## In the Valley's one frame.
var at := Vector2.ZERO
var _area: Region


## Puts it where it is, for someone at [param you]. False if that's nowhere
## that's laid out just now.
func settle(world: Node, you: Vector2) -> bool:
	var area: Region = world.region
	if at.distance_squared_to(you) > BESIDE * BESIDE:
		area = _area if is_instance_valid(_area) and _area.is_inside_tree() else laid(world, River.home_of(at))
	if area == null:
		return false
	if area != _area or get_parent() != area.entities:
		_area = area
		if get_parent():
			get_parent().remove_child(self)
		area.entities.add_child(self)
	position = at - ValleyAtlas.pos(area.region_id)
	return true


## The area [param id] if it's laid out just now, or null.
static func laid(world: Node, id: String) -> Region:
	if world.region.region_id == id:
		return world.region
	for near: Region in world.laid_neighbors():
		if near.region_id == id:
			return near
	return null
