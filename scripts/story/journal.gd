class_name Journal
extends CanvasLayer
## The player's book, in six tabs, the long ones in chapters:
##   Journal: Overview (every collection's progress, a hint for the row under
##            the cursor, E/A to open its page), Home, Guardian, People
##   Quests: the main story's next step and every open quest
##   Press Book: the plants you've pressed, a chapter per place, and Notes
##   Wildlife: every animal in the field log (FieldLog) by group, a picture
##             each; fish slots carry their catch records
##   Logbook: Climbs (tick list with send records, summits, history), Places,
##            Views, Honors (achievements, perks)
##   Backpack: everything you carry (climbing gear, food, forage) in slots
## J, Q, P, N, L and B open it on their tab (gamepad Y opens the Journal), Tab
## (LB/RB) turns to the next tab, Left/Right or LT/RT turn chapters, and the
## tab's own key or Esc (B) closes it.
##
## World adds one of these. It pauses the clock while it's open.

enum Tab { JOURNAL, QUESTS, PRESS, WILDLIFE, LOGBOOK, BACKPACK }

## Room kept between a chosen slot and the page's top or bottom edge, past
## the soft fades there (8 px at the top, 18 px at the bottom).
const SLOT_ROOM_ABOVE := 10.0
const SLOT_ROOM_BELOW := 20.0
## A page must run this many pixels past the window before it shows a scroll bar.
const SCROLL_BAR_MIN := 12.0
const TAB_NAMES := ["Journal", "Quests", "Press Book", "Wildlife", "Logbook", "Backpack"]
## The action that opens each tab, and the key it's on.
const TAB_ACTIONS := ["journal", "quests", "press_book", "wildlife", "logbook", "backpack"]
const TAB_KEYS := ["J", "Q", "P", "N", "L", "B"]
## A plant that isn't in the press book yet shows as a shadow of itself.
const UNFOUND := Color(0.165, 0.106, 0.078, 0.4)
const HEADING := UiInk.HEADING
const DIM := UiInk.DIM
## The thin line under each section heading.
const RULE := UiInk.RULE_SOFT
## A ticked line: something done, found or earned.
const DONE := UiInk.GOOD
const PANEL_POS := Vector2(30, 16)
const PANEL_SIZE := Vector2(420, 238)
## How wide a line of text on the page is, leaving room for the scroll bar.
const LINE_WIDTH := 396
## The page's width now: LINE_WIDTH at the Normal text size, wider at the
## bigger sizes, where the book takes the whole screen (see _layout).
var _line_width := LINE_WIDTH
var _laid_out_at := 1.0
var _tab_rule: ColorRect
var _detail_rule: Control
var _holder: Control
## Pixels one Up/Down press scrolls, and how long a held key waits before it
## repeats, then how often it repeats.
const SCROLL_STEP := 24
const REPEAT_DELAY := 0.35
const REPEAT_EVERY := 0.06
## A backpack slot: the icon's size on screen, and the slot's wood and its
## brighter look under the cursor (the same colors as the climbing toolbar).
const ICON_SIZE := Vector2(32, 32)
const SLOT_FILL := Color("b0925f")
const SLOT_EDGE := Color("47301f")
const SLOT_FILL_CHOSEN := Color("d6bd88")
const SLOT_EDGE_CHOSEN := Color("f5eee0")
## Lines of description the Backpack shows under the slots.
const DETAIL_LINES := 4
## The long tabs come in chapters, named on a strip under the tabs; each
## starts at its own top. LT/RT turn them on every tab, Left/Right too on the
## pages that scroll, and on the slot pages the cursor carries on into the
## next chapter. The Quests and the Backpack are one page each.
## The Press Book's chapters: one per place plants are filed under.
const HUB_CHAPTERS := {"yosemite_valley": "Valley", "el_portal": "El Portal", "wawona": "Wawona",
	"glacier_point": "Glacier Pt", "tuolumne_meadows": "Tuolumne"}
## The Wildlife tab's chapters and the field-log groups in each.
const WILDLIFE_CHAPTERS := [["Birds", ["bird"]], ["Mammals", ["mammal"]], ["Fish", ["fish"]],
	["Others", ["amphibian", "reptile", "butterfly"]]]
## How far a trigger goes down before it counts as a press.
const TRIGGER_PRESS := 0.6
## Lines of hint under the Overview.
const OVERVIEW_DETAIL_LINES := 2
## The Overview's progress bars: how wide, and their colors.
const BAR_WIDTH := 34
## Width of an Overview column, and the gap between the two.
const OVERVIEW_COLUMN := 196
const OVERVIEW_GAP := 4
const BAR_EDGE := Color("b88a4c")
const BAR_HOLLOW := Color("fffaec")
const BAR_FILL := Color("e08a22")
const BAR_FULL := Color("6f9a3e")
## Where the Overview's name and count columns start (the bar sits between).
const OVERVIEW_NAME_WIDTH := 70
## How far a ticked line's text (and the notes under it) sit in from the
## edge, clear of the checkbox, and how far down the box sits on its line.
const INDENT := 12
## Past this many, a hidden collection says how many you have, not "of" how many.
const MAX_SHOWN_TOTAL := 60
const CHECK_TOP := 3

var _panel: PanelContainer
var _tab := Tab.JOURNAL
var _tab_labels: Array[Label] = []
var _scroll: ScrollContainer
var _fade_below: TextureRect
var _fade_above: TextureRect
var _body: VBoxContainer
## The slots of the Backpack or the Press Book in reading order, what each
## one holds ({"name", "count", "facts", "description"}), and the one under
## the cursor.
var _slots: Array[PanelContainer] = []
var _slot_items: Array[Dictionary] = []
var _cursor := 0
## Name and description of the slot under the cursor, under the page.
var _detail: VBoxContainer
var _detail_name: Label
var _detail_text: Label
## Controls hint and "more above/below" marks, under the page so they never scroll away.
var _footer: Label
## True from open() to close(); the panel stays up a moment longer as it fades out.
var _open := false
var _more: Label
var _repeat := 0.0
var _tab_style: StyleBoxTexture
var _tab_idle_style: StyleBoxTexture
var _card_style: StyleBoxTexture
var _slot_style: StyleBoxTexture
var _slot_chosen_style: StyleBoxTexture
var _select_style: StyleBoxTexture
var _row_style: StyleBoxEmpty
## The chapter showing on a tab with chapters, the chapter last read on each
## tab (so the book reopens where you left it), the index in _body where
## each chapter's lines begin, and the strip that names them.
var _chapter := 0
var _chapter_of_tab := {}
var _chapter_starts: Array[int] = []
var _chapter_names: Array[String] = []
## A chapter asked for by name (open_at) before the page is written.
var _chapter_wanted := ""
## The chapter each slot is in, and whether each trigger is held (a press is
## the moment it goes down).
var _slot_chapter: Array[int] = []
var _trigger_held := {}
## Set when the Overview sent you to a page: Back returns to its row once.
var _from_overview := -1
var _chapter_strip: HBoxContainer
var _chapter_labels: Array[Label] = []
## The Overview's rows ({"name", "have", "total", "count", "hint", "tab",
## "chapter"}), their controls, and the one under its cursor.
var _overview: Array[Dictionary] = []
var _overview_rows: Array[PanelContainer] = []
var _overview_cursor := 0


func _ready() -> void:
	layer = 25
	UiScale.layer(self)
	add_to_group("journal")
	MenuInput.add_shade(self) # the world dims behind the book, as behind the pause menu
	_build_styles()
	_panel = PanelContainer.new()
	UiInk.on_paper(_panel)
	_panel.visible = false
	add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	_panel.add_child(column)
	var tab_strip := VBoxContainer.new()
	tab_strip.add_theme_constant_override("separation", 0)
	column.add_child(tab_strip)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 3)
	tab_strip.add_child(tabs)
	for i in TAB_NAMES.size():
		var label := ButtonHints.new()
		label.mouse_filter = Control.MOUSE_FILTER_STOP
		label.gui_input.connect(_on_tab_input.bind(i))
		tabs.add_child(label)
		_tab_labels.append(label)
	_tab_rule = ColorRect.new()
	_tab_rule.color = UiInk.OAK_SHADE
	tab_strip.add_child(_tab_rule)
	# The chapters of the long tabs, under the tab row: the open one bright on
	# a little brass underline, the others dim; Left/Right turn them.
	_chapter_strip = HBoxContainer.new()
	_chapter_strip.add_theme_constant_override("separation", 0)
	tab_strip.add_child(_chapter_strip)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# The page sits in a holder with a soft fade at whichever edge has more
	# to scroll to, so a line is never sliced off hard at the edge.
	var holder := Control.new()
	_holder = holder
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.clip_contents = true
	column.add_child(holder)
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(_scroll)
	_fade_below = _edge_fade(holder, false)
	_fade_above = _edge_fade(holder, true)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 0)
	column.add_child(_detail)
	_detail_rule = _rule()
	_detail.add_child(_detail_rule)
	_detail_name = Label.new()
	_detail_name.add_theme_color_override("font_color", HEADING)
	# A long name with its facts (a plant's Latin name and rarity) trails off
	# rather than widening the page.
	_detail_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_detail.add_child(_detail_name)
	_detail_text = Label.new()
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_text.max_lines_visible = DETAIL_LINES
	_detail_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_detail.add_child(_detail_text)
	# Always room for a full description, so the page doesn't jump as the cursor moves.
	_detail_text.custom_minimum_size.y = DETAIL_LINES * (_detail_text.get_line_height() + _detail_text.get_theme_constant("line_spacing"))
	var footer := HBoxContainer.new()
	column.add_child(footer)
	_footer = ButtonHints.new()
	_footer.add_theme_color_override("font_color", DIM)
	_footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_footer)
	_more = Label.new()
	_more.add_theme_color_override("font_color", HEADING)
	footer.add_child(_more)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 0)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	_layout()


## Sizes the book for the Text size (Settings): the designed board at
## Normal, the whole screen at the bigger sizes, so a line holds about as
## many words. Called when the book is built and each time it opens.
func _layout() -> void:
	var big := UiText.big()
	var size := UiScale.SCREEN - Vector2(8, 8) if big else PANEL_SIZE
	_laid_out_at = UiText.scale()
	_line_width = int(size.x) - (PANEL_SIZE.x - LINE_WIDTH)
	_panel.position = Vector2(4, 4) if big else PANEL_POS
	_panel.custom_minimum_size = size
	_panel.size = size
	_tab_rule.custom_minimum_size = Vector2(_line_width + 8, 1)
	_scroll.custom_minimum_size.x = _line_width + 8
	_holder.custom_minimum_size.x = _line_width + 8
	_detail_name.custom_minimum_size.x = _line_width
	_detail_text.custom_minimum_size.x = _line_width
	_detail_rule.custom_minimum_size.x = _line_width


func _build_styles() -> void:
	# The open tab sits on a brass tag, and inactive tabs sit recessed behind the rule.
	_tab_style = MenuInput.nine_slice("res://assets/ui/tag.png", 4.0)
	_tab_style.content_margin_left = 5.0
	_tab_style.content_margin_right = 5.0
	_tab_style.content_margin_top = 1.0
	_tab_style.content_margin_bottom = 2.0
	_tab_idle_style = MenuInput.nine_slice("res://assets/ui/tab_idle.png", 4.0)
	_tab_idle_style.content_margin_left = 5.0
	_tab_idle_style.content_margin_right = 5.0
	_tab_idle_style.content_margin_top = 1.0
	_tab_idle_style.content_margin_bottom = 2.0
	_card_style = MenuInput.card_style(6.0, 6.0, 4.0, 4.0)
	_slot_style = MenuInput.nine_slice("res://assets/ui/slot.png", 4.0, 3.0, 3.0)
	_slot_chosen_style = MenuInput.nine_slice("res://assets/ui/slot_chosen.png", 4.0, 3.0, 3.0)
	# The Overview's chosen row sits on the same plate as a chosen menu line.
	_select_style = MenuInput.nine_slice("res://assets/ui/select.png", 3.0)
	_select_style.content_margin_left = 9.0
	_select_style.content_margin_right = 4.0
	_select_style.content_margin_top = 1.0
	_select_style.content_margin_bottom = 1.0
	_row_style = StyleBoxEmpty.new()
	_row_style.content_margin_left = 9.0
	_row_style.content_margin_right = 4.0
	_row_style.content_margin_top = 1.0
	_row_style.content_margin_bottom = 1.0


func is_open() -> bool:
	return _open


## The tab showing now (Tab.JOURNAL, QUESTS, PRESS, WILDLIFE, LOGBOOK or BACKPACK).
func tab() -> Tab:
	return _tab


func open(which := Tab.JOURNAL) -> void:
	if is_open():
		show_tab(which)
		return
	var hud := get_tree().get_first_node_in_group("hud") as HUD
	if hud and not hud.device_changed.is_connected(_refresh_hints):
		hud.device_changed.connect(_refresh_hints)
	_open = true
	if not is_equal_approx(_laid_out_at, UiText.scale()):
		_layout()
	_panel.visible = true
	Sound.play("ui_open", -6.0)
	show_tab(which)
	GameClock.paused = true
	MenuInput.pop_in(_panel)
	_set_player_can_act(false)


func close() -> void:
	if not is_open():
		return
	_open = false
	# the book opens fresh next time: the Journal at its Overview, each tab
	# at its first chapter
	_chapter_of_tab.clear()
	_chapter = 0
	_from_overview = -1
	_trigger_held.clear()
	MenuInput.pop_out(_panel)
	Sound.play("ui_close")
	GameClock.paused = false
	_set_player_can_act(true)


## Turns to tab [param which], at the top of its page (on the chapter you
## last read there, for a tab with chapters).
func show_tab(which: Tab) -> void:
	if _open and which != _tab:
		MenuInput.fade_page(_scroll)
	_chapter_of_tab[_tab] = _chapter
	_tab = which
	_chapter = int(_chapter_of_tab.get(which, 0))
	_cursor = -1
	_overview_cursor = 0
	_refresh()
	_scroll.scroll_vertical = 0
	_repeat = REPEAT_DELAY


## How many chapters the tab showing now has (0 for a one-page tab).
func chapter_count() -> int:
	return _chapter_names.size()


## The name of chapter [param index] of the tab showing now.
func chapter_name(index: int) -> String:
	return _chapter_names[index] if index >= 0 and index < _chapter_names.size() else ""


## The chapter showing now (0 on a one-page tab).
func chapter() -> int:
	return _chapter


