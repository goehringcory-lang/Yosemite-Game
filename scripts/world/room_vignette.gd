class_name RoomVignette
extends CanvasLayer
## A soft warm-dark frame round the screen indoors, so a room reads as a lit
## space with shadowed corners instead of an evenly lit painting. It is a
## stepped, dithered ring (five tones, two-pixel dither between them) so it
## keeps the pixel look, drawn once into a texture the size of the view and
## shown only while the player is inside. Outdoors it stays hidden.

const SIZE := Vector2i(480, 270)
## The darkest the corners get.
const MAX_ALPHA := 0.55
const STEPS := 5
## How far in from the edge the shade reaches (fraction of the half-size).
const REACH := 0.55
const TINT := Color(0.09, 0.04, 0.01)

static var _texture: ImageTexture

var _rect: TextureRect


static func texture() -> ImageTexture:
	if _texture != null:
		return _texture
	var image := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	var half := Vector2(SIZE) * 0.5
	for y in SIZE.y:
		for x in SIZE.x:
			# 0 in the middle, 1 at the very edge; the ellipse follows the view
			var d := Vector2((x + 0.5 - half.x) / half.x, (y + 0.5 - half.y) / half.y)
			var edge := maxf(absf(d.x), absf(d.y)) * 0.55 + d.length() * 0.45
			var t := clampf((edge - (1.0 - REACH)) / REACH, 0.0, 1.0)
			t = t * t
			var bayer: float = [0.0, 0.5, 0.75, 0.25][(x & 1) + 2 * (y & 1)]
			var level: float = floorf(t * STEPS + bayer * 0.9) / float(STEPS)
			image.set_pixel(x, y, Color(TINT.r, TINT.g, TINT.b, clampf(level, 0.0, 1.0) * MAX_ALPHA))
	_texture = ImageTexture.create_from_image(image)
	return _texture


func _ready() -> void:
	name = "RoomVignette"
	layer = 1
	visible = false
	_rect = TextureRect.new()
	_rect.texture = texture()
	_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)
	if get_parent().has_signal("region_changed"):
		get_parent().connect("region_changed", _on_region_changed)


func _on_region_changed(region: Node) -> void:
	visible = region != null and bool(region.get("indoors")) and not String(region.get("region_id")).contains("cave")
