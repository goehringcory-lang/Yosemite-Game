class_name IceHole
extends Node2D
## A hole chopped through the lake ice to fish in (Fishing). Dark water in a
## ragged ring of chipped ice, with a curl of cold breath on it now and then.
## It's drawn over the ground and under whoever stands by it, and it freezes
## over by the next morning or when the ice goes.

const RADIUS := 12.0
const WATER := Color("17364d")
const WATER_LIGHT := Color("2c5f80")
const RIM := Color("dff0f7")
const RIM_SHADE := Color("9cc3d6")
const CHIPS := Color("f4fbff")

var _time := 0.0
var _rim: Array = []
var _born := -1


func _ready() -> void:
	add_to_group("ice_hole")
	# over the water shader, which lays the ice over the whole lake
	z_index = 15
	z_as_relative = false
	_born = GameClock.day
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position)
	for i in 14:
		var a := TAU * i / 14.0 + rng.randf_range(-0.15, 0.15)
		_rim.append([Vector2.from_angle(a) * rng.randf_range(RADIUS * 0.95, RADIUS * 1.5) * Vector2(1.0, 0.62), rng.randf_range(1.5, 3.5)])


## Where on the ice the nearest hole to [param at] is within [param reach], or null.
static func near(tree: SceneTree, at: Vector2, reach := 30.0) -> IceHole:
	var best: IceHole = null
	var best_d := reach
	for node in tree.get_nodes_in_group("ice_hole"):
		var hole := node as IceHole
		if hole == null or not hole.is_visible_in_tree() or Region.staged(hole):
			continue
		var d := hole.global_position.distance_to(at)
		if d <= best_d:
			best_d = d
			best = hole
	return best


## Freezes over: gone when the day turns or the ice isn't solid any more.
func melt_if_gone() -> void:
	var region := get_parent() as Region
	if GameClock.day != _born or region == null or not LakeIce.solid(region):
		queue_free()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var squash := Vector2(1.0, 0.62)
	draw_set_transform(Vector2.ZERO, 0.0, squash)
	draw_circle(Vector2(0, 2), RADIUS + 3.0, Color(RIM_SHADE, 0.55))
	draw_circle(Vector2.ZERO, RADIUS + 2.0, RIM)
	draw_circle(Vector2.ZERO, RADIUS, WATER)
	draw_circle(Vector2(-2, -2), RADIUS * 0.62, WATER_LIGHT)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for chip: Array in _rim:
		var at: Vector2 = chip[0]
		var size: float = chip[1]
		draw_rect(Rect2(at.round() - Vector2(size, size) / 2.0, Vector2(size, size * 0.7)), CHIPS if size > 2.4 else RIM)
	# a slow ring where something moves below
	var ring := fmod(_time * 0.5, 1.0)
	draw_arc(Vector2.ZERO, 3.0 + ring * 7.0, 0.0, TAU, 16, Color(1, 1, 1, 0.35 * (1.0 - ring)), 1.0)
