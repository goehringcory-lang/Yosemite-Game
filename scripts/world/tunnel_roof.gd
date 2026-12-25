class_name TunnelRoof
extends Sprite2D
## Rock hung over a walk-through tunnel (Hetch Hetchy's Wapama tunnel): drawn
## above everyone, it thins to see-through while the player is under it, so
## you can see yourself walk the tunnel, and fills back in once you're out.
## It is the foot of the rock painted on the wall behind it
## (tools/blender/bake_hetch_hetchy.py) and wears the same snow. The wall gets
## its from SeasonalDressing, which has looked round by the time the scenes
## laid over a map (StoryContent) come in, so the foot sees to its own.

const Dressing := preload("res://scripts/world/seasonal_dressing.gd")

## The tunnel's walkable stretch, in this node's parent's space.
@export var inside := Rect2()
## How see-through the rock gets with you inside (1 is solid).
@export var faded := 0.35
## How fast it fades either way, in alpha per second.
@export var speed := 3.0
## The area it stands in.
@export var snow_of := "_here"

var _bare := ""


func _ready() -> void:
	_bare = texture.resource_path
	_dress()
	GameClock.day_started.connect(_dress.unbind(3))


func _process(delta: float) -> void:
	var target := 1.0
	var world := get_tree().get_first_node_in_group("world")
	var player: Node2D = world.get("player") if world else null
	if player and is_instance_valid(player) and get_parent() is Node2D:
		var at := (get_parent() as Node2D).to_local(player.global_position)
		if inside.has_point(at):
			target = faded
	modulate.a = move_toward(modulate.a, target, speed * delta)


func _dress() -> void:
	var snow := Seasons.snow_cover(-1, -1, -1, snow_of)
	var look := Dressing.snowed(_bare, snow, Dressing.snow_on_branches(snow, snow_of))
	if look != texture.resource_path:
		texture = load(look)