## Turns to chapter [param index] of the tab showing now, at its top.
func show_chapter(index: int) -> void:
	if chapter_count() == 0:
		return
	index = clampi(index, 0, chapter_count() - 1)
	if index != _chapter and _open:
		MenuInput.fade_page(_scroll)
	_chapter = index
	_chapter_of_tab[_tab] = index
	if _uses_slots() and (_cursor < 0 or _cursor >= _slots.size() or _slot_chapter[_cursor] != index):
		_cursor = _slot_chapter.find(index)
	_apply_chapter()
	_scroll.scroll_vertical = 0
	_repeat = REPEAT_DELAY


## Opens the book at [param which] tab and its chapter called [param name].
func open_at(which: Tab, name: String) -> void:
	_chapter_wanted = name
	if is_open() and which == _tab:
		_chapter_wanted = ""
		show_chapter(maxi(0, _chapter_names.find(name)))
	elif is_open():
		show_tab(which)
	else:
		open(which)


func _unhandled_input(event: InputEvent) -> void:
	var asked := _tab_asked(event)
	if not is_open():
		if asked >= 0 and _player_can_act():
			open(asked as Tab)
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and _from_overview >= 0 and not (_tab == Tab.JOURNAL and _chapter == 0):
		# back from a page the Overview opened: to the Overview's row first
		var row := _from_overview
		_from_overview = -1
		_chapter_of_tab[Tab.JOURNAL] = 0
		show_tab(Tab.JOURNAL)
		show_chapter(0)
		_overview_cursor = clampi(row, 0, maxi(0, _overview.size() - 1))
		_refresh_overview()
		Sound.play("ui_move")
		get_viewport().set_input_as_handled()
		return
	if MenuInput.back(event) or asked == _tab:
		close()
		get_viewport().set_input_as_handled()
		return
	var trigger := _trigger_turn(event)
	if trigger != 0:
		if chapter_count() > 1:
			turn_chapter(trigger)
		get_viewport().set_input_as_handled()
		return
	var turn := _tab_turn(event)
	if asked >= 0 or turn != 0:
		show_tab((asked if asked >= 0 else wrapi(_tab + turn, 0, Tab.size())) as Tab)
		Sound.play("ui_move")
		get_viewport().set_input_as_handled()
	elif _tab == Tab.QUESTS and (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")):
		follow_next()
		get_viewport().set_input_as_handled()
	elif _tab == Tab.BACKPACK and _chosen_wearable() != "" and (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")):
		wear_chosen()
		get_viewport().set_input_as_handled()
	elif _tab == Tab.PRESS and chosen_pressing() != "" and (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")):
		open_pressing()
		get_viewport().set_input_as_handled()
	elif _uses_slots():
		var step := Vector2i(MenuInput.horizontal(event), MenuInput.vertical(event))
		if step != Vector2i.ZERO:
			move_cursor(step)
			get_viewport().set_input_as_handled()
	else:
		var side := MenuInput.horizontal(event)
		if side != 0 and chapter_count() > 1:
			turn_chapter(side)
			get_viewport().set_input_as_handled()
			return
		if _on_overview():
			var row_step := MenuInput.vertical(event)
			if row_step != 0:
				move_overview(row_step)
				get_viewport().set_input_as_handled()
			elif MenuInput.confirm(event):
				follow_overview()
				get_viewport().set_input_as_handled()
			return
		# Up/Down (or the stick) scroll the page; holding repeats in _process.
		var step := MenuInput.vertical(event)
		if step != 0:
			scroll_by(step * SCROLL_STEP)
			_repeat = REPEAT_DELAY
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_page_down", true) or event.is_action_pressed("ui_page_up", true):
			scroll_by((1 if event.is_action_pressed("ui_page_down", true) else -1) * (int(_scroll.size.y) - SCROLL_STEP))
			get_viewport().set_input_as_handled()


## Turns one chapter left (-1) or right (+1); it stops at the ends.
func turn_chapter(step: int) -> void:
	var to := clampi(_chapter + step, 0, chapter_count() - 1)
	if chapter_count() < 2 or to == _chapter:
		return
	if _uses_slots():
		_cursor = _slot_chapter.find(to)
	show_chapter(to)
	Sound.play("ui_move")


## -1 for a fresh pull of LT, +1 for RT, 0 for anything else.
func _trigger_turn(event: InputEvent) -> int:
	if not event is InputEventJoypadMotion:
		return 0
	var motion := event as InputEventJoypadMotion
	if motion.axis != JOY_AXIS_TRIGGER_LEFT and motion.axis != JOY_AXIS_TRIGGER_RIGHT:
		return 0
	var was: bool = _trigger_held.get(motion.axis, false)
	var now := motion.axis_value >= TRIGGER_PRESS
	if now == was or (not now and motion.axis_value > TRIGGER_PRESS * 0.5):
		return 0
	_trigger_held[motion.axis] = now
	if not now:
		return 0
	return -1 if motion.axis == JOY_AXIS_TRIGGER_LEFT else 1


## The tab whose key [param event] presses (J, Q or B), or -1.
func _tab_asked(event: InputEvent) -> int:
	for i in TAB_ACTIONS.size():
		if event.is_action_pressed(TAB_ACTIONS[i]):
			return i
	return -1


## +1 for Tab or RB, -1 for Shift+Tab or LB, 0 for anything else. The mouse
## wheel is on the tab actions too (it flips the map's tabs), but here it scrolls.
func _tab_turn(event: InputEvent) -> int:
	if event.is_action_pressed("ui_focus_prev") or (event is InputEventJoypadButton and event.is_action_pressed("tab_previous")):
		return -1
	if event.is_action_pressed("ui_focus_next") or (event is InputEventJoypadButton and event.is_action_pressed("tab_next")):
		return 1
	return 0


func _on_tab_input(event: InputEvent, which: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and which != _tab:
		show_tab(which as Tab)
		Sound.play("ui_move")


func _on_chapter_input(event: InputEvent, which: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and which != _chapter:
		show_chapter(which)
		Sound.play("ui_move")


func _process(delta: float) -> void:
	if not is_open():
		return
	_refresh_more()
	if _uses_slots() or _on_overview():
		return
	var held := int(Input.is_action_pressed("move_down") or Input.is_action_pressed("ui_down")) \
			- int(Input.is_action_pressed("move_up") or Input.is_action_pressed("ui_up"))
	if held == 0:
		_repeat = REPEAT_DELAY
		return
	# (a long frame isn't a long hold)
	_repeat -= minf(delta, REPEAT_EVERY)
	if _repeat <= 0.0:
		_repeat = REPEAT_EVERY
		scroll_by(held * SCROLL_STEP)


## Scrolls the page by [param pixels] (negative is up).
func scroll_by(pixels: int) -> void:
	_scroll.scroll_vertical = maxi(0, _scroll.scroll_vertical + pixels)


func _refresh() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_slots.clear()
	_slot_items.clear()
	_overview.clear()
	_overview_rows.clear()
	_chapter_starts.clear()
	_chapter_names.clear()
	_slot_chapter.clear()
	match _tab:
		Tab.JOURNAL:
			_journal_page()
		Tab.QUESTS:
			_quests_page()
		Tab.PRESS:
			_press_page()
		Tab.WILDLIFE:
			_wildlife_page()
		Tab.LOGBOOK:
			_logbook_page()
		Tab.BACKPACK:
			_backpack_page()
	if _chapter_wanted != "":
		_chapter = maxi(0, _chapter_names.find(_chapter_wanted))
		_chapter_wanted = ""
	_chapter = clampi(_chapter, 0, maxi(0, chapter_count() - 1))
	_chapter_of_tab[_tab] = _chapter
	if _cursor < 0 or _cursor >= _slots.size():
		_cursor = maxi(0, _slot_chapter.find(_chapter)) if chapter_count() > 0 else 0
	_overview_cursor = clampi(_overview_cursor, 0, maxi(0, _overview.size() - 1))
	_build_chapter_strip()
	_apply_chapter()


## Every chapter's lines are on the page at once (so the book can be read as
## a whole); this shows only the chapter you're on, names it on the strip,
## and sets the detail lines and hints to suit it.
func _apply_chapter() -> void:
	var children := _body.get_children()
	for i in children.size():
		(children[i] as CanvasItem).visible = chapter_count() == 0 or _chapter_at(i) == _chapter
	for i in _chapter_labels.size():
		_style_chapter_label(_chapter_labels[i], i == _chapter)
	_detail.visible = (_uses_slots() and (chapter_count() == 0 or _slot_chapter.has(_chapter))) or _on_overview()
	_size_detail()
	_refresh_cursor()
	_refresh_overview()
	_refresh_hints()


## Room under the page for what the cursor is on: always the full
## DETAIL_LINES at the Normal text size, so the page doesn't jump as the
## cursor moves. With bigger letters those lines would take the page's own
## room, so there the block is only as tall as its words (two lines at least).
func _size_detail() -> void:
	var most := OVERVIEW_DETAIL_LINES if _on_overview() else DETAIL_LINES
	var lines := most
	if UiText.big():
		var font := _detail_text.get_theme_font("font")
		var tall := font.get_multiline_string_size(_detail_text.text, HORIZONTAL_ALIGNMENT_LEFT, _line_width, 10, -1,
				TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y
		lines = clampi(ceili(tall / font.get_height(10) - 0.01), mini(2, most), most)
	_detail_text.max_lines_visible = lines
	_detail_text.custom_minimum_size.y = lines * (_detail_text.get_line_height() + _detail_text.get_theme_constant("line_spacing"))


## Which chapter the page's child at [param index] belongs to.
func _chapter_at(index: int) -> int:
	var at := 0
	for i in _chapter_starts.size():
		if index >= _chapter_starts[i]:
			at = i
	return at


## Marks where chapter [param name]'s lines begin, while a page is written.
func _begin_chapter(name: String) -> void:
	_chapter_starts.append(_body.get_child_count())
	_chapter_names.append(name)


## The chapter strip for the tab showing now (hidden on one-page tabs), each
## name with its count where the chapter has one.
func _build_chapter_strip() -> void:
	for child in _chapter_strip.get_children():
		_chapter_strip.remove_child(child)
		child.queue_free()
	_chapter_labels.clear()
	_chapter_strip.visible = chapter_count() > 0
	for i in chapter_count():
		if i > 0:
			var dot := Label.new()
			dot.text = "·"
			dot.add_theme_color_override("font_color", DIM)
			_chapter_strip.add_child(dot)
		var label := Label.new()
		label.text = chapter_name(i)
		label.mouse_filter = Control.MOUSE_FILTER_STOP
		label.gui_input.connect(_on_chapter_input.bind(i))
		_chapter_strip.add_child(label)
		_chapter_labels.append(label)


func _style_chapter_label(label: Label, chosen: bool) -> void:
	label.add_theme_color_override("font_color", HEADING if chosen else DIM)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0, 0, 0, 0)
	box.content_margin_left = 4.0
	box.content_margin_right = 4.0
	box.content_margin_bottom = 1.0
	if chosen:
		box.border_color = UiInk.OAK_SHADE
		box.border_width_bottom = 1
	label.add_theme_stylebox_override("normal", box)


## True on the tabs laid out as slots with a cursor (the Backpack, the
## Press Book and Wildlife); the others are pages that scroll.
func _uses_slots() -> bool:
	return (_tab == Tab.BACKPACK or _tab == Tab.PRESS or _tab == Tab.WILDLIFE) and (chapter_count() == 0 or _slot_chapter.has(_chapter))


## True on the Journal's Overview, whose rows take a cursor.
func _on_overview() -> bool:
	return _tab == Tab.JOURNAL and _chapter == 0


## The tab names and the controls hint, in the current device's buttons.
func _refresh_hints() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var gamepad := MenuInput.button(tree, "k", "g") == "g"
	for i in _tab_labels.size():
		var label := _tab_labels[i]
		label.text = TAB_NAMES[i] if gamepad else "[%s] %s" % [Settings.key_text(TAB_KEYS[i]), TAB_NAMES[i]]
		label.add_theme_color_override("font_color", UiInk.TITLE if i == _tab else DIM)
		label.add_theme_stylebox_override("normal", _tab_style if i == _tab else _tab_idle_style)
	# at a bigger Text size the six names and their keys can be wider than
	# the page: then only the open tab keeps its key (Tab still turns them)
	if not gamepad and UiText.big():
		var font := _tab_labels[0].get_theme_font("font")
		var wide := 3.0 * (_tab_labels.size() - 1)
		for label in _tab_labels:
			wide += ButtonHints.line_width(font, 10, label.text) + 10.0
		if wide > _line_width + 8:
			for i in _tab_labels.size():
				if i != _tab:
					_tab_labels[i].text = TAB_NAMES[i]
	var parts := PackedStringArray()
	if _uses_slots():
		if gamepad and chapter_count() > 1:
			parts.append("[LT/RT] Chapter")
		parts.append("[%s] Choose" % MenuInput.button(tree, "Arrows", "Stick"))
	else:
		if chapter_count() > 1:
			parts.append("[%s] Chapter" % MenuInput.button(tree, "Left/Right", "LT/RT"))
		if _on_overview():
			parts.append("[%s] Open" % MenuInput.button(tree, "E", "A"))
		else:
			parts.append("[%s] Scroll" % MenuInput.button(tree, "Up/Down", "Stick"))
	parts.append("[%s] Next tab" % MenuInput.button(tree, "Tab", "LB/RB"))
	var close_key := "Y/B" if _tab == Tab.JOURNAL else "B"
	parts.append("[%s] Close" % MenuInput.button(tree, "%s/Esc" % TAB_KEYS[_tab], close_key))
	var wearable := _chosen_wearable()
	if wearable != "":
		parts.insert(0, "[%s] %s" % [MenuInput.button(tree, "E", "A"), "Take off" if Wardrobe.is_worn(wearable) else "Wear"])
	if _tab == Tab.PRESS and chosen_pressing() != "":
		parts.insert(0, "[%s] Look closer" % MenuInput.button(tree, "E", "A"))
	if _tab == Tab.QUESTS and not followable().is_empty():
		parts.insert(0, "[%s] %s" % [MenuInput.button(tree, "E", "A"), "Follow next quest" if _following() != null else "Follow on map"])
	_footer.text = "   ".join(parts)


## "More below" with a down arrow while there's more page below, "More above" with an up arrow at the end of a long page.
func _refresh_more() -> void:
	var bar := _scroll.get_v_scroll_bar()
	var hidden_below := bar.max_value - bar.page - _scroll.scroll_vertical
	# a page only a few pixels too tall shows no scroll bar (a stray sliver
	# of gold at the edge); it still scrolls, and the fades still tell
	var long_page := bar.max_value - bar.page > SCROLL_BAR_MIN
	var mode := ScrollContainer.SCROLL_MODE_AUTO if long_page else ScrollContainer.SCROLL_MODE_SHOW_NEVER
	if _scroll.vertical_scroll_mode != mode:
		_scroll.vertical_scroll_mode = mode
	_fade_below.visible = hidden_below > 1.0
	_fade_above.visible = _scroll.scroll_vertical > 0
	if hidden_below > 1.0:
		_more.text = "More below   "
		MenuInput.badge(_more, FineArt.tex("res://assets/ui/next.png"), true)
	elif _scroll.scroll_vertical > 0:
		_more.text = "More above   "
		MenuInput.badge(_more, FineArt.tex("res://assets/ui/next.png"), true, true)
	else:
		_more.text = ""
		MenuInput.badge(_more, null, true)


# ---------------------------------------------------------------- the Journal tab

func _journal_page() -> void:
	_begin_chapter("Overview")
	_overview_page()
	# home: where you live, and how settled you are
	_begin_chapter("Home")
	_homestead()
	_cabin()
	_camp()
	_gear_tent()
	# the trunk of the story: the missing Guardian and the Register
	_begin_chapter("Guardian")
	_missing_guardian()
	_register()
	_keepers()
	if QuestLog.final_entry >= 0:
		_heading("The last page")
		var entry: String = QuestLog.FINAL_ENTRIES[QuestLog.final_entry].entry
		_line("\"%s\"" % entry if entry != "" else "Left blank.", DIM if entry == "" else UiInk.TEXT)
	# the people of the park, and what's going on among them
	_begin_chapter("People")
	_friends()
	_in_memory()
	_heard_today()
	_on_the_trail()
	_trail_stories()
	_happenings_seen()
	_rescue_log()
	_night_sky()
	# what's on when, as far as you've heard (Calendar)
	_begin_chapter("Calendar")
	_calendar()


# ---------------------------------------------------------------- the Overview

## The book's contents: a row for each collection with how far along you
## are, and under the page a word about what might come next for the row
## under the cursor. E (A) turns to that collection's page.
func _overview_page() -> void:
	_overview = _overview_entries()
	# two columns, read down the left then the right, so it all fits one page
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", OVERVIEW_GAP)
	_body.add_child(columns)
	var per_column := ceili(_overview.size() / 2.0)
	var column: VBoxContainer
	for i in _overview.size():
		if i % per_column == 0:
			column = VBoxContainer.new()
			column.add_theme_constant_override("separation", 3)
			columns.add_child(column)
		var row := _overview_row(_overview[i], i)
		column.add_child(row)
		_overview_rows.append(row)
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	_body.add_child(gap)
	_line(_overview_footnote(), DIM)


## What's next on the calendar, or how dates get on it.
func _calendar_hint() -> String:
	var next := Calendar.next_up()
	if next.is_empty():
		return "Pick up the Yosemite Guide or read the bulletin boards for the park's seasons. People mention what's coming up, and the calendar keeps it."
	return "Next: %s, %s (%s)." % [Calendar.headline(next.entry), _days_text(next.days), Calendar.when_short(next.entry)]


## A line under the Overview: how settled you are and how long you've been here.
func _overview_footnote() -> String:
	return "Today: %s. Lamon's place: %s." % [GameClock.get_date_string(), Camp.residency_name()]


## Every row of the Overview, in the book's order.
func _overview_entries() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var home := Camp.home_things().size()
	rows.append(_entry("Homestead", Camp.home_count(), home, Camp.residency_name(), _home_hint(home), Tab.JOURNAL, "Home"))
	var leads := GuardianSearch.board_count()
	rows.append(_entry("Guardian's trail", leads.x, leads.y, "%d leads" % leads.x if leads.x != 1 else "1 lead", _guardian_hint(), Tab.JOURNAL, "Guardian"))
	var friends := _friend_count()
	rows.append(_entry("Friends", friends, 0, "%d friend%s" % [friends, "" if friends == 1 else "s"], _friends_hint(), Tab.JOURNAL, "People"))
	rows.append(_entry("Plants pressed", Herbarium.count(), Herbarium.total(), "", _plant_hint(), Tab.PRESS, ""))
	var animals := FieldLog.count() - FieldLog.count_in("fish")
	var animal_total := FieldLog.total() - FieldLog.total_in("fish")
	rows.append(_entry("Animals logged", animals, animal_total, "", _animal_hint(), Tab.WILDLIFE, ""))
	var kinds := Achievements.fish.size()
	rows.append(_entry("Fish", kinds, Fishing.FISH.size(), "%d kinds" % kinds if kinds != 1 else "1 kind", _fish_hint(), Tab.WILDLIFE, "Fish"))
	if QuestLog.has_guidebook():
		rows.append(_entry("Climbs ticked", Guidebook.ticked_count(), Guidebook.routes().size(), "", _climb_hint(), Tab.LOGBOOK, "Climbs"))
	else:
		rows.append(_entry("Climbs ticked", 0, 0, "no book yet", "The Mountain Shop in Curry Village sells the guidebook, and every route in it.", Tab.LOGBOOK, "Climbs"))
	rows.append(_entry("Summits", Achievements.summit_count(), Achievements.SUMMITS.size(), "", _summit_hint(), Tab.LOGBOOK, "Climbs"))
	rows.append(_entry("Vistas", Vistas.count(), Vistas.total(), "", _vista_hint(), Tab.LOGBOOK, "Views"))
	rows.append(_entry("Landmarks", Landmarks.known_count(), 0, "%d seen" % Landmarks.known_count(), _landmark_hint(), Tab.LOGBOOK, "Places"))
	var dates := Calendar.known_entries().size()
	rows.append(_entry("Calendar", dates, 0, "%d date%s" % [dates, "" if dates == 1 else "s"], _calendar_hint(), Tab.JOURNAL, "Calendar"))
	if Photos.has_camera():
		rows.append(_entry("Photographs", Photos.listed_count(), Photos.SHOT_LIST.size(), "", "%d %s in the album. Raise the camera and open it to look through them." % [Photos.album.size(), "print" if Photos.album.size() == 1 else "prints"], Tab.LOGBOOK, "Views"))
	rows.append(_entry("Achievements", Achievements.count(), Achievements.total(), "", _achievement_hint(), Tab.LOGBOOK, "Honors"))
	return rows


func _entry(name: String, have: int, total: int, count: String, hint: String, tab_id: Tab, chapter_id: String) -> Dictionary:
	return {"name": name, "have": have, "total": total, "count": count if count != "" else "%d of %d" % [have, total],
		"hint": hint, "tab": tab_id, "chapter": chapter_id}


## One Overview row: the name (with room for the cursor's arrow), a bar
## filled as far as you've got (only for collections you can see the end
## of), and the count.
func _overview_row(entry: Dictionary, index: int) -> PanelContainer:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _row_style)
	var column := _overview_column()
	var name_width := UiText.px(OVERVIEW_NAME_WIDTH)
	row.custom_minimum_size.x = column
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.gui_input.connect(_on_overview_input.bind(index))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 5)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	var full: bool = entry.total > 0 and entry.have >= entry.total
	var name_label := Label.new()
	name_label.text = entry.name
	name_label.custom_minimum_size.x = name_width
	name_label.add_theme_color_override("font_color", DONE if full else UiInk.TEXT)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(name_label)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(BAR_WIDTH, 5)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if entry.total > 0:
		var back := ColorRect.new()
		back.color = BAR_EDGE
		back.set_anchors_preset(Control.PRESET_FULL_RECT)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_child(back)
		# a pale hollow inside the edge, so an empty bar looks empty
		var hollow := ColorRect.new()
		hollow.color = BAR_HOLLOW
		hollow.position = Vector2(1, 1)
		hollow.size = Vector2(BAR_WIDTH - 2, 3)
		hollow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_child(hollow)
		var fill := ColorRect.new()
		fill.color = BAR_FULL if full else BAR_FILL
		fill.position = Vector2(1, 1)
		fill.size = Vector2(roundf((BAR_WIDTH - 2) * clampf(float(entry.have) / entry.total, 0.0, 1.0)), 3)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_child(fill)
	line.add_child(bar)
	var count := Label.new()
	count.text = entry.count
	# the count takes what's left of the column, and never pushes it wider
	count.clip_text = true
	count.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	count.custom_minimum_size.x = column - _row_style.content_margin_left - _row_style.content_margin_right - name_width - BAR_WIDTH - 10
	count.add_theme_color_override("font_color", DONE if full else DIM)
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(count)
	return row


## The width of one of the Overview's two columns: OVERVIEW_COLUMN on the
## Normal page, half of the wider page at the bigger text sizes.
func _overview_column() -> int:
	return OVERVIEW_COLUMN + (_line_width - LINE_WIDTH) / 2


## The Overview's cursor row, and its hint under the page.
func _refresh_overview() -> void:
	if not _on_overview() or _overview.is_empty():
		return
	for i in _overview_rows.size():
		var chosen := i == _overview_cursor
		_overview_rows[i].add_theme_stylebox_override("panel", _select_style if chosen else _row_style)
		MenuInput.mark(_overview_rows[i], chosen)
	var entry := _overview[_overview_cursor]
	_detail_name.text = ""
	_detail_name.visible = false
	_detail_text.text = entry.hint
	_size_detail()


## Moves the Overview's cursor a row up (-1) or down (+1); it stops at the ends.
func move_overview(step: int) -> void:
	var to := clampi(_overview_cursor + step, 0, _overview.size() - 1)
	if to == _overview_cursor:
		return
	_overview_cursor = to
	Sound.play("ui_move")
	_refresh_overview()


## Turns to the page of the Overview row under the cursor. Back comes back
## to this row once.
func follow_overview() -> void:
	if _overview.is_empty():
		return
	var entry := _overview[_overview_cursor]
	MenuInput.press(_overview_rows[_overview_cursor])
	Sound.play("ui_select")
	var row := _overview_cursor
	if entry.tab == Tab.JOURNAL:
		show_chapter(maxi(0, _chapter_names.find(entry.chapter)))
	else:
		open_at(entry.tab, entry.chapter)
	_from_overview = row


func _on_overview_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if index == _overview_cursor:
			follow_overview()
		else:
			_overview_cursor = index
			_refresh_overview()


func _friend_count() -> int:
	var n := 0
	for character: CharacterData in QuestLog.CHARACTERS + QuestLog.STAFF:
		if int(Friendship.points.get(character.id, 0)) > 0:
			n += 1
	return n


# Hints: a word each, said as something you've heard or noticed, about
# where the next one of a collection might be. Never a pin on a map.

func _home_hint(total: int) -> String:
	if Camp.home_count() >= total:
		return "Every corner of Lamon's old place is lived in now. It's home."
	return "%s Friends bring things for the place as you help them." % Camp.residency_line()


func _guardian_hint() -> String:
	var count := GuardianSearch.board_count()
	if GuardianSearch.sightings().is_empty():
		return "Nobody has said much about the Guardian yet. People open up once you've helped them."
	if count.x >= count.y:
		return "Every lead is on the board. The rest is up to you."
	for entry: Dictionary in GuardianSearch.board():
		if not entry.found and entry.kind == "sighting":
			return "%s seems to know more than they've said." % entry.who
	return "The press book's old sheets may have more to say as it fills."


func _friends_hint() -> String:
	var best: CharacterData = null
	for character: CharacterData in QuestLog.CHARACTERS + QuestLog.STAFF:
		if int(Friendship.points.get(character.id, 0)) <= 0:
			continue
		if HeartScenes.ready_for(character.id) > 0:
			return ("A talk with %s is coming back to you. Visit the grave." if Memorials.is_gone(character.id) else "%s has something to tell you.") % character.display_name
		if Memorials.is_gone(character.id):
			continue
		if best == null or int(Friendship.points[character.id]) > int(Friendship.points[best.id]):
			best = character
	if best == null:
		return "Talk with people each day, help them out, and bring a gift now and then."
	return "%s is always glad to see you." % best.display_name


func _plant_hint() -> String:
	if not Herbarium.has_press():
		return "Enid Michael keeps the wildflower garden at the Museum in Yosemite Village. She has a press."
	if Herbarium.count() >= Herbarium.total():
		return "Every page of the press book is full. Enid would be proud."
	var pick := {}
	for plant: Dictionary in Herbarium.PLANTS:
		if Herbarium.has(plant.id) or not Herbarium.in_season(plant, GameClock.season):
			continue
		if pick.is_empty() or int(plant.get("rarity", 0)) < int(pick.get("rarity", 0)):
			pick = plant
	if pick.is_empty():
		return "Nothing new is out this season. The press waits for spring."
	return "In season now: %s. %s" % [pick.name, Herbarium.hint(pick)]


func _animal_hint() -> String:
	for animal: Dictionary in FieldLog.ANIMALS:
		if animal.group != "fish" and not FieldLog.has(animal.id) and GameClock.season in animal.seasons:
			return "About now: %s. %s" % [animal.name, animal.hint]
	return "Every creature you can find this season is in the log. Others come with the seasons."


func _fish_hint() -> String:
	for one: Dictionary in Fishing.FISH:
		if not Achievements.fish.has(one.id):
			var animal := FieldLog.get_animal(one.id)
			return "Not landed yet: %s. %s" % [animal.get("name", one.id), animal.get("hint", "")]
	return "Every kind of fish in the park has been on your line. Greg would tip his hat."


func _climb_hint() -> String:
	var waiting := {}
	for entry in Guidebook.entries():
		if entry.ticked:
			continue
		if entry.ready:
			return "Your rack is ready for %s (%s)." % [entry.route.display_name, entry.route.grade]
		if waiting.is_empty():
			waiting = entry
	if waiting.is_empty():
		return "Every route in the book is ticked. The Valley is yours to climb again."
	return "%s still wants %s." % [waiting.route.display_name, ", ".join(waiting.missing)]


func _summit_hint() -> String:
	for summit: Dictionary in Achievements.SUMMITS:
		if not Achievements.on_summit(summit.id):
			return "%s: %s" % [summit.name, summit.how]
	return "You've stood on every summit in the log."


func _vista_hint() -> String:
	for vista: Dictionary in Vistas.all():
		if not Vistas.is_surveyed(vista.id):
			return "They say there's a view worth the climb somewhere around %s." % _area_name(str(vista.region))
	return "You've taken in every view. The names on your map are all your own."


func _landmark_hint() -> String:
	for landmark: Dictionary in Landmarks.all():
		if Landmarks.is_sighted(landmark.id) and not Landmarks.is_visited(landmark.id):
			return "You've seen %s from afar. It's closer than it looks." % landmark.name
	return "The big walls, domes and falls go in once you've seen them from a high lookout."


func _achievement_hint() -> String:
	var best := {}
	var best_share := -1.0
	for achievement: Dictionary in Achievements.ACHIEVEMENTS:
		if Achievements.has(achievement.id):
			continue
		var p := Achievements.progress(achievement)
		var share := float(p[0]) / maxf(1.0, float(p[1]))
		if share > best_share:
			best_share = share
			best = achievement
	if best.is_empty():
		return "You've earned every honor. Nobody knows the park like you."
	return "%s: %s" % [best.name, best.how]


## The Register's pages: the stories you've heard, front pages first, with
## later hands in the margins.
func _register() -> void:
	var pages := RegisterPages.written()
	if pages.is_empty():
		_heading("The Guardian's Register")
		_line("No pages yet. When you finish someone's story, they write one here.", DIM)
		return
	_heading("The Guardian's Register: %d page%s" % [pages.size(), "" if pages.size() == 1 else "s"])
	for page: Dictionary in pages:
		_line("%s · %s" % [page.by, page.text])
		for note: String in page.notes:
			_sub(note)
		if page.review:
			_sub("(Placeholder pending tribal review.)")


## The case board: what people have said about the missing Guardian
## (GuardianSearch) and what the press book's old sheets turned up, with a
## blank for each one still to come and who might turn it up. Once the cave
## is found, whose sightings they were.
func _missing_guardian() -> void:
	if GuardianSearch.sightings().is_empty():
		return
	var count := GuardianSearch.board_count()
	_heading("The missing Guardian: %d of %d leads" % [count.x, count.y])
	var board := GuardianSearch.board()
	var shown_clue_heading := false
	var waiting: Array[Dictionary] = []
	for entry: Dictionary in board:
		if not entry.found:
			waiting.append(entry)
			continue
		if entry.kind == "clue" and not shown_clue_heading:
			shown_clue_heading = true
			_line("What the press book's old sheets say:", HEADING)
		_check_line(true, "%s · %s" % [entry.who, entry.text] if entry.kind == "sighting" else entry.text)
	if not waiting.is_empty():
		_still_to_come(waiting.size(), "%s." % _who_might(waiting.filter(func(e: Dictionary) -> bool: return e.kind == "sighting").map(func(e: Dictionary) -> String: return e.who),
			"may have seen something", "The press book's old sheets may say more as it fills"))
	_line(GuardianGap.journal_line(), DIM if not QuestLog.is_completed(QuestLog.FINALE_QUEST) else UiInk.TEXT)
	if QuestLog.is_completed(QuestLog.FINALE_QUEST):
		_line(GuardianSearch.ANSWER, DONE)


## Your camp at the homestead (Camp): what the story has given it so far,
## a blank for each thing still to come and who has it, the keepsake shelf,
## and what's in the chest.
## Your homestead as a whole: how settled you are (Camp.RESIDENCY), and
## what's new there that you haven't gone to see.
func _homestead() -> void:
	_heading("Your homestead at Lamon's place: %s" % Camp.residency_name())
	_line(Camp.residency_line())
	if Camp.home_count() == 0:
		_line("Everything people give you for your cabin, camp and gear tent counts. The longer you stay, the more it feels like home.", DIM)
	var fresh := Camp.unseen_names()
	if not fresh.is_empty():
		_line("New, waiting for you to go and see: %s." % ", ".join(fresh), HEADING)


## The gear tent and its fittings (Camp.GEAR_TENT).
func _gear_tent() -> void:
	var have := Camp.tent_parts()
	_heading("Your gear tent: %d of %d" % [have.size(), Camp.GEAR_TENT.size()])
	_home_list(Camp.GEAR_TENT)


func _camp() -> void:
	var have := Camp.pieces()
	_heading("Your camp: %d of %d things" % [have.size(), Camp.PIECES.size()])
	_home_list(Camp.PIECES)
	if not Camp.has("summit_cairn") and Camp.PIECES.any(func(p: Dictionary) -> bool: return p.id == "summit_cairn"):
		_sub("A stone for every summit you stand on.")
	if not Camp.has("curio_shelf") and Camp.PIECES.any(func(p: Dictionary) -> bool: return p.id == "curio_shelf"):
		_sub("Some of what lies off the trails is worth keeping, not trading: it would want a shelf.")
	var keepsakes := Camp.keepsakes()
	if not keepsakes.is_empty():
		var names := PackedStringArray()
		for keepsake: Dictionary in keepsakes:
			names.append(keepsake.name)
		_line("On the keepsake shelf (%d of %d): %s." % [keepsakes.size(), Camp.KEEPSAKES.size(), ", ".join(names)])
	if Camp.has("chest"):
		if Camp.chest.is_empty():
			_line("The camp chest is empty (%d spaces)." % Camp.chest_spaces(), DIM)
		else:
			var stored := PackedStringArray()
			for id: String in Camp.chest:
				var item := ItemDB.get_item(id)
				stored.append(ItemDB.count_name(Camp.chest_count(id), item.display_name if item else id))
			_line("In the camp chest (%d of %d spaces): %s." % [Camp.chest.size(), Camp.chest_spaces(), ", ".join(stored)])


## Your cabin (Camp.CABIN): what keepers have done to Lamon's old cabin so
## far, and a blank for each thing still to come and who'll bring it.
func _cabin() -> void:
	var have := Camp.cabin_parts()
	_heading("Your cabin: %d of %d additions" % [have.size(), Camp.CABIN.size()])
	if have.is_empty():
		_line("James Lamon's old log cabin: an empty room, a leaky roof and boarded windows.", DIM)
	_home_list(Camp.CABIN)


## A homestead list: what you have, ticked, with who gave it, then one line
## for the rest and a word on who might be bringing something soon.
func _home_list(list: Array[Dictionary]) -> void:
	var waiting: Array[Dictionary] = []
	for thing: Dictionary in list:
		if Camp.has(thing.id):
			var who := Camp.giver_name(thing)
			_check_line(true, "%s%s" % [thing.name, " · from %s" % who if who != "" else ""])
		elif thing.quest != "": # (the summit cairn and curio shelf come from what you do)
			waiting.append(thing)
	if waiting.is_empty():
		return
	# who's closest: someone whose quest is under way, or on offer now
	var soon := PackedStringArray()
	for thing: Dictionary in waiting:
		var quest := QuestLog.get_quest(thing.quest)
		if quest == null:
			continue
		var who := Camp.giver_name(thing)
		if who != "" and not who in soon and (QuestLog.active.has(quest.id) or QuestLog.available_from(quest.giver) == quest):
			soon.append(who)
	_still_to_come(waiting.size(), "%s." % _who_might(Array(soon), "has something in mind for the place", "Friends bring things as you help them"))


## "Jennie Curry has something in mind" / "Jennie Curry and Ansel Adams
## have ...": at most two names, with [param doing] said of them; or
## [param otherwise] when there's nobody to name.
func _who_might(names: Array, doing: String, otherwise: String) -> String:
	var unique := PackedStringArray()
	for name: String in names:
		if name != "" and not name in unique:
			unique.append(name)
	if unique.is_empty():
		return otherwise
	if unique.size() == 1:
		return "%s %s" % [unique[0], doing]
	var plural := doing.replace("has ", "have ").replace("may have", "may have")
	return "%s and %s %s" % [unique[0], unique[1], plural]


## The keepers you've met: everyone in the Register you've talked with, in
## the order they had a hand in making the park.
func _keepers() -> void:
	var keepers := GuardianSearch.keepers()
	if keepers.is_empty():
		return
	_heading("Keepers of the Valley, through the years")
	for character in keepers:
		var years := " (%s)" % character.years if character.years != "" else ""
		_line("%s%s · %s" % [character.display_name, years, character.legacy])
		if character.needs_tribal_review:
			_sub("(Placeholder pending tribal review.)")


## The people who have passed away (Memorials): when, where the stone is, and
## what you saw through together.
func _in_memory() -> void:
	if Memorials.gone.is_empty():
		return
	_heading("In memory (%d)" % Memorials.gone.size())
	for id: String in Memorials.gone:
		_line("%s · passed away %s" % [Memorials._name(id), Memorials.day_text(id)])
		_sub("The gravestone stands %s." % Memorials.near(id))
		_sub("Together: %s." % ", ".join(Memorials.stories_with(id)))


## Everyone you've got to know, with their hearts (Friendship).
func _friends() -> void:
	var known: Array[CharacterData] = []
	for character: CharacterData in QuestLog.CHARACTERS + QuestLog.STAFF:
		if int(Friendship.points.get(character.id, 0)) > 0:
			known.append(character)
	_heading("Friends")
	if known.is_empty():
		_line("Talk with people each day, finish their quests, and bring them a gift now and then (G) to get to know them.", DIM)
		return
	known.sort_custom(func(a: CharacterData, b: CharacterData) -> bool: return Friendship.points[a.id] > Friendship.points[b.id])
	for character in known:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 1)
		var face := _face(character.display_name, 16)
		face.custom_minimum_size.x = 20 # a little room after the face
		row.add_child(face)
		var name_label := Label.new()
		name_label.text = character.display_name
		name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_label.custom_minimum_size.x = UiText.px(124)
		row.add_child(name_label)
		var hearts := Friendship.hearts(character.id)
		for i in Friendship.MAX_HEARTS:
			var heart := TextureRect.new()
			heart.texture = Hearts.texture(i < hearts)
			heart.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			heart.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(heart)
		var note_text := friend_note(character.id)
		if note_text != "":
			var note := Label.new()
			note.text = "   " + note_text
			note.add_theme_color_override("font_color", DIM)
			row.add_child(note)
		_body.add_child(row)
		var loves := Friendship.known_loves_for(character.id)
		if not loves.is_empty():
			var love_names := PackedStringArray()
			for item_id in loves:
				var item := ItemDB.get_item(item_id)
				love_names.append(item.display_name if item else item_id)
			_sub("Loves: %s" % ", ".join(love_names))


## A word after a friend's hearts: a heart scene waiting (HeartScenes), a
## gift given this week, or a close friend who saves you things; or "".
static func friend_note(character_id: String) -> String:
	if Memorials.is_gone(character_id):
		return "a memory waits at the grave" if HeartScenes.ready_for(character_id) > 0 else "passed away"
	if HeartScenes.ready_for(character_id) > 0:
		return "has something to tell you"
	if not Friendship.can_gift(character_id):
		return "gift given this week"
	if HeartScenes.close(character_id):
		return "saves you something each week"
	return ""


## What's going on around the park today that you've heard about
## (Happenings.rumors): where, and the hours, and a word that there's more
## out there for anyone who wanders.
func _heard_today() -> void:
	var heard := Happenings.rumors()
	if heard.is_empty():
		return
	_heading("Heard around the park")
	for happening: Dictionary in heard:
		var done := Happenings.is_done(happening.id)
		_check_line(done, "\"%s\"" % happening.rumor, DONE if done else UiInk.TEXT)
		_sub("%s, %s." % [_area_name(happening.region), Happenings.hours_text(happening)])
	if Happenings.today().size() > heard.size():
		_line("And something else going on somewhere, for whoever wanders by.", DIM)


static func _area_name(region_id: String) -> String:
	return region_id.capitalize().replace("Of ", "of ")


## The calendar (Calendar): what's next, then each season from this one
## round the year, as a month grid with the dates you've heard of listed
## under it. Nothing you haven't heard of shows.
func _calendar() -> void:
	var next := Calendar.next_up()
	if Calendar.known_entries().is_empty():
		_line("Nothing pencilled in yet. Bulletin boards post the park's seasons, hosts mention their festivals, and people tell you when to come back.", DIM)
	elif not next.is_empty():
		_line("Next: %s, %s." % [Calendar.headline(next.entry), _days_text(next.days)], HEADING)
	_line("Dots on the grid: filled is the full moon, hollow is the new moon.", DIM)
	for k in 4:
		var season := (GameClock.season + k) % 4
		var year := GameClock.year + (1 if season < GameClock.season else 0)
		_heading("%s, Year %d%s" % [GameClock.SEASON_NAMES[season], year, " (now)" if k == 0 else ""])
		_body.add_child(_calendar_grid(season, k == 0))
		var gap := Control.new()
		gap.custom_minimum_size.y = 2
		_body.add_child(gap)
		for item: Dictionary in _calendar_items(season):
			var past: bool = k == 0 and item.until < GameClock.day
			_swatch_line(item.text, item.color, DIM if past else UiInk.TEXT)
			if item.sub != "":
				_sub(item.sub)


static func _days_text(days: int) -> String:
	return "today" if days == 0 else ("tomorrow" if days == 1 else "in %d days" % days)


## [param season]'s grid, with the known dates marked.
func _calendar_grid(season: int, now: bool) -> CalendarGrid:
	var grid := CalendarGrid.new()
	var known := Calendar.known_entries()
	for day in range(1, GameClock.DAYS_PER_SEASON + 1):
		var marks: Array = []
		var bars: Array = []
		var tint := Color(0, 0, 0, 0)
		for entry: Dictionary in known:
			if entry.kind == Calendar.QUEST or entry.get("nightly", false) or not Calendar.covers(entry, season, day):
				continue
			if entry.kind == Calendar.SPAN and not Calendar.shows_in(entry, season):
				continue
			if entry.kind == Calendar.DAY:
				marks.append(entry.color)
			elif entry.kind == Calendar.SKY:
				tint = Color(entry.color, 0.22)
			else:
				bars.append(entry.color)
		bars.sort_custom(func(a: Color, b: Color) -> bool: return Calendar.SPAN_COLORS.values().find(a) < Calendar.SPAN_COLORS.values().find(b))
		grid.days.append({"marks": marks, "bars": bars, "tint": tint})
	grid.today = GameClock.day if now else 0
	grid.past_before = GameClock.day if now else 0
	return grid


## The lines under [param season]'s grid, in day order: {text, sub, color,
## until (the last day it's on, for dimming the ones gone by)}.
func _calendar_items(season: int) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	var last := GameClock.DAYS_PER_SEASON
	var season_name: String = GameClock.SEASON_NAMES[season]
	for entry: Dictionary in Calendar.known_entries():
		var heard := Calendar.heard(entry.id)
		match entry.kind:
			Calendar.DAY:
				if entry.season != season:
					continue
				var where: String = entry.where
				var sub := ("Hosted by %s, at %s." % [entry.host, where] if entry.host != "" and where != "" else (("At %s." % where) if where != "" else ""))
				if entry.get("date", "") != "":
					sub = "%s. %s" % [entry.date, sub]
				items.append({"at": entry.day, "until": entry.day, "color": entry.color,
					"text": "%d · %s%s" % [entry.day, entry.name, ", " + entry.hours if entry.hours != "" else ""], "sub": sub if heard == "from " + entry.host else _with_heard(sub, heard)})
			Calendar.SKY:
				if entry.season != season:
					continue
				if entry.get("nightly", false):
					items.append({"at": 0, "until": last, "color": entry.color,
						"text": "Every night, %s · %s" % [entry.hours, entry.name], "sub": _with_heard(entry.note, heard)})
				else:
					items.append({"at": entry.from[1], "until": entry.to[1], "color": entry.color,
						"text": "%d to %d · %s, %s" % [entry.from[1], entry.to[1], entry.name, entry.hours], "sub": _with_heard(entry.note, heard)})
			Calendar.SPAN:
				var hours: String = ", %s" % entry.hours if entry.has("hours") else ""
				var opens: bool = entry.from[0] == season
				var closes: bool = entry.to[0] == season
				if opens and closes and entry.from[1] == 1 and entry.to[1] == last:
					items.append({"at": 0, "until": last, "color": entry.color,
						"text": "All %s · %s%s" % [season_name.to_lower(), entry.name, hours], "sub": _with_heard(entry.note, heard)})
					continue
				if opens:
					items.append({"at": entry.from[1], "until": entry.to[1] if closes else last, "color": entry.color,
						"text": "%d · %s %s%s (till %s %d)" % [entry.from[1], entry.name, Calendar._opens_word(entry.verb, Calendar._is_plural(entry)), hours,
							GameClock.SEASON_NAMES[entry.to[0]], entry.to[1]], "sub": _with_heard(entry.note, heard)})
				if closes:
					items.append({"at": entry.to[1], "until": entry.to[1], "color": entry.color,
						"text": "%d · Last day: %s" % [entry.to[1], entry.name], "sub": ""})
				if not opens and not closes and Calendar.covers(entry, season, 1) and Calendar.shows_in(entry, season):
					items.append({"at": 0, "until": last, "color": entry.color,
						"text": "All %s · %s%s" % [season_name.to_lower(), entry.name, hours], "sub": ""})
			Calendar.QUEST:
				if not season in entry.seasons:
					continue
				items.append({"at": last + 1, "until": last, "color": entry.color,
					"text": "%s has something for you in %s" % [QuestLog._who_and_where(entry.quest_giver) if entry.has("quest_giver") else entry.name, season_name.to_lower()],
					"sub": ""})
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	return items


static func _with_heard(text: String, heard: String) -> String:
	if heard == "":
		return text
	var told := "%s%s." % [heard.substr(0, 1).to_upper(), heard.substr(1)]
	return "%s %s" % [text, told] if text != "" else told


## A line with a small swatch of [param swatch] in front of it, the colour
## its mark has on the grid.
func _swatch_line(text: String, swatch: Color, color := UiInk.TEXT) -> void:
	_line(text, color, INDENT)
	var label := _body.get_child(_body.get_child_count() - 1) as Label
	var box := ColorRect.new()
	box.name = "Badge"
	box.color = swatch
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size = Vector2(6, 6)
	box.position = Vector2(2, CHECK_TOP + 2)
	label.add_child(box)


## How the photograph album (Photos) is coming along, once you have the
## camera; the prints themselves are in the album.
func _photographs() -> void:
	if not Photos.has_camera():
		return
	_heading("Photographs: %d of %d on Ansel's list" % [Photos.listed_count(), Photos.SHOT_LIST.size()])
	var parts := PackedStringArray()
	for group: String in Photos.GROUPS:
		parts.append("%s %d of %d" % [group, Photos.listed_in(group), Photos.in_group(group).size()])
	var keys := MenuInput.button(get_tree(), "F, then Tab", "RB, then Y")
	_line("%s. %d %s in the album: raise the camera and open it (%s)." % [", ".join(parts), Photos.album.size(),
		"print" if Photos.album.size() == 1 else "prints", keys], DIM)


## The night sky (Stargazing): programs you've been to, what Dara told you
## on the field, and the sky readings, by place.
func _night_sky() -> void:
	if Stargazing.attended == 0 and Stargazing.readings.is_empty() and not QuestLog.active.has("dara_dark_sky"):
		return
	_heading("Night sky: %d %s" % [Stargazing.attended, "program" if Stargazing.attended == 1 else "programs"])
	if Stargazing.attended == 0:
		_line("Dara Whitlow's program meets at the Welcome Center at 9 PM, mid-spring to mid-fall.", DIM)
	for text: String in Stargazing.lore_heard:
		_check_line(true, text, UiInk.BLUE)
	var lines := Stargazing.journal_lines()
	if lines.is_empty() and not QuestLog.active.has("dara_dark_sky") and not QuestLog.is_completed("dara_dark_sky"):
		return
	_line("Sky readings (mag/arcsec², higher is darker; 22 is a pristine sky):", DIM)
	for site: String in Stargazing.SITES:
		var done := Stargazing.readings.has(site) or Stewardship.is_done(site)
		var mag: float = float(Stargazing.readings[site].mag) if Stargazing.readings.has(site) else float(Stargazing.SITES[site].base)
		_check_line(done, Stargazing.reading_line(site, mag) if done else "%s: not yet read" % Stargazing.SITES[site].name, DONE)


## Everyone you've helped on a rescue call (Rescues), newest first.
func _rescue_log() -> void:
	if not Rescues.on_team() and Rescues.count() == 0:
		return
	_heading("Rescue log: %d %s helped" % [Rescues.count(), "person" if Rescues.count() == 1 else "people"])
	if Rescues.count() == 0:
		_line("Talk to Jo at the Camp 4 rescue site in the mornings. Some days the radio calls for help.", DIM)
		return
	for i in range(Rescues.history.size() - 1, -1, -1):
		var entry: Dictionary = Rescues.history[i]
		var call := Rescues.get_call(entry.id)
		if call.is_empty():
			continue
		_check_line(true, "%s · %s" % [call.title, call.who], DONE)
		_sub(call.done)


## The guidebook's tick list: every route, its grade, the gear it needs, and
## whether you've topped it out. A * marks the routes the main story needs.
func _guidebook() -> void:
	if not QuestLog.has_guidebook():
		_heading("Guidebook")
		_line("You don't have one yet. The Mountain Shop in Curry Village sells them.", DIM)
		# what you've climbed without one still goes in the log
		for route in Guidebook.routes():
			if Achievements.sends.has(route.id):
				_check_line(true, "%s  %s" % [route.display_name, route.grade], DONE)
				_sub(_send_record(route.id))
		return
	_heading("Guidebook: tick list (%d of %d)" % [Guidebook.ticked_count(), Guidebook.routes().size()])
	var hardest := Guidebook.hardest_tick()
	_line("Hardest grade: %s (%s). The Nose, climbed free, is 5.13." % [Guidebook.yds_label(hardest.grade), hardest.display_name] if hardest
		else "Grades run from 5.5 (a ladder with good holds) to 5.13 (the Nose, climbed free).", DIM)
	for line in WallWeather.guidebook_lines():
		_line(line, DIM)
	var chapter := ""
	for entry in Guidebook.entries():
		var route: RouteData = entry.route
		if route.guide_chapter != chapter:
			chapter = route.guide_chapter
			_line(chapter.to_upper(), DIM)
		var star := " *" if entry.main else ""
		var medal := Achievements.medal(route.id)
		var medal_text := "  · %s" % Achievements.MEDALS[medal] if entry.ticked and medal > 0 else ""
		_check_line(entry.ticked, "%s%s  %s%s" % [route.display_name, star, route.grade, medal_text], DONE if entry.ticked else UiInk.TEXT)
		if entry.ticked:
			var record := _send_record(route.id)
			if medal < Achievements.GOLD:
				record += (" " if record != "" else "") + "Next: %s" % Achievements.next_medal_text(route, medal)
			if record != "":
				_sub(record)
		if not entry.ticked:
			var need: String = Guidebook.gear_text(route)
			if entry.ready:
				_sub("Needs %s. You're ready." % need)
			else:
				var missing := ", ".join(entry.missing)
				_sub("Needs %s." % need if missing == need else "Needs %s. Still missing: %s." % [need, missing])


## A route's record from the collection log: how often you've sent it, your
## cleanest and fastest go, and the day of the first ("" if none).
func _send_record(route_id: String) -> String:
	if not Achievements.sends.has(route_id):
		return ""
	var entry: Dictionary = Achievements.sends[route_id]
	var times := int(entry.count)
	var facts := PackedStringArray(["sent once" if times == 1 else "sent %d times" % times])
	var falls := int(entry.falls)
	if falls == 0:
		facts.append("no falls")
	elif falls > 0:
		facts.append("fewest falls %d" % falls)
	var fastest := Achievements.time_text(int(entry.minutes))
	if fastest != "":
		facts.append("fastest %s" % fastest)
	var text := ", ".join(facts)
	return "%s%s." % [text.left(1).to_upper(), text.substr(1)]


## The history of Yosemite climbing, an era at a time as the people who lived
## it tell you (ClimbHistory), each with its routes from your book.
func _climb_history() -> void:
	if not QuestLog.has_guidebook():
		return
	var eras := ClimbHistory.told()
	_heading("Climbing history (%d of %d)" % [eras.size(), ClimbHistory.ERAS.size()])
	if eras.is_empty():
		_line("Firefall Slab is today's climbing school. The rest of your book climbs through the Valley's history, and the people who made it will tell you about it.", DIM)
		return
	for era: Dictionary in eras:
		_line("%s, %s" % [era.title, era.years], DONE)
		_sub(era.text)
		var names := PackedStringArray()
		for route_id: String in era.routes:
			var route := _route(route_id)
			if route != null:
				names.append(route.display_name + (" (ticked)" if QuestLog.has_climbed(route_id) else ""))
		if not names.is_empty():
			_sub("In your book: " + ", ".join(names))
	if eras.size() < ClimbHistory.ERAS.size():
		_line("More of the story waits further up your book.", DIM)


func _route(route_id: String) -> RouteData:
	for route: RouteData in Guidebook.routes():
		if route.id == route_id:
			return route
	return null


## Perks: what people and experience have taught you. Earned ones show their
## effect and a line of history; the rest show how to earn them.
func _perks() -> void:
	_heading("Perks: what the Valley taught you (%d of %d)" % [Perks.earned.size(), Perks.PERKS.size()])
	for perk: Dictionary in Perks.PERKS:
		if Perks.has(perk.id):
			_line("%s: %s" % [perk.name, perk.effect], DONE)
			_sub(perk.flavor + (" (Placeholder pending tribal review.)" if perk.get("review", false) else ""))
		else:
			var p := Perks.progress(perk)
			var count := " (%d of %d)" % [p[0], p[1]] if p[1] > 1 else ""
			_check_line(false, "%s: %s%s" % [perk.name, perk.how, count], DIM)


# ---------------------------------------------------------------- the Quests tab

## The quests you can follow on the map from here, the main story first,
## each with its target (QuestTarget): [{quest, region}].
func followable() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen := {}
	var quests: Array[QuestData] = []
	for target: Dictionary in QuestTarget.all():
		# the followed side story keeps its own place in the list below,
		# or [E] would bounce between two of them
		if target.what != "side":
			quests.append(target.quest)
	for quest: QuestData in QuestLog.QUESTS:
		if QuestLog.active.has(quest.id):
			quests.append(quest)
	for quest: QuestData in quests:
		if seen.has(quest.id):
			continue
		seen[quest.id] = true
		var target := QuestTarget.for_quest(quest)
		if target.is_empty() or MapFog.region_lonlat(str(target.region)) == Vector2.INF:
			continue
		out.append({"quest": quest, "region": str(target.region)})
	return out


## The quest you follow on the map now, or null.
func _following() -> QuestData:
	if str(MapFog.tracked.get("kind", "")) != "quest":
		return null
	return QuestLog.get_quest(str(MapFog.tracked.get("id", "")))


## [E] on the Quests tab: follow the next quest on the map (the main story
## first), and after the last one, nothing. The pointer on screen and the
## park map's route lead the way.
func follow_next() -> void:
	var list := followable()
	if list.is_empty():
		return
	var now := _following()
	var index := -1
	for i in list.size():
		if now != null and list[i].quest.id == now.id:
			index = i
	var hud := get_tree().get_first_node_in_group("hud")
	if index + 1 >= list.size():
		MapFog.untrack()
		Sound.play("ui_back", -4.0)
		if hud and hud.has_method("show_message"):
			hud.show_message("Not following anything on the map.")
	else:
		var pick: Dictionary = list[index + 1]
		var at := MapFog.region_lonlat(pick.region)
		MapFog.track({"kind": "quest", "id": pick.quest.id, "label": pick.quest.title, "lonlat": at, "region": pick.region})
		Sound.play("ui_select", -4.0)
		if hud and hud.has_method("show_message"):
			hud.show_message("Following %s: %s." % [pick.quest.title, MapFog.region_name(pick.region)])
	_refresh()


func _quests_page() -> void:
	# The trunk: the search for the lost Guardian (StoryTree).
	_heading("The Lost Guardian")
	# which chapter of the story this is (Chapters)
	_sub(Chapters.heading_now(get_tree()))
	var main := QuestLog.main_objective()
	var trunk := _trunk_step(main)
	if not trunk.is_empty():
		_quest_card(trunk.quest, trunk.objective)
	elif not QuestLog.has_guidebook():
		_line("Pick up a climbing guidebook at the Mountain Shop in Curry Village.")
	elif QuestLog.final_entry_pending():
		_line("The Last Page: talk to Galen Clark and write your entry.")
	elif QuestLog.is_completed(QuestLog.GUARDIAN_YEAR_QUEST):
		_line("You found the lost Guardian, and gave the Valley a year of work. It's still open.", DIM)
	elif QuestLog.is_completed(QuestLog.FINALE_QUEST):
		_line("You found the lost Guardian. The Valley is still open.", DIM)
	if QuestLog.is_completed(QuestLog.LAST_PAGE_QUEST) and QuestLog.final_entry >= 0 and not QuestLog.is_completed(QuestLog.FINALE_QUEST):
		_line("You've written your last page. It's in the Journal.", DIM)
	# The cave behind the Ahwahnee, as the story tells it (no tally: the
	# leads are on the Journal's case board).
	var cave := StoryTree.cave_story()
	for i in cave.size():
		var entry: Dictionary = cave[i]
		_line(entry.text, DONE if entry.done else DIM, 0 if i == 0 else INDENT)

	# The branches, each with its own next step.
	var shown: Array[QuestData] = []
	if not trunk.is_empty():
		shown.append(trunk.quest)
	for branch: Dictionary in StoryTree.BRANCHES:
		var progress := StoryTree.progress(branch.id)
		if progress.y == 0:
			continue
		var next := StoryTree.next_step(branch.id)
		# Before Clark's Register, only a branch you've already started.
		var started: bool = progress.x > 0 or (not next.is_empty() and QuestLog.active.has(next.quest.id)) \
			or (branch.id == "naturalist" and QuestLog.is_unlocked(Herbarium.ABILITY)) \
			or (branch.id == "camera" and Photos.has_camera())
		if not QuestLog.is_completed("clark_register") and not started:
			continue
		if not next.is_empty() and next.quest in shown:
			continue
		var count := "%d of %d" % [progress.x, progress.y]
		if branch.id == "naturalist":
			count = "%d of %d plants" % [Herbarium.count(), Herbarium.total()]
		_heading("%s (%s)" % [branch.name, count])
		if next.is_empty():
			_line("Every story on this branch is done.", DIM)
			continue
		_quest_card(next.quest, next.objective)
		shown.append(next.quest)
	if trunk.is_empty() and not main.is_empty() and not main.quest in shown:
		shown.append(main.quest)

	# After the finale, the Guardian's Year: a season's work at a time.
	var year := QuestLog.guardian_objective()
	if not year.is_empty():
		if QuestLog.is_unlocked("guardian_year"):
			_heading("The Guardian's Year, come round again")
		else:
			_heading("The Guardian's Year (%d of 4 seasons)" % _seasons_of_work())
		_quest_card(year.quest, year.objective)

	if not year.is_empty():
		shown.append(year.quest)
	var open: Array[QuestData] = []
	for quest: QuestData in QuestLog.QUESTS:
		if QuestLog.active.has(quest.id) and not quest in shown:
			open.append(quest)
	_heading("Open quests (%d)" % open.size())
	if open.is_empty():
		_line("No open quests. Talk to people around the Valley.", DIM)
	for quest in open:
		_quest_card(quest, QuestLog.objective_text(quest))

	# The notes you took down from the Camp 4 bulletin board.
	var notes := BoardRequests.open_notes()
	if not notes.is_empty():
		_heading("Notes from the Camp 4 board (%d)" % notes.size())
		for entry: Dictionary in notes:
			_note_card(entry)

	# A rescue call underway, from the Camp 4 rescue site (Jo's first one
	# is her quest, above).
	var call := Rescues.active_call()
	if not call.is_empty() and not QuestLog.active.has(Rescues.FIRST_QUEST):
		_heading("Rescue call")
		_rescue_card(call)

	# Who has something for you, as on a help-wanted board.
	var asking: Array[CharacterData] = []
	for character: CharacterData in QuestLog.CHARACTERS + QuestLog.STAFF:
		var offer: QuestData = QuestLog.available_from(character.id)
		# the main story's and the press book's next steps are already shown above
		if offer != null and not offer in shown:
			asking.append(character)
	if not asking.is_empty():
		_heading("Looking for help (%d)" % asking.size())
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 10)
		flow.add_theme_constant_override("v_separation", 4)
		flow.custom_minimum_size.x = _line_width
		for character in asking:
			var who := HBoxContainer.new()
			who.add_theme_constant_override("separation", 4)
			who.add_child(_face(character.display_name, 24))
			var name_label := Label.new()
			var home := Memorials.home_of(character)
			name_label.text = character.display_name + ("  · %s" % home if home != "" else "")
			name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			who.add_child(name_label)
			flow.add_child(who)
		_body.add_child(flow)


## The trunk's step now, as {"quest", "objective"}: a trunk quest under way,
## or one Clark would start with you, or the main line's step when it's a
## trunk quest (the last page, the finale). {} when the trunk is waiting on
## its branches.
func _trunk_step(main: Dictionary) -> Dictionary:
	if not main.is_empty() and StoryTree.is_trunk(main.quest.id):
		return main
	for id: String in StoryTree.TRUNK:
		var quest := QuestLog.get_quest(id)
		if quest == null:
			continue
		if QuestLog.active.has(id):
			return {"quest": quest, "objective": QuestLog.objective_text(quest)}
		if not QuestLog.is_completed(id) and QuestLog.available_from(quest.giver) == quest:
			return {"quest": quest, "objective": "Talk to %s" % QuestLog._who_and_where(quest.giver)}
	return {}


## A board note as a card, like a quest's: who pinned it up, what it says,
## and how you're getting on.
func _note_card(entry: Dictionary) -> void:
	var note: Dictionary = entry.note
	var giver := QuestLog.get_character(note.giver)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(_face(giver.display_name if giver else "", 32))
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := Label.new()
	title.text = "\"%s\"" % note.text
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = _line_width - 56
	title.add_theme_color_override("font_color", HEADING)
	words.add_child(title)
	var objective := Label.new()
	objective.text = BoardRequests.objective(entry)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective.custom_minimum_size.x = _line_width - 56
	objective.add_theme_color_override("font_color", DONE if entry.have >= int(note.count) else DIM)
	words.add_child(objective)
	row.add_child(words)
	_add_card(row)


## How many of the Guardian's Year's four seasons of work are done.
func _seasons_of_work() -> int:
	return QuestLog.QUESTS.filter(func(q: QuestData) -> bool:
		return q.guardian_line and q.id != QuestLog.GUARDIAN_YEAR_QUEST and QuestLog.is_completed(q.id)).size()


## The rescue call underway, as a card with Jo's face: what came over the
## radio, and what to do next.
func _rescue_card(call: Dictionary) -> void:
	var lead := QuestLog.get_character(Rescues.LEAD)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(_face(lead.display_name if lead else "", 32))
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := Label.new()
	title.text = "%s  · %s" % [call.title, call.place]
	title.add_theme_color_override("font_color", HEADING)
	words.add_child(title)
	var step := Label.new()
	step.text = Rescues.objective() + " The team takes over at %d PM." % (Rescues.NIGHTFALL - 12)
	step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	step.custom_minimum_size.x = _line_width - 56
	words.add_child(step)
	row.add_child(words)
	_add_card(row)


## "Where: Tenaya Lake" under a quest's next step, when that step happens
## somewhere other than with the giver and the step's own words don't already
## name the place. "" otherwise.
func _where_line(quest: QuestData, objective: String) -> String:
	var target := QuestTarget.for_quest(quest)
	if target.is_empty() or str(target.get("where", "")) != "step":
		return ""
	var name := MapFog.region_name(str(target.region))
	if name == "" or name == str(target.region) or objective.containsn(name):
		return ""
	return "Where: %s" % name


## A quest as a card: the face of whoever gave it, its title, and what to do
## next.
func _quest_card(quest: QuestData, objective: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var giver := QuestLog.get_character(quest.giver)
	row.add_child(_face(giver.display_name if giver else "", 32))
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# the quest's name in gold; who gave it and whether it's on your map
	# after it, quieter, so the name reads first
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 0)
	var title := Label.new()
	title.text = quest.title
	title.add_theme_color_override("font_color", HEADING)
	top.add_child(title)
	var about := Label.new()
	about.text = "  · from %s" % giver.display_name if giver else ""
	var followed := _following()
	if followed != null and followed.id == quest.id:
		about.text += "  · on your map"
	about.add_theme_color_override("font_color", DIM)
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	about.clip_text = true
	about.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(about)
	words.add_child(top)
	var step := Label.new()
	step.text = objective
	step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	step.custom_minimum_size.x = _line_width - 56
	words.add_child(step)
	var where := _where_line(quest, objective)
	if where != "":
		var place := Label.new()
		place.text = where
		place.add_theme_color_override("font_color", DIM)
		place.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		place.custom_minimum_size.x = LINE_WIDTH - 56
		words.add_child(place)
	row.add_child(words)
	_add_card(row)


## Wraps a quest, note or rescue row inside a recessed dark-wood card.
func _add_card(content: Control) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _card_style)
	card.custom_minimum_size.x = _line_width
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	card.add_child(content)
	_body.add_child(card)
	var gap := Control.new()
	gap.custom_minimum_size.y = 3
	_body.add_child(gap)


