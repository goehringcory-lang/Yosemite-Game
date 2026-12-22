class_name DaySummary
extends CanvasLayer
## The page that comes up when you go to sleep, like Stardew Valley's end of
## the day: the date, then what the day brought (from DayLog), counted out
## one by one with a soft tick: things found and given, new gear, first
## ascents, finished quests, perks, recipes, dishes. Press the interact
## button (or cancel) to sleep.
##
##   var page := DaySummary.open(world, log)
##   await page.closed

signal closed

const PANEL_SIZE := Vector2(320, 0)
const HEADING := MenuInput.HEADING
const DIM := MenuInput.DIM
## Seconds between each thing counted out.
const STEP := 0.09
const ICON := Vector2(16, 16)
## The headings of one-line entries sit in a column this wide, like a ledger.
const HEADING_WIDTH := 92.0
## A long day lists this many names on a line, then "and 3 more"; and this
## many chips (items, gear), so the page stays a page.
const MAX_NAMES := 6
const MAX_CHIPS := 12

var _panel: PanelContainer
var _column: VBoxContainer
var _footer: Label
## Controls still to reveal, in order.
var _queue: Array[Control] = []
var _reveal_time := 0.0
var _opened_frame := 0
var _done := false
var _opened := false
var _closing := false


## Builds the page for [param log] over everything, and returns it.
static func open(from: Node, log: DayLog) -> DaySummary:
	var page := DaySummary.new()
	page._build(log)
	from.get_tree().root.add_child(page)
	return page


func _ready() -> void:
	layer = 60
	UiScale.layer(self)
	add_to_group("day_summary") # the HUD steps back while it's up
	_opened_frame = Engine.get_process_frames()
	Sound.play("ui_open")


## Always open while it exists (HUD checks this to hide itself).
func is_open() -> bool:
	return not _closing


