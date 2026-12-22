class_name ClimbUI
extends RefCounted
## The climbing screen's look-and-feel: the game's font, cream panels in a
## honey-oak rim as the menus wear, and a set of tiny gear icons. Everything
## draws onto a CanvasItem during its draw pass.

const FONT_PATH := "res://assets/fonts/NotoSans-Regular.ttf"

# The frames, the paper and the inks are the menus' own (UiInk, MiniArt), so
# the climbing screen is the same honey oak and cream as the rest of the game.
const WOOD_DARK := UiInk.OUTLINE
const WOOD := UiInk.OAK_SHADE
const WOOD_LIGHT := UiInk.OAK
const WOOD_HI := UiInk.OAK_LIT
const PAPER := UiInk.PAPER
const PAPER_DARK := UiInk.WELL
const GILT := UiInk.OAK
## Dark inks, for words on the paper.
const INK := UiInk.TEXT
const INK_SOFT := UiInk.DIM
const WARN_DARK := UiInk.SHORT
const GOOD_INK := UiInk.GOOD
## Pale letters, for words over the rock and the sky (with an outline).
const CREAM := Color("f5eee0")
const CREAM_SOFT := Color("d6bd88")
const SHADOW := Color(0.082, 0.078, 0.11, 0.9)

## The colours of gauges and timing zones.
const GOOD := Color("84b04a")
const GOOD_DARK := Color("aecb62")
const WARN := Color("d9772a")
const GOLD := Color("d8a63b")

## Marks the two ends of a timing zone on a gauge with dark posts that
## stand proud of the bar, so where the zone starts and stops is read from
## its shape and brightness, not from telling green from the red, orange or
## brown around it (for colorblind players). [param zone] is the zone's own
## rectangle; [param upright] for a gauge that runs up and down.
static func zone_ends(ci: CanvasItem, zone: Rect2, upright := false, alpha := 1.0) -> void:
	var post := Color(UiInk.OUTLINE, alpha)
	if upright:
		ci.draw_rect(Rect2(zone.position.x - 2, zone.position.y, zone.size.x + 4, 1), post)
		ci.draw_rect(Rect2(zone.position.x - 2, zone.end.y - 1, zone.size.x + 4, 1), post)
	else:
		ci.draw_rect(Rect2(zone.position.x, zone.position.y - 2, 1, zone.size.y + 4), post)
		ci.draw_rect(Rect2(zone.end.x - 1, zone.position.y - 2, 1, zone.size.y + 4), post)


static func font() -> Font:
	# the Settings font (pixel or smooth); these screens keep the Normal size
	return Settings.plain_font()


## For center/right alignment, [param pos] is the center or right edge of
## the text (Godot itself only aligns text inside a box): returns its left.
static func _aligned(pos: Vector2, s: String, size: int, align: int) -> Vector2:
	if align == HORIZONTAL_ALIGNMENT_LEFT:
		return pos
	var w := text_width(s, size)
	return pos - Vector2(w * 0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else w, 0)


## Text with a dark drop shadow, for use over the wall and sky. A positive
## [param width] clips it. [param alpha] fades it (the item's own modulate
## can't: that is for everything the item draws).
static func text(ci: CanvasItem, pos: Vector2, s: String, color := CREAM, size := 10, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, alpha := 1.0) -> void:
	var p := _aligned(pos, s, size, align).round()
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var shadow := Color(SHADOW, SHADOW.a * alpha)
	ci.draw_string(font(), p + Vector2(0, 1), s, left, width, size, shadow)
	ci.draw_string(font(), p + Vector2(1, 0), s, left, width, size, shadow)
	ci.draw_string(font(), p + Vector2(1, 1), s, left, width, size, shadow)
	ci.draw_string(font(), p, s, left, width, size, Color(color, color.a * alpha))