## A small framed portrait of [param speaker] (blank if they have none).
func _face(speaker: String, side: int) -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", MenuInput.portrait_frame(2.0 if side <= 24 else 3.0))
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var face := Portraits.for_speaker(speaker)
	if face != null:
		# the same warm wash every portrait sits on (Portraits.backdrop)
		var wash := TextureRect.new()
		wash.texture = Portraits.backdrop("", side)
		wash.custom_minimum_size = Vector2(side, side)
		wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		frame.add_child(wash)
	var picture := TextureRect.new()
	picture.texture = face
	picture.custom_minimum_size = Vector2(side, side)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# shown smaller than it is painted, so smoothed down
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	frame.add_child(picture)
	return frame


# ---------------------------------------------------------------- the Press Book tab

## The press book: every plant as a slot, grouped by where it grows. A plant
## not yet pressed is a shadow, and says where and when to look for it.
func _press_page() -> void:
	if not Herbarium.has_press():
		_heading("Press book")
		_line("You don't have a plant press yet. Enid Michael keeps the wildflower garden at the Museum in Yosemite Village.", DIM)
		return
	var by_hub := {}
	for plant: Dictionary in Herbarium.PLANTS:
		var hub: String = Herbarium.hubs_of(plant)[0]
		if not by_hub.has(hub):
			by_hub[hub] = []
		by_hub[hub].append(plant)
	for hub: String in by_hub:
		var pages: Array[Dictionary] = []
		var found := 0
		for plant: Dictionary in by_hub[hub]:
			found += int(Herbarium.has(plant.id))
			pages.append(_pressed(plant))
		var place: String = Herbarium.HUB_NAMES.get(hub, hub)
		_begin_chapter(HUB_CHAPTERS.get(hub, place.capitalize()))
		_slot_section("%s (%d of %d)" % [place[0].to_upper() + place.substr(1), found, pages.size()], pages, "")
	_begin_chapter("Notes")
	var rare := Herbarium.rare_count(Herbarium.RARE)
	var very_rare := Herbarium.rare_count(Herbarium.VERY_RARE)
	_heading("Pressed: %d of %d" % [Herbarium.count(), Herbarium.total()])
	_line("Rare finds: %d of %d, %d of %d of them very rare. Rare plants glint gold." % [rare[0], rare[1], very_rare[0], very_rare[1]], DIM)
	_transect(true)
	_heading("The lost Guardian")
	var clues := Herbarium.clues()
	if clues.is_empty():
		_line("The old sheets in the press are labeled \"Collected for the Guardian of Yosemite.\" Nobody knows who that was.", DIM)
	for clue in clues:
		_line(clue)


