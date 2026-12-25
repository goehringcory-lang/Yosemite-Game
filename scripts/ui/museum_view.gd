class_name MuseumView
extends CanvasLayer
## Up close at one of the Yosemite Museum's displays (Museum): the view moves
## in on it where it stands in the room, the gallery's lights turn low around
## it, and its caption comes up along the foot of the screen. The display
## itself does the showing ([MuseumDisplay]).
##
##   Left / Right   turn the caption's pages, the model's ages, the samples
##   E (A)          use the exhibit, if it does something; else the next page
##   Left / Right   choose an answer (Myth or fact?), until the flap is up
##   Esc (B)        step back
##
##   var view := MuseumView.open(player, Museum.get_exhibit("grant"), display)
##   await view.closed
##
## An exhibit's "kind" says what it does: "panel" (a display to look over, a
## part for each page), "glacier" (the cutaway model, one block an age),
## "rock" (samples and a hand lens), "rings" (a dial on a sequoia round),
## "firefall" (a button), "stereo" (a stereoscope), "quiz" (flaps to lift) and
## "card" (your Museum card, on paper).

signal closed

## The card's paper, and the caption's: its sides, its foot, and how tall it
## may grow.
const PANEL := Rect2(14, 9, 452, 252)
const STRIP := Rect2(12, 0, 456, 264)
const STRIP_MOST := 132.0
const DARK := 0.5
## How far the view moves in (less for a display too tall for that; both keep
## the art's pixels whole on a 1080p screen), and how long it takes.
const CLOSE := 2.0
const CLOSE_TALL := 1.5
const MOVE_TIME := 0.55
const LIGHT := preload("res://assets/shaders/gallery_light.gdshader")
const ANSWERS := {"fact": "Fact", "myth": "Myth", "half": "Half the story"}

var exhibit: Dictionary = {}
var page := 0
## Myth or fact?: the answers given, by page.
var answers := {}

var _player: Player
var _display: MuseumDisplay
var _was_paused := false
var _panel: Panel
var _title: Label
var _date: Label
var _head: Label
var _text: Label
var _folio: Label
var _hints: ButtonHints
var _choices: Array[Label] = []
var _choice := 0
var _closing := false
var _opened_frame := 0
var _shade: ColorRect
var _lamp: ShaderMaterial
var _lamp_at := Vector2.ZERO
var _lamp_across := 90.0
## The view's own camera, which moves in and back again.
var _camera: Camera2D
var _camera_was: Camera2D
var _camera_to := Vector2.ZERO
var _in := 0.0


static func open(player: Player, which: Dictionary, display: MuseumDisplay = null) -> MuseumView:
	var view := MuseumView.new()
	view.exhibit = which
	view._player = player
	view._display = display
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
	if _display:
		answers = Museum.answers
		_step_up()
	show_page(0)
	MenuInput.pop_in(_panel, false)
	Sound.play("ui_open", -6.0, 0.05)


func _exit_tree() -> void:
	if not _closing:
		_let_go()
	_step_back(true)


## Always open while it exists (HUD checks this to hide itself).
func is_open() -> bool:
	return not _closing


func kind() -> String:
	return str(exhibit.get("kind", "panel"))


func pages() -> Array:
	return exhibit.get("pages", [])


func this_page() -> Dictionary:
	return pages()[page] if page < pages().size() else {}


# ------------------------------------------------------------ the caption

