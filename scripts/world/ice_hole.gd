class_name IceHole
extends Node2D
## A hole chopped through the lake ice to fish in (Fishing). Dark water in a
## ragged ring of chipped ice, with a curl of cold breath on it now and then.
## It's drawn over the ground and under whoever stands by it, and it freezes
## over by the next morning or when the ice goes.

const SQUASH := 0.62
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
	_oval(Vector2(0, 2), RADIUS + 3.0, Color(RIM_SHADE, 0.55))
	_oval(Vector2.ZERO, RADIUS + 2.0, RIM)
	_oval(Vector2.ZERO, RADIUS, WATER)
	_oval(Vector2(-2, -2), RADIUS * 0.62, WATER_LIGHT)
	for chip: Array in _rim:
		var at: Vector2 = chip[0]
		var size: float = chip[1]
		var chip_size := Vector2(size, size * 0.7).round().max(Vector2.ONE)
		draw_rect(Rect2((at - chip_size / 2.0).round(), chip_size), CHIPS if size > 2.4 else RIM)
	# a slow ring where something moves below
	var ring := fmod(_time * 0.5, 1.0)
	draw_arc(Vector2.ZERO, 3.0 + ring * 7.0, 0.0, TAU, 16, Color(1, 1, 1, 0.35 * (1.0 - ring)), 1.0)


## A disc seen at a slant, a row of whole pixels at a time.
func _oval(at: Vector2, radius: float, color: Color) -> void:
	var tall := radius * SQUASH
	for row in range(-ceili(tall), ceili(tall) + 1):
		var u := (row + 0.5) / tall
		if absf(u) > 1.0:
			continue
		var half := roundf(radius * sqrt(1.0 - u * u))
		draw_rect(Rect2(roundf(at.x) - half, roundf(at.y * SQUASH) + row, half * 2.0, 1), color)