func _build(log: DayLog) -> void:
	var root := Control.new()
	UiScale.fit(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# the world dims behind the page
	MenuInput.add_shade(root, 0.6)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	_panel = PanelContainer.new()
	UiInk.on_paper(_panel)
	_panel.custom_minimum_size = Vector2(_page_width(), 0)
	center.add_child(_panel)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 2)
	_panel.add_child(_column)
	var title := _label("%s, Year %d" % [GameClock.get_date_string(), GameClock.year], HEADING)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", MenuInput.TITLE_SIZE)
	MenuInput.title_tab(title, true)
	_column.add_child(title)
	var sub := _label("The day's page", DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(sub)
	var ornament := Control.new()
	ornament.custom_minimum_size = Vector2(_page_width() - 16, 7)
	ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ornament.draw.connect(func() -> void:
		var mid := floorf(ornament.size.x / 2.0)
		var rule_col := UiInk.RULE
		ornament.draw_rect(Rect2(12, 3, mid - 20, 1), rule_col)
		ornament.draw_rect(Rect2(mid + 8, 3, ornament.size.x - mid - 20, 1), rule_col)
		ornament.draw_colored_polygon(PackedVector2Array([Vector2(mid, 0), Vector2(mid + 3, 3), Vector2(mid, 6), Vector2(mid - 3, 3)]), HEADING))
	_column.add_child(ornament)
	if log == null or log.is_empty():
		var quiet := _label("A quiet day in the Valley.")
		quiet.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_column.add_child(quiet)
		_hide(quiet)
	else:
		_chips("Found and given", log.items, func(id: String) -> Array:
			var item := ItemDB.get_item(id)
			return [item.icon, item.display_name] if item else [null, id])
		_chips("New gear", log.gear, func(id: String) -> Array:
			var piece := Gear.get_gear(id)
			return [piece.icon, piece.display_name] if piece else [null, id])
		_list("First ascents", log.ticks)
		_list("Quests finished", log.quests)
		_list("Rescues", log.rescues)
		_list("Perks learned", log.perks)
		_list("Recipes learned", log.recipes)
		_list("Friendships", log.friends)
		_list("New in the field log", log.animals)
		if log.photos > 0:
			var prints := PackedStringArray(["%d %s" % [log.photos, "photograph" if log.photos == 1 else "photographs"]])
			if not log.shots.is_empty():
				prints.append("for Ansel's list: %s" % ", ".join(log.shots))
			_list("In the album", prints)
		if log.dishes > 0:
			_list("At the fire", PackedStringArray(["%d %s cooked" % [log.dishes, "dish" if log.dishes == 1 else "dishes"]]))
	_footer = ButtonHints.new()
	_footer.add_theme_color_override("font_color", DIM)
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# in from the frame's corner a little, not pressed into it
	var inset := StyleBoxEmpty.new()
	inset.content_margin_right = 3.0
	inset.content_margin_top = 2.0
	_footer.add_theme_stylebox_override("normal", inset)
	_footer.modulate.a = 0.0
	_column.add_child(_footer)
	_panel.modulate.a = 0.0


## Opens the page the way the other menus open: the shade fades in and the
## page grows into place. Done on the first frame, when the panel has a size.
func _open_page() -> void:
	_opened = true
	_panel.pivot_offset = _panel.size / 2.0
	MenuInput.pop_in(_panel, false)


func _label(text: String, color := UiInk.TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	return label


func _section(heading: String) -> void:
	var label := _label(heading, HEADING)
	_column.add_child(label)
	_hide(label)


## One line: the heading in its column, then the names, wrapping if need be.
## The page is wider at the bigger Text sizes (as wide as the screen has
## room for), so its lines hold about as many words.
static func _page_width() -> float:
	return UiText.px_up_to(PANEL_SIZE.x, UiScale.SCREEN.x - 16.0)


func _list(heading: String, names: PackedStringArray) -> void:
	if names.is_empty():
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var head := _label(heading, HEADING)
	head.custom_minimum_size.x = UiText.px(HEADING_WIDTH)
	row.add_child(head)
	var shown := names
	var most := UiText.rows(MAX_NAMES, 3) - (1 if UiText.big() else 0)
	if names.size() > most:
		shown = names.slice(0, most)
		shown.append("and %d more" % (names.size() - most))
	var text := _label("  ·  ".join(shown))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	_column.add_child(row)
	_hide(row)


## A row of icons with counts, wrapping as needed. [param describe] turns an
## id into [icon, name].
func _chips(heading: String, counts: Dictionary, describe: Callable) -> void:
	if counts.is_empty():
		return
	_section(heading)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 2)
	flow.custom_minimum_size.x = _page_width() - 16
	_column.add_child(flow)
	var badge_style := MenuInput.card_style(4.0, 5.0, 2.0, 2.0)
	var more := 0
	for id: String in counts:
		if flow.get_child_count() >= UiText.rows(MAX_CHIPS, 6):
			more += 1
			continue
		var info: Array = describe.call(id)
		var badge := PanelContainer.new()
		badge.add_theme_stylebox_override("panel", badge_style)
		badge.tooltip_text = info[1]
		var chip := HBoxContainer.new()
		chip.add_theme_constant_override("separation", 3)
		if info[0]:
			var picture := TextureRect.new()
			picture.texture = ItemArt.row(info[0])
			picture.custom_minimum_size = ICON
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			chip.add_child(picture)
		chip.add_child(_label(info[1] if counts[id] == 1 else "%s x%d" % [info[1], counts[id]]))
		badge.add_child(chip)
		flow.add_child(badge)
		_hide(badge)
	if more > 0:
		var rest := PanelContainer.new()
		rest.add_theme_stylebox_override("panel", badge_style)
		rest.add_child(_label("and %d more" % more, DIM))
		flow.add_child(rest)
		_hide(rest)


func _hide(control: Control) -> void:
	control.modulate.a = 0.0
	_queue.append(control)


func _process(delta: float) -> void:
	if _closing:
		return
	if not _opened:
		_open_page()
	_shrink_to_fit()
	if _queue.is_empty():
		if not _done:
			_done = true
			_footer.text = "[%s] Good morning" % MenuInput.button(get_tree(), "E", "A")
			create_tween().tween_property(_footer, "modulate:a", 1.0, 0.3)
		return
	_reveal_time -= delta
	if _reveal_time <= 0.0:
		_reveal_time = STEP
		var next: Control = _queue.pop_front()
		create_tween().tween_property(next, "modulate:a", 1.0, 0.15)
		Sound.play("ui_move", -4.0, 0.1)


## A page taller than the screen (a very full day) shrinks to fit it, so
## nothing runs off the top and bottom. Everything is built before the first
## frame, so its height is known by then.
func _shrink_to_fit() -> void:
	# the panel's own scale belongs to its pop-in, so the page shrinks as a whole
	var holder := _panel.get_parent() as Control
	var room := UiScale.SCREEN.y - 8.0
	var tall := _panel.get_combined_minimum_size().y
	holder.pivot_offset = Vector2(UiScale.SCREEN.x / 2.0, 0.0)
	var ratio := minf(1.0, room / tall)
	holder.scale = Vector2(ratio, ratio)


## Shows everything at once (the first press), then closes (the second).
func press() -> void:
	if not _queue.is_empty():
		for control in _queue:
			control.modulate.a = 1.0
		_queue.clear()
		return
	if _closing:
		return
	_closing = true
	Sound.play("ui_select")
	closed.emit()
	# the page leaves the way it came, then is gone
	MenuInput.pop_out(_panel)
	get_tree().create_timer(0.14).timeout.connect(queue_free)


func _input(event: InputEvent) -> void:
	if Engine.get_process_frames() == _opened_frame:
		return
	if MenuInput.confirm(event) or MenuInput.back(event):
		get_viewport().set_input_as_handled()
		press()
