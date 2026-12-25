class_name MuseumView
extends CanvasLayer
## Up close at one of the Yosemite Museum's exhibits (Museum): the exhibit
## itself on the left, in a frame you can work, and its panel on the right.
##
##   Left / Right   turn the panel's pages, the model's ages, the samples
##   E (A)          use the exhibit, if it does something; else the next page
##   Up / Down      choose an answer (Myth or fact?)
##   Esc (B)        step back
##
##   var view := MuseumView.open(player, Museum.get_exhibit("grant"))
##   await view.closed
##
## An exhibit's "kind" says what it does: "panel" (a picture), "glacier" (the
## cutaway model, one block an age), "rock" (samples and a magnifier),
## "rings" (a dial on a sequoia round), "firefall" (a button), "stereo" (a
## stereoscope), "quiz" (flaps to lift) and "card" (your Museum card).

signal closed

const ART := "res://assets/sprites/museum/%s.png"
const PANEL := Rect2(14, 9, 452, 252)
## The exhibit's window, on the panel: half its pictures' size.
const FRAME := Rect2(16, 31, 208, 156)
const TEXT_X := 236.0
const TEXT_W := 204.0
const BOARD := Color("33513f")
const NIGHT := Color("14181f")
const PRINT := Color("d9c9a6")

## The sequoia round's outline, as tools/museum/pictures.py cuts it.
const RING_FIRST := 925.0
const RING_SPAN := 1100.0
const RING_CURVE := 1.55
const RING_RADIUS := 64.0
## The two prints on a stereoscope card.
const CARD_PRINT := Vector2(86, 80)
const CARD_PRINTS := [Vector2(14, 38), Vector2(108, 38)]
## Where the coals leave the point and the ledge they land on, on the picture
## of story_curry, and how long the model's Firefall lasts (seconds).
const FALL_LENGTH := 46.0
const FALL_SECONDS := 9.0

## Pictures drawn in a _draw have to be held on to until the frame is out.
static var _art := {}

var exhibit: Dictionary = {}
var page := 0
## Myth or fact?: the answers given this visit, by page.
var answers := {}

var _player: Player
var _was_paused := false
var _panel: Panel
var _title: Label
var _date: Label
var _head: Label
var _text: Label
var _folio: Label
var _hints: ButtonHints
var _window: Control
var _shown: Control
var _choices: Array[Label] = []
var _choice := 0
var _closing := false
var _opened_frame := 0
var _age := 0.0

# what the exhibits are doing
var _year := RING_FIRST
var _year_to := RING_FIRST
var _near := 0.0
var _near_to := 0.0
var _fall := -1.0
var _looking := false
var _vista: VistaPicture
var _vista_at := Vector2.ZERO
var _vista_zoom := 1.0
var _over: Control
var _prints: Control


static func open(player: Player, which: Dictionary) -> MuseumView:
	var view := MuseumView.new()
	view.exhibit = which
	view._player = player
	Museum.get_tree().root.add_child(view)
	return view


func _ready() -> void:
	layer = 60
	UiScale.layer(self)
	add_to_group("museum_view") # the HUD steps back while it's up
	_opened_frame = Engine.get_process_frames()
	if _player:
		_player.can_act = false
	_was_paused = GameClock.paused
	GameClock.paused = true
	_build()
	show_page(0)
	MenuInput.pop_in(_panel, false)
	Sound.play("ui_open", -6.0, 0.05)


func _exit_tree() -> void:
	if not _closing:
		_let_go()


## Always open while it exists (HUD checks this to hide itself).
func is_open() -> bool:
	return not _closing


func kind() -> String:
	return str(exhibit.get("kind", "panel"))


func pages() -> Array:
	return exhibit.get("pages", [])


func this_page() -> Dictionary:
	return pages()[page] if page < pages().size() else {}


# ------------------------------------------------------------ the panel

