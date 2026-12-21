class_name MapPlaces
extends Control
## The park map's list of places to head for, as open-world games keep one
## beside their map: every place you know (the five hubs, areas you've
## walked, trailheads you've found, your stamps, the story's next steps,
## your waypoint), nearest first, sorted into a few kinds. Choosing one sets
## it as your destination (MapFog.track), and the map draws the way there
## (MapRoute); the top row clears the destination you have.
##
## ParkMap owns it: open() with the map's markers, handle() for each input
## event while it's open, and the "hovered" signal to move the map's cursor
## onto the place under the list's cursor.

signal hovered(entry: Dictionary)
signal chosen(entry: Dictionary)
signal closed

const FILTERS := ["All", "Story", "Areas", "Trailheads", "Stamps"]
const FILTER_KINDS := {
	"Story": ["quest", "home", "waypoint"],
	"Areas": ["hub", "area"],
	"Trailheads": ["trailhead"],
	"Stamps": ["stamp", "waypoint"],
}
const ROW_H := 11.0
const TOP := 34.0
const FOOT := 44.0
const FONT_SIZE := 8
const INK := Color("2a1b14")
const GOLD := Color("f1cf6a")
const GOLD_SHADE := Color("d8a63b")
const TEXT := UiInk.TEXT
const DIM := UiInk.DIM
const BROWN := Color("47301f")
const CLEAR_RED := Color("e08a6f")
const KIND_COLORS := {
	"hub": Color("f5eee0"), "area": Color("e4ddcc"), "trailhead": Color("ad7a22"),
	"stamp": Color("6fb3d2"), "quest": Color("f1cf6a"), "home": Color("d9783a"),
	"waypoint": Color("e05a4a"), "clear": Color("e08a6f"),
}

