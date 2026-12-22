class_name PressingSheet
extends CanvasLayer
## One pressed plant on its herbarium sheet, big: the specimen mounted on
## rag paper with a strip of linen tape, a magnifier on the detail a
## naturalist would point at, and a label with its names, family and where
## and when you collected it. Opens from the Press Book (E/A on a pressed
## plant, Left/Right turn to the next one you have) and, for a moment of
## pride, right after you press something new.
##
## The art is drawn by tools/plants/pressings/build.py (Herbarium.pressing,
## Herbarium.pressing_detail).

signal closed

const PAGE_POS := Vector2(16, 8)
const PAGE_SIZE := Vector2(448, 254)
const PAPER_AT := Vector2(10, 10) # on the page
const TEXT_X := 190.0 # on the page
const TEXT_W := 244.0
const INK := Color("3a2a1c")
const INK_DIM := Color("6a5640")
const LABEL_FILL := Color("f6efdc")
const TAPE := Color(0.95, 0.92, 0.82, 0.88)
const PAPER_SIZE := Vector2(168, 232)
const PAPER := Color("f1e9d3")

var plant_id := ""
## Pressed plants to turn through with Left/Right (empty: just this one).
var pages: Array[String] = []
## True when this sheet opened because you just pressed the plant.
var fresh := false
## A sheet that opened by itself keeps still this long (seconds), so a
## second tap of the key that pressed the plant doesn't put it away unread.
const FRESH_GRACE := 0.35
var _age := 0.0

var _page: Control
var _art: Control
var _name: Label
var _latin: Label
var _family: Label
var _caption: Label
var _note: Label
var _found: Label
var _hints: ButtonHints
var _stamp: Label
var _held_player: Player = null


## Opens a sheet for [param id] over everything else. [param ids] are the
## pressed plants to turn through.
static func open_for(tree: SceneTree, id: String, ids: Array[String] = [], just_pressed := false) -> PressingSheet:
	for old in tree.get_nodes_in_group("pressing_sheet"):
		old.queue_free()
	var sheet := PressingSheet.new()
	sheet.plant_id = id
	sheet.pages = ids
	sheet.fresh = just_pressed
	tree.root.add_child(sheet)
	return sheet


static func is_open_in(tree: SceneTree) -> bool:
	return tree.get_nodes_in_group("pressing_sheet").any(func(n: Node) -> bool: return not n.is_queued_for_deletion())


func _ready() -> void:
	layer = 40
	UiScale.layer(self)
	add_to_group("pressing_sheet")
	process_mode = Node.PROCESS_MODE_ALWAYS
	MenuInput.add_shade(self, 0.7)
	_page = PanelContainer.new()
	_page.position = PAGE_POS
	_page.size = PAGE_SIZE
	_page.custom_minimum_size = PAGE_SIZE
	add_child(_page)
	_art = Control.new()
	_art.custom_minimum_size = PAGE_SIZE - Vector2(12, 12)
	_art.draw.connect(_draw_art)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(_art)
	_stamp = _label(10, Color("b83a2a"))
	_stamp.position = Vector2(TEXT_X, 2)
	_name = _label(16, INK)
	_name.position = Vector2(TEXT_X, 16)
	_latin = _label(10, INK_DIM)
	_latin.position = Vector2(TEXT_X, 34)
	_family = _label(8, INK_DIM)
	_family.position = Vector2(TEXT_X, 46)
	# the sheet's label is printed to fit its heading, which keeps its size;
	# the words under it grow with the Text size where their boxes have room
	for head: Label in [_stamp, _name, _latin, _family]:
		head.add_theme_font_override("font", Settings.plain_font())
	_caption = _label(8, INK)
	_caption.position = Vector2(TEXT_X + 64, 64)
	_caption.size = Vector2(TEXT_W - 66, 56)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note = _label(9, INK)
	_note.position = Vector2(TEXT_X, 126)
	_note.size = Vector2(TEXT_W, 64)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_found = _label(8, INK_DIM)
	_found.position = Vector2(TEXT_X, 190)
	_found.size = Vector2(TEXT_W, 30)
	_found.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hints = ButtonHints.new()
	_hints.add_theme_font_size_override("font_size", 8)
	_hints.add_theme_color_override("font_color", Color("f5eee0"))
	_hints.position = PAGE_POS + Vector2(TEXT_X + 6, PAGE_SIZE.y - 18)
	add_child(_hints)
	show_plant(plant_id)
	# the player stands still while the sheet is up (the journal already holds them)
	var world := get_tree().get_first_node_in_group("world")
	var player: Player = world.player if world else null
	if player and player.can_act:
		player.can_act = false
		_held_player = player
	MenuInput.pop_in(_page, false)
	Sound.play("ui_open", -6.0, 0.05)