## The plant under the Press Book's cursor, if it's one you've pressed ("" if not).
func chosen_pressing() -> String:
	if _tab != Tab.PRESS or _cursor < 0 or _cursor >= _slot_items.size():
		return ""
	var item := _slot_items[_cursor]
	return str(item.get("plant_id", "")) if not item.get("dim", false) else ""


## Opens the chosen plant's herbarium sheet, big (PressingSheet); Left/Right
## there turn through the rest you've pressed, in book order.
func open_pressing() -> PressingSheet:
	var id := chosen_pressing()
	if id == "":
		return null
	var ids: Array[String] = []
	for item in _slot_items:
		if not item.get("dim", false) and str(item.get("plant_id", "")) != "":
			ids.append(item.plant_id)
	var sheet := PressingSheet.open_for(get_tree(), id, ids)
	sheet.closed.connect(_refresh_hints)
	return sheet


## What a slot shows for [param plant]: its name and drawing, and either its
## natural history and where you found it, or where and when to look.
func _pressed(plant: Dictionary) -> Dictionary:
	if not Herbarium.has(plant.id):
		return {"name": plant.name, "count": 1, "icon": Herbarium.icon(plant.id), "facts": "%s · not yet pressed" % Herbarium.rarity_name(plant),
			"description": "Look in: " + Herbarium.hint(plant), "dim": true, "plant_id": plant.id}
	var entry: Dictionary = Herbarium.pressed[plant.id]
	var found: String = " Found at %s." % entry.where if str(entry.get("where", "")) != "" else ""
	return {"name": plant.name, "count": 1, "icon": Herbarium.icon(plant.id), "facts": "%s · %s" % [plant.latin, Herbarium.rarity_name(plant)],
		"description": "%s%s %s" % [plant.note, found, Naturalist.zone_line(plant.id)], "dim": false, "plant_id": plant.id}


