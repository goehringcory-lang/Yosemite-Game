class_name ClimbGearArt
extends RefCounted
## The gear on the climbing screen, one art pixel to a screen pixel: cams,
## nuts and slung horns in their cracks (each in its size's sling color, with
## a tag on a piece you shouldn't trust), bolts, pitons and the draws on them,
## the rack on your harness, and the width of the crack you're reaching for.
## The placing checks' panels use the same little pieces (ClimbCheckHud).

const UI := preload("res://scripts/climb/art/climb_ui.gd")
const OUTLINE := Color("1f1c26")
const TAG := Color("d9452a")
const PX := 0.5

## The pictures, a letter to a pixel. C c d are the piece's color, light to
## dark; S s g steel; Y y b brass; R r q rock, or a piton's rusty iron.
const STEM := [
	"........kSgk........",
	"........kSgk........",
	"....kkkkkSgkkkkk....",
	"...kSSSSSSgsssggk...",
	"....kkkkkSgkkkkk....",
	"........kSgk........",
	"........kSgk........",
]
const SLING := [
	".......kkkkkk.......",
	".......kCccdk.......",
	".......kCccdk.......",
	".......kCwwdk.......",
	".......kCccdk.......",
	".......kCccdk.......",
	".......kCwwdk.......",
	".......kCccdk.......",
	".......kCccdk.......",
	"......kkkkkkkk......",
]
const BINER := [
	".....kSSsssssgk.....",
	".....kSgkkkkgsgk....",
	".....kSk....ksgk....",
	".....kSk....ksk.....",
	".....kSk....ksk.....",
	".....kSsk..kssk.....",
	"......kSssssgk......",
	".......kkkkkk.......",
]
const LOBES := [
	"...kkkkk....kkkkk...",
	"..kCCCCck..kCCCcck..",
	".kCCccccckkCccccddk.",
	".kCcckkccckccckkcdk.",
	".kcck..kcckcck..kdk.",
	".kccck.kSsssgk.kcdk.",
	"..kccckSSssggkccdk..",
	"..kdcccksssgkcccdk..",
	"...kddcckggkccddk...",
	"....kkkkkSgkkkkk....",
]
const NUT := [
	"....kkkkkkkkkkkk....",
	"...kYYYYYYYyyyybk...",
	"...kYyyyyyyyybbbk...",
	"...kYyykkyykkybbk...",
	"...kYyyyyyyyybbbk...",
	"....kYyyyyyyybbk....",
	"....kYyyyyyyybbk....",
	"....kyyyyyybbbbk....",
	".....kbbbbbbbbk.....",
	"......kkskkskk......",
	".......ksk.ksk......",
	".......ksk.ksk......",
	".......ksk.ksk......",
	".......kskksk.......",
	"........kssk........",
	"........kssk........",
]
const HORN := [
	".....kkkkkkkkkk.....",
	"....kRRRRRRRrrrk....",
	"...kRRRrrrrrrrrqk...",
	"..kCCCCCcccccccddk..",
	"..kCcccccccccddddk..",
	"...kkqqqqqqqqqkkk...",
	"....kcckkkkkkcdk....",
	".....kcck..kcdk.....",
	"......kcckkcdk......",
	".......kccdk........",
	".......kccdk........",
	".......kccdk........",
]
const HANGER := [
	".......kkkkkk.......",
	"......kSSSsssk......",
	"......kSskkssgk.....",
	"......kSskkssgk.....",
	"......kSssssgk......",
	".......kskksgk......",
	".......kskksk.......",
]
const PITON := [
	"..kkkkkkkkkkkk......",
	".kRRRRRRRRrrrrkk....",
	".krrrrrrrrrrkqrqk...",
	".kqqqqqqqqqkkkqqk...",
	"..kkkkkkkrqkkrqk....",
	".......kqrrrrqk.....",
	"........kkkkkk......",
]
const TOP_BINER := [
	".......kSkksk.......",
	".......kSk.ksk......",
	".......kSk.ksk......",
	".......kSk.ksk......",
	".......kSsssk.......",
]
const PICTURES := {
	"cam": [LOBES, STEM, SLING, BINER],
	"nut": [NUT, SLING, BINER],
	"sling": [HORN, SLING, BINER],
	"draw": [HANGER, TOP_BINER, SLING, BINER],
	"pin_draw": [PITON, TOP_BINER, SLING, BINER],
	"bolt": [HANGER, [".......kkkkkk......."]],
	"pin": [PITON],
}
const INKS := {
	"k": OUTLINE, "S": Color("f1efe8"), "s": Color("b9bcc4"), "g": Color("6d6f7c"), "w": Color("f5eee0"),
	"Y": Color("f1cf6a"), "y": Color("c9a24a"), "b": Color("8a6428"),
	"R": Color("c9bfae"), "r": Color("968c80"), "q": Color("62596a"),
}
const RUST := {"R": Color("c8713a"), "r": Color("8f4a2a"), "q": Color("5c2e24")}
## The size of a piece's picture in screen pixels; it hangs from the middle
## of its top edge.
const SIZE := Vector2i(24, 40)