func _build() -> void:
	var root := Control.new()
	UiScale.fit(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	MenuInput.add_shade(root, 0.6)
	_panel = Panel.new()
	UiInk.on_paper(_panel)
	_panel.add_theme_stylebox_override("panel", preload("res://assets/ui/theme.tres").get_stylebox("panel", "PanelContainer"))
	_panel.position = PANEL.position
	_panel.size = PANEL.size
	_panel.pivot_offset = PANEL.size / 2.0
	root.add_child(_panel)
	_title = _label(UiInk.HEADING, MenuInput.TITLE_SIZE)
	_title.position = Vector2(14, 7)
	_title.size = Vector2(330, 16)
	_title.text = str(exhibit.get("sign", ""))
	_date = _label(UiInk.DIM)
	_date.position = Vector2(PANEL.size.x - 14 - 170, 10)
	_date.size = Vector2(170, 12)
	_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_date.text = str(exhibit.get("date", ""))
	# the frame: a dark walnut moulding with a gilt slip, and the window in it
	var moulding := Control.new()
	moulding.position = FRAME.position
	moulding.size = FRAME.size
	moulding.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moulding.draw.connect(_draw_moulding.bind(moulding))
	_panel.add_child(moulding)
	_window = Control.new()
	_window.position = FRAME.position
	_window.size = FRAME.size
	_window.clip_contents = true
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_window)
	_head = _label(UiInk.HEADING)
	_head.position = Vector2(TEXT_X, 26)
	_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text = _label(UiInk.TEXT)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in 3:
		var line := _label(UiInk.TEXT)
		line.visible = false
		_choices.append(line)
	_folio = _label(UiInk.DIM)
	_folio.position = Vector2(16, 196)
	_folio.size = Vector2(FRAME.size.x, 12)
	_folio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hints = ButtonHints.new()
	_hints.add_theme_color_override("font_color", UiInk.DIM)
	_hints.position = Vector2(12, PANEL.size.y - 22)
	_hints.size = Vector2(PANEL.size.x - 24, 14)
	_hints.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_panel.add_child(_hints)
	if kind() == "card":
		_window.visible = false
		moulding.visible = false
		var card := Control.new()
		card.position = Vector2(12, 28)
		card.size = Vector2(PANEL.size.x - 24, 160)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.draw.connect(_draw_card.bind(card))
		_panel.add_child(card)


func _label(color: Color, font_size := 0) -> Label:
	var label := Label.new()
	label.add_theme_color_override("font_color", color)
	if font_size > 0:
		label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(label)
	return label


func _draw_moulding(c: Control) -> void:
	var r := Rect2(Vector2.ZERO, c.size)
	c.draw_rect(Rect2(r.position + Vector2(-3, -2), r.size + Vector2(8, 8)), Color(0.2, 0.12, 0.06, 0.28))
	c.draw_rect(r.grow(5), UiInk.OUTLINE)
	c.draw_rect(r.grow(4.5), Color("7a4a2c"))
	c.draw_rect(Rect2(r.position - Vector2(4.5, 4.5), Vector2(r.size.x + 9, 1)), Color("a56c3f"))
	c.draw_rect(Rect2(r.position - Vector2(4.5, 4.5), Vector2(1, r.size.y + 9)), Color("a56c3f"))
	c.draw_rect(r.grow(1.5), Color("d8a63b"))
	c.draw_rect(r.grow(0.5), Color("5a3b26"))


## Shows page [param index].
func show_page(index: int) -> void:
	page = clampi(index, 0, maxi(pages().size() - 1, 0))
	_near_to = 0.0
	_near = 0.0
	_fall = -1.0
	_looking = false
	_choice = 0
	if kind() == "rings":
		_year_to = float(this_page().get("year", RING_FIRST))
	_words()
	if kind() != "card":
		_picture()


## The panel's words, which change as you use the exhibit.
func _words() -> void:
	var here := this_page()
	var body := str(here.get("text", ""))
	var head := str(here.get("head", ""))
	var top := 28.0
	for line in _choices:
		line.visible = false
	if kind() == "card":
		_text.position = Vector2(14, 192)
		_text.text = body if body != "" else _card_line()
		_fit(_text, PANEL.size.x - 28, 34.0)
		_hint_line()
		return
	if kind() == "quiz":
		head = "\"%s\"" % here.claim
	_head.visible = head != ""
	if head != "":
		_head.position = Vector2(TEXT_X, top)
		_head.text = head
		top += _fit(_head, TEXT_W, 48.0) + 4.0
	if kind() == "quiz":
		var given: String = answers.get(page, "")
		var said := {"fact": "Fact", "myth": "Myth", "half": "Half the story"}
		var ids: Array = said.keys()
		for i in 3:
			var line := _choices[i]
			line.visible = true
			line.position = Vector2(TEXT_X + 4, top + i * UiText.px(14))
			line.text = "   " + said[ids[i]]
			line.add_theme_color_override("font_color", UiInk.TEXT)
			if given != "":
				line.text += "  (the answer)" if ids[i] == here.answer else ""
				line.add_theme_color_override("font_color", UiInk.GOOD if ids[i] == here.answer else (UiInk.SHORT if ids[i] == given else UiInk.DIM))
			MenuInput.mark(line, given == "" and i == _choice)
		top += 3 * UiText.px(14) + 6.0
		body = body if given != "" else "Choose, then lift the flap."
	_text.position = Vector2(TEXT_X, top)
	_text.text = body
	_fit(_text, TEXT_W, PANEL.size.y - 30.0 - top)
	_folio.text = "%d of %d" % [page + 1, pages().size()] if pages().size() > 1 else ""
	_hint_line()


