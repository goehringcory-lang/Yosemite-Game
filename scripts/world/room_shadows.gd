class_name RoomShadows
extends Node2D
## Soft contact shadows under the furniture of an indoor room, so tables,
## counters, beds and cases sit on the floor instead of floating over it.
## Outdoors the sun casts shadows (SunShadows); indoors the light comes from
## above, so each piece gets a stepped oval on the floor under its foot,
## a little wider than the piece and nudged down and right (the rooms are
## painted lit from the upper left). Drawn in whole pixels in a warm dark
## brown, two tiers like GroundShadow under people.
##
## Only standing pieces get one: a StaticBody2D in the room's Entities with a
## solid collision shape and a sprite whose art reaches down to its feet.
## Wall pictures, lanterns stood on tables (art that ends above its feet) and
## flat rugs are left alone.

const OUTER := Color(0.13, 0.06, 0.02, 0.16)
const CORE := Color(0.11, 0.05, 0.02, 0.2)
const CONTACT := Color(0.09, 0.04, 0.01, 0.22)
## Art that ends more than this far above its node's origin is standing on
## something else (a lamp on a table), not on the floor.
const MAX_LIFT := 4.0
## Pieces thinner than this (a hat stand's pole) still get a small shadow.
const MIN_WIDTH := 10.0

var region: Region
## Shadows to draw: [center x, foot y, width] in region space.
var _spots: Array[Vector3] = []
var _dirty := true

## Opaque bounds of each texture (per frame 0), by resource path.
static var _bounds := {}


## Gives an indoor [param to] its furniture shadows, drawn just under its
## Entities.
static func attach(to: Region) -> void:
	if not to.indoors or to.has_node("RoomShadows") or to.entities == null:
		return
	var shadows := RoomShadows.new()
	shadows.region = to
	to.add_child(shadows)
	to.move_child(shadows, to.entities.get_index())


func _ready() -> void:
	name = "RoomShadows"
	if region and region.entities:
		region.entities.child_entered_tree.connect(_changed)
		region.entities.child_exiting_tree.connect(_changed)


func _changed(_node: Node) -> void:
	_dirty = true


func _process(_delta: float) -> void:
	if _dirty:
		_dirty = false
		_scan()
		queue_redraw()


## The spots in the room (for tests).
func spots() -> Array[Vector3]:
	if _dirty:
		_dirty = false
		_scan()
	return _spots


func _scan() -> void:
	_spots.clear()
	if region == null or region.entities == null:
		return
	for child in region.entities.get_children():
		if not child is StaticBody2D or child.is_queued_for_deletion():
			continue
		var body := child as StaticBody2D
		if not _solid(body):
			continue
		var sprite := _sprite_of(body)
		if sprite == null:
			continue
		var b := art_bounds(sprite)
		if b.size.x <= 0.0:
			continue
		# the art's lowest row, relative to the body's origin
		var bottom := sprite.position.y + b.end.y * sprite.scale.y
		if bottom < -MAX_LIFT or bottom > MAX_LIFT + 2.0:
			continue
		var w := maxf(b.size.x * absf(sprite.scale.x), MIN_WIDTH)
		var cx := sprite.position.x + b.get_center().x * sprite.scale.x
		var at := body.position + Vector2(cx, bottom)
		_spots.append(Vector3(at.x, at.y, w))


static func _solid(body: StaticBody2D) -> bool:
	for c in body.get_children():
		if c is CollisionShape2D and not (c as CollisionShape2D).disabled and (c as CollisionShape2D).shape != null:
			return true
		if c is CollisionPolygon2D and not (c as CollisionPolygon2D).disabled:
			return true
	return false


static func _sprite_of(body: Node) -> Sprite2D:
	for c in body.get_children():
		if c is Sprite2D and (c as Sprite2D).texture != null and (c as Sprite2D).visible:
			return c
	return null


## The rectangle of [param sprite]'s opaque pixels in its own space (frame 0),
## or an empty rect when it can't be read.
static func art_bounds(sprite: Sprite2D) -> Rect2:
	var tex := sprite.texture
	var key := tex.resource_path if tex.resource_path != "" else str(tex.get_instance_id())
	key += ":%d" % sprite.hframes
	var local: Rect2
	if _bounds.has(key):
		local = _bounds[key]
	else:
		local = _opaque_rect(tex, sprite.hframes, sprite.vframes)
		_bounds[key] = local
	if local.size.x <= 0.0:
		return local
	var rect := sprite.get_rect()
	return Rect2(rect.position + local.position, local.size)


static func _opaque_rect(tex: Texture2D, hframes: int, vframes: int) -> Rect2:
	var image := tex.get_image()
	if image == null:
		return Rect2()
	if image.is_compressed():
		image.decompress()
	var fw := image.get_width() / maxi(hframes, 1)
	var fh := image.get_height() / maxi(vframes, 1)
	var used := image.get_region(Rect2i(0, 0, fw, fh)).get_used_rect()
	return Rect2(used)


func _draw() -> void:
	for s: Vector3 in _spots:
		_draw_one(Vector2(s.x, s.y), s.z)


## A stepped pixel oval: a soft wide tier, a darker core, and a thin contact
## line hugging the foot, all nudged a pixel or two down and right.
func _draw_one(foot: Vector2, width: float) -> void:
	var w := roundf(width + 6.0)
	var h := clampf(roundf(w * 0.16), 4.0, 12.0)
	var c := Vector2(roundf(foot.x + 2.0), roundf(foot.y + 1.0))
	# the outer tier as three stacked bands, narrower at top and bottom
	var steps := 3
	for i in steps:
		var t := (float(i) + 0.5) / float(steps)
		var band_w := roundf(w * sqrt(1.0 - pow(t * 2.0 - 1.0, 2.0)) * 0.98 + 4.0)
		var y0 := roundf(c.y - h / 2.0 + i * h / steps)
		var y1 := roundf(c.y - h / 2.0 + (i + 1) * h / steps)
		draw_rect(Rect2(c.x - roundf(band_w / 2.0), y0, band_w, y1 - y0), OUTER)
	# the core, two thirds as wide and half as tall
	var cw := roundf(w * 0.78)
	var ch := maxf(roundf(h * 0.5), 2.0)
	draw_rect(Rect2(c.x - roundf(cw / 2.0) + 1.0, c.y - ch / 2.0, cw - 2.0, ch), CORE)
	draw_rect(Rect2(c.x - roundf(cw / 2.0) + 3.0, c.y - ch / 2.0 - 1.0, cw - 6.0, 1.0), CORE)
	draw_rect(Rect2(c.x - roundf(cw / 2.0) + 3.0, c.y + ch / 2.0, cw - 6.0, 1.0), CORE)
	# contact line right at the foot
	draw_rect(Rect2(roundf(foot.x - width / 2.0) + 1.0, c.y - 2.0, roundf(width) - 2.0, 2.0), CONTACT)
