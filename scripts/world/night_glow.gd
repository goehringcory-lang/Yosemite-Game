extends Sprite2D
## A warm additive glow (lit windows, lanterns) that fades in at dusk and out
## at dawn. The world's night tint would dim it with everything else, so it
## is drawn extra bright to stay visible.

@export var strength := 1.0

static var _add_mat: CanvasItemMaterial
static var _cached_t := -1.0
static var _cached_night := 0.0
var _last_night := -1.0
var _placed := false


func _ready() -> void:
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = _add_mat
	modulate = Color(3, 3, 3, 0)
	visible = false


func _process(_delta: float) -> void:
	var t := Sun.gradient_progress()
	if t != _cached_t:
		_cached_t = t
		var evening := smoothstep(0.66, 0.84, t)
		var morning := 1.0 - smoothstep(0.2, 0.3, t)
		_cached_night = maxf(evening, morning)
	var night := _cached_night
	if absf(night - _last_night) < 0.0005:
		return
	_last_night = night
	var want_visible := night > 0.01
	if visible != want_visible:
		visible = want_visible
	if want_visible and not _placed:
		_placed = true
		_stand_with_owner.call_deferred()
	if want_visible:
		modulate = Color(3, 3, 3, night * 0.9 * strength)


## Puts the glow on the building, tent or lamp it lights (the picture on the
## map that covers the same ground), so whoever or whatever stands in front of
## that is drawn in front of its glow too. Left over everything, a shop's lit
## window shone through your hat. Done the first time it lights up.
func _stand_with_owner() -> void:
	var region := get_parent() as Region
	if region == null or region.entities == null:
		return # it's on something already (StringLights)
	# a few glows a frame: the Village has 32, and each looks at everything there
	for i in get_index() % 8:
		await get_tree().process_frame
		if not is_inside_tree():
			_placed = false # you left: next time
			return
	var here := get_global_transform() * get_rect()
	for node in region.entities.get_children():
		for sprite: Node in [node, node.get_node_or_null("Sprite")]:
			if sprite is Sprite2D and sprite.texture and (sprite.get_global_transform() * sprite.get_rect()).is_equal_approx(here):
				z_index = 0
				reparent(sprite)
				return
