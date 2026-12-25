class_name HikePlanner
extends CanvasLayer
## The Welcome Center's map screen: a big pixel map of Yosemite with the
## park's hikes and walks on it (WelcomeDesk), to plan a day by. The left side
## is the map: the hike under the cursor is drawn along its trail from the
## green trailhead to its flag, close up or on the whole park. The right side
## lists each area's hikes, shortest first, with the distance, climb and time,
## how the trail is today, and a word of advice. If the ranger picked some
## out for you they come first, under "For you".
##
## Left / Right change area, Up / Down the hike, Map (M) goes between close
## up and the whole park, E (A) marks the trailhead on your own map, Esc (B)
## steps away. The mouse works too.
##
##   var view := HikePlanner.open(player, WelcomeDesk.suggest("half", "falls"))
##   await view.closed
##   if not view.marked.is_empty(): ...

signal closed

const TERRAIN: Array[Texture2D] = [
	preload("res://assets/map/park/terrain_1x.png"), preload("res://assets/map/park/terrain_2x.png"),
	preload("res://assets/map/park/terrain_3x.png"), preload("res://assets/map/park/terrain_4x.png"),
]
## Menu pixels to one pixel of the 1x map, closest last. Up to 2 the map's
## art lands one to one on the screen; past that its pixels show.
const ZOOMS := [0.5, 1.0, 1.5, 2.0, 4.0, 8.0]
const MAP := Rect2(10, 24, 226, 218)
const SIDE := Rect2(242, 24, 228, 218)
const FONT_SIZE := 8
const ROWS := 7
## Room kept clear between a hike's line and the map's edge.
const MARGIN := 34.0
## Seconds a hike's line takes to draw itself.
const DRAW_TIME := 0.7

const BEZEL := Color("23262b")
const BEZEL_LIT := Color("4a4f57")
const BEZEL_DARK := Color("121417")
const SCREEN := Color("16241f")
const PANEL := Color("1e312a")
const LINE := Color("35574a")
const TEXT := Color("e9f2dc")
const SOFT := Color("a9c3ae")
const PICK := Color("f1cf6a")
const PICK_INK := Color("23221a")
const TRAIL := Color("ffe14d")
const TRAIL_EDGE := Color("3a1c10")
const START := Color("62d45c")
const FLAG := Color("f0533c")
const HERE := Color("5cc4f2")
const LEVELS := [Color("8fe07a"), Color("f5c04f"), Color("f58a72")]
const FOR_YOU := "for_you"

## Hikes the ranger picked out, shown first.
var picks: Array = []
## The hike you marked last, or {}.
var marked: Dictionary = {}
var tab := 0
var row := 0
var whole_park := false

var _tabs: Array = [] # [[id, name], ...]
var _player: Player
var _root: Control
var _map: Control
var _side: Control
var _about: Label
var _tip: Label
var _status: Label
var _facts: Label
var _name: Label
var _footer: ButtonHints
var _route := PackedVector2Array()
var _drawn := 0.0
var _zoom := 0.5
var _centre := Vector2.ZERO
var _first := 0
var _opened_frame := 0
var _closing := false
var _tab_rects: Array[Rect2] = []


static func open(player: Player, chosen: Array = []) -> HikePlanner:
	var view := HikePlanner.new()
	view.picks = chosen
	view._player = player
	player.can_act = false
	player.get_tree().root.add_child(view)
	return view


func _ready() -> void:
	layer = 60
	UiScale.layer(self)
	add_to_group("hike_planner") # the HUD steps back while it's up
	_opened_frame = Engine.get_process_frames()
	if not picks.is_empty():
		_tabs.append([FOR_YOU, "For you"])
	_tabs.append_array(WelcomeDesk.areas())
	_build()
	_select(0)
	Sound.play("ui_open")


func is_open() -> bool:
	return not _closing


## The hikes listed under the tab you're on.
func listed() -> Array:
	return picks if _tabs[tab][0] == FOR_YOU else WelcomeDesk.hikes_in(_tabs[tab][0])


