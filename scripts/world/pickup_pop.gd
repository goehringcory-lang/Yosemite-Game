class_name PickupPop
extends Sprite2D
## The picture of something you just picked up: it hops up off the ground,
## then flies into the player and is gone in a twinkle of gold. Purely for show; the item is
## already in the pack when this starts.
##
##   PickupPop.spawn(sprite, player)
##   PickupPop.spawn_icon(icon, from_global, player)  (a gift, a reward, a buy)

const HOP := 20.0
const HOP_TIME := 0.16
const FLY_TIME := 0.18
## An icon with no picture in the world (a gift, a reward, a buy): a smaller
## hop, after a quick pop in.
const ICON_HOP := 12.0
const ICON_HOP_TIME := 0.14
const ICON_GROW_TIME := 0.06
## When the last find's pop set off (msec, spawn only), so the HUD knows a
## find is already flying in and doesn't send a second picture after it.
static var last_spawn_ms := -100000

var _player: Node2D
var _hop := HOP
var _hop_time := HOP_TIME
var _grow := false


## Copies [param from]'s picture and position, and sends it to [param player].
static func spawn(from: Sprite2D, player: Node2D) -> void:
	if from == null or from.texture == null or player == null or not from.is_inside_tree():
		return
	var pop := PickupPop.new()
	pop.texture = from.texture
	pop.offset = from.offset
	pop._player = player
	pop.z_index = 5
	# Beside the player, not under the spawner: code walks the spawner's children.
	# Placed before it goes in the tree: _ready reads where it starts.
	var parent := player.get_parent()
	var parent_2d := parent as CanvasItem
	pop.position = parent_2d.get_global_transform().affine_inverse() * from.global_position if parent_2d else from.global_position
	last_spawn_ms = Time.get_ticks_msec()
	parent.add_child(pop)


## An item that comes with no picture in the world (handed over, a quest's
## reward, bought, out of a chest): its icon pops in at [param from]
## (global, the giver's head, or just over the player), hops, and flies into
## the player the same way. [param delay] staggers several from one event.
static func spawn_icon(icon: Texture2D, from: Vector2, player: Node2D, delay := 0.0) -> PickupPop:
	if icon == null or player == null or not player.is_inside_tree():
		return null
	var pop := PickupPop.new()
	pop.texture = ItemArt.world(icon)
	pop.centered = true
	pop._player = player
	pop.z_index = 5
	pop._hop = ICON_HOP
	pop._hop_time = ICON_HOP_TIME
	pop._grow = true
	var parent := player.get_parent()
	var parent_2d := parent as CanvasItem
	pop.position = (parent_2d.get_global_transform().affine_inverse() * from if parent_2d else from).round()
	if delay > 0.0:
		pop.visible = false
		pop.set_meta("delay", delay)
	parent.add_child(pop)
	return pop


func _ready() -> void:
	var start := position
	var tween := create_tween()
	var delay: float = get_meta("delay", 0.0)
	if delay > 0.0:
		tween.tween_interval(delay)
		tween.tween_callback(show)
	if _grow:
		scale = Vector2.ONE * 0.6
		tween.tween_property(self, "scale", Vector2.ONE, ICON_GROW_TIME)
	tween.tween_property(self, "position:y", start.y - _hop, _hop_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_method(_fly.bind(start - Vector2(0, _hop)), 0.0, 1.0, FLY_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_arrive)


## In the pack: a little burst of gold where it went in.
func _arrive() -> void:
	if is_instance_valid(_player):
		Rumble.play("pick")
		Sparkle.burst(get_parent(), _player.global_position + Vector2(0, -20), Sparkle.STAR)
		if _player.has_method("squash"):
			_player.squash()
	queue_free()


## Moves from [param from] toward the player's chest, shrinking as it goes.
func _fly(t: float, from: Vector2) -> void:
	if not is_instance_valid(_player):
		return
	var to: Vector2 = (get_parent() as Node2D).to_local(_player.global_position + Vector2(0, -20))
	position = from.lerp(to, t).round()
	scale = Vector2.ONE * lerpf(1.0, 0.4, t)
	modulate.a = lerpf(1.0, 0.6, t)