## Text with a 1 px dark outline all round, for labels over busy rock.
## [param alpha] fades it, as for [method text].
static func outlined(ci: CanvasItem, pos: Vector2, s: String, color := CREAM, size := 10, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, alpha := 1.0) -> void:
	var p := _aligned(pos, s, size, align).round()
	var left := HORIZONTAL_ALIGNMENT_LEFT
	# the eight copies overlap, so the outline fades faster to look even
	var shadow := Color(SHADOW, SHADOW.a * alpha * alpha)
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if dx != 0 or dy != 0:
				ci.draw_string(font(), p + Vector2(dx, dy), s, left, width, size, shadow)
	ci.draw_string(font(), p, s, left, width, size, Color(color, color.a * alpha))
	if size >= 14:
		# The big stamps: a second pass a screen pixel over makes the thin
		# strokes solid, so the outline doesn't swallow them.
		ci.draw_string(font(), p + Vector2(MiniArt.PX, 0), s, left, width, size, Color(color, color.a * alpha))
		ci.draw_string(font(), p + Vector2(0, -MiniArt.PX), s, left, width, size, Color(color, color.a * alpha))


## A label on a small cream chip, for words that sit on the wall itself (a
## hold's cost and kind, the reach's name). [param color] is the ink; a pale
## one (meant for the rock) is darkened until it reads on the paper.
static func tag(ci: CanvasItem, pos: Vector2, s: String, color := INK, size := 10, align := HORIZONTAL_ALIGNMENT_LEFT, alpha := 1.0) -> void:
	var p := _aligned(pos, s, size, align).round()
	var w := ceilf(text_width(s, size))
	var ascent := ceilf(font().get_ascent(size))
	var descent := ceilf(font().get_descent(size))
	var r := Rect2(p + Vector2(-3, -ascent), Vector2(w + 6, ascent + descent))
	ci.draw_rect(Rect2(r.position + Vector2(1, 1), r.size), _fade(Color(0.05, 0.04, 0.07, 0.35), alpha))
	ci.draw_rect(r.grow(MiniArt.PX), _fade(UiInk.OUTLINE, alpha))
	ci.draw_rect(r, _fade(UiInk.PAPER, alpha))
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, MiniArt.PX)), _fade(Color("fff8e4"), alpha))
	ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y - MiniArt.PX), Vector2(r.size.x, MiniArt.PX)), _fade(UiInk.WELL, alpha))
	ci.draw_string(font(), p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, _fade(on_paper(color), alpha))


## [param color] as an ink dark enough to read on the cream paper.
static func on_paper(color: Color) -> Color:
	var c := color
	if c.s < 0.25 and c.get_luminance() > 0.5:
		return Color(INK, color.a)
	while c.get_luminance() > 0.16:
		c = c.darkened(0.12)
	return Color(c, color.a)


## Ink on parchment: no shadow. [param alpha] fades it.
static func ink(ci: CanvasItem, pos: Vector2, s: String, color := INK, size := 10, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, alpha := 1.0) -> void:
	ci.draw_string(font(), _aligned(pos, s, size, align).round(), s, HORIZONTAL_ALIGNMENT_LEFT, width, size, _fade(color, alpha))


## Like [method ink], but each "[key]" in [param s] is drawn as a pixel
## button (see ButtonHints), for the keys hints on the climbing screens.
static func keys(ci: CanvasItem, pos: Vector2, s: String, color := INK, size := 10, align := HORIZONTAL_ALIGNMENT_LEFT, alpha := 1.0) -> void:
	var f := font()
	var w := keys_width(s, size)
	if align != HORIZONTAL_ALIGNMENT_LEFT:
		pos.x -= w * 0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else w
	ButtonHints.plain = true
	ButtonHints.draw_hint(ci, f, size, s, Vector2(pos.x, pos.y - f.get_ascent(size)).round(), color, 0, Color.BLACK, alpha)
	ButtonHints.plain = false


static func keys_width(s: String, size := 10) -> float:
	ButtonHints.plain = true
	var width := ButtonHints.line_width(font(), size, s)
	ButtonHints.plain = false
	return width


