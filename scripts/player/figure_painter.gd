class_name FigurePainter
extends RefCounted
## A person's walking sheet from a look (a Dictionary of colors and styles;
## the keys are listed in tools/npcgen/looks.gd), and what's in its columns.
## The cast's sheets are painted ahead of time by tools/npcgen/npcgen.gd and
## saved as PNGs; the player's is painted in the game from the look they
## chose (PlayerLook).
##
##   var sheet: Image = FigurePainter.paint(look)
##
## The painting itself is FigurePainter32. The helpers below paint small 16px
## pictures (npcgen's story item icons): rects and pixels in a frame, three
## tones lit from the upper left, and a dark colored outline.

const FW := 16
const FH := 24
const SHOE := "3a2a20"
const GLINT := Color("fbf6ea")
const NEIGHBOURS := [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 0)]
## The sheet's columns, left to right, as [pose, step]. The game reads them by
## index (CharacterSheet.Col), so add new poses at the end.
const COLUMNS := [
	["walk", 0], ["walk", 1], ["walk", 2], ["blink", 0], ["run", 1], ["run", 2],
	["crouch", 0], ["arms_up", 0], ["reach", 0], ["carry", 0], ["carry", 1], ["carry", 2],
	["talk", 0],
]
## Acted poses, painted after COLUMNS (CharacterSheet.with_breath puts the
## breathing column between the two): sitting on the ground (and its blink),
## a wave (two frames), an axe raised and struck, stirring a pot (two),
## coiling a rope (two), a box hugged to the chest (standing and two steps),
## and the walk's two passing frames.
const ACTED := [
	["sit", 0], ["sit_blink", 0], ["wave_a", 0], ["wave_b", 0], ["chop_up", 0], ["chop_down", 0],
	["stir_a", 0], ["stir_b", 0], ["coil_a", 0], ["coil_b", 0], ["haul", 0], ["haul", 1], ["haul", 2],
	["half", 1], ["half", 2],
]
## Poses with both hands busy (only what's worn stays on).
const BUSY := ["crouch", "arms_up", "reach", "carry", "sit", "sit_blink", "wave_a", "wave_b",
	"chop_up", "chop_down", "stir_a", "stir_b", "coil_a", "coil_b", "haul"]
## What stays on in poses that use both hands: worn things, not held ones.
const WORN := ["rope", "chalk_bag"]

var im: Image
## Top-left of the frame being drawn.
var ox := 0
var oy := 0
## Vertical offset of what's drawn inside the frame.
var dy := 0
## True to mirror what's drawn (not its shading).
var mirror := false


## [param look]'s finished sheet, 32x48 frames, as the game shows it. (Add the
## breathing column with CharacterSheet.with_breath.)
static func paint(look: Dictionary) -> Image:
	return FigurePainter32.paint(look)


# ---------------------------------------------------------------- helpers

func col(v) -> Color:
	return v if v is Color else Color(str(v))


## Fills a rect in frame coordinates (upper-body rects follow the bob).
func rect(x: int, y: int, w: int, h: int, c) -> void:
	var xx := FW - x - w if mirror else x
	var r := Rect2i(ox + xx, oy + dy + y, w, h).intersection(Rect2i(ox, oy, FW, FH))
	if r.size.x > 0 and r.size.y > 0:
		im.fill_rect(r, col(c))


func px(x: int, y: int, c) -> void:
	var xx := FW - 1 - x if mirror else x
	var yy := y + dy
	if xx >= 0 and yy >= 0 and xx < FW and yy < FH:
		im.set_pixel(ox + xx, oy + yy, col(c))


## Moves a colour's hue toward target by amt (0..1 of the way round the wheel).
func shift_hue(c: Color, target: float, amt: float) -> Color:
	var d := target - c.h
	if d > 0.5:
		d -= 1.0
	elif d < -0.5:
		d += 1.0
	return Color.from_hsv(fposmod(c.h + d * amt, 1.0), c.s, c.v, c.a)


## A tone of c for shading. k > 0 lifts toward warm yellow light, k < 0 darkens
## toward cool blue-violet shadow. k runs from -1 (deep shadow) to 1 (glint).
func tone(c, k: float) -> Color:
	var base := col(c)
	if k >= 0.0:
		return shift_hue(base.lightened(k * 0.3), 0.13, k * 0.12)
	var shade := base.darkened(-k * 0.55)
	shade = Color.from_hsv(shade.h, minf(1.0, shade.s * 1.08), shade.v, shade.a)
	return shift_hue(shade, 0.68, -k * 0.12)


## The outline colour for an edge of a sprite coloured src. Edges facing up
## or left are lit, so they get a lighter, warmer line.
func outline_of(src: Color, lit: bool) -> Color:
	var o := src.darkened(0.5 if lit else 0.72)
	return shift_hue(o, 0.68, 0.06)


## Outlines the transparent pixels that touch the sprite in the w×h region at
## (x0, y0), in a dark shade of the touching colour.
func outline_region(x0: int, y0: int, w: int, h: int) -> void:
	var paint: Array = []
	for y in h:
		for x in w:
			if im.get_pixel(x0 + x, y0 + y).a > 0.5:
				continue
			var src := Color(0, 0, 0, 0)
			var lit := false
			for i in 4:
				var n: Vector2i = Vector2i(x, y) + NEIGHBOURS[i]
				if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h:
					continue
				var nc := im.get_pixel(x0 + n.x, y0 + n.y)
				if nc.a > 0.5:
					if src.a == 0.0:
						src = nc
					if i >= 2:
						lit = true
			if src.a > 0.0:
				paint.append([Vector2i(x0 + x, y0 + y), outline_of(src, lit)])
	for p: Array in paint:
		im.set_pixel(p[0].x, p[0].y, p[1])
