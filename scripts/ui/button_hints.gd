class_name ButtonHints
extends Label
## A hint line that draws each "[key]" in its text as a little pixel button,
## a keycap for the keyboard ("[E] OK", "[Up/Down] Choose") or the pad's own
## button ("[A] OK", "[LB/RB] Next tab", "[D-pad] Choose"), as cozy console
## games show their controls, instead of the name in brackets. Its text stays
## the plain string, so code and tests read it as before; only the drawing
## changes. Wraps like a Label when its autowrap is on.
##
## The same drawing is available to screens that draw their own HUD on a
## canvas (see [method draw_hint] and [method line_width]).

## Height of a button, in UI pixels.
const CAP_HEIGHT := 11
## Size of the name on a keycap.
const CAP_FONT_SIZE := 8
## Gap between a button and the word after it, and between two buttons
## of one hint ("[J/Esc]").
const CAP_GAP := 1.0
const PAIR_GAP := 1.0

const RIM := Color("2a1b14")
const KEY_TOP := Color("fbf3e2")
const KEY_FACE := Color("e9dcc0")
const KEY_LIP := Color("b89d72")
const PAD_FACE := Color("4d4652")
const PAD_TOP := Color("6d6573")
const PAD_LIP := Color("37313b")
const PAD_TEXT := Color("f5eee0")
const STICK_RING := Color("9a92a0")
const SHADOW := Color(0, 0, 0, 0.35)
## The pad's face buttons, in the colors most pads print on them.
const FACE_COLORS := {"A": Color("5c9a3c"), "B": Color("c0483a"), "X": Color("3f74b8"), "Y": Color("d8a63b")}
## Names drawn as one picture even though they hold a slash.
const WHOLE := ["Up/Down", "Left/Right", "D-pad L/R", "D-pad U/D"]

static var _pattern: RegEx


func _init() -> void:
	# Lay the text out (so the Label keeps its size and wrapping) but draw
	# none of it; _draw paints the words and buttons instead.
	visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	visible_characters = 0


var _measured := ""
var _wrapped_min := 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_READY:
		_fit_rows()
		_measured = ""
	elif what == NOTIFICATION_RESIZED and autowrap_mode != TextServer.AUTOWRAP_OFF:
		_measured = ""


## Buttons can come out a pixel or two wider than the bracketed names the
## Label measures, so once the text changes the label widens to hold them,
## and a bubble or centered row sized to it still fits.
func _process(_delta: float) -> void:
	fit_now()


## Widens the label for its buttons now, not at its next frame: for a box
## placed by its size the same frame its text changes (the HUD's prompt).
func fit_now() -> void:
	if text == _measured:
		return
	_measured = text
	var box := get_theme_stylebox("normal")
	var margins := box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT) if box else 0.0
	if autowrap_mode == TextServer.AUTOWRAP_OFF:
		if _wrapped_min > 0.0:
			_wrapped_min = 0.0
			custom_minimum_size.y = ceilf(CAP_HEIGHT * UiText.scale()) + 1.0
		custom_minimum_size.x = 0.0
		var label_width := get_minimum_size().x
		var needed := ceilf(content_width()) + margins
		if needed > label_width:
			custom_minimum_size.x = needed
	else:
		_fit_wrapped(margins)


## A wrapped hint can take a line more with its buttons drawn than the Label
## counts from the bracketed names (the buttons grow with the Text size), so
## the label is made as tall as the lines it will draw.
func _fit_wrapped(margins: float) -> void:
	var font := get_theme_font("font")
	var width := (custom_minimum_size.x if custom_minimum_size.x > 0.0 else size.x) - margins
	if font == null or width <= 0.0:
		return
	var font_size := get_theme_font_size("font_size")
	plain = font == Settings.plain_font()
	var lines := layout(text, font, font_size, width).size()
	plain = false
	var line_height := font.get_height(font_size) + get_theme_constant("line_spacing")
	var box := get_theme_stylebox("normal")
	var tall := line_height * lines + (box.get_margin(SIDE_TOP) + box.get_margin(SIDE_BOTTOM) if box else 0.0)
	var least := ceilf(tall) if lines > get_line_count() else 0.0
	if not is_equal_approx(_wrapped_min, least):
		_wrapped_min = least
		custom_minimum_size.y = maxf(least, ceilf(CAP_HEIGHT * UiText.scale()) + 1.0)


