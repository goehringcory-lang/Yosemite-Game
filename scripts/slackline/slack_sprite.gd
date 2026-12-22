class_name SlackSprite
extends RefCounted
## A picture that stands somewhere down the line and is drawn at any distance.
## It is made once at a ladder of sizes, each properly shrunk from the
## original, and drawn from the rung nearest the size asked for, so a tent
## thirty metres off is a small tidy tent rather than a big one with rows
## missing.

## Each rung is this much smaller than the last, down to the smallest useful.
const RUNG := 0.84
const LEAST := 6

var size: Vector2
## Game pixels to a metre at full size, and the pixel that touches the ground.
var ppm := 64.0
var foot := Vector2.ZERO

var _rungs: Array[Texture2D] = []


static func make(im: Image, pixels_per_metre: float, foot_at: Vector2) -> SlackSprite:
	var s := SlackSprite.new()
	s.ppm = pixels_per_metre
	var used := im.get_used_rect()
	var src := im.get_region(used)
	src.fix_alpha_edges()
	s.size = Vector2(used.size)
	s.foot = foot_at - Vector2(used.position)
	s._rungs.append(ImageTexture.create_from_image(src))
	var k := RUNG
	while maxf(s.size.x, s.size.y) * k > LEAST and k > 0.05:
		var small: Image = src.duplicate()
		small.resize(maxi(int(roundf(s.size.x * k)), 1), maxi(int(roundf(s.size.y * k)), 1), Image.INTERPOLATE_TRILINEAR)
		s._rungs.append(ImageTexture.create_from_image(small))
		k *= RUNG
	return s


## A sprite whose foot is the middle of its lowest row.
static func standing(im: Image, pixels_per_metre: float) -> SlackSprite:
	var used := im.get_used_rect()
	return make(im, pixels_per_metre, Vector2(used.position.x + used.size.x / 2.0, used.end.y))


## The same pictures drawn at [param pixels_per_metre] instead.
func at_scale(pixels_per_metre: float) -> SlackSprite:
	var s := SlackSprite.new()
	s.ppm = pixels_per_metre
	s.size = size
	s.foot = foot
	s._rungs = _rungs
	return s


## The picture that goes with [param k] of full size.
func rung(k: float) -> Texture2D:
	return _rungs[clampi(roundi(log(maxf(k, 0.001)) / log(RUNG)), 0, _rungs.size() - 1)]


## Draws it with its foot at [param at] (menu units), [param units] of them to
## a metre, mirrored if [param flip].
func draw(ci: CanvasItem, at: Vector2, units: float, flip := false, modulate_with := Color.WHITE) -> void:
	var k := units * 2.0 / ppm
	var box := size * k * 0.5
	var from := at - Vector2((size.x - foot.x if flip else foot.x) * k * 0.5, foot.y * k * 0.5)
	var r := Rect2((from * 2.0).round() * 0.5, (box * 2.0).round().max(Vector2.ONE) * 0.5)
	if flip:
		r.size.x = -r.size.x # drawn mirrored in the same place
	ci.draw_texture_rect(rung(k), r, false, modulate_with)