## Sets [param label]'s words in a box this size, and says how tall they are.
func _fit(label: Label, width: float, height: float) -> float:
	UiText.fit_label(label, width, height)
	label.custom_minimum_size = Vector2(width, 0)
	label.size = Vector2(width, 0)
	return label.get_combined_minimum_size().y


## What E does here, or "" when it only turns the page.
func use_word() -> String:
	match kind():
		"rock":
			return "Put the glass down" if _near_to > 0.0 else "Look closer"
		"firefall":
			return "Let the fire fall" if page == 0 and _fall < 0.0 else ""
		"stereo":
			return "Lower the viewer" if _looking else "Look in"
		"quiz":
			return "Lift the flap" if not answers.has(page) else ""
	return ""


func _hint_line() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	var parts := PackedStringArray()
	if pages().size() > 1:
		parts.append("[%s] %s" % [MenuInput.button(tree, "Left/Right", "D-pad L/R"),
			{"glacier": "Move through time", "rings": "Turn the dial", "rock": "Next sample", "stereo": "Change the card"}.get(kind(), "Turn the page")])
	if kind() == "quiz" and not answers.has(page):
		parts.append("[%s] Choose" % MenuInput.button(tree, "Up/Down", "D-pad U/D"))
	var word := use_word()
	if word != "":
		parts.append("[%s] %s" % [MenuInput.button(tree, "E", "A"), word])
	elif page < pages().size() - 1:
		parts.append("[%s] Next" % MenuInput.button(tree, "E", "A"))
	parts.append("[%s] Step back" % MenuInput.button(tree, "Esc", "B"))
	_hints.text = "   ".join(parts)


# ---------------------------------------------------------- the exhibits

## Puts this page's picture in the window, dissolving from the last one.
func _picture() -> void:
	var made := _make_picture()
	if made == null:
		return
	made.size = FRAME.size
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.add_child(made)
	var old := _shown
	_shown = made
	if old:
		made.modulate.a = 0.0
		var tween := made.create_tween()
		tween.tween_property(made, "modulate:a", 1.0, 0.45 if kind() == "glacier" else 0.2)
		tween.tween_callback(old.queue_free)


func _make_picture() -> Control:
	match kind():
		"glacier":
			var model := _mat(PRINT)
			_lay(model, "glacier_%d" % int(this_page().stage))
			return model
		"rock":
			return _drawn(_draw_rock)
		"rings":
			if _shown:
				return null # the same round: only the dial turns
			return _drawn(_draw_rings)
		"firefall":
			var stage := Control.new()
			_put_vista(stage, {"view": "story_curry", "landmark": "glacier_point", "drop": 30.0, "hour": 20.4, "season": 1})
			_over = _drawn(_draw_fire)
			_over.size = FRAME.size
			stage.add_child(_over)
			return stage
		"stereo":
			var card := Control.new()
			_put_vista(card, this_page().picture)
			_prints = Control.new()
			for at: Vector2 in CARD_PRINTS: # the same view twice, an eye apart
				var print_ := _vista_of(this_page().picture, CARD_PRINT)
				print_.position = at
				_prints.add_child(print_)
				_aim(print_, this_page().picture)
			card.add_child(_prints)
			_over = _drawn(_draw_stereo)
			_over.size = FRAME.size
			card.add_child(_over)
			return card
		"quiz":
			return _drawn(_draw_flap)
	if _shown:
		return null # a panel's one picture stays through its pages
	var look: Dictionary = exhibit.get("picture", {})
	match str(look.get("kind", "")):
		"portrait":
			return _portrait(str(look.id))
		"vista":
			var view := Control.new()
			_put_vista(view, look)
			return view
		"art":
			var plate := _mat(NIGHT)
			_lay(plate, str(look.art))
			return plate
	return _mat(BOARD)


