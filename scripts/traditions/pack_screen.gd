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
const SCREEN := Vector2(480, 270)
## The string is packed in the morning.
const HOUR := 8.0
const OUTLINE := Color("2a1b14")
## Where the mules stand: the first's middle, and the step between them.
const MULE_X := 72.0
const MULE_STEP := 84.0
const MULE_FEET := 252.0
const SIDE_W := 36.0
## How wide a load is in the baked cargo, in game pixels.
const LOAD_W := 58
const TROUBLE := {
	"empty": "one side bare",
	"heavy": "too heavy",
	"left": "leans left",
	"right": "leans right",
}
const NAMES := ["Tule", "Rosie", "Biscuit", "Juniper", "Dot"]

var packing: PackLoad
var _canvas: Control
var _time := 0.0
var _leaving := false
var _seed := 1
var _done_age := -1.0
var _back: Texture2D
## Each mule standing, with an ear back, and with its tail swinging.
var _mules: Array = []
var _cargo: Image
var _loads := {}
var _packs: Array[Texture2D] = []


func setup(seed: int) -> void:
	_seed = seed


func _ready() -> void:
	layer = 20
	UiScale.layer(self)
	# Wildcat Point over the river, from the corral
	add_child(MiniArt.far_view("game_glen_aulin", 176.0, HOUR))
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


## The corral at morning: lodgepoles, the dust and the hitch rail (the canyon
## behind it is the far view). Then the five mules and the two sizes of canvas
## pack, all at full size.
func _paint_back() -> void:
	var pal := MiniArt.palette(HOUR)
	var im := SlacklineArt.clearing(pal, 33)
	# the trampled dust, and the peeled-pole hitch rail standing above it
	MiniArt.lay(im, "corral", 0, 382, pal)
	_back = MiniArt.texture(im)
	_mules.clear()
	for m in PackLoad.MULES:
		_mules.append(MiniArt.frames("mule_%d" % m, 3, pal))
	_packs = MiniArt.frames("packs", 2, pal)
	_cargo = MiniArt.baked("cargo", pal)
	_loads.clear()


## The picture of [param piece] packed [param h] game pixels tall: the top of
## its baked stack over the bottom of it.
func _load(piece: String, h: int) -> Texture2D:
	var key := "%s|%d" % [piece, h]
	if not _loads.has(key):
		var kind := 0
		for i in PackLoad.CARGO.size():
			if PackLoad.CARGO[i][0] == piece:
				kind = i
		var tall := _cargo.get_height()
		var im := Image.create_empty(LOAD_W, h, false, Image.FORMAT_RGBA8)
		var over := h / 2
		im.blit_rect(_cargo, Rect2i(kind * LOAD_W, 0, LOAD_W, over), Vector2i.ZERO)
		im.blit_rect(_cargo, Rect2i(kind * LOAD_W, tall - (h - over), LOAD_W, h - over), Vector2i(0, over))
		_loads[key] = MiniArt.texture(im)
	return _loads[key]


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
	# now and then an ear goes back or the tail swings at a fly, each mule in
	# its own time
	var idle := fmod(_time + m * 1.7, 5.3 + m * 0.4)
	var frame := 1 if idle < 0.5 else (2 if idle > 3.0 and idle < 3.7 else 0)
	ci.draw_texture(_mules[m][frame], Vector2(cx - 33, MULE_FEET - 58 + breathe))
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
			ci.draw_texture(_load(packing.pieces[i].name, int(h * 2.0)), Vector2(r.position.x + 3.5, y - h))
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
