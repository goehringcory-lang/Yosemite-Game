class_name BeachTowel
extends Node2D
## A towel laid out on the sand by your raft, with your boots beside it: Use it
## to go for a swim (SwimRide).

const ART := preload("res://assets/sprites/raft/towel.png")
const TOWEL := 46.0
## The sand it takes up, from its middle.
const GROUND := Rect2(-23, -14, 46, 28)
## Where you go in, in the Valley's one frame.
var water := Vector2.ZERO
## The plants over it, faint while it's out so you can see it.
var _over: Array[Node2D] = []


func _init(foot: Vector2, into: Vector2, over: Array[Node2D] = []) -> void:
	name = "BeachTowel"
	position = foot
	z_index = -1 # flat on the sand
	water = into
	_over = over
	for plant in over:
		plant.modulate.a = RaftView.FAINT
	var use := Area2D.new()
	use.name = "Hitbox"
	use.collision_layer = 4
	use.collision_mask = 0
	use.monitoring = false
	use.add_child(RaftStand._box(Vector2(44, 26), Vector2.ZERO))
	add_child(use)


## The plants over it are themselves again.
func stand_up() -> void:
	for plant: Variant in _over:
		if is_instance_valid(plant):
			(plant as Node2D).modulate.a = 1.0
	_over = []


func _exit_tree() -> void:
	stand_up()


## The towel, and past TOWEL px across it the boots, there while you're in.
func _draw() -> void:
	var size := ART.get_size()
	var shown := Vector2(size.x if Rafting.swimming() else TOWEL, size.y)
	draw_texture_rect_region(ART, Rect2(-Vector2(TOWEL, size.y) / 2.0, shown), Rect2(Vector2.ZERO, shown))


func get_prompt() -> String:
	return "Go for a swim"


func interact(player: Player) -> void:
	await Rafting.go_swimming(player, water)
