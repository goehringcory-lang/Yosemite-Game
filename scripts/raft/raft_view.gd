class_name RaftView
extends RefCounted
## Keeps the raft in sight from the south bank's side: the trees there stand
## taller than the river is wide, so whichever would hide you goes faint while
## you're behind it (RiverLayers). On a beach it's the raft and your towel that
## are kept in sight (BeachedRaft).

const FAINT := 0.36
## The raft and its people, from its middle.
const HULL := Rect2(-38, -44, 76, 54)
## What stands this near its foot or nearer is over it, not behind it.
const FOOT := 4.0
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


## The ground a raft and its people take up at [param at].
static func hull(at: Vector2) -> Rect2:
	return Rect2(HULL.position + at, HULL.size)


## Looks round for what hides any of [param shown] (px in [param areas]' shared
## frame).
func tick(delta: float, areas: Array[Region], shown: Array[Rect2]) -> void:
	if _seen.is_empty():
		# setting off: nothing's moving yet, so all of it at once
		for area in areas:
			_look(area, shown, 1 << 30)
	_next -= delta
	if _next <= 0.0:
		_next = maxf(_next + LOOK_EVERY / areas.size(), 0.0)
		_turn = (_turn + 1) % areas.size()
		_look(areas[_turn], shown, MEASURE)
	for node: Variant in _faded.keys():
		if not is_instance_valid(node):
			_faded.erase(node)
			continue
		var tree := node as Node2D
		var hides := _hides(tree.global_position, _rect_of(tree), shown)
		tree.modulate.a = move_toward(tree.modulate.a, FAINT if hides else 1.0, delta * 3.0)
		if not hides and tree.modulate.a >= 1.0:
			_faded.erase(node)


## Everything stands as it did, and what's known of the areas is let go.
func clear() -> void:
	for node: Variant in _faded.keys():
		if is_instance_valid(node):
			(node as Node2D).modulate.a = 1.0
	for known: Dictionary in [_faded, _tall, _groups, _own, _count, _seen]:
		known.clear()


## Finds what in [param area] stands over any of [param shown].
func _look(area: Region, shown: Array[Rect2], most: int) -> void:
	for thing: Array in _things(area, most):
		if is_instance_valid(thing[0]) and _hides((thing[0] as Node2D).global_position, thing[1], shown):
			_faded[thing[0]] = true


## True if a thing standing at [param foot], whose picture is [param box] from
## there, is over any of [param shown].
static func _hides(foot: Vector2, box: Rect2, shown: Array[Rect2]) -> bool:
	for part in shown:
		if foot.y >= part.end.y - FOOT and box.has_area() and Rect2(box.position + foot, box.size).intersects(part):
			return true
	return false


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


## What's low and stands over [param ground] (px in [param areas]' shared frame):
## each thing, and what its picture covers. (What's tall goes faint there instead.)
static func low_over(areas: Array[Region], ground: Rect2) -> Dictionary[Node2D, Rect2]:
	var over: Dictionary[Node2D, Rect2] = {}
	for area in areas:
		for group: Node in [area.entities] + _groups_in(area):
			for child in group.get_children():
				if not child is Node2D or not ground.grow(TALL * 2.0).has_point((child as Node2D).global_position):
					continue
				var box := _rect_of(child)
				box.position += (child as Node2D).global_position
				if box.has_area() and box.size.y < TALL and box.intersects(ground):
					over[child as Node2D] = box
	return over


## What of the picture [param thing] has (or is) covers what's behind it, from
## its foot.
static func _rect_of(thing: Node2D) -> Rect2:
	var sprite := (thing if thing is Sprite2D else thing.get_node_or_null("Sprite")) as Sprite2D
	if sprite == null or sprite.texture == null:
		return Rect2()
	var box := sprite.get_rect()
	var from := Vector2.ZERO if sprite == thing else sprite.position
	# (most of a tree's picture is air at the sides)
	return Rect2(box.position * sprite.scale + from, box.size * sprite.scale).grow_individual(-box.size.x * 0.12, 0, -box.size.x * 0.12, 0)