func _label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0)) # ink on paper: no shadow
	label.add_theme_constant_override("outline_size", 0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.add_child(label)
	return label


## Shows [param id]'s sheet.
func show_plant(id: String) -> void:
	plant_id = id
	var plant := Herbarium.get_plant(id)
	var notes := Herbarium.pressing_notes(id)
	_stamp.text = ("NEW TO THE PRESS BOOK" if fresh else "PRESS BOOK") + "   No. %d" % (Herbarium.PLANTS.find(plant) + 1)
	_name.text = str(plant.get("name", ""))
	_latin.text = "%s  ·  %s" % [plant.get("latin", ""), Herbarium.rarity_name(plant)]
	_family.text = str(notes.get("family", ""))
	_caption.text = "Look closer: " + str(notes.get("detail", "")) if notes.has("detail") else ""
	_note.text = str(plant.get("note", ""))
	var entry: Variant = Herbarium.pressed.get(id, {})
	var found := PackedStringArray()
	if entry is Dictionary and str(entry.get("where", "")) != "":
		found.append("%s at %s, %s." % ["Sketched" if plant.get("protected", false) else "Collected", entry.where, entry.get("date", "")])
	var zone := Naturalist.zone_line(id)
	if zone != "":
		found.append(zone)
	_found.text = " ".join(found)
	UiText.fit_label(_caption, _caption.size.x, 56.0, 8)
	UiText.fit_label(_note, _note.size.x, 58.0, 9)
	UiText.fit_label(_found, _found.size.x, 30.0, 8)
	var parts := PackedStringArray()
	if pages.size() > 1:
		parts.append("[%s] Turn" % MenuInput.button(get_tree(), "Left/Right", "D-pad L/R"))
	parts.append("[%s] Close" % MenuInput.button(get_tree(), "E", "A"))
	_hints.text = "   ".join(parts)
	_art.queue_redraw()


## The paper, the specimen on it with its shadow and tape, the magnifier and
## the label's ruled lines.
func _draw_art() -> void:
	_draw_paper()
	var paper := PAPER_SIZE
	var spec := Herbarium.pressing(plant_id)
	if spec:
		var at := PAPER_AT + (paper - spec.get_size()) / 2.0
		_art.draw_texture(spec, at + Vector2(1, 1), Color(0.25, 0.18, 0.1, 0.22)) # pressed flat, a faint shadow
		_art.draw_texture(spec, at)
		# a strip of gummed linen over the stem's foot, as herbaria mount them
		var foot := at + Vector2(72, 186)
		var tape := PackedVector2Array([foot + Vector2(-10, -3), foot + Vector2(10, -5), foot + Vector2(10, 0), foot + Vector2(-10, 2)])
		_art.draw_colored_polygon(tape, TAPE)
		_art.draw_polyline(tape + PackedVector2Array([tape[0]]), Color(0.6, 0.55, 0.42, 0.6), 0.5)
	# the label card on the right
	var label := Rect2(Vector2(TEXT_X - 6, 0), Vector2(TEXT_W + 10, PAGE_SIZE.y - 32))
	_art.draw_rect(label, LABEL_FILL)
	_art.draw_rect(label.grow(-2), Color(INK, 0.5), false, 0.5)
	_art.draw_line(Vector2(TEXT_X, 58), Vector2(TEXT_X + TEXT_W - 4, 58), Color(INK, 0.4), 0.5)
	_art.draw_line(Vector2(TEXT_X, 186), Vector2(TEXT_X + TEXT_W - 4, 186), Color(INK, 0.25), 0.5)
	var lens := Herbarium.pressing_detail(plant_id)
	if lens:
		_art.draw_texture(lens, Vector2(TEXT_X, 62))


## Rag paper, a little foxed: a cream sheet with fibres and age spots, the
## same every time.
func _draw_paper() -> void:
	var rect := Rect2(PAPER_AT, PAPER_SIZE)
	_art.draw_rect(Rect2(rect.position + Vector2(2, 2), rect.size), Color(0, 0, 0, 0.35))
	_art.draw_rect(rect, PAPER)
	_art.draw_rect(rect.grow(-1), Color(PAPER, 0.0).darkened(0.08), false, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 220:
		var at := rect.position + Vector2(rng.randf_range(2, rect.size.x - 6), rng.randf_range(2, rect.size.y - 4))
		var dark := rng.randf() < 0.5
		_art.draw_line(at, at + Vector2(rng.randf_range(1, 4), rng.randf_range(-1, 1)),
				Color(0.55, 0.47, 0.35, 0.10) if dark else Color(1, 1, 0.97, 0.35), 0.5)
	for i in 8:
		var at := rect.position + Vector2(rng.randf_range(6, rect.size.x - 6), rng.randf_range(6, rect.size.y - 6))
		_art.draw_circle(at, rng.randf_range(1.0, 2.5), Color(0.62, 0.45, 0.25, 0.09))


func _process(delta: float) -> void:
	_age += delta
	set_process(_age < FRESH_GRACE)


func _input(event: InputEvent) -> void:
	if event.is_echo() or not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton or event is InputEventJoypadMotion):
		return
	if event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) < 0.6:
		return
	if not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	if _age < FRESH_GRACE and fresh:
		return
	if event.is_action("ui_left") or event.is_action("move_left"):
		turn(-1)
	elif event.is_action("ui_right") or event.is_action("move_right"):
		turn(1)
	elif event is InputEventJoypadMotion:
		return
	elif event.is_action("interact") or event.is_action("ui_accept") or event.is_action("ui_cancel") or event.is_action("press_book") \
			or event is InputEventMouseButton:
		close()


## Turns to the next (or previous) pressed plant.
func turn(step: int) -> void:
	if pages.size() < 2:
		return
	var at := pages.find(plant_id)
	fresh = false
	show_plant(pages[posmod(at + step, pages.size())])
	Sound.play("ui_move")


func close() -> void:
	if is_queued_for_deletion():
		return
	Sound.play("ui_close", -6.0)
	if is_instance_valid(_held_player):
		_held_player.can_act = true
	closed.emit()
	queue_free()