func hike() -> Dictionary:
	return listed()[row]


func _build() -> void:
	_root = Control.new()
	UiScale.fit(_root)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	MenuInput.add_shade(_root, 0.75)
	var frame := Control.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.draw.connect(_draw_frame.bind(frame))
	_root.add_child(frame)
	_map = Control.new()
	_map.position = MAP.position
	_map.size = MAP.size
	_map.clip_contents = true
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_map.draw.connect(_draw_map)
	_root.add_child(_map)
	_side = Control.new()
	_side.position = SIDE.position
	_side.size = SIDE.size
	_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side.draw.connect(_draw_side)
	_root.add_child(_side)
	var at := Vector2(6, _detail_top())
	_name = _label(PICK, at)
	_facts = _label(TEXT, at)
	_status = _label(TEXT, at)
	_about = _label(TEXT, at)
	_tip = _label(SOFT, at)
	_footer = ButtonHints.new()
	_footer.position = Vector2(10, 250)
	_footer.size = Vector2(460, 12)
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer.add_theme_color_override("font_color", TEXT)
	_root.add_child(_footer)


func _label(color: Color, at: Vector2) -> Label:
	var label := Label.new()
	label.position = at
	label.size = Vector2(SIDE.size.x - 12, 0)
	label.custom_minimum_size.x = SIDE.size.x - 12
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_constant_override("line_spacing", 0)
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	_side.add_child(label)
	return label


func _detail_top() -> float:
	return 18.0 + ROWS * 11.0 + 6.0


# ---------------------------------------------------------------- choosing

func _select(index: int) -> void:
	var list := listed()
	row = clampi(index, 0, list.size() - 1)
	_first = clampi(_first, maxi(0, row - ROWS + 1), row)
	var h := hike()
	_route = PackedVector2Array()
	for point in WelcomeDesk.route(h):
		_route.append(ParkAtlas.geo_to_map(point, Vector2(TERRAIN[0].get_size())))
	_drawn = 0.0
	_frame_route()
	_name.text = h.name
	var facts := "%s · %s" % [h.distance, "%s of climbing" % h.climb if str(h.climb).ends_with(" feet") else h.climb]
	if h.has("time"):
		facts += "\n%s" % h.time
	if h.has("difficulty"):
		facts += (" · " if h.has("time") else "\n") + str(h.difficulty)
	_facts.text = facts
	var how := WelcomeDesk.status(h)
	_status.text = how.text + ("\n" + str(h.permit) if h.has("permit") else "")
	_status.add_theme_color_override("font_color", LEVELS[how.level])
	_about.text = h.about
	_tip.text = "Ranger's tip: " + str(h.tip)
	_refresh_footer()
	_stack()
	_side.queue_redraw()
	_map.queue_redraw()


## Lays the words under the list, one block under the other. If they run
## past the screen's foot the tip steps aside (the ranger says it anyway).
func _stack() -> void:
	var y := _detail_top()
	_tip.visible = true
	for label: Label in [_name, _facts, _status, _about, _tip]:
		label.position.y = y
		label.size.y = 0
		var tall := label.get_combined_minimum_size().y
		if label == _tip and y + tall > SIDE.size.y:
			label.visible = false
		y += tall + 2.0


## The closest look that keeps the whole hike in view, or the whole park.
func _frame_route() -> void:
	var box := Rect2(_route[0], Vector2.ZERO)
	for point in _route:
		box = box.expand(point)
	_zoom = ZOOMS[0]
	if whole_park:
		_centre = Vector2(TERRAIN[0].get_size()) / 2.0
		return
	for z: float in ZOOMS:
		if box.size.x * z <= MAP.size.x - MARGIN * 2.0 and box.size.y * z <= MAP.size.y - MARGIN * 2.0:
			_zoom = z
	_centre = box.get_center()


func _switch_tab(way: int) -> void:
	_go_tab(posmod(tab + way, _tabs.size()))


func _go_tab(index: int) -> void:
	tab = index
	_first = 0
	Sound.play("ui_move", -4.0, 0.1)
	_select(0)


