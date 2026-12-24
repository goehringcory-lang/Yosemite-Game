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
const LOOK_EVERY := 0.1

## Region -> [[node, its picture from its foot]], and how many things it held then.
var _tall := {}
var _count := {}
var _faded := {}
var _next := 0.0


## Looks round [param at] (px in [param areas]' shared frame).
func tick(delta: float, areas: Array[Region], at: Vector2) -> void:
	_next -= delta
	if _next <= 0.0:
		_next = LOOK_EVERY
		var raft := Rect2(HULL.position + at, HULL.size)
		for area in areas:
			for thing: Array in _things(area):
				var node: Node2D = thing[0] if is_instance_valid(thing[0]) else null
				if node == null or node.global_position.y < at.y + 6.0 or node.global_position.y > at.y + 300.0:
					continue
				if (thing[1] as Rect2).has_area() and Rect2((thing[1] as Rect2).position + node.global_position, (thing[1] as Rect2).size).intersects(raft):
					_faded[node] = true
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


## [param area]'s tall things, found again as more of it is laid out. (Its wild
## plants stand in groups of their own.)
func _things(area: Region) -> Array:
	var from: Array[Node] = [area.entities]
	for child in area.entities.get_children():
		if child.get_class() == "Node2D" and child.get_script() == null and child.get_child_count() > 0:
			from.append(child)
	var count := 0
	for group in from:
		count += group.get_child_count()
	if int(_count.get(area, -1)) != count:
		_count[area] = count
		var found := []
		for group in from:
			for child in group.get_children():
				if child is Node2D:
					var box := _rect_of(child)
					if box.size.y >= TALL:
						found.append([child, box])
		_tall[area] = found
	return _tall[area]


## What of the picture [param thing] has covers what's behind it, from its foot.
static func _rect_of(thing: Node2D) -> Rect2:
	var sprite := thing.get_node_or_null("Sprite") as Sprite2D
	if sprite == null or sprite.texture == null:
		return Rect2()
	var box := sprite.get_rect()
	# (most of a tree's picture is air at the sides)
	return Rect2(box.position * sprite.scale + sprite.position, box.size * sprite.scale).grow_individual(-box.size.x * 0.12, 0, -box.size.x * 0.12, 0)
