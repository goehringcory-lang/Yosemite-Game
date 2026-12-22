class_name PackScreen
extends CanvasLayer
## Loading the closing string at Glen Aulin's corral (rules: PackLoad): the
## five mules at the hitch rail with their sawbucks on, a side pack hanging
## either side of each, and the camp in a pile on the tarp, weighed on the
## hanging scale. You pick a piece off the pile and hang it on a side;
## every mule has to ride even. The packer reads each mule out as you go.
##
## Controls: Left/Right pick a side, Up/Down pick a piece from the pile,
## interact hangs it (with nothing in hand, lifts the last piece off that
## side), cancel leaves.

## [param done] is true if the string went out loaded and even.
signal finished(done: bool)

const UI := preload("res://scripts/climb/art/climb_ui.gd")
const P := preload("res://scripts/climb/art/climb_paint.gd")
const SCREEN := Vector2(480, 270)
const OUTLINE := Color("2a1b14")
## The mules' coats, in NAMES order.
const COATS := ["6e4a32", "a8643a", "4a4244", "a8a4a0", "5e3e30"]
## Where the mules stand: the first's middle, and the step between them.
const MULE_X := 72.0
const MULE_STEP := 84.0
const MULE_FEET := 252.0
const SIDE_W := 36.0
const TROUBLE := {
	"empty": "one side bare",
	"heavy": "too heavy",
	"left": "leans left",
	"right": "leans right",
}
## What you see from the corral: the high peaks up the river.
const VIEW := [
	{"k": "mt_conness", "x": 330, "s": 0.8, "l": 2},
	{"k": "high_sierra", "x": 150, "s": 1.0, "l": 2},
]
const NAMES := ["Tule", "Rosie", "Biscuit", "Juniper", "Dot"]

var packing: PackLoad
var _canvas: Control
var _time := 0.0
var _leaving := false
var _seed := 1
var _done_age := -1.0
var _back: Texture2D
var _mules: Array[Texture2D] = []
var _packs: Array[Texture2D] = []


func setup(seed: int) -> void:
	_seed = seed


func _ready() -> void:
	layer = 20
	UiScale.layer(self)
	_canvas = Control.new()
	UiScale.fit(_canvas)
	UiText.keep_plain(_canvas)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_screen)
	add_child(_canvas)
	packing = PackLoad.new(_seed)
	_paint_back()
	Sound.play("ui_open")


## The canyon behind the corral at morning: a granite wall, lodgepoles, the
## dust of the corral and the hitch rail. Then the five mules and the two
## sizes of canvas pack, all at full size.
func _paint_back() -> void:
	var pal := ClimbSky.palette(8.0)
	var im: Image = SlacklineArt.backdrop(pal, 33, false, VIEW)
	_paint_corral(im, pal)
	_back = MiniArt.texture(im)
	_mules.clear()
	for m in PackLoad.MULES:
		_mules.append(MiniArt.texture(_paint_mule(pal, COATS[m % COATS.size()], m)))
	_packs = [MiniArt.texture(_paint_pack(pal, false)), MiniArt.texture(_paint_pack(pal, true))]