## The life zones, foothills to the passes, with how many of each zone's
## plants (or animals) you have: Grinnell's transect up the Merced and
## the Tuolumne, kept as a running tally.
func _transect(plants: bool) -> void:
	_heading("Up the transect: the life zones")
	for zone: Dictionary in Naturalist.ZONES:
		var got: Array[int] = Naturalist.plants_in(zone.id) if plants else Naturalist.animals_in(zone.id)
		_line("%s (%s), %s: %d of %d" % [zone.name, zone.now, zone.feet, got[0], got[1]], DIM if got[0] < got[1] else DONE)


# ---------------------------------------------------------------- the Wildlife tab

## The wildlife journal: every animal in the field log as a slot, by group.
## One not yet found is a shadow of itself, and says where and when to look.
func _wildlife_page() -> void:
	for chapter: Array in WILDLIFE_CHAPTERS:
		_begin_chapter(chapter[0])
		for group: String in chapter[1]:
			var pages: Array[Dictionary] = []
			for animal: Dictionary in FieldLog.in_group(group):
				pages.append(_logged(animal))
			_slot_section("%s (%d of %d)" % [FieldLog.GROUP_NAMES[group], FieldLog.count_in(group), FieldLog.total_in(group)], pages, "")
		if chapter[1] == ["fish"]:
			_line("Landed: %d fish of %d %s." % [Achievements.fish_count(), Achievements.fish.size(), "kind" if Achievements.fish.size() == 1 else "kinds"]
				if Achievements.fish_count() > 0 else "Greg at Curry Village knows every hole on the Merced.", DIM)
	_begin_chapter("Notes")
	_heading("Field log: %d of %d animals" % [FieldLog.count(), FieldLog.total()])
	if FieldLog.count() == FieldLog.total():
		_line("Every animal in the book. The Valley's naturalists would be proud.", DONE)
	else:
		_line("Walk up slowly to get a good look; running scares things off. Stand still a while to listen.", DIM)
	_transect(false)