static var _pictures := {}


## The picture of a piece of [param kind] (a key of PICTURES) with its sling
## and lobes in [param color].
static func picture(kind: String, color := Color("4a7fc0")) -> Texture2D:
	var key := "%s|%s" % [kind, color.to_html(false)]
	if _pictures.has(key):
		return _pictures[key]
	var inks := INKS.duplicate()
	if kind in ["pin", "pin_draw"]:
		inks.merge(RUST, true)
	inks.merge({"C": _light(color), "c": color, "d": _shade(color)})
	var im := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	var y := 1
	for part: Array in PICTURES[kind]:
		for row: String in part:
			for x in row.length():
				if inks.has(row[x]) and y < SIZE.y:
					im.set_pixel(x + 2, y, inks[row[x]])
			y += 1
	_pictures[key] = MiniArt.texture(im)
	return _pictures[key]


## A lit tone of [param c], leaning warm, and a shaded one, leaning blue.
static func _light(c: Color) -> Color:
	return c.lerp(Color("fff0c0"), 0.42)


static func _shade(c: Color) -> Color:
	return c.darkened(0.3).lerp(Color("2d3050"), 0.25)


## A placed piece, its crack at [param p] (the piece's top). [param time]
## makes a marginal one's tag wobble.
static func placed(ci: CanvasItem, p: Vector2, piece: Dictionary, time: float) -> void:
	var kind: String = piece.get("hw", "cam")
	ci.draw_texture(picture(kind if kind in ["nut", "sling"] else "cam", piece.get("color", Color("c8382e"))), p + Vector2(-6, -1))
	match piece.get("quality", "good"):
		"marginal":
			# A red tag that trembles: don't fall on this.
			var wob := roundf(sin(time * 9.0 + p.y) * 2.0) * PX
			var t := p + Vector2(7 + wob, -3)
			MiniArt.box(ci, Rect2(t, Vector2(4, 7)), TAG, OUTLINE)
			ci.draw_rect(Rect2(t, Vector2(4, PX)), TAG.lightened(0.35))
			ci.draw_rect(Rect2(t + Vector2(1.5, 1), Vector2(1, 3)), UI.CREAM)
			ci.draw_rect(Rect2(t + Vector2(1.5, 5), Vector2(1, 1)), UI.CREAM)
		"over":
			MiniArt.box(ci, Rect2(p + Vector2(8, 0), Vector2(3, 3)), UI.WARN, OUTLINE)
		"solid":
			# A glint on a piece you can trust.
			ci.draw_rect(Rect2(p + Vector2(-4, 0), Vector2(1.5, PX)), UI.CREAM)
			ci.draw_rect(Rect2(p + Vector2(-3.5, -PX), Vector2(PX, 1.5)), UI.CREAM)


## One piece of your rack as an icon, centered on [param at] ([param dim]
## greys out a piece that won't go in).
static func icon(ci: CanvasItem, at: Vector2, piece: Dictionary, dim := false) -> void:
	var kind: String = piece.get("kind", "cam")
	ci.draw_texture(picture(kind if kind in ["nut", "sling"] else "cam", piece.get("color", Color("c8382e"))), at + Vector2(-6, -10), Color(1, 1, 1, 0.35) if dim else Color.WHITE)


