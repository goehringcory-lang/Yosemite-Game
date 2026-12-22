extends Node
## Draws the UI's art into assets/ui. The nine-slice panel is a warm cream card
## in a honey-oak rim, lit from the upper left, with soft rounded corners and a
## short drop shadow down and to the right (stage 5 of docs/LOOK_TEST.md). In
## the same oak and paper: the clock's plaque, the portrait frame, the backpack's
## slots (plain and chosen), nested cards, the HUD's floating card, active and
## idle tabs, the use prompt, the bar behind a chosen row, and the next arrow.
##   godot --headless --path . res://tools/ui/ui_art.tscn
## The theme (assets/ui/theme.tres) stretches the panels with an 8 px margin.
## The colours are UiInk's (scripts/ui/ui_ink.gd), which the text uses too.
## assets/ui/dark/ holds the earlier dark-wood pieces the climbing screen's
## falls overlay still wears; nothing here repaints them.

## Each piece is painted at twice its menu size, one art pixel to one screen
## pixel, and FineArt.tex() hands it out at menu size (the margins below are in
## menu pixels, so half the art's).

const SIZE := 64
## The frame's own size. The columns and rows past it are the drop shadow.
const FRAME := 60
const SHADOW := Color(0.08, 0.06, 0.09)
## The line where the rim meets the paper: shaded on the lit side, where the
## rim stands over it, and bright on the far side.
const LIP_SHADE := Color("dfc594")
const LIP_LIT := Color("fff8e4")
## The oak's own marks: a grain line along the rim and the brass pins.
const GRAIN := Color("b8661c")
const GRAIN_LIT := Color("ffbc55")
const BRASS := Color("ffd36a")
const BRASS_SHADE := Color("9a5a1c")


func _ready() -> void:
	var panel := _blank()
	_frame(panel)
	_shadow(panel)
	_save(panel, "panel")
	# banners, and the clock and place-name plaques, are the same card
	_save(panel, "panel_banner")
	_save(panel, "plaque")
	_piece("tag", 24, 24, _tag)
	_piece("tab_idle", 24, 24, _tab_idle)
	_piece("portrait_frame", 48, 48, _portrait_frame)
	_piece("slot", 40, 40, _slot.bind(false))
	_piece("slot_chosen", 40, 40, _slot.bind(true))
	_piece("card", 40, 40, _card)
	_piece("float_card", 40, 40, _float_card)
	_piece("prompt_pill", 32, 32, _prompt_pill)
	_piece("select", 20, 18, _select)
	_piece("next", 18, 12, _next)
	print("ui art painted")
	get_tree().quit()


func _piece(piece: String, w: int, h: int, paint: Callable) -> void:
	var im := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	paint.call(im)
	_save(im, piece)


func _blank() -> Image:
	return Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)