## The rows shown: {kind, id, label, lonlat, region, meters} (kind "clear"
## for the top row that clears the destination).
var rows: Array[Dictionary] = []
var cursor := 0
var filter := 0
var _all: Array[Dictionary] = []
var _here := Vector2.INF
var _region_id := ""
var _scroll := 0
var _box: StyleBox
## a function (keyboard name -> prompt text), from ParkMap
var button: Callable = func(key: String) -> String: return key


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Opens on [param markers] (ParkMap's), measured from [param here] in
## [param region_id], drawn in [param box] (the map's note panel style).
func open(markers: Array[Dictionary], here: Vector2, region_id: String, box: StyleBox) -> void:
	_box = box
	_here = here
	_region_id = region_id
	_all.clear()
	for marker: Dictionary in markers:
		var entry := marker.duplicate()
		entry.meters = Wayfinding.meters_between(here, entry.lonlat).length() if here != Vector2.INF else 0.0
		_all.append(entry)
	var tracked := MapFog.tracked
	if str(tracked.get("kind", "")) == "waypoint":
		_all.append({"kind": "waypoint", "id": "waypoint", "label": "Your waypoint", "lonlat": MapFog._v2(tracked.lonlat), "region": "",
				"meters": Wayfinding.meters_between(here, MapFog._v2(tracked.lonlat)).length() if here != Vector2.INF else 0.0})
	filter = 0
	_rebuild()
	# start on what you're following, else the nearest place
	cursor = 0
	for i in rows.size():
		if rows[i].kind != "clear" and MapFog.is_tracked(_target(rows[i])):
			cursor = i
			break
	if cursor == 0 and rows.size() > 1 and rows[0].kind == "clear":
		cursor = 1
	_keep_in_view()
	visible = true
	queue_redraw()
	if not rows.is_empty():
		hovered.emit(rows[cursor])


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


## Reacts to one input event: Up/Down choose, Left/Right change the kind
## shown, E sets the destination (or clears it), Esc or Q closes.
func handle(event: InputEvent) -> void:
	if MenuInput.pressed(event, "move_up"):
		_move(-1)
	elif MenuInput.pressed(event, "move_down"):
		_move(1)
	elif MenuInput.pressed(event, "move_left"):
		_filter(-1)
	elif MenuInput.pressed(event, "move_right"):
		_filter(1)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_move(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var row := _row_at(get_local_mouse_position())
		if row >= 0 and row == cursor:
			_choose()
		elif row >= 0:
			cursor = row
			Sound.play("ui_move", -6.0)
			queue_redraw()
			hovered.emit(rows[cursor])
	elif MenuInput.back(event) or event.is_action_pressed("quests") or _places_button(event):
		Sound.play("ui_back", -4.0)
		close()
	elif MenuInput.confirm(event):
		_choose()


## The pad's right stick click, which opens and closes the list.
static func _places_button(event: InputEvent) -> bool:
	return event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_RIGHT_STICK


## True for the input that opens the list from the map.
static func opens(event: InputEvent) -> bool:
	return event.is_action_pressed("quests") or _places_button(event)


func _move(step: int) -> void:
	if rows.is_empty():
		return
	cursor = wrapi(cursor + step, 0, rows.size())
	_keep_in_view()
	Sound.play("ui_move", -6.0)
	queue_redraw()
	hovered.emit(rows[cursor])


func _filter(step: int) -> void:
	filter = wrapi(filter + step, 0, FILTERS.size())
	_rebuild()
	cursor = 1 if rows.size() > 1 and rows[0].kind == "clear" else 0
	_scroll = 0
	_keep_in_view()
	Sound.play("ui_move", -6.0)
	queue_redraw()
	if not rows.is_empty():
		hovered.emit(rows[cursor])


func _choose() -> void:
	if rows.is_empty():
		return
	var row: Dictionary = rows[cursor]
	if row.kind == "clear":
		MapFog.untrack()
		Sound.play("ui_back", -4.0)
		chosen.emit(row)
		close()
		return
	var target := _target(row)
	if not MapFog.is_tracked(target):
		MapFog.track(target)
	Sound.play("ui_select", -4.0)
	chosen.emit(row)
	close()


## What MapFog tracks for a row.
static func _target(row: Dictionary) -> Dictionary:
	return {"kind": str(row.kind), "id": str(row.id), "label": str(row.label), "lonlat": row.lonlat, "region": str(row.get("region", ""))}


func _rebuild() -> void:
	rows.clear()
	if not MapFog.tracked.is_empty():
		rows.append({"kind": "clear", "id": "clear", "label": "Clear destination", "lonlat": MapFog._v2(MapFog.tracked.lonlat), "region": "", "meters": -1.0})
	var name: String = FILTERS[filter]
	var kinds: Array = FILTER_KINDS.get(name, [])
	var list: Array[Dictionary] = []
	for entry: Dictionary in _all:
		if kinds.is_empty() or entry.kind in kinds:
			list.append(entry)
	# the story first, then nearest first
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := 0 if a.kind in ["quest", "waypoint"] else 1
		var sb := 0 if b.kind in ["quest", "waypoint"] else 1
		if sa != sb:
			return sa < sb
		return float(a.meters) < float(b.meters))
	rows.append_array(list)


## The room at the card's foot for the route line and two lines of keys.
static func _foot() -> float:
	return FOOT if not UiText.big() else 12.0 + UiText.px(8.0) + UiText.px(13.0) * 2.0


## A row is as tall as its letters.
static func _row_h() -> float:
	return UiText.px(ROW_H)


func _visible_rows() -> int:
	return maxi(1, int((size.y - TOP - _foot()) / _row_h()))


func _keep_in_view() -> void:
	var count := _visible_rows()
	if cursor < _scroll:
		_scroll = cursor
	elif cursor >= _scroll + count:
		_scroll = cursor - count + 1
	_scroll = clampi(_scroll, 0, maxi(0, rows.size() - count))


func _row_at(p: Vector2) -> int:
	if p.x < 0 or p.x > size.x or p.y < TOP:
		return -1
	var i := _scroll + int((p.y - TOP) / _row_h())
	return i if i < mini(rows.size(), _scroll + _visible_rows()) else -1


## "Route: 3.2 km · 1 h 20 min" to the row under the cursor, or a line
## saying why there's none.
func route_line() -> String:
	if rows.is_empty() or cursor >= rows.size():
		return ""
	var row: Dictionary = rows[cursor]
	if row.kind == "clear":
		return "Stop following %s." % str(MapFog.tracked.get("label", "it"))
	var trip := MapRoute.plan(_region_id, _here, row.lonlat, str(row.get("region", "")))
	if trip.is_empty():
		return "No way there from here yet."
	return "Route: %s" % MapRoute.summary(trip)


func _draw() -> void:
	if _box:
		draw_style_box(_box, Rect2(Vector2.ZERO, size))
	var font := get_theme_default_font()
	draw_string(Settings.plain_font(), Vector2(7, 19), "Places", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiInk.HEADING)
	# the kind shown, with arrows either side
	var chip: String = "< %s >" % FILTERS[filter]
	var chip_w := font.get_string_size(chip, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	draw_string(font, Vector2(size.x - chip_w - 7, 17), chip, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, TEXT)
	draw_line(Vector2(6, TOP - 4), Vector2(size.x - 6, TOP - 4), Color(GOLD_SHADE, 0.6), 1.0)
	var count := _visible_rows()
	if rows.is_empty():
		draw_string(font, Vector2(9, TOP + 8), "Nothing here yet.", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, DIM)
	for n in count:
		var i := _scroll + n
		if i >= rows.size():
			break
		var row: Dictionary = rows[i]
		var y := TOP + n * _row_h()
		var selected := i == cursor
		if selected:
			draw_rect(Rect2(4, y, size.x - 8, _row_h()), GOLD)
			draw_rect(Rect2(4, y + _row_h() - 1, size.x - 8, 1), GOLD_SHADE)
		var ink := BROWN if selected else TEXT
		var dot: Color = KIND_COLORS.get(row.kind, TEXT)
		draw_rect(Rect2(7, y + 3, 5, 5), INK)
		draw_rect(Rect2(8, y + 4, 3, 3), dot)
		var far := "" if float(row.meters) < 0.0 else Tracker.distance_text(float(row.meters))
		var far_w := font.get_string_size(far, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		var label := str(row.label)
		# what you follow now wears a small gold arrow at the row's end
		if row.kind != "clear" and MapFog.is_tracked(_target(row)):
			var tip := Vector2(size.x - far_w - 10, y + 5.5)
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-3, -3), tip + Vector2(0, 0), tip + Vector2(-3, 3)]), BROWN if selected else UiInk.OAK_SHADE)
		var room := size.x - 16 - far_w - 14
		draw_string(font, Vector2(15, y + UiText.px(8.0)), _fit(font, label, room), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE,
				CLEAR_RED.darkened(0.4) if row.kind == "clear" and selected else (CLEAR_RED if row.kind == "clear" else ink))
		if far != "":
			draw_string(font, Vector2(size.x - far_w - 7, y + UiText.px(8.0)), far, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, BROWN if selected else DIM)
	# a scroll bar when the list runs on
	if rows.size() > count:
		var track := Rect2(size.x - 3, TOP, 1, count * _row_h())
		draw_rect(track, Color(DIM, 0.3))
		var h := maxf(4.0, track.size.y * count / rows.size())
		var top := track.position.y + (track.size.y - h) * _scroll / maxf(1.0, rows.size() - count)
		draw_rect(Rect2(track.position.x, top, 1, h), GOLD)
	# the route to the row under the cursor, and the keys
	var foot := size.y - _foot() + 4
	draw_line(Vector2(6, foot - 3), Vector2(size.x - 6, foot - 3), Color(GOLD_SHADE, 0.6), 1.0)
	draw_string(font, Vector2(7, foot + UiText.px(8.0) - 2.0), _fit(font, route_line(), size.x - 14), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, UiInk.HEADING)
	# the keys, as keycaps (or the pad's buttons), like every menu's footer
	ButtonHints.draw_hint(self, font, FONT_SIZE, "[%s] Choose   [%s] Go here" % [button.call("Arrows"), button.call("E")], Vector2(7, foot + UiText.px(8.0) + 3.0), DIM)
	ButtonHints.draw_hint(self, font, FONT_SIZE, "[%s] Kind   [%s] Back" % [button.call("Left/Right"), button.call("Q")], Vector2(7, foot + UiText.px(8.0) + 3.0 + UiText.px(13.0)), DIM)


static func _fit(font: Font, text: String, width: float) -> String:
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x <= width:
		return text
	var out := text
	while out.length() > 1 and font.get_string_size(out + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x > width:
		out = out.substr(0, out.length() - 1)
	return out.strip_edges() + "..."