## The trampled dust, the peeled-pole rail and its posts (full size).
func _paint_corral(im: Image, pal: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var dust: Array[Color] = []
	for hex: String in ["6a5238", "7e6444", "8a7458", "a08a68", "b4a07c"]:
		dust.append(ClimbProps._lit(Color(hex), pal))
	for y in range(428, im.get_height()):
		for x in im.get_width():
			var n := P.smooth_noise(x * 0.03, y * 0.09, 31) + (P.noise(x, y, 2) - 0.5) * 0.3
			im.set_pixel(x, y, dust[clampi(int(1.0 + n * 2.6), 1, 3)])
	P.rect(im, 0, 428, im.get_width(), 3, dust[0])
	# hoofprints, straw and pebbles
	for i in 260:
		var x := rng.randi_range(0, im.get_width() - 8)
		var y := rng.randi_range(436, im.get_height() - 4)
		match i % 3:
			0:
				P.ellipse(im, x, y, 4.0, 2.2, dust[0])
				P.ellipse(im, x, y + 1, 2.6, 1.2, dust[2])
			1:
				P.line(im, Vector2(x, y), Vector2(x + rng.randi_range(4, 9), y + rng.randi_range(-2, 2)), ClimbProps._lit(Color("d8b85a"), pal))
			_:
				P.rect(im, x, y, 3, 2, dust[4])
				P.rect(im, x, y + 2, 3, 1, dust[0])
	var pole := ClimbProps._lit(Color("c9a878"), pal)
	var shade := ClimbProps._lit(Color("8a6a44"), pal)
	for x in [44, 262, 480, 698, 914]:
		P.rect(im, x - 1, 396, 14, 58, OUTLINE)
		P.rect(im, x, 397, 12, 56, pole)
		P.rect(im, x + 8, 397, 4, 56, shade)
		P.ellipse(im, x + 6, 398, 6.0, 2.6, pole.lightened(0.25))
	P.rect(im, 36, 408, 900, 11, OUTLINE)
	P.rect(im, 37, 409, 898, 9, pole)
	P.rect(im, 37, 415, 898, 3, shade)
	P.rect(im, 37, 409, 898, 2, pole.lightened(0.2))
	for i in 90:
		P.rect(im, rng.randi_range(40, 924), rng.randi_range(411, 414), rng.randi_range(2, 7), 1, shade)


## A pack mule side on, facing right, 132 x 108, standing on the bottom row:
## long ears, pale muzzle and belly, a mane brush, a tasselled tail, the
## blanket and the wooden sawbuck on its back.
func _paint_mule(pal: Dictionary, hex: String, m: int) -> Image:
	var im := P.make(132, 108)
	var coat := ClimbProps._lit(Color(hex), pal)
	var dark := coat.darkened(0.3)
	var far := coat.darkened(0.42)
	var lit := coat.lightened(0.18)
	var pale := ClimbProps._lit(Color("d8c8a8"), pal)
	var mane := ClimbProps._lit(Color("2a2018"), pal)
	var hoof := ClimbProps._lit(Color("3a342c"), pal)
	# far legs first
	for x in [36, 80]:
		P.rect(im, x, 68, 8, 34, far)
		P.rect(im, x, 100, 9, 7, hoof)
	# tail
	P.line(im, Vector2(20, 48), Vector2(9, 66), dark, 4)
	P.line(im, Vector2(9, 66), Vector2(8, 86), mane, 5)
	P.line(im, Vector2(7, 74), Vector2(4, 90), mane, 2)
	# barrel, rump and chest
	P.ellipse(im, 56, 58, 36.0, 21.0, coat)
	P.ellipse(im, 32, 54, 16.0, 18.0, coat)
	P.ellipse(im, 80, 57, 16.0, 19.0, coat)
	# near legs, jointed
	for x in [24, 90]:
		P.rect(im, x, 62, 12, 18, coat)
		P.rect(im, x + 2, 78, 8, 24, coat)
		P.rect(im, x + 1, 76, 10, 5, coat)
		P.rect(im, x + 2, 80, 2, 20, lit)
		P.rect(im, x + 8, 66, 3, 34, dark)
		P.rect(im, x + 1, 100, 11, 7, hoof)
		P.rect(im, x + 2, 100, 3, 2, hoof.lightened(0.25))
	# neck and head
	for k in 26:
		var t := k / 25.0
		P.ellipse(im, lerpf(82.0, 104.0, t), lerpf(52.0, 28.0, t), lerpf(14.0, 8.5, t), lerpf(15.0, 9.0, t), coat)
	for k in 14:
		var t2 := k / 13.0
		P.ellipse(im, lerpf(104.0, 120.0, t2), lerpf(28.0, 42.0, t2), lerpf(9.0, 6.0, t2), lerpf(9.0, 6.5, t2), coat)
	P.ellipse(im, 120, 43, 7.0, 7.0, pale)
	P.rect(im, 122, 40, 3, 3, mane)
	P.rect(im, 116, 47, 9, 2, dark)
	# jaw line, eye with its glint
	P.line(im, Vector2(102, 38), Vector2(114, 48), dark, 2)
	P.ellipse(im, 108, 28, 3.6, 3.2, pale)
	P.rect(im, 107, 27, 4, 4, mane)
	P.px(im, 108, 27, Color.WHITE)
	# ears
	for e: Array in [[96, -5, far], [103, 3, coat]]:
		var ex: int = e[0]
		var lean: int = e[1]
		for k in 22:
			var w := int(4.6 * sin(PI * clampf(k / 22.0 * 0.85 + 0.12, 0.0, 1.0))) + 1
			P.rect(im, ex + lean * k / 22 - w, 24 - k, w * 2, 1, e[2])
			if k > 4 and k < 18 and w > 2:
				P.rect(im, ex + lean * k / 22 - 1, 24 - k, 2, 1, dark)
		P.rect(im, ex + lean - 1, 2, 2, 3, mane)
	# mane brush along the crest
	for k in 30:
		var at := Vector2(76, 40).lerp(Vector2(101, 18), k / 29.0)
		P.line(im, at, at + Vector2(-4, -3 - (k % 3)), mane, 2)
	# light along the back, shade under the belly, pale underside
	P.ellipse(im, 50, 45, 24.0, 6.0, lit)
	P.ellipse(im, 30, 44, 9.0, 5.0, lit)
	P.ellipse(im, 58, 74, 27.0, 5.0, dark)
	P.ellipse(im, 56, 76, 18.0, 2.6, pale)
	for i in 70:
		P.rect(im, 22 + int(P.noise(i, m, 3) * 70.0), 46 + int(P.noise(i, m, 9) * 26.0), 2, 1, dark)
	# the halter and lead rope
	var rope := ClimbProps._lit(Color("c8382e"), pal)
	P.line(im, Vector2(100, 24), Vector2(112, 46), rope, 2)
	P.line(im, Vector2(112, 36), Vector2(122, 38), rope, 2)
	P.line(im, Vector2(112, 46), Vector2(118, 66), rope, 2)
	# the saddle blanket, its stripe, the cinch and the sawbuck
	var blanket := ClimbProps._lit(Color("8a3a2a" if m % 2 == 0 else "3a5a6a"), pal)
	P.rect(im, 40, 38, 36, 20, OUTLINE)
	P.rect(im, 41, 39, 34, 18, blanket)
	P.rect(im, 41, 50, 34, 3, pale)
	P.rect(im, 41, 54, 34, 1, pale)
	P.rect(im, 56, 58, 5, 20, mane)
	var wood := ClimbProps._lit(Color("c9a878"), pal)
	for x in [44, 68]:
		P.line(im, Vector2(x - 6, 40), Vector2(x + 5, 24), OUTLINE, 6)
		P.line(im, Vector2(x + 6, 40), Vector2(x - 5, 24), OUTLINE, 6)
		P.line(im, Vector2(x - 6, 40), Vector2(x + 5, 24), wood, 4)
		P.line(im, Vector2(x + 6, 40), Vector2(x - 5, 24), wood, 4)
	P.rect(im, 40, 34, 34, 4, ClimbProps._lit(Color("8a6a44"), pal))
	P.outline(im, OUTLINE)
	return im


## A canvas side pack (pannier), 72 x 92, leather-strapped; [param laden]
## has something in it.
func _paint_pack(pal: Dictionary, laden: bool) -> Image:
	var im := P.make(72, 92)
	var canvas := ClimbProps._lit(Color("c8b48a" if laden else "968566"), pal)
	var strap := ClimbProps._lit(Color("6b4829"), pal)
	var brass := ClimbProps._lit(Color("e8c060"), pal)
	P.rect(im, 2, 0, 68, 92, OUTLINE)
	P.rect(im, 0, 3, 72, 86, OUTLINE)
	P.rect(im, 2, 2, 68, 88, canvas)
	for y in range(2, 90):
		for x in range(2, 70):
			if (x + y) % 4 == 0 and y % 2 == 0:
				im.set_pixel(x, y, canvas.darkened(0.08))
	P.rect(im, 2, 2, 68, 5, canvas.lightened(0.2))
	P.rect(im, 64, 7, 6, 83, canvas.darkened(0.2))
	P.rect(im, 2, 84, 68, 6, canvas.darkened(0.25))
	for x in [10, 58]:
		P.rect(im, x - 1, 0, 6, 16, OUTLINE)
		P.rect(im, x, 0, 4, 15, strap)
		P.rect(im, x, 10, 4, 4, brass)
		P.px(im, x + 1, 11, OUTLINE)
	for x in range(5, 68, 4):
		P.rect(im, x, 8, 2, 1, canvas.darkened(0.3))
		P.rect(im, x, 87, 2, 1, canvas.lightened(0.15))
	return im


func _process(delta: float) -> void:
	_time += delta
	if _done_age >= 0.0:
		_done_age += delta
	elif packing.is_done():
		_done_age = 0.0
		Sound.play("item_get")
	_canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	if _leaving:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()
		return
	if _done_age >= 0.0:
		if (event.is_action_pressed("interact") or event.is_action_pressed("use_tool")) and _done_age > 0.6:
			get_viewport().set_input_as_handled()
			leave()
		return
	if event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		get_viewport().set_input_as_handled()
		packing.move(-1)
		Sound.play("ui_move", -10.0)
	elif event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		packing.move(1)
		Sound.play("ui_move", -10.0)
	elif event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
		get_viewport().set_input_as_handled()
		packing.cycle(-1)
	elif event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
		get_viewport().set_input_as_handled()
		packing.cycle(1)
	elif event.is_action_pressed("interact") or event.is_action_pressed("use_tool"):
		get_viewport().set_input_as_handled()
		packing.press()
		Sound.play("climb_move", -8.0, 0.1)


func leave() -> void:
	if _leaving:
		return
	_leaving = true
	Sound.play("ui_back")
	finished.emit(packing.is_done())
	queue_free()


## Game minutes the loading took.
func minutes() -> int:
	return 40 if packing and packing.is_done() else 15


# ------------------------------------------------------------------ drawing

func _draw_screen() -> void:
	var ci := _canvas
	if _back:
		ci.draw_texture(_back, Vector2.ZERO)
	for m in PackLoad.MULES:
		_draw_mule(ci, m)
	_draw_pile(ci)
	_draw_hud(ci)


func _draw_mule(ci: CanvasItem, m: int) -> void:
	var cx := MULE_X + m * MULE_STEP
	var breathe := 0.5 if fmod(_time * 0.7 + m * 0.37, 2.0) < 1.0 else 0.0
	ci.draw_rect(Rect2(cx - 28, MULE_FEET - 2, 56, 3), Color(0.08, 0.07, 0.1, 0.3))
	ci.draw_texture(_mules[m], Vector2(cx - 33, MULE_FEET - 54 + breathe))
	_tag(ci, Vector2(cx, MULE_FEET + 12), NAMES[m], UiInk.TEXT)
	# the two side packs over the mule: left (near the head... the near side) and right
	for s in 2:
		var side := m * 2 + s
		var r := Rect2(cx - SIDE_W - 2 + s * (SIDE_W + 4), 132, SIDE_W, 46)
		var selected := side == packing.cursor
		var lb := packing.weight(side)
		ci.draw_texture(_packs[1 if lb > 0 else 0], r.position)
		var y := r.end.y - 3
		for i: int in packing.on_side(side):
			var h := MiniArt.snap(Rect2(0, 0, 0, clampf(float(packing.pieces[i].lb) / 2.2, 4.0, 30.0))).size.y
			var load := Rect2(r.position.x + 3.5, y - h + 0.5, r.size.x - 7, h - 1)
			MiniArt.box(ci, load, _piece_color(i), OUTLINE)
			ci.draw_rect(Rect2(load.position, Vector2(load.size.x, 0.5)), _piece_color(i).lightened(0.3))
			ci.draw_rect(Rect2(load.position + Vector2(0, load.size.y - 0.5), Vector2(load.size.x, 0.5)), _piece_color(i).darkened(0.25))
			# the diamond hitch holding it
			ci.draw_rect(Rect2(load.position.x + load.size.x * 0.3, load.position.y, 1, load.size.y), Color("e8d8a8"))
			ci.draw_rect(Rect2(load.position.x + load.size.x * 0.66, load.position.y, 1, load.size.y), Color("e8d8a8"))
			y -= h
		_tag(ci, Vector2(r.get_center().x, r.position.y - 4), "%d lb" % lb, UiInk.HEADING if selected else UiInk.TEXT)
		_tag(ci, Vector2(r.get_center().x, r.end.y + 10), "L" if s == 0 else "R", UiInk.DIM)
		if selected:
			var glow := Color(UI.GOLD, 0.7 + 0.3 * sin(_time * 6.0))
			ci.draw_rect(r.grow(2.25), OUTLINE, false, 0.5)
			ci.draw_rect(r.grow(1.5), glow, false, 1.0)
	var trouble := packing.trouble(m)
	var ok := trouble == ""
	var word: String = "even" if ok else TROUBLE[trouble]
	if trouble == "empty" and packing.weight(m * 2) == 0 and packing.weight(m * 2 + 1) == 0:
		word = "waiting"
	_tag(ci, Vector2(cx, 116), word, UiInk.GOOD if ok else (UiInk.DIM if word == "waiting" else UiInk.SHORT))


## A word on a small cream tag, centred on [param at] (its baseline).
func _tag(ci: CanvasItem, at: Vector2, text: String, color: Color) -> void:
	var w := UI.text_width(text, 8)
	MiniArt.box(ci, Rect2(at.x - w / 2.0 - 3, at.y - 8, w + 6, 10.5), UiInk.PAPER)
	UI.ink(ci, at, text, color, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)


func _piece_color(i: int) -> Color:
	var colors := [Color("6a7a4a"), Color("a8784a"), Color("e8e2d0"), Color("4a6a9a"), Color("c99a5e"), Color("9a9aa0"), Color("8a4a3a")]
	return colors[i % colors.size()]


## The pile on the tarp, top left, with the piece you're holding lifted.
func _draw_pile(ci: CanvasItem) -> void:
	var card := Rect2(8, 8, 200, 96)
	MiniArt.panel(ci, card)
	var heap := packing.pile()
	UI.ink(ci, card.position + Vector2(8, 14), "The pile: %d pieces" % heap.size(), UiInk.DIM, 8)
	if packing.held >= 0:
		var p: Dictionary = packing.pieces[packing.held]
		UI.ink(ci, card.position + Vector2(8, 32), "In your arms:", UiInk.DIM, 8)
		UI.ink(ci, card.position + Vector2(8, 46), "%s, %d lb" % [p.name, p.lb], UiInk.HEADING, 9, card.size.x - 16.0)
	elif heap.is_empty():
		UI.ink(ci, card.position + Vector2(8, 38), "The pile's on the mules.", UiInk.TEXT, 9)
	# the next few, smaller
	var shown := 0
	var start := maxi(heap.find(packing.held), 0)
	for k in range(1, heap.size()):
		if shown >= 3:
			break
		var p: Dictionary = packing.pieces[heap[(start + k) % heap.size()]]
		UI.ink(ci, card.position + Vector2(14, 62 + shown * 13), "%s, %d lb" % [p.name, p.lb], UiInk.DIM, 8, card.size.x - 22.0)
		shown += 1


func _draw_hud(ci: CanvasItem) -> void:
	var card := Rect2(220, 8, 252, 46)
	MiniArt.panel(ci, card)
	UI.ink(ci, card.position + Vector2(8, 16), "Every side within %d lb of the other," % PackLoad.EVEN, UiInk.TEXT, 8)
	UI.ink(ci, card.position + Vector2(8, 30), "and no mule over %d lb. Or it rolls by noon." % PackLoad.MAX_MULE, UiInk.TEXT, 8)
	if _done_age >= 0.0:
		var c := Rect2(140, 62, 200, 56)
		MiniArt.panel(ci, c)
		UI.ink(ci, Vector2(c.get_center().x, c.position.y + 22), "EVERY MULE RIDES EVEN", UiInk.HEADING, 11, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		UI.ink(ci, Vector2(c.get_center().x, c.position.y + 42), "%s: throw the hitches" % _use_button(), UiInk.DIM, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var verb := "Hang it" if packing.held >= 0 else "Lift off"
	var hint := "[%s] Side   [%s] Piece   [%s] %s   [%s] Leave" % [UI.button(ci, "Left/Right", "Stick"), UI.button(ci, "Up/Down", "Stick"), _use_button(), verb, UI.button(ci, "Esc", "B")]
	MiniArt.hint(ci, Vector2(346, 62), hint)


func _use_button() -> String:
	var hud := get_tree().get_first_node_in_group("hud") if is_inside_tree() else null
	return hud.interact_button() if hud and hud.has_method("interact_button") else "E"
