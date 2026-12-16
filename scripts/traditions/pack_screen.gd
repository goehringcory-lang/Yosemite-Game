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
const MULE_ART := preload("res://assets/sprites/pack_string.png")
const SCREEN := Vector2(480, 270)
const OUTLINE := Color("2a1b14")
const MULE_SIZE := Vector2(48, 44)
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
## dust of the corral.
func _paint_back() -> void:
	var pal := ClimbSky.palette(8.0)
	var im: Image = SlacklineArt.backdrop(pal, 33, false, VIEW)
	_back = ImageTexture.create_from_image(im)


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
	ci.draw_rect(Rect2(0, 214, SCREEN.x, SCREEN.y - 214), Color("8a7458"))
	ci.draw_rect(Rect2(0, 214, SCREEN.x, 1), Color("a8906c"))
	# the hitch rail behind the mules
	ci.draw_rect(Rect2(20, 206, 440, 3), OUTLINE)
	ci.draw_rect(Rect2(20, 206, 440, 2), Color("c9a878"))
	for m in PackLoad.MULES:
		_draw_mule(ci, m)
	_draw_pile(ci)
	_draw_hud(ci)


func _draw_mule(ci: CanvasItem, m: int) -> void:
	var cx := MULE_X + m * MULE_STEP
	var feet := Vector2(cx, MULE_FEET)
	var src := Rect2(m * MULE_SIZE.x, 5 * MULE_SIZE.y, MULE_SIZE.x, MULE_SIZE.y)
	var at := (feet - Vector2(MULE_SIZE.x / 2.0, MULE_SIZE.y)).round()
	ci.draw_rect(Rect2(cx - 18, MULE_FEET - 2, 36, 3), Color(0.08, 0.07, 0.1, 0.3))
	ci.draw_texture_rect_region(MULE_ART, Rect2(at, MULE_SIZE), src)
	UI.ink(ci, Vector2(cx, MULE_FEET + 12), NAMES[m], UI.CREAM, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	# the two side packs over the mule: left (near the head... the near side) and right
	for s in 2:
		var side := m * 2 + s
		var r := Rect2(cx - SIDE_W - 2 + s * (SIDE_W + 4), 132, SIDE_W, 46)
		var selected := side == packing.cursor
		var lb := packing.weight(side)
		ci.draw_rect(r.grow(1), OUTLINE)
		ci.draw_rect(r, Color("c8b48a") if lb > 0 else Color("8a7a5a"))
		ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color("e0c898") if lb > 0 else Color("9a8a6a"))
		var y := r.end.y - 3
		for i: int in packing.on_side(side):
			var h := clampf(float(packing.pieces[i].lb) / 2.2, 4.0, 30.0)
			ci.draw_rect(Rect2(r.position.x + 3, y - h, r.size.x - 6, h - 1), OUTLINE)
			ci.draw_rect(Rect2(r.position.x + 4, y - h + 1, r.size.x - 8, h - 3), _piece_color(i))
			y -= h
		UI.ink(ci, Vector2(r.get_center().x, r.position.y - 4), "%d lb" % lb, UI.CREAM if selected else UI.INK_SOFT, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		UI.ink(ci, Vector2(r.get_center().x, r.end.y + 10), "L" if s == 0 else "R", UI.INK_SOFT, 7, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		if selected:
			ci.draw_rect(r.grow(3), Color(UI.GOLD, 0.6 + 0.3 * sin(_time * 6.0)), false, 1.0)
	var trouble := packing.trouble(m)
	var ok := trouble == ""
	var word: String = "even" if ok else TROUBLE[trouble]
	if trouble == "empty" and packing.weight(m * 2) == 0 and packing.weight(m * 2 + 1) == 0:
		word = "waiting"
	UI.outlined(ci, Vector2(cx, 199), word, UI.GOOD if ok else (UI.INK_SOFT if word == "waiting" else UI.WARN), 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)


func _piece_color(i: int) -> Color:
	var colors := [Color("6a7a4a"), Color("a8784a"), Color("e8e2d0"), Color("4a6a9a"), Color("c99a5e"), Color("9a9aa0"), Color("8a4a3a")]
	return colors[i % colors.size()]


## The pile on the tarp, top left, with the piece you're holding lifted.
func _draw_pile(ci: CanvasItem) -> void:
	var card := Rect2(8, 8, 200, 104)
	UI.panel(ci, card)
	var heap := packing.pile()
	UI.ink(ci, card.position + Vector2(8, 14), "The pile: %d pieces" % heap.size(), UI.INK_SOFT, 8)
	if packing.held >= 0:
		var p: Dictionary = packing.pieces[packing.held]
		UI.ink(ci, card.position + Vector2(8, 32), "In your arms:", UI.INK_SOFT, 8)
		UI.ink(ci, card.position + Vector2(8, 46), "%s, %d lb" % [p.name, p.lb], UI.GOLD, 9, card.size.x - 16.0)
	elif heap.is_empty():
		UI.ink(ci, card.position + Vector2(8, 38), "The pile's on the mules.", UI.CREAM, 9)
	# the next few, smaller
	var shown := 0
	var start := maxi(heap.find(packing.held), 0)
	for k in range(1, heap.size()):
		if shown >= 3:
			break
		var p: Dictionary = packing.pieces[heap[(start + k) % heap.size()]]
		UI.ink(ci, card.position + Vector2(14, 62 + shown * 13), "%s, %d lb" % [p.name, p.lb], UI.INK_SOFT, 8, card.size.x - 22.0)
		shown += 1


func _draw_hud(ci: CanvasItem) -> void:
	var card := Rect2(220, 8, 252, 46)
	UI.panel(ci, card)
	UI.ink(ci, card.position + Vector2(8, 16), "Every side within %d lb of the other," % PackLoad.EVEN, UI.CREAM, 8)
	UI.ink(ci, card.position + Vector2(8, 30), "and no mule over %d lb. Or it rolls by noon." % PackLoad.MAX_MULE, UI.CREAM, 8)
	if _done_age >= 0.0:
		var c := Rect2(140, 62, 200, 56)
		UI.panel(ci, c)
		UI.ink(ci, Vector2(c.get_center().x, c.position.y + 22), "EVERY MULE RIDES EVEN", UI.GOLD, 11, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		UI.ink(ci, Vector2(c.get_center().x, c.position.y + 42), "%s: throw the hitches" % _use_button(), UI.INK_SOFT, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var verb := "Hang it" if packing.held >= 0 else "Lift off"
	var hint := "[%s] Side   [%s] Piece   [%s] %s   [%s] Leave" % [UI.button(ci, "Left/Right", "Stick"), UI.button(ci, "Up/Down", "Stick"), _use_button(), verb, UI.button(ci, "Esc", "B")]
	var w := UI.keys_width(hint, 8)
	var at := Vector2(SCREEN.x / 2.0 - w / 2.0, 62).round()
	ci.draw_rect(Rect2(at - Vector2(5, 2), Vector2(w + 10, 13)), Color(OUTLINE, 0.7))
	ButtonHints.draw_hint(ci, UI.font(), 8, hint, at, UI.CREAM)


func _use_button() -> String:
	var hud := get_tree().get_first_node_in_group("hud") if is_inside_tree() else null
	return hud.interact_button() if hud and hud.has_method("interact_button") else "E"