func _build() -> void:
	var root := Control.new()
	UiScale.fit(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	if kind() == "card":
		MenuInput.add_shade(root, 0.6)
	else:
		_shade = ColorRect.new()
		_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
		_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lamp = ShaderMaterial.new()
		_lamp.shader = LIGHT
		_lamp.set_shader_parameter("dark", 0.0)
		_shade.material = _lamp
		root.add_child(_shade)
	_panel = Panel.new()
	UiInk.on_paper(_panel)
	_panel.add_theme_stylebox_override("panel", preload("res://assets/ui/theme.tres").get_stylebox("panel", "PanelContainer"))
	var box := PANEL if kind() == "card" else STRIP
	_panel.position = box.position
	_panel.size = box.size
	root.add_child(_panel)
	_title = _label(UiInk.HEADING, MenuInput.TITLE_SIZE)
	_title.position = Vector2(14, 6)
	_title.size = Vector2(300, 16)
	_title.text = str(exhibit.get("sign", ""))
	_date = _label(UiInk.DIM)
	_date.position = Vector2(box.size.x - 14 - 170, 9)
	_date.size = Vector2(170, 12)
	_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_date.text = str(exhibit.get("date", ""))
	_head = _label(UiInk.HEADING)
	_text = _label(UiInk.TEXT)
	for label: Label in [_head, _text]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in 3:
		var line := _label(UiInk.TEXT)
		line.visible = false
		_choices.append(line)
	_folio = _label(UiInk.DIM)
	_folio.size = Vector2(80, 12)
	_hints = ButtonHints.new()
	_hints.add_theme_color_override("font_color", UiInk.DIM)
	_hints.size = Vector2(box.size.x - 24, 14)
	_hints.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_panel.add_child(_hints)
	if kind() == "card":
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


## Shows page [param index]: its words here, and its part of the display.
func show_page(index: int) -> void:
	page = clampi(index, 0, maxi(pages().size() - 1, 0))
	_choice = 0
	if _display:
		_display.show_page(page, this_page())
	_words()
	_aim()


## The caption's words, which change as you use the exhibit.
func _words() -> void:
	var here := this_page()
	var body := str(here.get("text", ""))
	if kind() == "card":
		_text.position = Vector2(14, 192)
		_text.text = body if body != "" else _card_line()
		_fit(_text, PANEL.size.x - 28, 34.0)
		_hints.position = Vector2(12, PANEL.size.y - 22)
		_hint_line()
		return
	var width := STRIP.size.x - 28.0
	var top := 8.0 + UiText.px(MenuInput.TITLE_SIZE + 2)
	var head := str(here.get("head", ""))
	if kind() == "quiz":
		head = "\"%s\"" % here.claim
	_head.visible = head != ""
	if head != "":
		_head.position = Vector2(14, top)
		_head.text = head
		top += _fit(_head, width, 30.0) + 2.0
	for line in _choices:
		line.visible = false
	if kind() == "quiz":
		var given: String = answers.get(page, "")
		var ids: Array = ANSWERS.keys()
		for i in 3:
			var line := _choices[i]
			line.visible = true
			line.position = Vector2(18 + i * width / 3.0, top)
			line.text = "   " + ANSWERS[ids[i]]
			var color := UiInk.TEXT
			if given != "":
				color = UiInk.GOOD if ids[i] == here.answer else (UiInk.SHORT if ids[i] == given else UiInk.DIM)
			line.add_theme_color_override("font_color", color)
			MenuInput.mark(line, i == _choice if given == "" else ids[i] == here.answer)
		top += UiText.px(14) + 2.0
		if given == "":
			body = "Choose, then lift the flap."
	_text.position = Vector2(14, top)
	_text.text = body
	top += _fit(_text, width, STRIP_MOST - 20.0 - top)
	# only as tall as its words
	var tall := maxf(top + 22.0, 62.0)
	_panel.size = Vector2(STRIP.size.x, tall)
	_panel.position = Vector2(STRIP.position.x, STRIP.end.y - tall)
	_panel.pivot_offset = _panel.size / 2.0
	_folio.position = Vector2(14, tall - 19)
	_folio.text = "%d of %d" % [page + 1, pages().size()] if pages().size() > 1 else ""
	_hints.position = Vector2(12, tall - 20)
	_hint_line()


## Sets [param label]'s words in a box this size, and says how tall they are.
func _fit(label: Label, width: float, height: float) -> float:
	UiText.fit_label(label, width, height)
	label.custom_minimum_size = Vector2.ZERO
	label.size = Vector2(width, 0)
	# not the combined size: that's still the unwrapped one as the view opens
	var tall := label.get_minimum_size().y
	label.size = Vector2(width, tall)
	return tall


## What E does here, or "" when it only turns the page.
func use_word() -> String:
	var on := _display != null and _display.is_on()
	match kind():
		"rock":
			return "Put the lens down" if on else "Look closer"
		"firefall":
			return "Let the fire fall" if page == 0 and not on else ""
		"stereo":
			return "Lower the viewer" if on else "Look in"
		"quiz":
			return "Lift the flap" if not answers.has(page) else ""
	return ""


func _hint_line() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	var parts := PackedStringArray()
	if kind() == "quiz" and not answers.has(page):
		parts.append("[%s] Choose" % MenuInput.button(tree, "Left/Right", "D-pad L/R"))
	elif pages().size() > 1:
		parts.append("[%s] %s" % [MenuInput.button(tree, "Left/Right", "D-pad L/R"),
			{"glacier": "Move through time", "rings": "Turn the dial", "rock": "Next sample", "stereo": "Change the card", "quiz": "Another flap"}.get(kind(), "Look along")])
	var word := use_word()
	if word != "":
		parts.append("[%s] %s" % [MenuInput.button(tree, "E", "A"), word])
	elif page < pages().size() - 1:
		parts.append("[%s] Next" % MenuInput.button(tree, "E", "A"))
	parts.append("[%s] Step back" % MenuInput.button(tree, "Esc", "B"))
	_hints.text = "   ".join(parts)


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


# ------------------------------------------------- moving in on the display

## The room's view hands over to one of our own, which moves in; whoever is
## standing in front of the display steps out of its way.
func _step_up() -> void:
	_camera_was = _display.get_viewport().get_camera_2d()
	_camera = Camera2D.new()
	_camera.process_callback = Camera2D.CAMERA2D_PROCESS_IDLE
	_display.get_parent().get_parent().add_child(_camera)
	if _camera_was:
		_camera.global_position = _camera_was.get_screen_center_position()
	_camera.make_current()
	if _player:
		_player.create_tween().tween_property(_player, "modulate:a", 0.0, 0.25)


## Points the view and the lamp at this page's part of the display.
func _aim() -> void:
	if _display == null:
		return
	var spot := _display.spot(this_page())
	var room := UiScale.SCREEN.y - _panel.size.y - 6.0 # what the caption leaves
	var zoom := CLOSE if _display.size.y <= room + 6.0 else CLOSE_TALL
	var unit := CLOSE / zoom # the caption's units, in the room's
	var at := _display.size / 2.0
	at.x = lerpf(at.x, spot.at.x, 0.25)
	var middle := _display.global_position + at + Vector2(0, (UiScale.SCREEN.y - room) / 2.0 * unit)
	if is_instance_valid(_camera_was): # no further than the room's walls
		var half := UiScale.SCREEN / 2.0 * unit
		middle.x = clampf(middle.x, _camera_was.limit_left + half.x, maxf(_camera_was.limit_right - half.x, _camera_was.limit_left + half.x))
		middle.y = maxf(middle.y, _camera_was.limit_top + half.y)
	var first := _camera_to == Vector2.ZERO
	_camera_to = middle.round()
	_lamp_at = _display.global_position + spot.at
	if first or not Settings.camera_moves:
		_lamp_across = spot.across
	_move_camera(_camera_to, zoom)
	create_tween().tween_property(self, "_lamp_across", float(spot.across), MOVE_TIME).set_trans(Tween.TRANS_SINE)


var _moving: Tween


func _move_camera(to: Vector2, zoom: float) -> void:
	if _moving:
		_moving.kill()
	if not Settings.camera_moves:
		_camera.global_position = to
		_camera.zoom = Vector2(zoom, zoom)
		return
	_moving = _camera.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_moving.tween_property(_camera, "global_position", to, MOVE_TIME)
	_moving.tween_property(_camera, "zoom", Vector2(zoom, zoom), MOVE_TIME)


## Hands the view back. [param at_once]: this view is going, so no easing.
func _step_back(at_once := false) -> void:
	if not is_instance_valid(_camera):
		return
	if is_instance_valid(_display) and _display.page >= 0:
		_display.leave()
	var was := _camera_was
	var ours := _camera
	var give_back := func() -> void:
		if is_instance_valid(ours):
			if is_instance_valid(was) and was.is_inside_tree():
				was.make_current()
			ours.queue_free()
	if is_instance_valid(_player):
		if at_once:
			_player.modulate.a = 1.0
		else:
			_player.create_tween().tween_property(_player, "modulate:a", 1.0, 0.25)
	if at_once or not is_instance_valid(was):
		_camera = null
		give_back.call()
		return
	_move_camera(was.get_screen_center_position(), 1.0)


# -------------------------------------------------------------- using it

func _process(delta: float) -> void:
	if _lamp == null or not is_instance_valid(_display) or _shade == null:
		return
	_in = move_toward(_in, 0.0 if _closing else 1.0, delta / (0.2 if _closing else MOVE_TIME))
	_lamp.set_shader_parameter("dark", DARK * _in)
	# the lamp's place on the screen, in the caption's units
	var viewport := _display.get_viewport()
	var on_screen := viewport.get_canvas_transform() * _lamp_at
	var whole := viewport.get_visible_rect().size
	_lamp.set_shader_parameter("box", _shade.size)
	_lamp.set_shader_parameter("spot", on_screen / whole * _shade.size)
	var from := viewport.get_canvas_transform() * _display.global_position / whole * _shade.size
	var to := viewport.get_canvas_transform() * (_display.global_position + _display.size) / whole * _shade.size
	_lamp.set_shader_parameter("piece", Vector4(from.x, from.y, to.x, to.y))
	_lamp.set_shader_parameter("across", _lamp_across * viewport.get_canvas_transform().get_scale().x / whole.x * _shade.size.x)
	if kind() == "firefall" and not _closing:
		var word := use_word()
		if word != _last_word:
			_last_word = word
			_hint_line()


var _last_word := ""


## Works the exhibit. False when there's nothing (more) to do on this page.
func use() -> bool:
	if use_word() == "":
		return false
	match kind():
		"firefall":
			Sound.play("ui_select", -4.0)
			Sound.play("rustle", -2.0, 0.2)
		"rock", "stereo":
			Sound.play("ui_move", -4.0, 0.1)
		"quiz":
			answers[page] = ANSWERS.keys()[_choice]
			Sound.play("ui_select" if answers[page] == this_page().answer else "ui_move", -4.0)
	if _display:
		_display.use()
	if kind() == "quiz":
		_words()
		_aim()
	_hint_line()
	return true


func turn(way: int) -> void:
	var to := page + way
	if to < 0 or to >= pages().size():
		return
	Sound.play("ui_move", -4.0, 0.1)
	show_page(to)


func close() -> void:
	if _closing:
		return
	_closing = true
	Sound.play("ui_close", -4.0)
	_let_go()
	_step_back()
	closed.emit()
	MenuInput.pop_out(_panel)
	get_tree().create_timer(MOVE_TIME if _camera and Settings.camera_moves else 0.14).timeout.connect(queue_free)


func _let_go() -> void:
	GameClock.paused = _was_paused
	if is_instance_valid(_player):
		_player.can_act = true


func _input(event: InputEvent) -> void:
	if _closing or Engine.get_process_frames() == _opened_frame:
		return
	var way := MenuInput.horizontal(event)
	if way != 0:
		get_viewport().set_input_as_handled()
		if kind() == "quiz" and not answers.has(page):
			_choice = posmod(_choice + way, 3)
			Sound.play("ui_move", -6.0, 0.1)
			_words()
		else:
			turn(way)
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