## What a slot shows for [param animal]: its picture, and either its
## natural history and where you found it, or where and when to look.
func _logged(animal: Dictionary) -> Dictionary:
	var how: String = {"seen": "seen", "heard": "heard", "caught": "caught on a fly rod"}.get(animal.how, "")
	if not FieldLog.has(animal.id):
		return {"name": "%s (not yet %s)" % [animal.name, how], "count": 1, "icon": FieldLog.icon(animal.id),
			"facts": FieldLog.seasons_text(animal.seasons), "description": "Look: " + animal.hint, "dim": true}
	var entry: Dictionary = FieldLog.seen[animal.id]
	var found: String = " First %s at %s." % [how, entry.where] if str(entry.get("where", "")) != "" else ""
	if Achievements.fish.has(animal.id):
		found += " " + _catch_line(animal.id)
	return {"name": animal.name, "count": 1, "icon": FieldLog.icon(animal.id),
		"facts": "%s · %s" % [animal.latin, FieldLog.seasons_text(animal.seasons)],
		"description": "%s%s %s" % [animal.note, found, Naturalist.zone_line(animal.id)], "dim": false}


## A fish's catch record ("Landed 3, the biggest 16 in, 1 trophy.").
func _catch_line(fish_id: String) -> String:
	var entry: Dictionary = Achievements.fish[fish_id]
	var line := "Landed %d" % int(entry.count)
	if int(entry.biggest) > 0:
		line += ", the biggest %d in" % int(entry.biggest)
	if int(entry.trophies) > 0:
		line += ", %d %s" % [int(entry.trophies), "trophy" if int(entry.trophies) == 1 else "trophies"]
	return line + "."