## Makes each line at least a button tall, so buttons on a small font's
## lines don't run into the next line.
func _fit_rows() -> void:
	var font := get_theme_font("font")
	if font == null:
		return
	var height := font.get_height(get_theme_font_size("font_size"))
	plain = font == Settings.plain_font()
	var cap := ceilf(CAP_HEIGHT * cap_scale()) + 1.0
	plain = false
	custom_minimum_size.y = maxf(custom_minimum_size.y, cap)
	if height < cap and not has_theme_constant_override("line_spacing"):
		add_theme_constant_override("line_spacing", int(ceilf(cap - height)))


func _draw() -> void:
	if text == "":
		return
	var font := get_theme_font("font")
	plain = font == Settings.plain_font()
	var font_size := get_theme_font_size("font_size")
	var color := get_theme_color("font_color")
	var outline := get_theme_constant("outline_size")
	var outline_color := get_theme_color("font_outline_color")
	var shadow_color := get_theme_color("font_shadow_color")
	var shadow_offset := Vector2(get_theme_constant("shadow_offset_x"), get_theme_constant("shadow_offset_y"))
	var box := get_theme_stylebox("normal")
	var inner := Rect2(Vector2.ZERO, size)
	if box:
		inner = inner.grow_individual(-box.get_margin(SIDE_LEFT), -box.get_margin(SIDE_TOP), -box.get_margin(SIDE_RIGHT), -box.get_margin(SIDE_BOTTOM))
	var line_height := font.get_height(font_size) + get_theme_constant("line_spacing")
	var lines := layout(text, font, font_size, inner.size.x if autowrap_mode != TextServer.AUTOWRAP_OFF else INF)
	var pad := gamepad(get_tree())
	var total := line_height * lines.size()
	var y := inner.position.y
	match vertical_alignment:
		VERTICAL_ALIGNMENT_CENTER:
			y += floorf((inner.size.y - total) / 2.0)
		VERTICAL_ALIGNMENT_BOTTOM:
			y += inner.size.y - total
	for line: Array in lines:
		var width := _items_width(line, font, font_size)
		var x := inner.position.x
		match horizontal_alignment:
			HORIZONTAL_ALIGNMENT_CENTER:
				x += floorf((inner.size.x - width) / 2.0)
			HORIZONTAL_ALIGNMENT_RIGHT:
				x += inner.size.x - width
		_draw_items(self, line, font, font_size, Vector2(x, y), line_height, color, outline, outline_color, pad, shadow_offset, shadow_color)
		y += line_height
	plain = false


## The width the hint takes on one line, drawn with its buttons.
func content_width() -> float:
	var font := get_theme_font("font")
	var font_size := get_theme_font_size("font_size")
	var widest := 0.0
	plain = font == Settings.plain_font()
	for line: Array in layout(text, font, font_size, INF):
		widest = maxf(widest, _items_width(line, font, font_size))
	plain = false
	return widest


## Draws [param hint] on [param ci] with its top left at [param at]: one line,
## for screens that draw their own HUD.
static func draw_hint(ci: CanvasItem, font: Font, font_size: int, hint: String, at: Vector2, color: Color, outline := 0, outline_color := Color.BLACK, alpha := 1.0) -> void:
	var pad := gamepad(ci.get_tree() if ci.is_inside_tree() else null)
	for line: Array in layout(hint, font, font_size, INF):
		_draw_items(ci, line, font, font_size, at, font.get_height(font_size), color, outline, outline_color, pad, Vector2.ZERO, Color(0, 0, 0, 0), alpha)
		at.y += font.get_height(font_size)


## The width [param hint] takes on one line, with its buttons drawn.
static func line_width(font: Font, font_size: int, hint: String) -> float:
	var widest := 0.0
	for line: Array in layout(hint, font, font_size, INF):
		widest = maxf(widest, _items_width(line, font, font_size))
	return widest