func _mat(color: Color) -> Control:
	var back := ColorRect.new()
	back.color = color
	return back


## A picture from assets/sprites/museum/, at half its size (one of its pixels
## to one of the world's).
func _lay(on: Control, art: String) -> void:
	var rect := TextureRect.new()
	rect.texture = load(ART % art)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.size = rect.texture.get_size() / 2.0
	rect.position = ((FRAME.size - rect.size) / 2.0).round()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_child(rect)


static func art(picture: String) -> Texture2D:
	if not _art.has(picture):
		_art[picture] = load(ART % picture)
	return _art[picture]


func _drawn(with: Callable) -> Control:
	var c := Control.new()
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(with.bind(c))
	return c


## Someone's portrait on the gallery's green, in an oval mat.
func _portrait(id: String) -> Control:
	var c := _drawn(func(me: Control) -> void:
		me.draw_rect(Rect2(Vector2.ZERO, me.size), BOARD)
		for i in 9: # the wall's paper: a quiet stripe
			me.draw_rect(Rect2(i * 24.0, 0, 12, me.size.y), Color(1, 1, 1, 0.03))
		var r := Rect2((me.size - Vector2(116, 128)) / 2.0, Vector2(116, 128))
		me.draw_rect(Rect2(r.position + Vector2(2, 3), r.size), Color(0, 0, 0, 0.3))
		me.draw_rect(r, Color("5a3b26"))
		me.draw_rect(r.grow(-1), Color("c98a40"))
		me.draw_rect(r.grow(-2), Color("ecba66"))
		me.draw_rect(r.grow(-4), Color("a06430"))
		me.draw_rect(r.grow(-5), Color("f3ead2"))
		var inner := Rect2(r.position + Vector2(18, 14), Vector2(80, 80))
		me.draw_rect(inner.grow(1), Color("8a7a62"))
		me.draw_texture_rect(Portraits.backdrop("", 80), inner, false)
		var face := Portraits.for_id(id)
		if face:
			me.draw_texture_rect(face, inner, false)
		var plate := Rect2(r.position + Vector2(18, 101), Vector2(80, 13))
		me.draw_rect(plate, Color("a06430"))
		me.draw_rect(plate.grow(-0.5), Color("e8c069"))
		var who := id.capitalize()
		var font := me.get_theme_font("font")
		me.draw_string(font, plate.position + Vector2(0, 9.5), who, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 8, Color("4a2412")))
	return c


## A view of the real country (VistaPicture), looking at a place in it:
## "at" and "width" in the bake's pixels, or a "landmark" it holds.
func _put_vista(on: Control, look: Dictionary) -> void:
	_vista = _vista_of(look, FRAME.size)
	on.add_child(_vista)
	_vista_at = _aim(_vista, look)


## An empty VistaPicture of [param look]'s view, [param room] big.
func _vista_of(look: Dictionary, room: Vector2) -> VistaPicture:
	var vista := VistaPicture.new()
	vista.size = room
	vista.show_view(str(look.view))
	vista.set_light(float(look.get("hour", 12.0)), int(look.get("season", 1)), {})
	vista.set_photograph(bool(look.get("old", false)))
	return vista


## Points [param vista] where [param look] says, as wide as its frame, and
## returns the camera's place.
func _aim(vista: VistaPicture, look: Dictionary) -> Vector2:
	var facts := VistaPicture.facts(str(look.view))
	var middle := Vector2.INF
	if look.has("landmark"):
		middle = VistaPicture.anchor_of(facts, str(look.landmark))
	if look.has("at"):
		middle = Vector2(look.at[0], look.at[1]) / VistaPicture.TEXELS
	if middle == Vector2.INF:
		middle = Vector2(VistaPicture.size_of(facts).x / 2.0, VistaPicture.horizon_of(facts))
	var across := float(look.width) / VistaPicture.TEXELS if look.has("width") else FRAME.size.x
	var zoom := maxf(vista.size.x / across, vista.size.y / VistaPicture.size_of(facts).y)
	var span := VistaPicture.size_of(facts) * zoom
	var at := vista.size / 2.0 - middle * zoom + Vector2(0, -float(look.get("drop", 0.0)))
	at = at.clamp(vista.size - span, Vector2.ZERO).round()
	vista.set_camera(at, zoom)
	if vista == _vista:
		_vista_zoom = zoom
	return at