## The rack on your harness: a pip in each piece's color for every piece
## still on it, smallest first, from [param at]. A piece that fits the crack
## you're on stands a little proud. Returns the width drawn.
static func rack_strip(ci: CanvasItem, state: ClimbState, at: Vector2, crack_width := -1) -> float:
	var span := 0.0
	for piece: Dictionary in state.rack_now():
		span += 4 * int(piece.count) + 2
	if span <= 0.0:
		return 0.0
	UI.strip(ci, Rect2(at.x - 3, at.y - 3, span + 3, 14))
	var x := at.x
	for piece: Dictionary in state.rack_now():
		var left := int(piece.left)
		var fits := crack_width >= 0 and ClimbRack.misfit(piece, crack_width) == 0
		for i in int(piece.count):
			var on := i < left
			var h := 7.0 if piece.get("kind", "") == "nut" else 9.0
			var y := at.y + (9.0 - h) - (2.0 if fits and on else 0.0)
			if not on:
				MiniArt.box(ci, Rect2(x, y, 3, h), UiInk.WELL, Color(UiInk.OUTLINE, 0.35))
			else:
				var c: Color = piece.color
				MiniArt.box(ci, Rect2(x, y, 3, h), c, OUTLINE)
				ci.draw_rect(Rect2(x, y, 1, h), _light(c))
				ci.draw_rect(Rect2(x + 2.5, y, PX, h), _shade(c))
			x += 4
		x += 2
	return x - at.x


## The width of a crack, beside its hold: a short bar in the color of the
## cam that fits, and its name when [param label].
static func crack_tick(ci: CanvasItem, p: Vector2, width: int, label := false) -> void:
	var c := ClimbRack.width_color(width)
	var h := 4.0 + width
	var r := MiniArt.snap(Rect2(p + Vector2(0, -h / 2.0), Vector2(1.5, h)))
	MiniArt.box(ci, r, c, OUTLINE)
	ci.draw_rect(Rect2(r.position, Vector2(PX, h)), _light(c))
	if label:
		UI.tag(ci, p + Vector2(-6, 4), "%s %s" % [ClimbRack.width_name(width), ClimbRack.width_size(width)], UI.INK, 10, HORIZONTAL_ALIGNMENT_RIGHT)


## The tail of the rope, flaked in a pile at the belayer's feet.
static func rope_pile(color: Color, lit: Color, dark: Color) -> Texture2D:
	if _pictures.has("pile"):
		return _pictures.pile
	var im := Image.create_empty(44, 22, false, Image.FORMAT_RGBA8)
	# Loops of rope, back to front, each a flat ellipse three pixels thick.
	for loop: Array in [[Vector2(20, 9), 13.0, 5.0], [Vector2(26, 11), 14.0, 5.5], [Vector2(18, 13), 13.5, 5.5], [Vector2(23, 15), 12.0, 4.5]]:
		var at: Vector2 = loop[0]
		for pass_i in 2:
			for y in 22:
				for x in 44:
					var d := Vector2((x - at.x) / float(loop[1]), (y - at.y) / float(loop[2]))
					var off := (d.length() - 1.0) * float(loop[2])
					if pass_i == 0 and absf(off) < 2.1:
						im.set_pixel(x, y, OUTLINE)
					elif pass_i == 1 and absf(off) < 1.15:
						var tone := color
						if off > 0.35 and d.y < 0.0 or off < -0.35 and d.y > 0.0:
							tone = lit
						elif (x + y * 2) % 7 == 0:
							tone = dark
						im.set_pixel(x, y, tone)
	_pictures["pile"] = MiniArt.texture(im)
	return _pictures.pile


## The ring round a hold you can reach, white to be tinted, in a dark rim;
## [param broken] for a move with the same hand again.
static func ring(broken := false) -> Texture2D:
	var key := "ring%s" % broken
	if _pictures.has(key):
		return _pictures[key]
	var im := Image.create_empty(36, 36, false, Image.FORMAT_RGBA8)
	for y in 36:
		for x in 36:
			var d := Vector2(x - 17.5, y - 17.5)
			var r := d.length()
			if broken and fposmod(d.angle(), TAU / 6.0) > TAU / 9.0:
				continue
			if absf(r - 14.5) < 1.05:
				im.set_pixel(x, y, Color.WHITE)
			elif absf(r - 14.5) < 2.1:
				im.set_pixel(x, y, Color(OUTLINE, 0.75))
	_pictures[key] = MiniArt.texture(im)
	return _pictures[key]