## The name of the button to show in a keys hint drawn on [param ci]:
## [param keyboard] ("Space") or [param gamepad] ("X"), for the device in use.
## The climbing screens' pad buttons are listed on the pause menu's Controls
## page: E is A, Space is X, Esc is B, Shift is Y, and the arrows are the stick.
static func button(ci: CanvasItem, keyboard: String, gamepad: String) -> String:
	return MenuInput.button(ci.get_tree() if ci and ci.is_inside_tree() else null, keyboard, gamepad)


static func wrap_lines(s: String, width: float, size := 10) -> PackedStringArray:
	var f := font()
	var out := PackedStringArray()
	for para in s.split("\n"):
		var line := ""
		for word in para.split(" "):
			var trial := word if line == "" else line + " " + word
			if f.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and line != "":
				out.append(line)
				line = word
			else:
				line = trial
		out.append(line)
	return out


static func text_width(s: String, size := 10) -> float:
	return font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func _fade(c: Color, alpha: float) -> Color:
	return c if alpha >= 1.0 else Color(c, c.a * alpha)


## A cream panel in a honey-oak rim; without [param frame], bare paper.
static func panel(ci: CanvasItem, r: Rect2, paper := PAPER, frame := true, alpha := 1.0) -> void:
	r = Rect2(r.position.round(), r.size.round())
	if frame:
		MiniArt.panel(ci, r, alpha)
	else:
		ci.draw_rect(r, _fade(paper, alpha))


## A bare strip of paper for small things over the sky, thinner than a panel.
static func strip(ci: CanvasItem, r: Rect2) -> void:
	r = Rect2(r.position.round(), r.size.round())
	ci.draw_rect(Rect2(r.position + Vector2(1, 1), r.size), Color(0.08, 0.06, 0.09, 0.3))
	ci.draw_rect(r.grow(1), UiInk.OUTLINE)
	ci.draw_rect(r.grow(MiniArt.PX), UiInk.OAK)
	ci.draw_rect(r, UiInk.CARD)


## A framed bar: [param frac] filled.
static func bar(ci: CanvasItem, r: Rect2, frac: float, fill: Color, _dark := Color.BLACK) -> void:
	MiniArt.bar(ci, r, frac, fill)


## An upright energy bar in a trough: fills from the bottom.
static func energy_bar(ci: CanvasItem, r: Rect2, frac: float, low: bool, flash: float) -> void:
	frac = clampf(frac, 0.0, 1.0)
	MiniArt.trough(ci, r)
	var inner := r.grow(-MiniArt.PX)
	var h := roundf(inner.size.y * frac * 2.0) * MiniArt.PX
	var col := WARN if low else GOOD
	if flash > 0.0:
		col = col.lerp(Color.WHITE, flash)
	if h > 0.0:
		upright_fill(ci, Rect2(inner.position.x, inner.end.y - h, inner.size.x, h), col)
	# Tick marks every quarter.
	for i in range(1, 4):
		ci.draw_rect(Rect2(r.position.x, r.position.y + roundf(r.size.y * i / 4.0), r.size.x, MiniArt.PX), Color(UiInk.OUTLINE, 0.45))


## A rounded fill for an upright gauge: lit down its left, shaded down its right.
static func upright_fill(ci: CanvasItem, r: Rect2, col: Color) -> void:
	ci.draw_rect(r, col)
	ci.draw_rect(Rect2(r.position + Vector2(MiniArt.PX, 0), Vector2(1, r.size.y)), col.lightened(0.28))
	ci.draw_rect(Rect2(Vector2(r.end.x - 1.5, r.position.y), Vector2(1.5, r.size.y)), col.darkened(0.2))
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, MiniArt.PX)), col.lightened(0.5))


# ---------------------------------------------------------------- icons