## Splits [param hint] into lines of items: a word (with the spaces after
## it) is a String, a button is a Dictionary {"key": name}. Breaks lines at
## "\n" and, when a line would pass [param width], between items.
static func layout(hint: String, font: Font, font_size: int, width: float) -> Array:
	if _pattern == null:
		_pattern = RegEx.create_from_string("\\[([^\\]]+)\\]")
	var lines: Array = []
	for source in hint.split("\n"):
		var items: Array = []
		var at := 0
		for found in _pattern.search_all(source):
			_add_words(items, source.substr(at, found.get_start() - at))
			items.append({"key": found.get_string(1)})
			at = found.get_end()
		_add_words(items, source.substr(at))
		var line: Array = []
		var used := 0.0
		for n in items.size():
			var item: Variant = items[n]
			var w := _item_width(item, font, font_size)
			# a button and the word after it ("[Esc] Close") stay on one line:
			# the line breaks before the button, never between the two
			var need := w
			if item is Dictionary:
				# the space after the button, then its word
				var k := n + 1
				while k < items.size() and items[k] is String:
					need += _item_width(items[k], font, font_size)
					if (items[k] as String).strip_edges() != "":
						break
					k += 1
			var after_button := false
			if item is String:
				var back := n - 1
				while back >= 0 and items[back] is String and (items[back] as String).strip_edges() == "":
					back -= 1
				after_button = back >= 0 and items[back] is Dictionary and back >= n - 2
			if not line.is_empty() and not after_button and used + need > width + 0.5:
				lines.append(line)
				line = []
				used = 0.0
				if item is String and item.strip_edges() == "":
					continue
			line.append(item)
			used += w
		lines.append(line)
	return lines


static func _add_words(items: Array, run: String) -> void:
	var word := ""
	for i in run.length():
		var ch := run[i]
		if ch != " " and word.ends_with(" "):
			items.append(word)
			word = ""
		word += ch
	if word != "":
		items.append(word)