func _save(im: Image, name: String) -> void:
	var path := ProjectSettings.globalize_path("res://assets/ui/%s.png" % name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	im.save_png(path)


## True when a pixel is inside a [param n] square [param inset] pixels in, with
## corners rounded by [param r].
func _in_round(x: int, y: int, n: int, inset: int, r: int) -> bool:
	var a := inset
	var b := n - 1 - inset
	if x < a or y < a or x > b or y > b:
		return false
	var dx := maxi(maxi(a + r - x, x - (b - r)), 0)
	var dy := maxi(maxi(a + r - y, y - (b - r)), 0)
	return dx * dx + dy * dy <= r * r + r


## How far a pixel sits inside a rounded [param n] square: 0 on its outline,
## -1 outside it, [param most] at the deepest.
func _depth(x: int, y: int, n: int, r: int, most: int) -> int:
	var depth := -1
	for inset in most + 1:
		if not _in_round(x, y, n, inset, maxi(r - inset, 0)):
			break
		depth = inset
	return depth


## Honey oak [param ring] deep in a rim from ring [param first] to [param last]:
## a bright edge, the face with one grain line along it, a shaded edge. Lit
## along the top and left, in shade along the bottom and right.
func _oak(x: int, y: int, n: int, ring: int, first: int, last: int) -> Color:
	var lit := x + y < n - 1
	if ring == first:
		return UiInk.OAK_LIT if lit else UiInk.OAK
	if ring == last:
		return UiInk.OAK if lit else UiInk.OAK_SHADE
	if last - first >= 4 and ring == first + 2:
		return GRAIN_LIT if lit else GRAIN
	return UiInk.OAK


## A round brass pin, 4 px across, its top left at [param at].
func _pin(im: Image, at: Vector2i) -> void:
	var rows := [".##.", "#*+#", "#++#", ".##."]
	var colors := {"#": UiInk.OUTLINE, "*": Color("fff6c8"), "+": BRASS}
	for y in 4:
		for x in 4:
			var mark: String = rows[y][x]
			if mark != ".":
				var color: Color = colors[mark]
				if mark == "+" and y == 2:
					color = BRASS_SHADE
				im.set_pixel(at.x + x, at.y + y, color)


## The panel: outline, a carved oak rim with a brass pin in each corner, the
## lip, and flat paper. The whole stretched middle is one colour (polish_test
## checks), so nothing bands.
func _frame(im: Image) -> void:
	for y in FRAME:
		for x in FRAME:
			var near := x + y < FRAME - 1
			var ring := _depth(x, y, FRAME, 9, 11)
			var color := UiInk.PAPER
			match ring:
				-1:
					continue
				0, 1:
					color = UiInk.OUTLINE
				2, 3, 4, 5, 6, 7:
					color = _oak(x, y, FRAME, ring, 2, 7)
				8:
					color = UiInk.OUTLINE.lerp(UiInk.OAK_SHADE, 0.45)
				9:
					color = LIP_SHADE if near else LIP_LIT
				10:
					color = LIP_SHADE.lerp(UiInk.PAPER, 0.5) if near else UiInk.PAPER
			im.set_pixel(x, y, color)
	for at: Vector2i in [Vector2i(4, 4), Vector2i(FRAME - 8, 4), Vector2i(4, FRAME - 8), Vector2i(FRAME - 8, FRAME - 8)]:
		_pin(im, at)


## A soft drop shadow down and to the right, rounded like the frame.
func _shadow(im: Image) -> void:
	var alphas := [0.46, 0.36, 0.22, 0.1]
	for y in SIZE:
		for x in SIZE:
			if im.get_pixel(x, y).a > 0.0:
				continue
			for step in [1, 2, 3, 4]:
				if _in_round(x - step, y - step, FRAME, 0, 9):
					im.set_pixel(x, y, Color(SHADOW, alphas[step - 1]))
					break


## A tab's shape: square, its top corners rounded.
func _outside_tab(x: int, y: int, w: int) -> bool:
	var dx := maxi(maxi(3 - x, x - (w - 4)), 0)
	var dy := maxi(3 - y, 0)
	return dx * dx + dy * dy > 10


## A honey tab: the open page's, and the plate a menu's title sits on. Its
## bottom rows are oak, the same line the tabs stand on.
func _tag(im: Image) -> void:
	for y in 24:
		for x in 24:
			if _outside_tab(x, y, 24):
				continue
			var color := UiInk.TAB
			var edge := x < 2 or x > 21 or y < 2 or _outside_tab(x - 1, y, 24) \
					or _outside_tab(x + 1, y, 24) or _outside_tab(x, y - 1, 24)
			if edge:
				color = UiInk.OUTLINE
			elif y == 2:
				color = Color("fff0c4")
			elif y == 3:
				color = Color("ffe3a4")
			elif y == 23:
				color = UiInk.OAK_SHADE
			elif y >= 21:
				color = UiInk.OAK
			elif x == 21 or y == 19:
				color = Color("e2a950")
			elif x == 2:
				color = Color("fbd486")
			im.set_pixel(x, y, color)


## A tab for a page that isn't open: plain darker paper, tucked behind.
func _tab_idle(im: Image) -> void:
	for y in 24:
		for x in 24:
			if _outside_tab(x, y, 24):
				continue
			var color := UiInk.TAB_IDLE
			var edge := x < 2 or x > 21 or y < 2 or _outside_tab(x - 1, y, 24) \
					or _outside_tab(x + 1, y, 24) or _outside_tab(x, y - 1, 24)
			if edge:
				color = Color("b88a4c")
			elif y == 2:
				color = Color("f4e4bc")
			elif y == 3 or x == 2:
				color = Color("efdcb0")
			elif y == 23:
				color = Color("c4a66c")
			elif y >= 21 or x == 21:
				color = Color("d0b47c")
			elif y == 19:
				color = Color("ddc48c")
			im.set_pixel(x, y, color)


## An oak portrait frame (6 px nine-slice margin) with the portraits' own warm
## matte inside, pinned at the corners.
func _portrait_frame(im: Image) -> void:
	var n := 48
	for y in n:
		for x in n:
			var near := x + y < n - 1
			var ring := _depth(x, y, n, 4, 8)
			var color := Color("cdb888")
			match ring:
				-1:
					continue
				0, 1:
					color = UiInk.OUTLINE
				2, 3, 4, 5:
					color = _oak(x, y, n, ring, 2, 5)
				6:
					color = UiInk.OUTLINE.lerp(UiInk.OAK_SHADE, 0.45)
				7:
					color = Color("8a5a30") if near else Color("f4dba4")
			im.set_pixel(x, y, color)
	for at: Vector2i in [Vector2i(3, 3), Vector2i(n - 7, 3), Vector2i(3, n - 7), Vector2i(n - 7, n - 7)]:
		_pin(im, at)


## A backpack or collection slot (4 px margin): a shallow well in the paper.
## The chosen one stands up in a bright honey rim.
func _slot(im: Image, chosen: bool) -> void:
	var n := 40
	for y in n:
		for x in n:
			var ring := _depth(x, y, n, 5, 7)
			var near := x + y < n - 1
			var color := Color("fbeec8") if chosen else UiInk.WELL
			match ring:
				-1:
					continue
				0:
					color = UiInk.OUTLINE if chosen else Color("a87a42")
				1:
					if chosen:
						color = UiInk.OUTLINE
					else:
						color = Color("c2a467") if near else Color("efdcae")
				2:
					if chosen:
						color = Color("fff0b0") if near else Color("ffcf62")
					else:
						color = Color("d3b87c") if near else Color("f4e3b8")
				3, 4:
					if chosen:
						color = Color("ffcf62") if near else Color("ee9a2c")
					elif ring == 3 and near:
						color = Color("ddc48a")
				5:
					if chosen:
						color = Color("ee9a2c") if near else Color("ffcf62")
			im.set_pixel(x, y, color)


## A nested card (5 px margin) for quest entries, a shop's details and the
## pause menu's side card: darker paper with a thin oak line, no rim.
func _card(im: Image) -> void:
	var n := 40
	for y in n:
		for x in n:
			var ring := _depth(x, y, n, 5, 4)
			var color := UiInk.CARD
			var near := x + y < n - 1
			match ring:
				-1:
					continue
				0:
					color = Color("b88a4c")
				1:
					color = Color("c9a466") if near else Color("b88a4c")
				2:
					color = Color("dfcb9e") if near else Color("f8ecca")
				3:
					color = Color("e8d6aa") if near else UiInk.CARD
			im.set_pixel(x, y, color)


## The card the HUD's small notices sit on, straight over the world (5 px
## margin): the panel's paper with a slim oak rim and its dark outline.
func _float_card(im: Image) -> void:
	var n := 40
	for y in n:
		for x in n:
			var ring := _depth(x, y, n, 7, 6)
			var near := x + y < n - 1
			var color := UiInk.PAPER
			match ring:
				-1:
					continue
				0, 1:
					color = UiInk.OUTLINE
				2:
					color = UiInk.OAK_LIT if near else UiInk.OAK
				3:
					color = UiInk.OAK if near else UiInk.OAK_SHADE
				4:
					color = LIP_SHADE if near else LIP_LIT
				5:
					color = LIP_SHADE.lerp(UiInk.PAPER, 0.5) if near else UiInk.PAPER
			im.set_pixel(x, y, color)


## The use prompt's bubble (4 px margin).
func _prompt_pill(im: Image) -> void:
	var n := 32
	for y in n:
		for x in n:
			var ring := _depth(x, y, n, 7, 4)
			var near := x + y < n - 1
			var color := UiInk.PAPER
			match ring:
				-1:
					continue
				0, 1:
					color = UiInk.OUTLINE
				2:
					color = UiInk.OAK_LIT if near else UiInk.OAK
				3:
					color = UiInk.OAK if near else UiInk.OAK_SHADE
			im.set_pixel(x, y, color)


## The honey bar behind a chosen row, with an oak mark at its left.
func _select(im: Image) -> void:
	for y in 18:
		for x in 20:
			var color := UiInk.ROW
			if x < 3:
				color = Color("b8551c")
			elif x < 4:
				color = Color(UiInk.OAK, 0.75)
			elif y == 0:
				color = Color(1.0, 0.82, 0.46, 0.6)
			elif y == 1:
				color = UiInk.ROW.lerp(Color(1.0, 0.82, 0.46, 0.6), 0.5)
			elif y == 17:
				color = Color(UiInk.OAK, 0.6)
			im.set_pixel(x, y, color)


## A small downward arrow with a dark outline, for "more to come" in dialogue.
func _next(im: Image) -> void:
	for y in 12:
		for x in 18:
			if _arrow_filled(x, y):
				var shade := ["ffc766", "f7b24e", "ee9a2c", "d87c22", "b8551c"]
				im.set_pixel(x, y, Color(shade[clampi((y - 2) * 5 / 8, 0, 4)]))
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
					Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2),
					Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
				if _arrow_filled(x + d.x, y + d.y):
					im.set_pixel(x, y, UiInk.OUTLINE)
					break


func _arrow_filled(x: int, y: int) -> bool:
	var row := y - 2
	return row >= 0 and row < 8 and x >= 2 + row and x <= 15 - row
