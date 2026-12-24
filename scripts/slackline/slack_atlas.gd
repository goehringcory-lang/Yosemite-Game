class_name SlackAtlas
extends RefCounted
## A row of small pictures that stand down the line in their hundreds: the
## boughs of a tree, the tufts and cones on the ground. Like [SlackSprite], it
## is kept at a ladder of sizes, each properly shrunk, but all its pictures
## share one texture, so a whole tree is a single draw.

## Each rung is this much smaller than the last.
const RUNG := 0.8

## A cell's size, the spot in it that is put where you say, and how many
## there are.
var cell := Vector2.ZERO
var root := Vector2.ZERO
var count := 1
## Game pixels to a metre at full size.
var ppm := 64.0

var _rungs: Array[Texture2D] = []


static func make(im: Image, cell_size: Vector2i, root_at: Vector2, pixels_per_metre: float) -> SlackAtlas:
	var s := SlackAtlas.new()
	s.cell = Vector2(cell_size)
	s.root = root_at
	s.count = im.get_width() / cell_size.x
	s.ppm = pixels_per_metre
	var src: Image = im.duplicate()
	src.fix_alpha_edges()
	var k := 1.0
	while cell_size.y * k >= 5.0:
		# every cell comes out a whole number of pixels, so none bleeds into the next
		var size := (Vector2(cell_size) * k).round()
		var small: Image = src
		if k < 1.0:
			small = src.duplicate()
			small.resize(int(size.x) * s.count, int(size.y), Image.INTERPOLATE_TRILINEAR)
		s._rungs.append(ImageTexture.create_from_image(small))
		k *= RUNG
	return s


## Which rung to use at [param k] of full size: draw far things first and the
## same rung comes up again and again.
func rung(k: float) -> int:
	return clampi(roundi(log(maxf(k, 0.001)) / log(RUNG)), 0, _rungs.size() - 1)


## Draws picture [param i] with its root at [param at] (menu units), [param
## units] of them to a metre, [param wide] times as wide as painted, mirrored
## if [param flip].
func draw(ci: CanvasItem, i: int, at: Vector2, units: float, flip := false, tint := Color.WHITE, wide := 1.0) -> void:
	var k := units * 2.0 / ppm
	var tex := _rungs[rung(k)]
	var size := tex.get_size() / Vector2(count, 1)
	var box := cell * Vector2(k * wide, k) * 0.5
	var from := at - Vector2((cell.x - root.x if flip else root.x) * wide, root.y) * k * 0.5
	var r := Rect2((from * 2.0).round() * 0.5, (box * 2.0).round().max(Vector2.ONE) * 0.5)
	if flip:
		r.size.x = -r.size.x # drawn mirrored in the same place
	ci.draw_texture_rect_region(tex, r, Rect2(Vector2(i * size.x, 0), size), tint)