## The sample, and a hand lens over it that shows its grains three times as big.
func _draw_rock(c: Control) -> void:
	var tex := art("rock_" + str(this_page().rock))
	c.draw_texture_rect(tex, Rect2(Vector2.ZERO, FRAME.size), false)
	if _near <= 0.01:
		return
	var at := FRAME.size / 2.0 + Vector2(sin(_age * 0.7) * 34.0, cos(_age * 0.53) * 16.0 + (1.0 - _near) * 130.0)
	var r := 46.0
	var steps := 48
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in steps:
		var way := Vector2.from_angle(TAU * i / steps) * r
		points.append(at + way)
		uvs.append((at + way / 3.0) / FRAME.size)
	c.draw_circle(at + Vector2(2, 3), r + 3.0, Color(0, 0, 0, 0.3))
	c.draw_line(at + Vector2(32, 32), at + Vector2(76, 76), Color("2a1f1a"), 10.0)
	c.draw_line(at + Vector2(33, 33), at + Vector2(75, 75), Color("7a4a2c"), 7.0)
	c.draw_circle(at, r + 3.0, Color("2a1f1a"))
	c.draw_circle(at, r + 2.0, Color("d8a63b"))
	c.draw_colored_polygon(points, Color.WHITE, uvs, tex)
	c.draw_arc(at, r - 4.0, PI * 1.05, PI * 1.45, 12, Color(1, 1, 1, 0.55), 2.0)


## The sequoia round, its fire scars, and the brass dial's pointer on a year.
func _draw_rings(c: Control) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, FRAME.size), PRINT)
	var middle := Vector2(88, 78)
	c.draw_circle(middle + Vector2(2, 4), 71.0, Color(0.3, 0.18, 0.08, 0.3))
	c.draw_texture_rect(art("rings"), Rect2(middle - Vector2(75, 75), Vector2(150, 150)), false)
	var out := pow(clampf((_year - RING_FIRST) / RING_SPAN, 0.002, 1.0), 1.0 / RING_CURVE) * RING_RADIUS
	var ring := PackedVector2Array()
	for i in 73:
		var a := TAU * i / 72.0
		ring.append(middle + Vector2.from_angle(a) * out * (1.0 + 0.022 * sin(3 * a + 0.6) + 0.014 * sin(5 * a + 2.0) + 0.008 * sin(11 * a)))
	c.draw_polyline(ring, Color("5a2412"), 3.0)
	c.draw_polyline(ring, Color("ffe08a"), 1.5)
	var tip := middle + Vector2(out, 0)
	var tag := Rect2(162, 68, 40, 20)
	c.draw_line(tip, tag.position + Vector2(0, 10), Color("5a3b26"), 2.0)
	c.draw_line(tip, tag.position + Vector2(0, 10), Color("e8c069"), 1.0)
	c.draw_circle(tip, 2.5, Color("5a3b26"))
	c.draw_circle(tip, 1.5, Color("ffe08a"))
	c.draw_rect(tag, Color("5a3b26"))
	c.draw_rect(tag.grow(-1), Color("e8c069"))
	c.draw_string(c.get_theme_font("font"), tag.position + Vector2(0, 14), str(roundi(_year)), HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 10, Color("4a2412"))