# ---------------------------------------------------------------- the Logbook tab

## The collection log in four chapters: climbs, places, views, and the
## achievements and perks earned along the way.
func _logbook_page() -> void:
	_begin_chapter("Climbs")
	_guidebook()
	_summits()
	_climb_history()
	_begin_chapter("Places")
	_places_found()
	_landmarks_log()
	_high_sierra_camps()
	_registers()
	_rock_notes()
	_blazes()
	_finds()
	_begin_chapter("Views")
	_vistas_seen()
	_sketchbook()
	_photographs()
	_begin_chapter("Honors")
	_achievements()
	_perks()


## Every achievement by group: earned ones ticked, the rest with how to earn
## them and how far along you are.
func _achievements() -> void:
	_heading("Achievements: %d of %d" % [Achievements.count(), Achievements.total()])
	for group: String in Achievements.GROUPS:
		_line(group.to_upper(), DIM)
		for achievement: Dictionary in Achievements.ACHIEVEMENTS:
			if achievement.group != group:
				continue
			if Achievements.has(achievement.id):
				_check_line(true, "%s · %s" % [achievement.name, achievement.how], DONE)
				continue
			var p := Achievements.progress(achievement)
			# (no running count on the big hidden sets: "3 of 308" reads as a chore)
			var count := " (%d of %d)" % [p[0], p[1]] if p[1] > 1 and p[1] <= MAX_SHOWN_TOTAL else ""
			_check_line(false, "%s · %s%s" % [achievement.name, achievement.how, count], DIM)


## Places discovered, area by area (Discoveries): how many of each area's
## places you've walked to, and the names of those you have.
func _places_found() -> void:
	_heading("Places discovered: %d" % Discoveries.count())
	var areas: Dictionary = {}
	for place: Dictionary in Discoveries.places():
		var area: Array = areas.get_or_add(place.region, [0, 0, PackedStringArray()])
		area[1] += 1
		if Discoveries.is_found(place.key):
			area[0] += 1
			area[2].append(place.name)
	var any := false
	for region_id: String in areas:
		var area: Array = areas[region_id]
		if area[0] == 0:
			continue
		any = true
		var names: PackedStringArray = area[2]
		_check_line(area[0] == area[1], "%s (%d of %d)" % [names[0], area[0], area[1]] + (": " + ", ".join(names.slice(1)) if names.size() > 1 else ""),
			DONE if area[0] == area[1] else DIM)
	if not any:
		_line("Walk somewhere new and it goes in here. From a high lookout the whole Valley shows on your area map.", DIM)


## The five High Sierra Camps (HighSierraStory), in loop order from
## Tuolumne: slept at, walked into, or still ahead, with their height.
func _high_sierra_camps() -> void:
	_heading("High Sierra Camps: slept at %d of %d" % [HighSierraStory.stayed_count(), HighSierraStory.FALLBACK.size()])
	if HighSierraStory.visited_count() == 0:
		_line("Five canvas camps a day's walk apart, out of Tuolumne Meadows. The mule strings that keep them leave the Tuolumne stables in the morning.", DIM)
		return
	for entry: Dictionary in HighSierraStory.camps():
		var feet := "{0},{1}".format([int(entry.elevation_ft) / 1000, "%03d" % (int(entry.elevation_ft) % 1000)])
		var how := "slept here" if HighSierraStory.has_stayed(entry.id) else ("walked in" if HighSierraStory.has_visited(entry.id) else "not yet")
		_check_line(HighSierraStory.has_stayed(entry.id), "%s · %s ft · %s · %s" % [entry.name, feet, entry.note, how],
			DONE if HighSierraStory.has_stayed(entry.id) else DIM)
	if HighSierraStory.walked_unbroken():
		_line("All five in one go: a gold star on Mary's map.", HEADING)


## The vistas you've taken in (Vistas), with the peak-finder's stamp.
func _vistas_seen() -> void:
	_heading("Vistas taken in: %d of %d" % [Vistas.count(), Vistas.total()])
	if Vistas.count() == 0:
		_line("Somewhere high, with the land spread out below: stop and take in the view, and the names of what you see go on your map.", DIM)
		return
	for vista: Dictionary in Vistas.all():
		if Vistas.is_surveyed(vista.id):
			_check_line(true, str(vista.title) + (" · named the peak" if Vistas.is_named(vista.id) else ""), DONE)


## The Landmark log (Landmarks): only what you've sighted or walked to, like
## a sketchbook. Sighted: where from, and how it looks far off. Walked to:
## the naturalist's note.
func _landmarks_log() -> void:
	_heading("Landmarks: %d sighted, %d walked to" % [Landmarks.known_count(), Landmarks.visited_count()])
	if Landmarks.known_count() == 0:
		_line("The big walls, domes, peaks and falls go in here once you've seen them from a vista, and get a page of their own once you've walked to them.", DIM)
		return
	for landmark: Dictionary in Landmarks.all():
		if Landmarks.is_visited(landmark.id):
			_check_line(true, str(landmark.name), DONE)
			_sub(str(landmark.note))
		elif Landmarks.is_sighted(landmark.id):
			_check_line(false, "%s · seen from %s" % [landmark.name, Landmarks.sighted[landmark.id]], DIM)
			_sub(str(landmark.get("seen", "")))


## Summit registers and benchmarks signed (Challenges), and what the next
## few signatures earn.
func _registers() -> void:
	var signed := Challenges.signed_count()
	_heading("Registers signed: %d" % signed)
	if signed == 0:
		_line("Summit registers, survey benchmarks and lookout logbooks wait in high places. Sign them.", DIM)
		return
	for register: Dictionary in Challenges.registers():
		if Challenges.is_signed(register.id):
			_check_line(true, "%s · %s" % [register.title, _area_name(register.region)], DONE)
	var next := Challenges.next_milestone()
	if not next.is_empty():
		_line("Sign %d more for %s." % [int(next.count) - signed, Challenges.milestone_text(next)], DIM)


## Sketches made at the right place and time (Challenges), and hints for
## spots you've stood at too early or too late.
func _sketchbook() -> void:
	_heading("Sketchbook: %d" % Challenges.sketched_count())
	for sketch: Dictionary in Challenges.sketches():
		if Challenges.is_sketched(sketch.id):
			_check_line(true, "%s · %s" % [sketch.title, _area_name(sketch.region)], DONE)
			_sub(str(sketch.text))
		elif Challenges.is_tried(sketch.id):
			_check_line(false, "%s · %s" % [sketch.title, str(sketch.early)], DIM)
	if Challenges.sketched_count() == 0 and Challenges.tried_count() == 0:
		_line("Some views are worth drawing, if you're there at the right hour. Look for a flat rock to sit on.", DIM)


## Rock notes (RockNotes): each feature you've knelt and looked at, with
## what it is and how it got that way. Nothing about the ones still out there.
func _rock_notes() -> void:
	_heading("Rock notes: %d" % RockNotes.count())
	if RockNotes.count() == 0:
		_line("The rock tells how this place was made: a shine on a slab, a boulder sitting where it doesn't belong. Kneel and look closely.", DIM)
		return
	for note: Dictionary in RockNotes.all():
		if RockNotes.is_noted(note.id):
			var kind: Dictionary = RockNotes.KINDS.get(str(note.kind), {})
			_check_line(true, "%s · %s · %s" % [note.title, kind.get("name", ""), _area_name(note.region)], DONE)
			_sub(str(note.text))


## Old marks on trees (Blazes): each one looked at, with what it says. The
## page only opens once you've found one or Hodges has asked you to look.
func _blazes() -> void:
	if Blazes.count() == 0 and not QuestLog.active.has(Blazes.FIRST) and not QuestLog.is_completed(Blazes.FIRST):
		return
	_heading("Blazes: %d of %d" % [Blazes.count(), Blazes.total()])
	if Blazes.count() == 0:
		_line("A T cut in the bark at a rider's eye height, the edges grown over. Look along the old trails, a little off the new ones.", DIM)
		return
	for blaze: Dictionary in Blazes.all():
		if Blazes.is_found(blaze.id):
			_check_line(true, "%s · %s · %s" % [blaze.title, Blazes.KINDS[str(blaze.kind)].name, _area_name(blaze.region)], DONE)
			_sub(Blazes.text_of(blaze))


## The Happenings you've seen through (Happenings), area by area: the
## ones seen by name, and how many more each area has.
func _happenings_seen() -> void:
	_heading("Happenings: %d of %d" % [Happenings.count(), Happenings.total()])
	if Happenings.count() == 0:
		_line("Things go on around the park that no quest sends you to. Wander, and see what's up.", DIM)
	# what seeing more of them earns, with how far along you are
	for perk: Dictionary in Perks.PERKS:
		if Perks.has(perk.id) or str(perk.unlock.get("stat", "")) != "happenings":
			continue
		var p := Perks.progress(perk)
		_check_line(false, "Toward %s: %d of %d" % [perk.name, p[0], p[1]], DIM)
	if Happenings.count() == 0:
		return
	var areas: Dictionary = {}
	for happening: Dictionary in Happenings.HAPPENINGS:
		var area: Array = areas.get_or_add(happening.region, [0, 0, PackedStringArray()])
		area[1] += 1
		if Happenings.has_seen(happening.id):
			area[0] += 1
			area[2].append(happening.title)
	for region_id: String in areas:
		var area: Array = areas[region_id]
		if area[0] == 0:
			continue
		var titles: PackedStringArray = area[2]
		_check_line(area[0] == area[1], "%s (%d of %d): %s" % [_area_name(region_id), area[0], area[1], ", ".join(titles)],
			DONE if area[0] == area[1] else DIM)


## Trail tales under way (TrailTales): who, and the last thing they said
## about where they were going, in their own words. Then anyone you've only
## heard of. Never a spot on the map.
func _on_the_trail() -> void:
	var going: Array[Dictionary] = []
	var rumored: Array[Dictionary] = []
	for tale: Dictionary in TrailTales.all_tales():
		if TrailTales.is_started(tale.id) and not TrailTales.is_finished(tale.id):
			going.append(tale)
		elif TrailTales.heard.has(tale.id) and not TrailTales.is_started(tale.id):
			rumored.append(tale)
	if going.is_empty() and rumored.is_empty():
		return
	_heading("On the trail")
	for tale: Dictionary in going:
		_check_line(false, "%s · %s" % [tale.title, TrailTales.who_of(tale.id)], UiInk.TEXT)
		_sub("\"%s\"" % TrailTales.lead_of(tale.id))
	for tale: Dictionary in rumored:
		_line("Heard on the trail: \"%s\"" % tale.hearsay, DIM)


## Trail stories told and people met out on the trail (TrailTales).
func _trail_stories() -> void:
	_heading("Trail stories: %d of %d" % [TrailTales.finished_count(), TrailTales.all_tales().size()])
	var any := false
	for tale: Dictionary in TrailTales.all_tales():
		if TrailTales.is_finished(tale.id):
			_check_line(true, "%s · %s" % [tale.title, tale.who], DONE)
			_sub(str(tale.ending))
			any = true
		elif TrailTales.is_started(tale.id):
			_check_line(false, "%s · %d of %d" % [tale.title, TrailTales.chapters_done(tale.id), tale.chapters.size()], DIM)
			any = true
	if not any:
		_line("Some of the people you meet out in the wilderness have a story to them. Stop and talk.", DIM)
	if TrailTales.met_count() > 0:
		_line("People met on the trail: %d of %d" % [TrailTales.met_count(), TrailTales.all_meetings().size()], DIM)


## Hidden finds off the paths (Finds): each area you've found one in, with
## how many of its finds you have and what they were, then a few rumors
## heard about finds in areas you've been to. Never a spot.
func _finds() -> void:
	_heading("Hidden finds: %d" % Finds.count())
	var areas: Dictionary = {}
	for find: Dictionary in Finds.all():
		var area: Array = areas.get_or_add(find.region, [0, 0, PackedStringArray()])
		area[1] += 1
		if Finds.is_found(find.id):
			area[0] += 1
			area[2].append(find.title)
	for region_id: String in areas:
		var area: Array = areas[region_id]
		if area[0] == 0:
			continue
		_check_line(area[0] == area[1], "%s (%d of %d): %s" % [_area_name(region_id), area[0], area[1], ", ".join(area[2])],
			DONE if area[0] == area[1] else DIM)
	var rumors := Finds.rumors()
	if Finds.count() == 0 and rumors.is_empty():
		_line("Things turn up off the beaten path: stuck gear at the foot of a wall, something left behind in the trees. Wander, and look closely.", DIM)
	for find: Dictionary in rumors:
		var how := "Noted: " if find.get("noted", false) else ("Seen: " if Finds.is_cache(find) else "Heard: ")
		_line(how + str(find.rumor), DIM)


## The summits you've stood on, highest first, and how to reach the rest.
func _summits() -> void:
	_heading("Summits: %d of %d" % [Achievements.summit_count(), Achievements.SUMMITS.size()])
	for summit: Dictionary in Achievements.SUMMITS:
		var title := "%s, %s ft" % [summit.name, _thousands(summit.feet)]
		if Achievements.on_summit(summit.id):
			var when := Achievements.day_text(int(Achievements.summits[summit.id].day))
			_check_line(true, title + (" · %s" % when if when != "" else ""), DONE)
			_sub(summit.note)
		else:
			_check_line(false, "%s · %s" % [title, summit.how], DIM)