static func _items_width(line: Array, font: Font, font_size: int) -> float:
	var width := 0.0
	for item in line:
		width += _item_width(item, font, font_size)
	# a line's trailing spaces don't count toward where it sits
	if not line.is_empty() and line[-1] is String:
		var last: String = line[-1]
		width -= font.get_string_size(last, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x - font.get_string_size(last.strip_edges(false, true), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return width


static func _item_width(item: Variant, font: Font, font_size: int) -> float:
	if item is String:
		return font.get_string_size(item, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return key_width(item.key, font) + CAP_GAP * cap_scale()


static func _fade(c: Color, alpha: float) -> Color:
	return c if alpha >= 1.0 else Color(c, c.a * alpha)


static func _draw_items(ci: CanvasItem, line: Array, font: Font, font_size: int, at: Vector2, line_height: float, color: Color, outline: int, outline_color: Color, pad: bool, shadow_offset := Vector2.ZERO, shadow_color := Color(0, 0, 0, 0), alpha := 1.0) -> void:
	var x := at.x
	var ascent := font.get_ascent(font_size)
	var baseline := at.y + roundf((line_height - font.get_height(font_size)) / 2.0) + ascent
	var draw_color := _fade(color, alpha)
	var draw_outline := _fade(outline_color, alpha)
	for item in line:
		if item is String:
			if outline > 0:
				ci.draw_string_outline(font, Vector2(x, baseline), item, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, draw_outline)
			elif shadow_color.a > 0.0 and shadow_offset != Vector2.ZERO:
				ci.draw_string(font, Vector2(x, baseline) + shadow_offset, item, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(shadow_color, shadow_color.a * draw_color.a))
			ci.draw_string(font, Vector2(x, baseline), item, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, draw_color)
			x += font.get_string_size(item, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		else:
			var top := roundf(at.y + (line_height - CAP_HEIGHT * cap_scale()) / 2.0)
			x += draw_key(ci, font, item.key, Vector2(roundf(x), top), pad, alpha) + CAP_GAP * cap_scale()


# ---------------------------------------------------------------- the buttons


## True when hints name the pad's buttons, so "B" is the red face button
## rather than the B key.
static func gamepad(tree: SceneTree) -> bool:
	return MenuInput.button(tree, "k", "g") == "g"


## The parts one hint names: "J/Esc" is two keys, "Up/Down" is one picture.
static func _parts(key: String) -> PackedStringArray:
	if key in WHOLE:
		return PackedStringArray([key])
	return key.split("/")


## How much bigger than drawn the buttons are: they grow with the letters
## (Settings > Text size), so a hint's keys stay as readable as its words.
static func cap_scale() -> float:
	return 1.0 if plain else UiText.scale()


## True while a screen that keeps its own letter size (the activities'
## drawn gauges, see Settings.plain_font) draws its prompts.
static var plain := false


## The buttons are drawn on their own little grid (11 px tall) from
## [member _origin], each rectangle stretched by [member _grow].
static var _origin := Vector2.ZERO
static var _grow := 1.0


static func _rect(ci: CanvasItem, r: Rect2, color: Color) -> void:
	ci.draw_rect(Rect2(_origin + (r.position - _origin) * _grow, r.size * _grow), color)


## Width of the button(s) for [param key], in UI pixels.
static func key_width(key: String, font: Font) -> float:
	var width := 0.0
	var parts := _parts(key)
	for part in parts:
		width += _part_width(part, font)
	return ceilf((width + PAIR_GAP * (parts.size() - 1)) * cap_scale())


static func _part_width(part: String, font: Font) -> float:
	match part:
		"Up/Down", "Left/Right":
			return 2.0 * 9.0 + PAIR_GAP
		"Arrows":
			return 15.0
		"D-pad", "D-pad L/R", "D-pad U/D", "Stick", "L stick", "R stick":
			return 11.0
	if part in FACE_COLORS:
		return 11.0
	# on the buttons' own grid: the name's width there, plus the cap's sides
	return maxf(9.0, ceilf(font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, CAP_FONT_SIZE).x / cap_scale()) + 6.0)


## Draws the button(s) for [param key] with their top left at [param at];
## returns the width used.
static func draw_key(ci: CanvasItem, font: Font, key: String, at: Vector2, pad := false, alpha := 1.0) -> float:
	var x := at.x
	var parts := _parts(key)
	_origin = at
	_grow = cap_scale()
	for i in parts.size():
		var part := parts[i]
		var w := _part_width(part, font)
		var spot := Vector2(x, at.y)
		match part:
			"Up/Down":
				_keycap(ci, Rect2(spot, Vector2(9, CAP_HEIGHT)), alpha)
				_arrow(ci, spot + Vector2(2, 3), Vector2i.UP, alpha)
				_keycap(ci, Rect2(spot + Vector2(10, 0), Vector2(9, CAP_HEIGHT)), alpha)
				_arrow(ci, spot + Vector2(12, 3), Vector2i.DOWN, alpha)
			"Left/Right":
				_keycap(ci, Rect2(spot, Vector2(9, CAP_HEIGHT)), alpha)
				_arrow(ci, spot + Vector2(3, 2), Vector2i.LEFT, alpha)
				_keycap(ci, Rect2(spot + Vector2(10, 0), Vector2(9, CAP_HEIGHT)), alpha)
				_arrow(ci, spot + Vector2(13, 2), Vector2i.RIGHT, alpha)
			"Arrows":
				_keycap(ci, Rect2(spot, Vector2(w, CAP_HEIGHT)), alpha)
				_arrow(ci, spot + Vector2(2, 2), Vector2i.LEFT, alpha)
				_dot_arrows(ci, spot + Vector2(5, 1), alpha)
				_arrow(ci, spot + Vector2(11, 2), Vector2i.RIGHT, alpha)
			"A", "B", "X", "Y" when pad:
				_face_button(ci, spot, FACE_COLORS[part], part, font, alpha)
			"D-pad", "D-pad L/R", "D-pad U/D":
				_dpad(ci, spot, part, alpha)
			"Stick", "L stick", "R stick":
				_stick(ci, spot, alpha)
			"LB", "RB", "L3", "R3", "LT", "RT", "Back", "Start", "Menu", "View", "Select":
				_pill(ci, Rect2(spot, Vector2(w, CAP_HEIGHT)), part, font, alpha)
			_:
				_keycap(ci, Rect2(spot, Vector2(w, CAP_HEIGHT)), alpha)
				_cap_text(ci, font, part, Rect2(spot, Vector2(w, CAP_HEIGHT - 2)), _fade(RIM, alpha))
		x += w + PAIR_GAP
	return ceilf((x - PAIR_GAP - at.x) * _grow)


## A rounded box, its corners stepped a screen pixel (half a menu pixel) at a
## time.
static func _round(ci: CanvasItem, r: Rect2, color: Color) -> void:
	_rect(ci, Rect2(r.position + Vector2(1.5, 0), r.size - Vector2(3, 0)), color)
	_rect(ci, Rect2(r.position + Vector2(1, 0.5), Vector2(0.5, r.size.y - 1)), color)
	_rect(ci, Rect2(r.position + Vector2(r.size.x - 1.5, 0.5), Vector2(0.5, r.size.y - 1)), color)
	_rect(ci, Rect2(r.position + Vector2(0.5, 1), Vector2(0.5, r.size.y - 2)), color)
	_rect(ci, Rect2(r.position + Vector2(r.size.x - 1, 1), Vector2(0.5, r.size.y - 2)), color)
	_rect(ci, Rect2(r.position + Vector2(0, 1.5), Vector2(0.5, r.size.y - 3)), color)
	_rect(ci, Rect2(r.position + Vector2(r.size.x - 0.5, 1.5), Vector2(0.5, r.size.y - 3)), color)


## A keyboard key: a dark rounded rim, a light top edge, the cream face and a
## darker lip under it, with a soft shadow below.
static func _keycap(ci: CanvasItem, r: Rect2, alpha := 1.0) -> void:
	var p := r.position
	var w := r.size.x
	var h := r.size.y
	_round(ci, Rect2(p + Vector2(0.5, 1), Vector2(w, h - 1)), _fade(SHADOW, alpha))
	_round(ci, Rect2(p, Vector2(w, h - 1)), _fade(RIM, alpha))
	_round(ci, Rect2(p + Vector2(0.5, 0.5), Vector2(w - 1, h - 2)), _fade(KEY_LIP, alpha))
	_round(ci, Rect2(p + Vector2(0.5, 0.5), Vector2(w - 1, h - 3.5)), _fade(KEY_TOP, alpha))
	_round(ci, Rect2(p + Vector2(1, 1), Vector2(w - 2, h - 4.5)), _fade(KEY_FACE, alpha))
	_rect(ci, Rect2(p + Vector2(2, h - 2), Vector2(w - 4, 0.5)), _fade(KEY_LIP.darkened(0.12), alpha))


## A shoulder button or a small center button: a dark rounded pill.
static func _pill(ci: CanvasItem, r: Rect2, label: String, font: Font, alpha := 1.0) -> void:
	var p := r.position
	var w := r.size.x
	var h := r.size.y
	var rim := _fade(RIM, alpha)
	var face := _fade(PAD_FACE, alpha)
	_rect(ci, Rect2(p + Vector2(1, h - 1), Vector2(w - 1, 1)), _fade(SHADOW, alpha))
	_rect(ci, Rect2(p + Vector2(2, 0), Vector2(w - 4, h - 1)), rim)
	_rect(ci, Rect2(p + Vector2(0, 2), Vector2(w, h - 5)), rim)
	_rect(ci, Rect2(p + Vector2(1, 1), Vector2(w - 2, h - 3)), rim)
	_rect(ci, Rect2(p + Vector2(2, 1), Vector2(w - 4, h - 3)), face)
	_rect(ci, Rect2(p + Vector2(1, 2), Vector2(w - 2, h - 5)), face)
	_rect(ci, Rect2(p + Vector2(2, 1), Vector2(w - 4, 1)), _fade(PAD_TOP, alpha))
	_rect(ci, Rect2(p + Vector2(2, h - 3), Vector2(w - 4, 1)), _fade(PAD_LIP, alpha))
	_cap_text(ci, font, label, Rect2(p, Vector2(w, h - 1)), _fade(PAD_TEXT, alpha))


## An 11 px disc, drawn in half-pixel rows so its edge is round on screen.
static func _disc(ci: CanvasItem, at: Vector2, rim: Color, fill: Color, lip: Color) -> void:
	var centre := at + Vector2(5.5, 5.5)
	for i in 22:
		var y := at.y + i * 0.5
		var off := y + 0.25 - centre.y
		var outer := roundf(sqrt(maxf(5.6 * 5.6 - off * off, 0.0)) * 2.0) / 2.0
		_rect(ci, Rect2(centre.x - outer, y, outer * 2.0, 0.5), rim)
		if absf(off) < 4.6:
			var inner := roundf(sqrt(4.6 * 4.6 - off * off) * 2.0) / 2.0
			_rect(ci, Rect2(centre.x - inner, y, inner * 2.0, 0.5), lip if off > 2.4 else fill)


## A face button: a colored disc with its letter.
static func _face_button(ci: CanvasItem, at: Vector2, color: Color, letter: String, font: Font, alpha := 1.0) -> void:
	_rect(ci, Rect2(at + Vector2(3, 11), Vector2(5, 1)), _fade(SHADOW, alpha))
	_disc(ci, at, _fade(RIM, alpha), _fade(color, alpha), _fade(color.darkened(0.3), alpha))
	_rect(ci, Rect2(at + Vector2(3, 2), Vector2(2, 1)), _fade(color.lightened(0.35), alpha))
	_cap_text(ci, font, letter, Rect2(at, Vector2(11, 10)), _fade(PAD_TEXT, alpha))


## The thumbstick: a grey disc with a darker dip in it.
static func _stick(ci: CanvasItem, at: Vector2, alpha := 1.0) -> void:
	_disc(ci, at, _fade(RIM, alpha), _fade(STICK_RING, alpha), _fade(PAD_TOP, alpha))
	var face := _fade(PAD_FACE, alpha)
	_rect(ci, Rect2(at + Vector2(3, 4), Vector2(5, 3)), face)
	_rect(ci, Rect2(at + Vector2(4, 3), Vector2(3, 5)), face)
	_rect(ci, Rect2(at + Vector2(4, 4), Vector2(3, 1)), _fade(PAD_LIP, alpha))


## The D-pad: a dark cross, with the arms in use lit.
static func _dpad(ci: CanvasItem, at: Vector2, part: String, alpha := 1.0) -> void:
	var rim := _fade(RIM, alpha)
	var top := _fade(PAD_TOP, alpha)
	_rect(ci, Rect2(at + Vector2(3, 0), Vector2(5, 11)), rim)
	_rect(ci, Rect2(at + Vector2(0, 3), Vector2(11, 5)), rim)
	_rect(ci, Rect2(at + Vector2(4, 1), Vector2(3, 9)), top)
	_rect(ci, Rect2(at + Vector2(1, 4), Vector2(9, 3)), top)
	_rect(ci, Rect2(at + Vector2(4, 4), Vector2(3, 3)), _fade(PAD_FACE, alpha))
	var lit := _fade(PAD_TEXT, alpha)
	if part != "D-pad L/R":
		_rect(ci, Rect2(at + Vector2(4, 1), Vector2(3, 2)), lit)
		_rect(ci, Rect2(at + Vector2(4, 8), Vector2(3, 2)), lit)
	if part != "D-pad U/D":
		_rect(ci, Rect2(at + Vector2(1, 4), Vector2(2, 3)), lit)
		_rect(ci, Rect2(at + Vector2(8, 4), Vector2(2, 3)), lit)


## A small solid arrow, 5x3 (up and down) or 3x5 (left and right), with its
## top left at [param at].
static func _arrow(ci: CanvasItem, at: Vector2, dir: Vector2i, alpha := 1.0) -> void:
	var rim := _fade(RIM, alpha)
	for i in 3:
		match dir:
			Vector2i.UP:
				_rect(ci, Rect2(at + Vector2(2 - i, i), Vector2(1 + 2 * i, 1)), rim)
			Vector2i.DOWN:
				_rect(ci, Rect2(at + Vector2(i, i), Vector2(5 - 2 * i, 1)), rim)
			Vector2i.LEFT:
				_rect(ci, Rect2(at + Vector2(i, 2 - i), Vector2(1, 1 + 2 * i)), rim)
			Vector2i.RIGHT:
				_rect(ci, Rect2(at + Vector2(i, i), Vector2(1, 5 - 2 * i)), rim)


## Up and down arrows stacked, 5 wide, between the left and right ones.
static func _dot_arrows(ci: CanvasItem, at: Vector2, alpha := 1.0) -> void:
	var rim := _fade(RIM, alpha)
	_rect(ci, Rect2(at + Vector2(2, 0), Vector2(1, 1)), rim)
	_rect(ci, Rect2(at + Vector2(1, 1), Vector2(3, 1)), rim)
	_rect(ci, Rect2(at + Vector2(1, 5), Vector2(3, 1)), rim)
	_rect(ci, Rect2(at + Vector2(2, 6), Vector2(1, 1)), rim)


static func _cap_text(ci: CanvasItem, font: Font, label: String, r: Rect2, color: Color) -> void:
	# the name is drawn with the (already bigger) letters, in the stretched cap
	r = Rect2(_origin + (r.position - _origin) * _grow, r.size * _grow)
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, CAP_FONT_SIZE).x
	var x := roundf(r.position.x + (r.size.x - w) / 2.0)
	var y := roundf(r.position.y + (r.size.y - font.get_height(CAP_FONT_SIZE)) / 2.0) + font.get_ascent(CAP_FONT_SIZE)
	ci.draw_string(font, Vector2(x, y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, CAP_FONT_SIZE, color)