func _move(way: int) -> void:
	Sound.play("ui_move", -6.0, 0.1)
	_select(posmod(row + way, listed().size()))


func toggle_whole_park() -> void:
	whole_park = not whole_park
	Sound.play("ui_move", -4.0)
	_frame_route()
	_refresh_footer()
	_map.queue_redraw()


## Sets the trailhead as your destination on your own map.
func mark() -> void:
	WelcomeDesk.mark(hike())
	marked = hike()
	Sound.play("ui_select", -4.0)
	_refresh_footer()
	_side.queue_redraw()


func _refresh_footer() -> void:
	var tree := get_tree()
	_footer.text = "[%s] Area   [%s] %s   [%s] %s   [%s] Done" % [
		MenuInput.button(tree, "Left/Right", "LB/RB"),
		MenuInput.button(tree, "M", "Back"), "Close up" if whole_park else "Whole park",
		MenuInput.button(tree, "E", "A"), "On your map" if WelcomeDesk.is_marked(hike()) else "Mark the trailhead",
		MenuInput.button(tree, "Esc", "B")]


func close() -> void:
	if _closing:
		return
	_closing = true
	Sound.play("ui_close")
	if is_instance_valid(_player):
		_player.can_act = true
	closed.emit()
	queue_free()


func _process(delta: float) -> void:
	if _drawn < 1.0:
		_drawn = minf(_drawn + delta / DRAW_TIME, 1.0)
		_map.queue_redraw()


func _input(event: InputEvent) -> void:
	if _closing or Engine.get_process_frames() == _opened_frame:
		return
	if event is InputEventMouseButton and event.pressed:
		_click(event)
		get_viewport().set_input_as_handled()
		return
	var across := MenuInput.horizontal(event)
	if across == 0:
		if MenuInput.pressed(event, &"tab_previous"):
			across = -1
		elif MenuInput.pressed(event, &"tab_next"):
			across = 1
	var down := MenuInput.vertical(event)
	if across != 0:
		_switch_tab(across)
	elif down != 0:
		_move(down)
	elif MenuInput.back(event):
		close()
	elif event.is_action_pressed("map"):
		toggle_whole_park()
	elif MenuInput.confirm(event):
		mark()
	else:
		return
	get_viewport().set_input_as_handled()


func _click(event: InputEventMouseButton) -> void:
	var at := _root.get_global_transform_with_canvas().affine_inverse() * event.position
	if event.button_index == MOUSE_BUTTON_WHEEL_UP:
		_move(-1)
	elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_move(1)
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		close()
	elif event.button_index == MOUSE_BUTTON_LEFT:
		var on := at - SIDE.position
		for i in _tab_rects.size():
			if _tab_rects[i].has_point(on):
				_go_tab(i)
				return
		for i in mini(ROWS, listed().size() - _first):
			if Rect2(0, 18 + i * 11, SIDE.size.x, 11).has_point(on):
				if _first + i == row:
					mark()
				else:
					_select(_first + i)
				return
		if MAP.has_point(at):
			toggle_whole_park()


# ---------------------------------------------------------------- drawing

func _font() -> Font:
	return _root.get_theme_default_font()


## The screen's case: a dark bezel, a lit edge along the top and a green
## power light, with the title across the top.
func _draw_frame(on: Control) -> void:
	var case := Rect2(4, 4, 472, 262)
	on.draw_rect(case, BEZEL_DARK)
	on.draw_rect(case.grow(-1), BEZEL)
	on.draw_rect(Rect2(5, 5, 470, 1), BEZEL_LIT)
	on.draw_rect(Rect2(8, 8, 464, 254), SCREEN)
	on.draw_string(_font(), Vector2(12, 18), "YOSEMITE NATIONAL PARK", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, PICK)
	on.draw_string(_font(), Vector2(242, 18), "Plan a hike", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, TEXT)
	var date := "%s %d" % [GameClock.SEASON_NAMES[GameClock.season], GameClock.day]
	on.draw_string(_font(), Vector2(370, 18), date, HORIZONTAL_ALIGNMENT_RIGHT, 98, FONT_SIZE, SOFT)
	on.draw_rect(MAP.grow(1), LINE, false, 1.0)
	on.draw_rect(SIDE, PANEL)
	on.draw_rect(SIDE.grow(1), LINE, false, 1.0)