## Glowing coals raked off the point in a ribbon of sparks, and the button.
func _draw_fire(c: Control) -> void:
	var facts := VistaPicture.facts("story_curry")
	var lip := _vista_at + VistaPicture.anchor_of(facts, "glacier_point") * _vista_zoom
	var flick := 0.85 + 0.15 * sin(_age * 9.0) * sin(_age * 5.3)
	# the bonfire waits on the point
	for k in 3:
		c.draw_circle(lip + Vector2(0, -1), 7.0 - k * 2.0, Color(1.0, 0.55, 0.2, 0.10 * flick))
	c.draw_rect(Rect2(lip + Vector2(-1.5, -2), Vector2(3, 2)), Color(1.0, 0.72, 0.3, flick))
	if _fall >= 0.0:
		var going := clampf(1.0 - (_fall - FALL_SECONDS + 2.0) / 2.0, 0.0, 1.0)
		var head := minf(_fall / 1.8, 1.0)
		for i in 5:
			c.draw_line(lip, lip + Vector2(0, FALL_LENGTH * head * head), Color(1.0, 0.42, 0.12, 0.06 * going), 3.0 + i * 5.0)
		var rng := RandomNumberGenerator.new()
		for i in 260:
			rng.seed = i * 7919 + 3
			var start := rng.randf()
			var t := fposmod(_age * 0.62 + start, 1.0)
			if t > head or rng.randf() > going:
				continue
			var y := FALL_LENGTH * t * t
			var x := rng.randf_range(-1.3, 1.3) * (1.0 + 1.6 * t) + sin(_age * 3.0 + y * 0.3) * 0.8 * t
			var hot := Color("ffe9a8").lerp(Color("ff7a24"), clampf(t * 1.5, 0, 1)).lerp(Color("a8281a"), clampf(t * 2.0 - 1.1, 0, 1))
			c.draw_rect(Rect2((lip + Vector2(x, y)).snappedf(0.5), Vector2(1, 1.0 + t * 1.5)), Color(hot, 1.0 - 0.35 * t))
		if head >= 1.0: # where they land
			c.draw_circle(lip + Vector2(0, FALL_LENGTH), 6.0, Color(1.0, 0.4, 0.12, 0.16 * going * flick))
			c.draw_rect(Rect2(lip + Vector2(-4, FALL_LENGTH - 1), Vector2(8, 1.5)), Color(1.0, 0.45, 0.15, 0.8 * going * flick))
	# the button on its brass plate
	if page == 0:
		var plate := Rect2(FRAME.size.x / 2.0 - 15, FRAME.size.y - 27, 30, 22)
		c.draw_rect(plate, Color("5a3b26"))
		c.draw_rect(plate.grow(-1), Color("d8a63b"))
		var down := 1.0 if _fall >= 0.0 and _fall < 0.35 else 0.0
		c.draw_circle(plate.get_center() + Vector2(0, 1.5), 7.5, Color("4a1712"))
		c.draw_circle(plate.get_center() + Vector2(0, -1.0 + down * 2.0), 7.0, Color("c23a28"))
		c.draw_circle(plate.get_center() + Vector2(-2, -3.0 + down * 2.0), 2.0, Color("f09a80"))


## The card in its holder, two small prints side by side; or, looking in, the
## two run together in the hood's round eyepieces.
func _draw_stereo(c: Control) -> void:
	if _looking:
		var dark := Color("0b0908")
		var step := 2.0
		var y := 0.0
		while y < FRAME.size.y:
			var dy := y + step / 2.0 - FRAME.size.y / 2.0
			var half := 0.0
			if absf(dy) < 74.0:
				half = 24.0 + sqrt(74.0 * 74.0 - dy * dy)
			c.draw_rect(Rect2(0, y, FRAME.size.x / 2.0 - half, step), dark)
			c.draw_rect(Rect2(FRAME.size.x / 2.0 + half, y, FRAME.size.x / 2.0 - half, step), dark)
			y += step
		return
	# the picture under it shows through two arched windows of the card
	var card := Color("c9a87a")
	var left := Rect2(CARD_PRINTS[0], CARD_PRINT)
	var right := Rect2(CARD_PRINTS[1], CARD_PRINT)
	var size_ := FRAME.size
	var wood := Color("4a2c1c")
	c.draw_rect(Rect2(0, 0, size_.x, 26), wood)
	c.draw_rect(Rect2(0, 130, size_.x, size_.y - 130), wood)
	for x in range(0, int(size_.x), 9):
		c.draw_rect(Rect2(x, 0, 1, 26), wood.lightened(0.06))
		c.draw_rect(Rect2(x, 130, 1, 26), wood.lightened(0.06))
	c.draw_rect(Rect2(0, 26, size_.x, 12), card)
	c.draw_rect(Rect2(0, 118, size_.x, 12), card)
	c.draw_rect(Rect2(0, 38, left.position.x, 80), card)
	c.draw_rect(Rect2(left.end.x, 38, right.position.x - left.end.x, 80), card)
	c.draw_rect(Rect2(right.end.x, 38, size_.x - right.end.x, 80), card)
	for r: Rect2 in [left, right]:
		for i in 8: # arched tops
			var cut := 8.0 - sqrt(maxf(0.0, 64.0 - (8.0 - i) * (8.0 - i)))
			c.draw_rect(Rect2(r.position + Vector2(0, i), Vector2(cut, 1)), card)
			c.draw_rect(Rect2(r.end.x - cut, r.position.y + i, cut, 1), card)
		c.draw_rect(r, Color("7a5a38"), false, 1.0)
	c.draw_rect(Rect2(0, 128, size_.x, 2), Color(0, 0, 0, 0.35))
	# the wire holder
	for x in [58.0, 150.0]:
		c.draw_rect(Rect2(x, 112, 2, 26), Color("d8a63b"))


