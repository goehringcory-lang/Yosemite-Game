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

const SIZE := 32
## The frame's own size. The columns and rows past it are the drop shadow.
const FRAME := 30
const SHADOW := Color(0.08, 0.06, 0.09)
## The line where the rim meets the paper: shaded on the lit side, where the
## rim stands over it, and bright on the far side.
const LIP_SHADE := Color("dfc594")
const LIP_LIT := Color("fff8e4")


func _ready() -> void:
	var panel := _blank()
	_frame(panel)
	_shadow(panel)
	_save(panel, "panel")
	# banners, and the clock and place-name plaques, are the same card
	_save(panel, "panel_banner")
	_save(panel, "plaque")
	var tag := Image.create_empty(12, 12, false, Image.FORMAT_RGBA8)
	_tag(tag)
	_save(tag, "tag")
	var tab_idle := Image.create_empty(12, 12, false, Image.FORMAT_RGBA8)
	_tab_idle(tab_idle)
	_save(tab_idle, "tab_idle")
	var portrait := Image.create_empty(24, 24, false, Image.FORMAT_RGBA8)
	_portrait_frame(portrait)
	_save(portrait, "portrait_frame")
	var slot := Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)
	_slot(slot, false)
	_save(slot, "slot")
	var slot_chosen := Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)
	_slot(slot_chosen, true)
	_save(slot_chosen, "slot_chosen")
	var card := Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)
	_card(card)
	_save(card, "card")
	var float_card := Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)
	_float_card(float_card)
	_save(float_card, "float_card")
	var pill := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	_prompt_pill(pill)
	_save(pill, "prompt_pill")
	var select := Image.create_empty(10, 9, false, Image.FORMAT_RGBA8)
	_select(select)
	_save(select, "select")
	var next := Image.create_empty(9, 6, false, Image.FORMAT_RGBA8)
	_next(next)
	_save(next, "next")
	print("ui art painted")
	get_tree().quit()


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


## Honey oak for one pixel of a rim [param ring] deep in a [param n] square:
## lit along the top and left, in shade along the bottom and right.
func _oak(x: int, y: int, n: int, ring: int, rings: int) -> Color:
	var lit := x + y < n - 1
	if ring == 1:
		return UiInk.OAK_LIT if lit else UiInk.OAK
	if ring == rings:
		return UiInk.OAK if lit else UiInk.OAK_SHADE
	return UiInk.OAK


## The panel: outline, a 3 px oak rim, the lip, and flat paper. The whole
## stretched middle is one colour (polish_test checks), so nothing bands.
func _frame(im: Image) -> void:
	for y in FRAME:
		for x in FRAME:
			var ring := _depth(x, y, FRAME, 4, 5)
			var color := UiInk.PAPER
			match ring:
				-1:
					continue
				0:
					color = UiInk.OUTLINE
				1, 2, 3:
					color = _oak(x, y, FRAME, ring, 3)
				4:
					color = LIP_SHADE if x + y < FRAME - 1 else LIP_LIT
			im.set_pixel(x, y, color)