func _to_view(map_px: Vector2) -> Vector2:
	return ((map_px - _centre) * _zoom + MAP.size / 2.0).round()


func _draw_map() -> void:
	# the art painted nearest this size
	var art := clampi(roundi(_zoom * 2.0), 1, TERRAIN.size()) - 1
	var texture := TERRAIN[art]
	_map.draw_rect(Rect2(Vector2.ZERO, MAP.size), Color("b9ab98"))
	_map.draw_texture_rect(texture, Rect2(_to_view(Vector2.ZERO), Vector2(TERRAIN[0].get_size()) * _zoom), false)
	# every other hike on this page, as a dot at its trailhead
	for h: Dictionary in listed():
		if h.id != hike().id:
			_dot(_view_of(h.start), Color("f6ecd2"), 1)
	var points := PackedVector2Array()
	for point in _route:
		points.append(_to_view(point))
	_draw_trail(points)
	var here := _to_view(ParkAtlas.geo_to_map(MapFog.region_lonlat("yosemite_village"), Vector2(TERRAIN[0].get_size())))
	_dot(here, HERE, 2)
	_dot(points[0], START, 2)
	if _drawn >= 1.0:
		_flag(points[-1])
	var used: Array[Rect2] = [Rect2(points[0] - Vector2(4, 4), Vector2(8, 8)), Rect2(points[-1] - Vector2(4, 12), Vector2(12, 14))]
	if _drawn >= 1.0:
		_tag(points[-1], _sentence(hike().goal.label), used)
	_tag(points[0], _sentence(hike().start.label), used)
	if here.distance_to(points[0]) > 12.0 and Rect2(Vector2.ZERO, MAP.size).has_point(here):
		_tag(here, "You are here", used)


func _view_of(stop: Dictionary) -> Vector2:
	return _to_view(ParkAtlas.geo_to_map(Vector2(stop.lonlat[0], stop.lonlat[1]), Vector2(TERRAIN[0].get_size())))


## "the top of Nevada Fall" as a label: "Top of Nevada Fall".
static func _sentence(label: String) -> String:
	var said := label.trim_prefix("the ")
	return said.left(1).to_upper() + said.substr(1)


## The trail as square pixels, two at a time with a gap, up to as far as it
## has drawn itself.
func _draw_trail(points: PackedVector2Array) -> void:
	var pixels: Array[Vector2] = []
	for i in points.size() - 1:
		var span := points[i + 1] - points[i]
		var steps := maxi(1, int(maxf(absf(span.x), absf(span.y))))
		for s in steps:
			var at := (points[i] + span * s / steps).round()
			if pixels.is_empty() or at != pixels[-1]:
				pixels.append(at)
	var shown := int(pixels.size() * _drawn)
	for i in shown:
		_map.draw_rect(Rect2(pixels[i] - Vector2.ONE, Vector2(3, 3)), TRAIL_EDGE)
	for i in shown:
		if i % 5 != 4:
			_map.draw_rect(Rect2(pixels[i] - Vector2(0.5, 0.5), Vector2(1.5, 1.5)), TRAIL)


func _dot(at: Vector2, color: Color, radius: int) -> void:
	var r := Vector2(radius, radius)
	_map.draw_rect(Rect2(at - r - Vector2.ONE, r * 2.0 + Vector2(3, 3)), TRAIL_EDGE)
	_map.draw_rect(Rect2(at - r, r * 2.0 + Vector2.ONE), color)
	_map.draw_rect(Rect2(at - r, Vector2.ONE), color.lightened(0.5))


