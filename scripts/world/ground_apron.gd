class_name GroundApron
extends Node2D
## A map's ground carried on past its own edges, under the woods that stand
## there (SeamBackdrop).
##
## Where a map lies beside a longer one, the camera sees past the shorter
## one's edge. The woods fill that, but on a floor of their own in deep shade,
## so a bright meadow or a granite bench stopped against them on a ruled line,
## and the wood read as a dark slab laid on the picture. Here the ground
## itself goes on past the edge, mirrored in it (so nothing can break along
## the line: whatever reaches the edge on this side leaves it on the other),
## sinking into the shade of the trees until it gives way, ragged, to the
## woods' own floor.
##
## Region.dress gives every painted ground one, and SeasonalDressing dresses
## the two alike (season, snow, wet). World lays it out with the woods (see
## World._fit_camera); while nothing lies beside its map the camera never
## sees past the edge, and it is hidden.

## Over the woods' floor (SeamBackdrop.FLOOR_Z), under their trees.
const Z := -41
## How far past the edge the ground goes, in pixels: further up high, where
## the woods stand open.
const REACH := 230.0
const REACH_HIGH := 330.0
## As many other maps as the shader looks at.
const MAX_OTHERS := 8
## No side open.
const NONE: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]

## The ground it carries on.
var ground: Sprite2D
var _open := NONE
var _reach := REACH
var _others: Array[Rect2] = []


func _init(from: Sprite2D = null) -> void:
	name = "GroundApron"
	ground = from
	visible = false
	z_index = Z
	z_as_relative = false
	texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	if from:
		position = from.position


## Lays the ground on past the [param open] part of each side ([up, right,
## down, left]: from and to along it, in this map's own pixels, the same where
## the side is closed) for [param reach] pixels, as far as it is this map's
## edge that is nearest and not one of [param others]' (the maps beside it).
func lay(open: Array[Vector2], others: Array[Rect2], reach: float) -> void:
	visible = open.any(func(side: Vector2) -> bool: return side.y > side.x)
	if not visible or (open == _open and others == _others and reach == _reach):
		return
	_open = open.duplicate()
	_others = others.duplicate()
	_reach = reach
	var mat := material as ShaderMaterial
	if mat:
		var rects: Array[Vector4] = []
		for r in others.slice(0, MAX_OTHERS):
			rects.append(Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
		while rects.size() < MAX_OTHERS:
			rects.append(Vector4.ZERO)
		mat.set_shader_parameter("apron_open", PackedVector2Array(open))
		mat.set_shader_parameter("apron_other", rects)
		mat.set_shader_parameter("apron_count", mini(others.size(), MAX_OTHERS))
		mat.set_shader_parameter("apron_reach", reach)
	queue_redraw()


## The strips past a map of [param size] along the [param open] part of each
## side, with the corners at both its ends.
static func strips(size: Vector2, open: Array[Vector2], reach: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for i in open.size():
		var from := open[i].x - reach
		var length := open[i].y - open[i].x + reach * 2.0
		if open[i].y <= open[i].x:
			continue
		match i:
			0: out.append(Rect2(from, -reach, length, reach))
			1: out.append(Rect2(size.x, from, reach, length))
			2: out.append(Rect2(from, size.y, length, reach))
			3: out.append(Rect2(-reach, from, reach, length))
	return out


func _draw() -> void:
	if ground == null or ground.texture == null:
		return
	for strip in strips(ground.texture.get_size(), _open, _reach):
		draw_texture_rect_region(ground.texture, strip, strip, Color.WHITE, false, false)
