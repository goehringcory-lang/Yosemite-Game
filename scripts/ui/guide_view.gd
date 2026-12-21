class_name GuideView
extends CanvasLayer
## Reading the Yosemite Guide (ParkGuide): a newsprint page over the world,
## the masthead on top and one page of the issue at a time (the front page,
## the happenings, and out and about). Left / Right turn the pages, E (A)
## turns to the next one and folds the paper up after the last, Esc (B)
## folds it up at once.
##
##   var view := GuideView.open(player, ParkGuide.read())
##   await view.closed

signal closed

const PAGE_SIZE := Vector2(400, 0)
const NEWSPRINT := Color("efe6cf")
const NEWSPRINT_EDGE := Color("cbbd9c")
const INK := Color("2f2721")
const INK_SOFT := Color("5c4e40")
const RULE := Color("8a7a62")
const ACCENT := Color("7a3b22")

var paper: Dictionary = {}
var page := 0

var _player: Player
var _panel: PanelContainer
var _column: VBoxContainer
var _body: VBoxContainer
var _folio: Label
var _footer: Label
var _opened_frame := 0
var _opened := false
var _closing := false


## Opens [param issue] over the world and freezes [param player] until it
## closes.
static func open(player: Player, issue: Dictionary) -> GuideView:
	var view := GuideView.new()
	view.paper = issue
	view._player = player
	if player:
		player.can_act = false
	player.get_tree().root.add_child(view)
	return view


func _ready() -> void:
	layer = 60
	UiScale.layer(self)
	add_to_group("park_guide") # the HUD steps back while it's up
	_opened_frame = Engine.get_process_frames()
	_build()
	show_page(0)
	Sound.play("rustle", -4.0, 0.05)


## Always open while it exists (HUD checks this to hide itself).
func is_open() -> bool:
	return not _closing


func page_count() -> int:
	return paper.get("pages", []).size()


func _build() -> void:
	var root := Control.new()
	UiScale.fit(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	MenuInput.add_shade(root, 0.6)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	_panel = PanelContainer.new()
	UiInk.on_paper(_panel)
	_panel.custom_minimum_size = PAGE_SIZE
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = NEWSPRINT
	sheet.border_color = NEWSPRINT_EDGE
	sheet.set_border_width_all(1)
	sheet.content_margin_left = 10
	sheet.content_margin_right = 10
	sheet.content_margin_top = 6
	sheet.content_margin_bottom = 5
	sheet.shadow_color = Color(0, 0, 0, 0.35)
	sheet.shadow_size = 3
	sheet.shadow_offset = Vector2(2, 2)
	_panel.add_theme_stylebox_override("panel", sheet)
	center.add_child(_panel)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 2)
	_panel.add_child(_column)
	# the masthead
	var masthead := _label(str(paper.get("title", ParkGuide.TITLE)), INK)
	masthead.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	masthead.add_theme_font_size_override("font_size", MenuInput.TITLE_SIZE)
	_column.add_child(masthead)
	var dateline := HBoxContainer.new()
	var edition := _label(str(paper.get("edition", "")), INK_SOFT)
	edition.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dateline.add_child(edition)
	_folio = _label("", INK_SOFT)
	_folio.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dateline.add_child(_folio)
	_column.add_child(_rule(2))
	_column.add_child(dateline)
	_column.add_child(_rule(1))
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 3)
	_column.add_child(_body)
	_column.add_child(_rule(1))
	_footer = ButtonHints.new()
	_footer.add_theme_color_override("font_color", INK_SOFT)
	_footer.add_theme_constant_override("outline_size", 0)
	_footer.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_column.add_child(_footer)
	_panel.modulate.a = 0.0


## Shows page [param index] of the issue.
func show_page(index: int) -> void:
	page = clampi(index, 0, maxi(page_count() - 1, 0))
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	var pages: Array = paper.get("pages", [])
	if pages.is_empty():
		return
	var this: Dictionary = pages[page]
	_folio.text = "%s · page %d of %d" % [this.name, page + 1, pages.size()]
	for block: Dictionary in this.blocks:
		var head := _label(str(block.head).to_upper() if not block.get("lead", false) else str(block.head), ACCENT)
		if block.get("lead", false):
			head.add_theme_font_size_override("font_size", MenuInput.TITLE_SIZE)
		_body.add_child(head)
		for line: String in block.lines:
			var text := _label(line, INK)
			text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			text.custom_minimum_size.x = PAGE_SIZE.x - 20
			_body.add_child(text)
	var tree := get_tree() if is_inside_tree() else null
	if tree:
		var turn := MenuInput.button(tree, "Left/Right", "LB/RB")
		var next := MenuInput.button(tree, "E", "A")
		var done := MenuInput.button(tree, "Esc", "B")
		if page < pages.size() - 1:
			_footer.text = "[%s] Turn the page   [%s] Next page   [%s] Fold it up" % [turn, next, done]
		else:
			_footer.text = "[%s] Turn the page   [%s] Fold it up" % [turn, done]


func _label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	# ink on newsprint: no outline or shadow
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	return label


func _rule(thick: int) -> ColorRect:
	var line := ColorRect.new()
	line.color = RULE
	line.custom_minimum_size = Vector2(PAGE_SIZE.x - 20, thick)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _process(_delta: float) -> void:
	if _closing:
		return
	if not _opened:
		_opened = true
		_panel.pivot_offset = _panel.size / 2.0
		MenuInput.pop_in(_panel, false)
	_shrink_to_fit()


## A full page taller than the screen shrinks to fit it.
func _shrink_to_fit() -> void:
	var holder := _panel.get_parent() as Control
	var room := UiScale.SCREEN.y - 8.0
	var tall := _panel.get_combined_minimum_size().y
	holder.pivot_offset = Vector2(UiScale.SCREEN.x / 2.0, 0.0)
	var ratio := minf(1.0, room / tall)
	holder.scale = Vector2(ratio, ratio)


func turn(direction: int) -> void:
	var to := page + direction
	if to < 0 or to >= page_count():
		return
	Sound.play("ui_move", -4.0, 0.1)
	show_page(to)


func close() -> void:
	if _closing:
		return
	_closing = true
	Sound.play("ui_close")
	if is_instance_valid(_player):
		_player.can_act = true
	closed.emit()
	MenuInput.pop_out(_panel)
	get_tree().create_timer(0.14).timeout.connect(queue_free)


func _input(event: InputEvent) -> void:
	if _closing or Engine.get_process_frames() == _opened_frame:
		return
	var way := MenuInput.horizontal(event)
	if way == 0 and (MenuInput.pressed(event, &"ui_page_up") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_LEFT_SHOULDER)):
		way = -1
	elif way == 0 and (MenuInput.pressed(event, &"ui_page_down") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_RIGHT_SHOULDER)):
		way = 1
	if way != 0:
		get_viewport().set_input_as_handled()
		turn(way)
	elif MenuInput.back(event):
		get_viewport().set_input_as_handled()
		close()
	elif MenuInput.confirm(event):
		get_viewport().set_input_as_handled()
		if page < page_count() - 1:
			turn(1)
		else:
			close()
