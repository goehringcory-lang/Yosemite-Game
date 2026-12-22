class_name PixelStamp
extends RefCounted
## Tiny hand-laid sprites for the effects drawn in code (flakes, petals,
## leaves, clods, glows), at the world's grain: one character is one pixel.
## Each is baked once into a texture and tinted when drawn, so a particle is
## one draw command however many pixels it has.
##
## Characters: "W" full light, "#" the body, "=" its shade, "+" half there,
## "." a faint edge, " " or "-" nothing.

const INKS := {
	"W": Color(1.0, 1.0, 1.0, 1.0),
	"#": Color(0.86, 0.86, 0.86, 1.0),
	"=": Color(0.66, 0.66, 0.7, 1.0),
	"+": Color(0.9, 0.9, 0.9, 0.55),
	".": Color(0.85, 0.85, 0.88, 0.25),
}
## Tint a colour by this so a stamp's body ("#") shows as that colour.
const LIFT := 1.16

static var _made := {}


## The texture for [param rows] (all the same length).
static func of(rows: PackedStringArray) -> Texture2D:
	var key := "\n".join(rows)
	var tex: Texture2D = _made.get(key)
	if tex != null:
		return tex
	var im := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var ink: Variant = INKS.get(rows[y][x])
			if ink != null:
				im.set_pixel(x, y, ink)
	tex = ImageTexture.create_from_image(im)
	_made[key] = tex
	return tex


## Draws [param rows] on [param ci] centred on [param at] (whole pixels).
static func draw(ci: CanvasItem, rows: PackedStringArray, at: Vector2, color: Color) -> void:
	var tex := of(rows)
	ci.draw_texture(tex, (at - tex.get_size() / 2.0).floor(), color)
