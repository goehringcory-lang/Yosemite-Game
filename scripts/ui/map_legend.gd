class_name MapLegend
extends Control
## The park map's legend, which is also its filters ([L] on the map): every
## kind of marker with its badge, how many you know, and a box to show or
## hide it. Up and down choose a row, [E] ticks or unticks it, the last row
## shows everything again, and [L] or [Esc] puts the legend away. The story's
## flag and your own pin are listed too, but always show. See MapMarkers.

signal changed

const ROW := 13.0
const TOP := 24.0
const FONT_SIZE := 8
const INK := Color("2a1b14")
const TEXT := UiInk.TEXT
const DIM := UiInk.DIM
const ROW_BAR := UiInk.ROW

var row := 0
## kind -> how many of it you know (filled in by ParkMap).
var counts: Dictionary = {}
var _box: StyleBox
var _hint := ""


func _init(box: StyleBox) -> void:
	_box = box
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func open(known: Dictionary, hint: String) -> void:
	counts = known
	_hint = hint
	row = clampi(row, 0, _rows() - 1)
	visible = true
	queue_redraw()


func close() -> void:
	visible = false


## The toggle rows, then "Show everything".
func _rows() -> int:
	return MapMarkers.KINDS.size() + 1


## Handles a key or button while the legend is open. Returns false when it
## should close.
func handle(event: InputEvent) -> bool:
	if MenuInput.back(event) or event.is_action_pressed("logbook") or _is_pad_legend(event):
		Sound.play("ui_back", -4.0)
		return false
	if MenuInput.pressed(event, "move_up"):
		row = wrapi(row - 1, 0, _rows())
		Sound.play("ui_move", -6.0)
	elif MenuInput.pressed(event, "move_down"):
		row = wrapi(row + 1, 0, _rows())
		Sound.play("ui_move", -6.0)
	elif MenuInput.confirm(event) or event.is_action_pressed("use_tool") or event.is_action_pressed("interact"):
		_toggle(row)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var at := get_local_mouse_position()
		var index := floori((at.y - TOP) / _row())
		if Rect2(Vector2.ZERO, size).has_point(at) and index >= 0 and index < _rows():
			row = index
			_toggle(row)
	queue_redraw()
	return true


## The gamepad's own legend button (the right stick), as the map's hint says.
static func _is_pad_legend(event: InputEvent) -> bool:
	return event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_Y


func _toggle(index: int) -> void:
	if index >= MapMarkers.KINDS.size():
		MapMarkers.show_all()
	else:
		var kind: String = MapMarkers.KINDS[index].kind
		MapMarkers.set_shown(kind, not MapMarkers.is_shown(kind))
	Sound.play("ui_select", -6.0)
	changed.emit()


## A row's height: 13 px at Normal, taller at the bigger Text sizes, and
## shorter wherever the card would run out of room above the button line.
func _row() -> float:
	var count := MapMarkers.KINDS.size() + 1 + MapMarkers.ALWAYS.size()
	return clampf(floorf((size.y - TOP - 20.0) / count), 10.0, UiText.px(ROW))


## Where a row's words sit in it.
func _base() -> float:
	return 8.0 if not UiText.big() else roundf(_row() / 2.0 + UiText.px(8.0) / 2.0 - 2.0)


func _draw() -> void:
	draw_style_box(_box, Rect2(Vector2.ZERO, size))
	var font := get_theme_default_font()
	draw_string(Settings.plain_font(), Vector2(7, 17), "Legend", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiInk.HEADING)
	var y := TOP
	for i in MapMarkers.KINDS.size():
		var entry: Dictionary = MapMarkers.KINDS[i]
		_draw_row(font, y, i == row, entry.kind, entry.name, MapMarkers.is_shown(entry.kind), true)
		y += _row()
	var all_on := MapMarkers.KINDS.all(func(entry: Dictionary) -> bool: return MapMarkers.is_shown(entry.kind))
	if row == MapMarkers.KINDS.size():
		draw_rect(Rect2(3, y - 1, size.x - 6, _row()), ROW_BAR)
	draw_string(font, Vector2(22, y + _base()), "Show everything", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, DIM if all_on else TEXT)
	y += _row() + 4
	draw_line(Vector2(7, y - 2), Vector2(size.x - 7, y - 2), Color(DIM, 0.5), 1.0)
	for entry: Dictionary in MapMarkers.ALWAYS:
		_draw_row(font, y, false, entry.kind, entry.name, true, false)
		y += _row()
	# only where there's a line to spare above the buttons
	if not UiText.big() and y + _base() + 10.0 <= size.y - 10.0:
		draw_string(font, Vector2(7, y + _base()), "Zoom in to see more kinds.", HORIZONTAL_ALIGNMENT_LEFT, size.x - 14, FONT_SIZE, DIM)
	var hint_at := Vector2(7, size.y - 10)
	draw_string(font, hint_at, _hint, HORIZONTAL_ALIGNMENT_LEFT, size.x - 14, FONT_SIZE, DIM)


func _draw_row(font: Font, y: float, selected: bool, kind: String, label: String, on: bool, toggles: bool) -> void:
	if selected:
		draw_rect(Rect2(3, y - 1, size.x - 6, _row()), ROW_BAR)
	if toggles:
		# the tick box
		var box := Rect2(7, y + 2, 7, 7)
		draw_rect(box, INK)
		draw_rect(box.grow(-1), Color("fffaec"))
		if on:
			draw_rect(Rect2(box.position + Vector2(2, 2), Vector2(3, 3)), UiInk.OAK_SHADE)
	var swatch := Vector2(28, y + 5)
	if on:
		MapMarkers.draw_swatch(self, swatch, kind)
	else:
		draw_circle(swatch + Vector2(0.5, 0.5), 2.0, Color(DIM, 0.6))
	draw_string(font, Vector2(38, y + _base()), label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, TEXT if on else DIM)
	if counts.has(kind):
		var text := str(counts[kind])
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		draw_string(font, Vector2(size.x - 8 - width, y + _base()), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, TEXT if on else DIM)