## Myth or fact?: a hinged wooden flap, and what's under it.
func _draw_flap(c: Control) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, FRAME.size), BOARD)
	var font := c.get_theme_font("font")
	var board := Rect2(24, 18, 160, 120)
	c.draw_rect(Rect2(board.position + Vector2(2, 3), board.size), Color(0, 0, 0, 0.3))
	var given: String = answers.get(page, "")
	var lift := clampf(_near, 0.0, 1.0) if given != "" else 0.0
	var ink: Color = {"fact": Color("37591d"), "myth": Color("962a12"), "half": Color("8a5a1a")}[this_page().answer]
	c.draw_rect(board, Color("5a3b26"))
	c.draw_rect(board.grow(-2), Color("f3ead2"))
	if given != "":
		var word: String = {"fact": "FACT", "myth": "MYTH", "half": "HALF TRUE"}[this_page().answer]
		var stamp := Rect2(board.position + Vector2(20, 44), Vector2(120, 34))
		c.draw_rect(stamp, ink, false, 2.0)
		c.draw_rect(stamp.grow(-3), ink, false, 0.5)
		c.draw_string(font, stamp.position + Vector2(0, 24), word, HORIZONTAL_ALIGNMENT_CENTER, stamp.size.x, 20, ink)
		c.draw_string(font, board.position + Vector2(0, 100), "You had it." if given == this_page().answer else "A lot of people say so.", HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 10, UiInk.DIM)
	var tall := (board.size.y - 4) * (1.0 - lift)
	if tall > 1.0:
		var flap := Rect2(board.position + Vector2(2, 2), Vector2(board.size.x - 4, tall))
		c.draw_rect(flap, Color("a0683c"))
		for i in 5:
			c.draw_rect(Rect2(flap.position + Vector2(0, tall * i / 5.0), Vector2(flap.size.x, 0.5)), Color("84522e"))
		c.draw_rect(Rect2(flap.position, Vector2(flap.size.x, 1)), Color("c98a52"))
		c.draw_rect(Rect2(flap.position + Vector2(0, tall - 1.5), Vector2(flap.size.x, 1.5)), Color("6e4224"))
		if lift < 0.35:
			c.draw_string(font, Vector2(flap.position.x, flap.get_center().y + 14), "?", HORIZONTAL_ALIGNMENT_CENTER, flap.size.x, 40, Color("f0d9a8"))
			var knob := Vector2(flap.get_center().x, flap.end.y - 10)
			c.draw_circle(knob + Vector2(0, 1), 4.0, Color("5a3b26"))
			c.draw_circle(knob, 3.5, Color("d8a63b"))
	for x in [48.0, 150.0]: # hinges
		c.draw_rect(Rect2(x, board.position.y - 2, 12, 5), Color("5a3b26"))
		c.draw_rect(Rect2(x + 0.5, board.position.y - 1.5, 11, 3), Color("d8a63b"))


## Your Museum card: a row of stamps for each gallery.
func _draw_card(c: Control) -> void:
	var font := c.get_theme_font("font")
	var row := 0
	for gallery: Dictionary in Museum.galleries():
		var here := Museum.countable(gallery.id)
		var box := Rect2(0, row * 53.0, c.size.x, 49)
		c.draw_rect(box, UiInk.CARD)
		c.draw_rect(box, UiInk.RULE, false, 1.0)
		c.draw_string(font, box.position + Vector2(8, 14), gallery.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiInk.HEADING)
		c.draw_string(font, box.position + Vector2(0, 14), "%d of %d" % [Museum.seen_count(gallery.id), here.size()], HORIZONTAL_ALIGNMENT_RIGHT, box.size.x - 8, 10, UiInk.DIM)
		var ink: Color = {"people": Color("8a3a1e"), "story": Color("37591d"), "land": Color("25506f")}.get(gallery.id, UiInk.TEXT)
		for i in here.size():
			var at := box.position + Vector2(18 + i * 25.0, 32)
			if Museum.seen.has(here[i].id):
				# an inked stamp of the building, never quite straight
				c.draw_set_transform(at, deg_to_rad(float((i * 37) % 23) - 11.0))
				c.draw_arc(Vector2.ZERO, 10.0, 0, TAU, 28, ink, 1.0)
				c.draw_colored_polygon(PackedVector2Array([Vector2(-7, -1), Vector2(0, -7), Vector2(7, -1)]), ink)
				c.draw_rect(Rect2(-5, 0, 10, 2), ink)
				c.draw_rect(Rect2(-5, 3, 3.5, 3), ink)
				c.draw_rect(Rect2(1.5, 3, 3.5, 3), ink)
				c.draw_set_transform(Vector2.ZERO)
			else:
				c.draw_arc(at, 10.0, 0, TAU, 28, Color(UiInk.DIM, 0.45), 0.5)
		row += 1