## A soft drop shadow: two steps down and to the right, rounded like the frame.
func _shadow(im: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			if im.get_pixel(x, y).a > 0.0:
				continue
			for step in [1, 2]:
				if _in_round(x - step, y - step, FRAME, 0, 4):
					im.set_pixel(x, y, Color(SHADOW, 0.42 if step == 1 else 0.2))
					break


## A honey tab: the open page's, and the plate a menu's title sits on. Its
## bottom row is oak, the same line the tabs stand on.
func _tag(im: Image) -> void:
	for y in 12:
		for x in 12:
			if (x == 0 or x == 11) and y == 0:
				continue
			var color := UiInk.TAB
			if x == 0 or x == 11 or y == 0:
				color = UiInk.OUTLINE
			elif y == 1:
				color = Color("ffe3a4")
			elif y == 11:
				color = UiInk.OAK_SHADE
			elif x == 10 or y == 10:
				color = Color("e2a950")
			im.set_pixel(x, y, color)


## A tab for a page that isn't open: plain darker paper, tucked behind.
func _tab_idle(im: Image) -> void:
	for y in 12:
		for x in 12:
			if (x == 0 or x == 11) and y == 0:
				continue
			var color := UiInk.TAB_IDLE
			if x == 0 or x == 11 or y == 0:
				color = Color("b88a4c")
			elif y == 1:
				color = Color("efdcb0")
			elif y >= 10:
				color = Color("d0b47c")
			im.set_pixel(x, y, color)


## An oak portrait frame (24x24, 6 px nine-slice margin) with the portraits'
## own warm matte inside.
func _portrait_frame(im: Image) -> void:
	var n := 24
	for y in n:
		for x in n:
			var ring := _depth(x, y, n, 2, 4)
			var color := Color("cdb888")
			match ring:
				-1:
					continue
				0:
					color = UiInk.OUTLINE
				1, 2:
					color = _oak(x, y, n, ring, 2)
				3:
					color = Color("8a5a30") if x == 3 or y == 3 else Color("f4dba4")
			im.set_pixel(x, y, color)


## A backpack or collection slot (20x20, 4 px margin): a shallow well in the
## paper. The chosen one stands up in a bright honey rim.
func _slot(im: Image, chosen: bool) -> void:
	var n := 20
	for y in n:
		for x in n:
			var ring := _depth(x, y, n, 2, 3)
			var near := x + y < n - 1
			var color := Color("fbeec8") if chosen else UiInk.WELL
			match ring:
				-1:
					continue
				0:
					color = UiInk.OUTLINE if chosen else Color("a87a42")
				1:
					if chosen:
						color = Color("ffcf62") if near else Color("ee9a2c")
					else:
						color = Color("c2a467") if near else Color("efdcae")
				2:
					if chosen:
						color = Color("ee9a2c") if near else Color("ffcf62")
			im.set_pixel(x, y, color)


## A nested card (20x20, 5 px margin) for quest entries, a shop's details and
## the pause menu's side card: darker paper with a thin oak line, no rim.
func _card(im: Image) -> void:
	var n := 20
	for y in n:
		for x in n:
			var ring := _depth(x, y, n, 2, 2)
			var color := UiInk.CARD
			match ring:
				-1:
					continue
				0:
					color = Color("b88a4c")
				1:
					color = Color("dfcb9e") if x + y < n - 1 else Color("f8ecca")
			im.set_pixel(x, y, color)


## The card the HUD's small notices sit on, straight over the world (20x20,
## 5 px margin): the panel's paper with a slim oak rim and its dark outline.
func _float_card(im: Image) -> void:
	var n := 20
	for y in n:
		for x in n:
			var ring := _depth(x, y, n, 3, 3)
			var color := UiInk.PAPER
			match ring:
				-1:
					continue
				0:
					color = UiInk.OUTLINE
				1:
					color = UiInk.OAK_LIT if x + y < n - 1 else UiInk.OAK
				2:
					color = LIP_SHADE if x + y < n - 1 else LIP_LIT
			im.set_pixel(x, y, color)


## The use prompt's bubble (16x16, 4 px margin).
func _prompt_pill(im: Image) -> void:
	var n := 16
	for y in n:
		for x in n:
			var ring := _depth(x, y, n, 3, 2)
			var color := UiInk.PAPER
			match ring:
				-1:
					continue
				0:
					color = UiInk.OUTLINE
				1:
					color = UiInk.OAK_LIT if x + y < n - 1 else UiInk.OAK
			im.set_pixel(x, y, color)


## The honey bar behind a chosen row, with an oak mark at its left.
func _select(im: Image) -> void:
	for y in 9:
		for x in 10:
			var color := UiInk.ROW
			if x == 0:
				color = Color("b8551c")
			elif x == 1:
				color = Color(UiInk.OAK, 0.75)
			elif y == 0:
				color = Color(1.0, 0.82, 0.46, 0.6)
			elif y == 8:
				color = Color(UiInk.OAK, 0.6)
			im.set_pixel(x, y, color)


## A small downward arrow with a dark outline, for "more to come" in dialogue.
func _next(im: Image) -> void:
	var mask := ["#######", ".#####.", "..###..", "...#..."]
	var fill := ["f7b24e", "ee9a2c", "d87c22", "b8551c"]
	for y in 6:
		for x in 9:
			if _arrow_filled(mask, x - 1, y - 1):
				var row := y - 1
				im.set_pixel(x, y, Color(fill[row]))
			elif _arrow_filled(mask, x - 1, y - 2) or _arrow_filled(mask, x - 1, y) \
					or _arrow_filled(mask, x - 2, y - 1) or _arrow_filled(mask, x, y - 1):
				im.set_pixel(x, y, UiInk.OUTLINE)


func _arrow_filled(mask: Array, x: int, y: int) -> bool:
	if y < 0 or y >= mask.size() or x < 0 or x >= mask[0].length():
		return false
	return mask[y][x] == "#"