func _flag(at: Vector2) -> void:
	_map.draw_rect(Rect2(at + Vector2(-1, -11), Vector2(9, 7)), TRAIL_EDGE)
	_map.draw_rect(Rect2(at + Vector2(-1, -11), Vector2(3, 12)), TRAIL_EDGE)
	_map.draw_rect(Rect2(at + Vector2(0, -10), Vector2(1, 10)), Color("f6ecd2"))
	_map.draw_rect(Rect2(at + Vector2(1, -10), Vector2(6, 5)), FLAG)
	_map.draw_rect(Rect2(at + Vector2(1, -10), Vector2(6, 1)), FLAG.lightened(0.3))


## A place's name beside its spot, on whichever side has room and isn't
## [param used]; left off if there's none.
func _tag(at: Vector2, text: String, used: Array[Rect2]) -> void:
	var font := _font()
	var wide := ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x) + 6.0
	var view := Rect2(Vector2(2, 2), MAP.size - Vector2(4, 4))
	for corner: Vector2 in [Vector2(9, -6), Vector2(-wide - 6, -6), Vector2(-wide / 2, 6), Vector2(-wide / 2, -25), Vector2(-wide / 2, 18), Vector2(-wide / 2, -37)]:
		var card := Rect2((at + corner).round(), Vector2(wide, 11))
		card.position.x = clampf(card.position.x, view.position.x, maxf(view.position.x, view.end.x - wide)) if absf(corner.x) == wide / 2 else card.position.x
		if not view.encloses(card) or used.any(func(u: Rect2) -> bool: return u.intersects(card)):
			continue
		used.append(card)
		_map.draw_rect(card, Color(SCREEN, 0.88))
		_map.draw_string(font, card.position + Vector2(3, 8), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, TEXT)
		return


func _draw_side() -> void:
	var font := _font()
	_tab_rects.clear()
	var wide := 0.0
	for entry: Array in _tabs:
		wide += font.get_string_size(entry[1], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var pad := floorf((SIDE.size.x - wide) / _tabs.size() / 2.0)
	var x := 0.0
	for i in _tabs.size():
		var w := ceilf(font.get_string_size(_tabs[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x)
		var rect := Rect2(x, 0, w + pad * 2.0, 14)
		_tab_rects.append(rect)
		if i == tab:
			_side.draw_rect(rect, PICK)
		_side.draw_string(font, Vector2(x + pad, 10), _tabs[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, PICK_INK if i == tab else SOFT)
		x += rect.size.x
	_side.draw_rect(Rect2(0, 14, SIDE.size.x, 1), LINE)
	var list := listed()
	for i in mini(ROWS, list.size() - _first):
		var h: Dictionary = list[_first + i]
		var y := 18.0 + i * 11.0
		var chosen := _first + i == row
		if chosen:
			_side.draw_rect(Rect2(2, y, SIDE.size.x - 4, 11), Color(PICK, 0.22))
			_side.draw_rect(Rect2(2, y, 2, 11), PICK)
		_side.draw_rect(Rect2(7, y + 3, 5, 5), BEZEL_DARK)
		_side.draw_rect(Rect2(8, y + 4, 3, 3), LEVELS[WelcomeDesk.status(h).level])
		_side.draw_string(font, Vector2(16, y + 8), h.name, HORIZONTAL_ALIGNMENT_LEFT, 158, FONT_SIZE, PICK if WelcomeDesk.is_marked(h) or chosen else TEXT)
		_side.draw_string(font, Vector2(170, y + 8), "%s mi" % String.num(h.miles, 2).trim_suffix(".0"), HORIZONTAL_ALIGNMENT_RIGHT, 50, FONT_SIZE, SOFT)
	if _first > 0:
		_arrow(Vector2(SIDE.size.x - 4, 19), -1)
	if _first + ROWS < list.size():
		_arrow(Vector2(SIDE.size.x - 4, 18 + ROWS * 11 - 4), 1)
	_side.draw_rect(Rect2(4, _detail_top() - 4, SIDE.size.x - 8, 1), LINE)


func _arrow(at: Vector2, way: int) -> void:
	for i in 3:
		var y := at.y + (i if way < 0 else 2 - i)
		_side.draw_rect(Rect2(at.x - i, y, i * 2 + 1, 1), PICK)