## The gear in your bag, or on the rack at camp ([param at_camp]), as slots:
## cams a slot per size, each with its own colored icon.
static func gear_slots(at_camp: bool) -> Array[Dictionary]:
	var gear: Array[Dictionary] = []
	for item: GearData in Gear.GEAR:
		if item.generic:
			continue
		var n := Gear.cached_count(item.id) if at_camp else Gear.carried(item.id)
		var room := Gear.bulk(item.id)
		var facts := "Takes no room" if room == 0 else "Takes %d room" % room
		if n > 0:
			gear.append({"name": item.display_name, "count": n, "icon": item.icon, "facts": facts, "description": item.description})
	return gear


## 8842 -> "8,842".
static func _thousands(n: int) -> String:
	var text := str(n)
	return text if text.length() <= 3 else text.left(text.length() - 3) + "," + text.right(3)


# ---------------------------------------------------------------- the Backpack tab

func _backpack_page() -> void:
	var clothes: Array[Dictionary] = []
	for id: String in Wardrobe.owned():
		clothes.append(_wearable(id))
	if not clothes.is_empty():
		_slot_section("Clothes (%s to wear)" % MenuInput.button(get_tree(), "E", "A"), clothes, "")
	_slot_section("Gear bag (%d of %d room used)" % [Gear.bag_used(), Gear.bag_room()], gear_slots(false), "None yet.")
	if Gear.any_cached():
		_slot_section("On the gear rack at camp", gear_slots(true), "")

	var foods := FoodDB.edible_in_inventory()
	# the most filling first, then by name, so the best bite is at the top
	foods.sort_custom(func(a: String, b: String) -> bool:
		var ea := FoodDB.energy(a)
		var eb := FoodDB.energy(b)
		return ea > eb or (ea == eb and ItemDB.get_item(a).display_name < ItemDB.get_item(b).display_name))
	var meals: Array[Dictionary] = []
	for id in foods:
		meals.append(_carried(id))
	_slot_section("Food (%d energy)" % FoodDB.carried_energy(), meals, "Nothing ready to eat. Forage, or cook at a campfire.")

	# clothes are listed under Clothes, above
	var others := Inventory.items.keys().filter(func(id: String) -> bool: return ItemDB.get_item(id) != null and not foods.has(id) and not Wardrobe.is_wearable(id))
	others.sort_custom(func(a: String, b: String) -> bool: return ItemDB.get_item(a).display_name < ItemDB.get_item(b).display_name)
	var rest: Array[Dictionary] = []
	for id: String in others:
		rest.append(_carried(id))
	_slot_section("Forage and other things", rest, "Nothing yet.")

	var dishes: Array[Dictionary] = []
	for dish: String in Cooking.DISHES:
		if Cooking.knows_dish(dish):
			dishes.append(_cookbook_entry(dish))
	_slot_section("Cookbook (%d of %d dishes)" % [dishes.size(), Cooking.DISHES.size()], dishes,
		"Nothing yet. Put what you've gathered in the pot at a campfire and see what it makes.")

	if Granary.chuckahs_built > 0:
		_heading("Chuckah")
		_line("%d of %d acorns stored. They won't spoil." % [Granary.acorns, Granary.capacity])


## A Clothes slot: something you can wear (Wardrobe), and whether it's on.
func _wearable(id: String) -> Dictionary:
	var slot_name: String = Wardrobe.SLOTS[Wardrobe.WEARABLES[id].slot]
	var on := Wardrobe.is_worn(id)
	var facts := "wearing it" if on else slot_name.to_lower()
	if Wardrobe.is_shiny(id):
		facts = "shiny, one of a kind · " + facts
	var text := Wardrobe.description(id)
	if Wardrobe.perk_text(id) != "":
		text += "\n" + Wardrobe.perk_text(id)
	return {"name": Wardrobe.display_name(id), "count": 1, "icon": Wardrobe.icon(id), "wear": id, "worn": on,
		"facts": facts, "description": text}


## The wearable under the slot cursor on the Backpack, or "".
func _chosen_wearable() -> String:
	if _tab != Tab.BACKPACK or _cursor < 0 or _cursor >= _slot_items.size():
		return ""
	return str(_slot_items[_cursor].get("wear", ""))


## Puts on the wearable under the cursor, or takes it off if it's on.
func wear_chosen() -> void:
	var id := _chosen_wearable()
	if id == "":
		return
	var on := Wardrobe.toggle(id)
	Sound.play("ui_select" if on else "ui_back")
	var cursor := _cursor
	var scroll := _scroll.scroll_vertical
	_refresh()
	_cursor = clampi(cursor, 0, maxi(0, _slots.size() - 1))
	_refresh_cursor()
	_refresh_hints()
	_scroll.set_deferred("scroll_vertical", scroll)


## A Cookbook slot: a dish the pot has made, with the best you've cooked of it.
func _cookbook_entry(dish: String) -> Dictionary:
	var info: Dictionary = Cooking.DISHES[dish]
	var entry: Dictionary = Cooking.discovered[dish]
	return {"name": info.name, "count": 1, "icon": Cooking.dish_icon(dish),
		"facts": "best %d energy, keeps %d days, cooked %d time%s" % [entry.best, info.keeps, entry.made, "" if entry.made == 1 else "s"],
		"description": info.note}


## What a slot shows for carried item [param id]: its count, what it's worth
## as food, and how long it keeps.
func _carried(id: String) -> Dictionary:
	var item := ItemDB.get_item(id)
	var facts := PackedStringArray()
	if FoodDB.is_edible(id):
		facts.append("%d energy each" % FoodDB.energy(id))
	elif FoodDB.is_food(id):
		facts.append("not ready to eat")
	var days := Larder.days_left(id)
	if days == 1:
		facts.append("spoils tonight")
	elif days > 1:
		facts.append("keeps %d days" % days)
	elif FoodDB.is_food(id):
		facts.append("keeps")
	var reserved := Barter.reserved_note(id)
	if reserved != "":
		facts.append(reserved)
	return {"name": item.display_name, "count": Inventory.count(id), "icon": item.icon,
		"facts": ", ".join(facts), "description": item.description}


## A heading and a wrapping row of slots, or [param empty] when there are none.
func _slot_section(title: String, items: Array[Dictionary], empty: String) -> void:
	_heading(title)
	if items.is_empty():
		_line(empty, DIM)
		return
	var flow := HFlowContainer.new()
	flow.custom_minimum_size.x = _line_width
	flow.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	flow.add_theme_constant_override("h_separation", 2)
	flow.add_theme_constant_override("v_separation", 2)
	_body.add_child(flow)
	for item in items:
		flow.add_child(_slot(item))


## One framed slot: the icon, and how many in the corner when there's more
## than one. Things with no icon yet (the cooked dishes) show their name.
func _slot(item: Dictionary) -> PanelContainer:
	var slot := PanelContainer.new()
	slot.mouse_filter = Control.MOUSE_FILTER_PASS # the wheel still scrolls the page
	slot.gui_input.connect(_on_slot_input.bind(_slots.size()))
	var icon := TextureRect.new()
	icon.texture = item.icon
	icon.custom_minimum_size = ICON_SIZE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if item.get("dim", false):
		icon.modulate = UNFOUND
	slot.add_child(icon)
	if item.icon == null:
		var name_label := Label.new()
		name_label.text = "\n".join(item.name.split(" ").slice(0, 3)) # a word a line
		name_label.clip_text = true
		name_label.add_theme_font_size_override("font_size", 7)
		name_label.add_theme_constant_override("line_spacing", -2)
		name_label.add_theme_color_override("font_color", SLOT_EDGE)
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(name_label)
	if item.get("worn", false):
		# a small gold "on" in the top-left corner: you're wearing it
		var on := Label.new()
		on.text = "on"
		on.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		on.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		on.add_theme_font_size_override("font_size", 8)
		on.add_theme_color_override("font_color", Color("d3e48a"))
		on.add_theme_color_override("font_outline_color", Color("2a1b14"))
		on.add_theme_constant_override("outline_size", 4)
		on.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(on)
	if item.count > 1:
		var count := Label.new()
		count.text = str(item.count)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		# small, in the bottom-right corner, ringed in dark: clear of the art
		count.size_flags_horizontal = Control.SIZE_SHRINK_END
		count.size_flags_vertical = Control.SIZE_SHRINK_END
		count.add_theme_font_size_override("font_size", 8)
		count.add_theme_color_override("font_color", Color("fffaec"))
		count.add_theme_color_override("font_outline_color", Color("2a1b14"))
		count.add_theme_constant_override("outline_size", 4)
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(count)
	_slots.append(slot)
	_slot_items.append(item)
	_slot_chapter.append(maxi(0, _chapter_names.size() - 1))
	return slot


func _on_slot_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var again := index == _cursor
		_cursor = index
		_refresh_cursor()
		if again and chosen_pressing() != "":
			open_pressing() # a second click on a pressed plant opens its sheet


## Moves the slot cursor one slot left or right (on into the next chapter
## at the end of one), or to the nearest slot in the row above or below.
func move_cursor(step: Vector2i) -> void:
	if _slots.is_empty() or _cursor < 0:
		return
	var target := _cursor
	if step.x != 0:
		target = clampi(_cursor + step.x, 0, _slots.size() - 1)
	else:
		var here := _slots[_cursor].get_global_rect().get_center()
		var nearest := INF
		for i in _slots.size():
			if not _slots[i].is_visible_in_tree():
				continue
			var there := _slots[i].get_global_rect().get_center()
			var rows := (there.y - here.y) * step.y
			# The closest row first, then the closest slot along it.
			var distance := rows * 1000.0 + absf(there.x - here.x)
			if rows >= 1.0 and distance < nearest:
				nearest = distance
				target = i
	if target == _cursor:
		if step.x > 0 and chapter_count() > 0 and _chapter + 1 < chapter_count():
			turn_chapter(1)
			return
		if step.y < 0:
			_scroll.scroll_vertical = 0 # back up to the first heading
		elif step.y > 0:
			scroll_by(SCROLL_STEP * 2) # on to whatever is written under the slots
		return
	_cursor = target
	Sound.play("ui_move")
	if chapter_count() > 0 and _slot_chapter[_cursor] != _chapter:
		show_chapter(_slot_chapter[_cursor])
		if step.x < 0:
			_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)
	_refresh_cursor()
	_show_slot.call_deferred(_slots[_cursor])


## Scrolls just enough to show [param slot] clear of the page's edge fades,
## with its section's heading when the slot is on that section's first row,
## so a chosen slot never sits half under a fade with its heading sliced off.
func _show_slot(slot: Control) -> void:
	if not is_instance_valid(slot) or not slot.is_visible_in_tree():
		return
	var flow := slot.get_parent() as Control
	if flow == null or flow.get_parent() != _body:
		_scroll.ensure_control_visible(slot)
		return
	var top := flow.position.y + slot.position.y
	var bottom := top + slot.size.y
	if slot.position.y < 1.0:
		# the first row: bring the heading (and its rule) along
		var at := flow.get_index()
		for back in range(1, 4):
			var above := _body.get_child(at - back) if at - back >= 0 else null
			if above is Label:
				top = (above as Control).position.y
				break
	var view := _scroll.size.y
	var target := _scroll.scroll_vertical
	if top - SLOT_ROOM_ABOVE < target:
		target = int(top - SLOT_ROOM_ABOVE)
	elif bottom + SLOT_ROOM_BELOW > target + view:
		target = int(ceilf(bottom + SLOT_ROOM_BELOW - view))
	_scroll.scroll_vertical = maxi(0, target)


## Marks the slot under the cursor and describes it under the page.
func _refresh_cursor() -> void:
	if _on_overview():
		return
	_detail_name.visible = true
	for i in _slots.size():
		_slots[i].add_theme_stylebox_override("panel", _slot_chosen_style if i == _cursor else _slot_style)
	if _slots.is_empty() or _cursor < 0 or _cursor >= _slots.size():
		_detail_name.text = "Your pack is empty." if _tab == Tab.BACKPACK else ""
		_detail_text.text = ""
		_size_detail()
		return
	var item := _slot_items[_cursor]
	_detail_name.text = item.name if item.count == 1 else "%s x%d" % [item.name, item.count]
	if item.facts != "":
		_detail_name.text += "   (%s)" % item.facts
	_detail_text.text = item.description
	_size_detail()
	if _tab == Tab.BACKPACK or _tab == Tab.PRESS:
		_refresh_hints() # Wear or Take off on clothes; Look closer on a pressed plant


# ---------------------------------------------------------------- page pieces

## A section heading: a gap above (but not at the top of the page), the
## title in gold, and a thin rule under it.
func _heading(text: String) -> void:
	if _body.get_child_count() > (_chapter_starts[-1] if not _chapter_starts.is_empty() else 0):
		var gap := Control.new()
		gap.custom_minimum_size.y = 5
		_body.add_child(gap)
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", HEADING)
	_body.add_child(label)
	_body.add_child(_rule())
	var under := Control.new()
	under.custom_minimum_size.y = 2
	_body.add_child(under)


func _rule() -> ColorRect:
	var rule := ColorRect.new()
	rule.color = RULE
	rule.custom_minimum_size = Vector2(_line_width, 1)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return rule


## A strip that fades the page into the panel at its top or bottom edge.
func _edge_fade(holder: Control, top: bool) -> TextureRect:
	return MenuInput.edge_fade(holder, top, 8.0)


## A line with a drawn checkbox in front of it (ticked or not). A long one
## wraps under its own first word, clear of the box.
func _check_line(ticked: bool, text: String, color := UiInk.TEXT) -> void:
	_line(text, color, INDENT)
	var label := _body.get_child(_body.get_child_count() - 1) as Label
	var box := TextureRect.new()
	box.name = "Badge"
	box.texture = MenuInput.checkbox_texture(ticked)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = Vector2(1, CHECK_TOP)
	label.add_child(box)


## A dim note under the line above it, indented to line up with the text
## after a checkbox.
func _sub(text: String, color := DIM) -> void:
	_line(text, color, INDENT)


## [param have] blanks still to fill in a list, as one quiet line rather than
## a row each: how many, and a word on who might bring them.
func _still_to_come(count: int, text: String) -> void:
	if count > 0:
		_check_line(false, "%d more to come. %s" % [count, text], DIM)


func _line(text: String, color := UiInk.TEXT, indent := 0) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(_line_width, 0)
	label.add_theme_color_override("font_color", color)
	if indent > 0:
		var margin := StyleBoxEmpty.new()
		margin.content_margin_left = indent
		label.add_theme_stylebox_override("normal", margin)
	_body.add_child(label)


func _player() -> Player:
	var world := get_tree().get_first_node_in_group("world")
	return world.player if world else null


func _player_can_act() -> bool:
	var player := _player()
	return player == null or player.can_act


func _set_player_can_act(value: bool) -> void:
	var player := _player()
	if player:
		player.can_act = value