func _card_line() -> String:
	if Museum.is_complete():
		return "Every exhibit stamped. The pin suits you."
	var left := PackedStringArray()
	for e: Dictionary in Museum.countable():
		if not Museum.seen.has(e.id):
			left.append(str(e.sign))
	return "Stop at every exhibit to fill the card. Still to see: %s%s." % [", ".join(left.slice(0, 4)), " and %d more" % (left.size() - 4) if left.size() > 4 else ""]


# -------------------------------------------------------------- using it

func _process(delta: float) -> void:
	if _closing:
		return
	_age += delta
	_year = move_toward(_year, _year_to, maxf(absf(_year_to - _year) * 4.0, 30.0) * delta)
	_near = move_toward(_near, _near_to, delta * 3.0)
	if _fall >= 0.0:
		_fall += delta
		if _fall > FALL_SECONDS:
			_fall = -1.0
			_hint_line()
	if kind() == "stereo" and _vista:
		_prints.visible = not _looking
		if _looking: # it drifts as your head does
			_vista.set_camera((_vista_at + Vector2(sin(_age * 0.6) * 5.0, 0)).min(Vector2.ZERO), _vista_zoom)
	if _shown and kind() in ["rock", "rings", "quiz"]:
		_shown.queue_redraw()
	elif _over and kind() == "firefall":
		_over.queue_redraw()


## Works the exhibit. False when there's nothing (more) to do on this page.
func use() -> bool:
	if use_word() == "":
		return false
	match kind():
		"rock":
			_near_to = 0.0 if _near_to > 0.0 else 1.0
			Sound.play("ui_move", -4.0, 0.1)
		"firefall":
			_fall = 0.0
			Sound.play("ui_select", -4.0)
			Sound.play("rustle", -2.0, 0.2)
		"stereo":
			_looking = not _looking
			_over.queue_redraw()
			Sound.play("ui_move", -4.0, 0.1)
		"quiz":
			var ids := ["fact", "myth", "half"]
			answers[page] = ids[_choice]
			_near_to = 1.0
			Sound.play("ui_select" if ids[_choice] == this_page().answer else "ui_move", -4.0)
			_words()
			return true
	_hint_line()
	return true


func turn(way: int) -> void:
	var to := page + way
	if to < 0 or to >= pages().size():
		return
	Sound.play("ui_move", -4.0, 0.1)
	show_page(to)
	if kind() == "quiz" and answers.has(page):
		_near = 1.0
		_near_to = 1.0


func close() -> void:
	if _closing:
		return
	_closing = true
	Sound.play("ui_close", -4.0)
	_let_go()
	closed.emit()
	MenuInput.pop_out(_panel)
	get_tree().create_timer(0.14).timeout.connect(queue_free)


func _let_go() -> void:
	GameClock.paused = _was_paused
	if is_instance_valid(_player):
		_player.can_act = true


func _input(event: InputEvent) -> void:
	if _closing or Engine.get_process_frames() == _opened_frame:
		return
	var way := MenuInput.horizontal(event)
	var up := MenuInput.vertical(event)
	if way != 0:
		get_viewport().set_input_as_handled()
		turn(way)
	elif up != 0:
		get_viewport().set_input_as_handled()
		if kind() == "quiz" and not answers.has(page):
			_choice = posmod(_choice + up, 3)
			Sound.play("ui_move", -6.0, 0.1)
			_words()
	elif MenuInput.back(event):
		get_viewport().set_input_as_handled()
		close()
	elif MenuInput.confirm(event):
		get_viewport().set_input_as_handled()
		if use():
			return
		if page < pages().size() - 1:
			turn(1)
		else:
			close()