## The gear icons are the Backpack's own 32 x 32 pictures, shown at one art
## pixel to a screen pixel: 16 units of the menu grid.
const GEAR_ART := "gear/"
## Icons whose picture goes by another name.
const ICON_ART := {"food": "sack_lunch", "pin": "rusty_piton"}
const ICON_SIZE := 16

static var _icon_cache: Dictionary = {}


## The icon for a piece of gear, "food" or "star". "cam:2" is the cam in
## size 2's color (CamSizes).
static func icon_texture(id: String) -> Texture2D:
	if _icon_cache.has(id):
		return _icon_cache[id]
	var tex: ImageTexture = null
	if id == "star":
		tex = MiniArt.texture(_star())
	else:
		var path := GEAR_ART + "%s.png" % ICON_ART.get(id, id)
		if id.begins_with("cam:"):
			path = CamSizes.SIZES[CamSizes.size_of(int(id.get_slice(":", 1)))].icon.trim_prefix(MiniArt.SPRITES)
		if not ResourceLoader.exists(MiniArt.SPRITES + path):
			return null
		tex = MiniArt.texture(MiniArt.sprite(path))
	_icon_cache[id] = tex
	return tex


## A gold star, 24 pixels across in a 32-pixel square, lit from the upper left.
static func _star() -> Image:
	var im := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	var points := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		points.append(Vector2(15.5, 16.5) + Vector2(cos(a), sin(a)) * (12.0 if i % 2 == 0 else 5.2))
	for y in 32:
		for x in 32:
			var at := Vector2(x, y)
			if not Geometry2D.is_point_in_polygon(at, points):
				continue
			var d := at - Vector2(15.5, 16.5)
			var c := GOLD
			if d.x + d.y < -5.0:
				c = Color("f1cf6a")
			elif d.x + d.y > 6.0:
				c = Color("ad7a22")
			im.set_pixel(x, y, c)
	var filled := im.duplicate() as Image
	for y in range(1, 31):
		for x in range(1, 31):
			if filled.get_pixel(x, y).a > 0.0:
				continue
			for k: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if filled.get_pixel(x + k.x, y + k.y).a > 0.0:
					im.set_pixel(x, y, UiInk.OUTLINE)
					break
	return im


static func icon(ci: CanvasItem, id: String, pos: Vector2, tint := Color.WHITE) -> void:
	var tex := icon_texture(id)
	if tex:
		ci.draw_texture(tex, pos.round(), tint)


## An inventory slot: a square well in the paper, icon and count. A
## [param selected] one is lit like a chosen tab.
static func slot(ci: CanvasItem, pos: Vector2, id: String, count := -1, dim := false, selected := false) -> void:
	var r := Rect2(pos.round(), Vector2(18, 18))
	MiniArt.trough(ci, r)
	if selected:
		ci.draw_rect(r, UiInk.TAB)
		ci.draw_rect(Rect2(r.position, Vector2(r.size.x, MiniArt.PX)), Color("fff0c0"))
		ci.draw_rect(Rect2(r.position, Vector2(MiniArt.PX, r.size.y)), Color("fff0c0"))
	var tex := icon_texture(id)
	if tex:
		var at := pos.round() + Vector2(1, 1)
		if not dim:
			ci.draw_texture(tex, at + Vector2(1, 1), Color(0.165, 0.106, 0.078, 0.22))
		ci.draw_texture(tex, at, Color(1, 1, 1, 0.35) if dim else Color.WHITE)
	if count >= 0:
		# the count in ink on a scrap of paper in the corner
		var s := str(count)
		var w := text_width(s, 8)
		var badge := Rect2((pos + Vector2(18 - w - 2, 11)).round(), Vector2(w + 2, 8))
		ci.draw_rect(badge.grow(MiniArt.PX), UiInk.OUTLINE)
		ci.draw_rect(badge, UiInk.PAPER)
		ink(ci, pos + Vector2(17 - w, 18), s, Color(INK, 0.55) if dim else INK, 8)
