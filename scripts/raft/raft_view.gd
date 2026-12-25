class_name RaftView
extends RefCounted
## Keeps the raft in sight from the south bank's side: the trees there stand
## taller than the river is wide, so whichever would hide you goes faint while
## you're behind it (RaftRide).

const FAINT := 0.36
## The raft and its people, from its middle.
const HULL := Rect2(-38, -44, 76, 54)
## Things shorter than this never hide it.
const TALL := 88.0
## Every area is looked over this often, one of them at a time.
const LOOK_EVERY := 0.1
## The most things measured in one look, so that an area just laid out doesn't
## make a long frame.
const MEASURE := 160

## Region -> [[node, its picture from its foot]] of what's tall in it, the groups
## its wild plants stand in, and how many things it and they held then.
var _tall := {}
var _groups := {}
var _own := {}
var _count := {}
## What has been measured (instance id -> true).
var _seen := {}
var _faded := {}
var _next := 0.0
var _turn := 0


## Looks round [param at] (px in [param areas]' shared frame).
func tick(delta: float, areas: Array[Region], at: Vector2) -> void:
	if _seen.is_empty():
		# setting off: nothing's moving yet, so all of it at once
		for area in areas:
			_look(area, at, 1 << 30)
	_next -= delta
	if _next <= 0.0:
		_next = maxf(_next + LOOK_EVERY / areas.size(), 0.0)
		_turn = (_turn + 1) % areas.size()
		_look(areas[_turn], at, MEASURE)
	for node: Variant in _faded.keys():
		if not is_instance_valid(node):
			_faded.erase(node)
			continue
		var tree := node as Node2D
		var hides := false
		var area := _rect_of(tree)
		if area.has_area() and tree.global_position.y > at.y + 6.0:
			hides = Rect2(area.position + tree.global_position, area.size).intersects(Rect2(HULL.position + at, HULL.size))
		tree.modulate.a = move_toward(tree.modulate.a, FAINT if hides else 1.0, delta * 3.0)
		if not hides and tree.modulate.a >= 1.0:
			_faded.erase(node)


func clear() -> void:
	for node: Variant in _faded.keys():
		if is_instance_valid(node):
			(node as Node2D).modulate.a = 1.0
	_faded.clear()


## Finds what in [param area] stands over the raft at [param at].
func _look(area: Region, at: Vector2, most: int) -> void:
	var raft := Rect2(HULL.position + at, HULL.size)
	for thing: Array in _things(area, most):
		if not is_instance_valid(thing[0]):
			continue
		var foot := (thing[0] as Node2D).global_position
		if foot.y < at.y + 6.0 or foot.y > at.y + 300.0:
			continue
		var box: Rect2 = thing[1]
		box.position += foot
		if box.intersects(raft):
			_faded[thing[0]] = true


## [param area]'s tall things. What has been laid out in it since the last look
## is measured now, [param most] of it.
func _things(area: Region, most: int) -> Array:
	var own := area.entities.get_child_count()
	if int(_own.get(area, -1)) != own:
		_own[area] = own
		_groups[area] = _groups_in(area)
	var from: Array[Node] = [area.entities]
	for group: Variant in _groups[area]:
		if is_instance_valid(group):
			from.append(group)
	var count := 0
	for group in from:
		count += group.get_child_count()
	var found: Array = _tall.get_or_add(area, [])
	if int(_count.get(area, -1)) != count:
		for group in from:
			most = _measure(group, found, most)
		if most > 0:
			_count[area] = count
	return found


## Adds [param group]'s tall things to [param found], and says how many more of
## [param most] there's time for.
func _measure(group: Node, found: Array, most: int) -> int:
	for child in group.get_children():
		if most <= 0:
			break
		if child is Node2D and not _seen.has(child.get_instance_id()):
			_seen[child.get_instance_id()] = true
			most -= 1
			var box := _rect_of(child)
			if box.size.y >= TALL:
				found.append([child, box])
	return most


## The groups [param area]'s wild plants stand in, beside what's its own.
static func _groups_in(area: Region) -> Array[Node]:
	return area.entities.get_children().filter(func(child: Node) -> bool: return child.get_class() == "Node2D" and child.get_script() == null)


## True if nothing that stands in [param area] is drawn over [param ground] (in
## the area's px).
static func nothing_over(area: Region, ground: Rect2) -> bool:
	for group: Node in [area.entities] + _groups_in(area):
		for child in group.get_children():
			if not child is Node2D:
				continue
			var foot := area.to_local((child as Node2D).global_position)
			if foot.y < ground.position.y or absf(foot.x - ground.get_center().x) > 200.0:
				continue
			var box := _rect_of(child)
			if box.has_area() and Rect2(box.position + foot, box.size).intersects(ground):
				return false
	return true


## What of the picture [param thing] has covers what's behind it, from its foot.
static func _rect_of(thing: Node2D) -> Rect2:
	var sprite := thing.get_node_or_null("Sprite") as Sprite2D
	if sprite == null or sprite.texture == null:
		return Rect2()
	var box := sprite.get_rect()
	# (most of a tree's picture is air at the sides)
	return Rect2(box.position * sprite.scale + sprite.position, box.size * sprite.scale).grow_individual(-box.size.x * 0.12, 0, -box.size.x * 0.12, 0)
