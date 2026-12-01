class_name Journal
extends CanvasLayer
## The player's book, in six tabs:
##   Journal: the Guardian's Register, the missing Guardian, the valley's
##            keepers, the guidebook's tick list, and perks
##   Quests: the main story's next step and every open quest
##   Press Book: the plants you've pressed, and where the rest grow
##   Wildlife: every bird, mammal, butterfly and fish in the field log
##             (FieldLog), a picture each, filled in as you find them
##   Logbook: achievements, and the collection log of summits, climbs sent
##            and fish caught (Achievements)
##   Backpack: everything you carry (climbing gear, food, forage) in slots
## J, Q, P, N, L and B open it on their tab (gamepad Y opens the Journal), Tab (LB/RB)
## turns to the next tab, and the tab's own key or Esc (B) closes it.
##
## World adds one of these. It pauses the clock while it's open.

enum Tab { JOURNAL, QUESTS, PRESS, WILDLIFE, LOGBOOK, BACKPACK }

const TAB_NAMES := ["Journal", "Quests", "Press Book", "Wildlife", "Logbook", "Backpack"]
## The action that opens each tab, and the key it's on.
const TAB_ACTIONS := ["journal", "quests", "press_book", "wildlife", "logbook", "backpack"]
const TAB_KEYS := ["J", "Q", "P", "N", "L", "B"]
## A plant that isn't in the press book yet shows as a shadow of itself.
const UNFOUND := Color(0.165, 0.106, 0.078, 0.4)
const HEADING := Color(1, 0.831, 0.541)
const DIM := Color(0.961, 0.933, 0.878, 0.6)
## The thin line under each section heading.
const RULE := Color(0.945, 0.812, 0.416, 0.45)
## A ticked line: something done, found or earned.
const DONE := Color(0.827, 0.894, 0.541)
const PANEL_POS := Vector2(30, 16)
const PANEL_SIZE := Vector2(420, 238)
## How wide a line of text on the page is, leaving room for the scroll bar.
const LINE_WIDTH := 396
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


func _ready() -> void:
	layer = 25
	UiScale.layer(self)
	add_to_group("journal")
	MenuInput.add_shade(self) # the world dims behind the book, as behind the pause menu
	_build_styles()
	_panel = PanelContainer.new()
	_panel.position = PANEL_POS
	_panel.custom_minimum_size = PANEL_SIZE
	_panel.size = PANEL_SIZE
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
	var tab_rule := ColorRect.new()
	tab_rule.color = Color(0.84, 0.66, 0.34, 0.72)
	tab_rule.custom_minimum_size = Vector2(LINE_WIDTH + 8, 1)
	tab_strip.add_child(tab_rule)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size.x = LINE_WIDTH + 8
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# The page sits in a holder with a soft fade at whichever edge has more
	# to scroll to, so a line is never sliced off hard at the edge.
	var holder := Control.new()
	holder.custom_minimum_size.x = LINE_WIDTH + 8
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
	_detail.add_child(_rule())
	_detail_name = Label.new()
	_detail_name.add_theme_color_override("font_color", HEADING)
	# A long name with its facts (a plant's Latin name and rarity) trails off
	# rather than widening the page.
	_detail_name.custom_minimum_size.x = LINE_WIDTH
	_detail_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_detail.add_child(_detail_name)
	_detail_text = Label.new()
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_text.custom_minimum_size.x = LINE_WIDTH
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
	_panel.visible = true
	show_tab(which)
	GameClock.paused = true
	MenuInput.pop_in(_panel)
	_set_player_can_act(false)


func close() -> void:
	if not is_open():
		return
	_open = false
	MenuInput.pop_out(_panel)
	Sound.play("ui_close")
	GameClock.paused = false
	_set_player_can_act(true)


## Turns to tab [param which], at the top of its page.
func show_tab(which: Tab) -> void:
	if _open and which != _tab:
		MenuInput.fade_page(_scroll)
	_tab = which
	_cursor = 0
	_refresh()
	_scroll.scroll_vertical = 0
	_repeat = REPEAT_DELAY


func _unhandled_input(event: InputEvent) -> void:
	var asked := _tab_asked(event)
	if not is_open():
		if asked >= 0 and _player_can_act():
			open(asked as Tab)
			get_viewport().set_input_as_handled()
		return
	if MenuInput.back(event) or asked == _tab:
		close()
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
	elif _uses_slots():
		var step := Vector2i(MenuInput.horizontal(event), MenuInput.vertical(event))
		if step != Vector2i.ZERO:
			move_cursor(step)
			get_viewport().set_input_as_handled()
	else:
		# Up/Down (or the stick) scroll the page; holding repeats in _process.
		var step := MenuInput.vertical(event)
		if step != 0:
			scroll_by(step * SCROLL_STEP)
			_repeat = REPEAT_DELAY
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_page_down", true) or event.is_action_pressed("ui_page_up", true):
			scroll_by((1 if event.is_action_pressed("ui_page_down", true) else -1) * (int(_scroll.size.y) - SCROLL_STEP))
			get_viewport().set_input_as_handled()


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


func _process(delta: float) -> void:
	if not is_open():
		return
	_refresh_more()
	if _uses_slots():
		return
	var held := int(Input.is_action_pressed("move_down") or Input.is_action_pressed("ui_down")) \
			- int(Input.is_action_pressed("move_up") or Input.is_action_pressed("ui_up"))
	if held == 0:
		_repeat = REPEAT_DELAY
		return
	_repeat -= delta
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
	_detail.visible = _uses_slots()
	_refresh_cursor()
	_refresh_hints()


## True on the tabs laid out as slots with a cursor (the Backpack, the
## Press Book and Wildlife); the others are pages that scroll.
func _uses_slots() -> bool:
	return _tab == Tab.BACKPACK or _tab == Tab.PRESS or _tab == Tab.WILDLIFE


## The tab names and the controls hint, in the current device's buttons.
func _refresh_hints() -> void:
	var tree := get_tree()
	var gamepad := MenuInput.button(tree, "k", "g") == "g"
	for i in _tab_labels.size():
		var label := _tab_labels[i]
		label.text = TAB_NAMES[i] if gamepad else "[%s] %s" % [TAB_KEYS[i], TAB_NAMES[i]]
		label.add_theme_color_override("font_color", HEADING if i == _tab else DIM)
		label.add_theme_stylebox_override("normal", _tab_style if i == _tab else _tab_idle_style)
	var move := "[%s] Choose" % MenuInput.button(tree, "Arrows", "Stick") if _uses_slots() \
			else "[%s] Scroll" % MenuInput.button(tree, "Up/Down", "Stick")
	var close_key := "Y/B" if _tab == Tab.JOURNAL else "B"
	_footer.text = "%s   [%s] Next tab   [%s] Close" % [move, MenuInput.button(tree, "Tab", "LB/RB"),
		MenuInput.button(tree, "%s/Esc" % TAB_KEYS[_tab], close_key)]
	if _tab == Tab.QUESTS and not followable().is_empty():
		var now := _following()
		_footer.text = "[%s] %s   %s" % [MenuInput.button(tree, "E", "A"), "Follow the next" if now != null else "Follow on map", _footer.text]


## "More below" with a down arrow while there's more page below, "More above" with an up arrow at the end of a long page.
func _refresh_more() -> void:
	var bar := _scroll.get_v_scroll_bar()
	var hidden_below := bar.max_value - bar.page - _scroll.scroll_vertical
	_fade_below.visible = hidden_below > 1.0
	_fade_above.visible = _scroll.scroll_vertical > 0
	if hidden_below > 1.0:
		_more.text = "More below   "
		MenuInput.badge(_more, load("res://assets/ui/next.png"), true)
	elif _scroll.scroll_vertical > 0:
		_more.text = "More above   "
		MenuInput.badge(_more, load("res://assets/ui/next.png"), true, true)
	else:
		_more.text = ""
		MenuInput.badge(_more, null, true)


# ---------------------------------------------------------------- the Journal tab

func _journal_page() -> void:
	# home first: where you live, and how settled you are
	_homestead()
	_missing_guardian()
	_register()
	_cabin()
	_camp()
	_gear_tent()
	_keepers()
	_friends()
	_heard_today()
	_on_the_trail()
	_calendar()
	_field_log()
	_photographs()
	_rescue_log()
	if QuestLog.final_entry >= 0:
		_heading("The last page")
		var entry: String = QuestLog.FINAL_ENTRIES[QuestLog.final_entry].entry
		_line("\"%s\"" % entry if entry != "" else "Left blank.", DIM if entry == "" else Color.WHITE)
	_guidebook()
	_climb_history()
	_perks()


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
			_line("     " + note, DIM)
		if page.review:
			_line("     (Placeholder pending tribal review.)", DIM)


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
	for entry: Dictionary in board:
		if entry.kind == "clue" and not shown_clue_heading:
			shown_clue_heading = true
			_line("What the press book's old sheets say:", HEADING)
		if entry.found:
			_check_line(true, "%s · %s" % [entry.who, entry.text] if entry.kind == "sighting" else entry.text)
		else:
			_check_line(false, "? ? ?   %s" % entry.hint, DIM)
	_line(GuardianGap.journal_line(), DIM if not QuestLog.is_completed(QuestLog.FINALE_QUEST) else Color.WHITE)
	if QuestLog.is_completed(QuestLog.FINALE_QUEST):
		_line(GuardianSearch.ANSWER, Color(0.827, 0.894, 0.541))


## Your camp at the homestead (Camp): what the story has given it so far,
## a blank for each thing still to come and who has it, the keepsake shelf,
## and what's in the chest.
## Your homestead as a whole: how settled you are (Camp.RESIDENCY), and
## what's new there that you haven't gone to see.
func _homestead() -> void:
	_heading("Your homestead at Lamon's place: %s" % Camp.residency_name())
	_line(Camp.residency_line())
	if Camp.home_count() == 0:
		_line("Everything people give you for your cabin, your camp and your gear tent counts. The longer you stay and the more you put into the place, the more it's home.", DIM)
	var fresh := Camp.unseen_names()
	if not fresh.is_empty():
		_line("New, waiting for you to go and see: %s." % ", ".join(fresh), HEADING)


## The gear tent and its fittings (Camp.GEAR_TENT).
func _gear_tent() -> void:
	var have := Camp.tent_parts()
	_heading("Your gear tent: %d of %d" % [have.size(), Camp.GEAR_TENT.size()])
	for part: Dictionary in Camp.GEAR_TENT:
		var who := Camp.giver_name(part)
		if Camp.has(part.id):
			_check_line(true, "%s · from %s" % [part.name, who])
		else:
			var quest := QuestLog.get_quest(part.quest)
			_check_line(false, "? ? ?   Something from %s, after \"%s\"." % [who, quest.title if quest else part.quest], DIM)


func _camp() -> void:
	var have := Camp.pieces()
	_heading("Your camp: %d of %d things" % [have.size(), Camp.PIECES.size()])
	for piece: Dictionary in Camp.PIECES:
		if Camp.has(piece.id):
			var who := Camp.giver_name(piece)
			_check_line(true, "%s%s" % [piece.name, " · from %s" % who if who != "" else ""])
		elif piece.id == "summit_cairn":
			_check_line(false, "? ? ?   Something for every summit you stand on.", DIM)
		else:
			var quest := QuestLog.get_quest(piece.quest)
			var who := Camp.giver_name(piece)
			_check_line(false, "? ? ?   Something from %s, after \"%s\"." % [who, quest.title if quest else piece.quest], DIM)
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
	for part: Dictionary in Camp.CABIN:
		var who := Camp.giver_name(part)
		if Camp.has(part.id):
			_check_line(true, "%s · from %s" % [part.name, who])
		else:
			var quest := QuestLog.get_quest(part.quest)
			_check_line(false, "? ? ?   Something from %s, after \"%s\"." % [who, quest.title if quest else part.quest], DIM)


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
			_line("     (Placeholder pending tribal review.)", DIM)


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
		name_label.custom_minimum_size.x = 124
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
			_line("      Loves: %s" % ", ".join(love_names), DIM)


## A word after a friend's hearts: a heart scene waiting (HeartScenes), a
## gift given this week, or a close friend who saves you things; or "".
static func friend_note(character_id: String) -> String:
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
		_check_line(done, "\"%s\"" % happening.rumor, DONE if done else Color.WHITE)
		_line("     %s, %s." % [_area_name(happening.region), Happenings.hours_text(happening)], DIM)
	if Happenings.today().size() > heard.size():
		_line("And something else going on somewhere, for whoever wanders by.", DIM)


static func _area_name(region_id: String) -> String:
	return region_id.capitalize().replace("Of ", "of ")


## The festivals (Festivals), soonest first.
func _calendar() -> void:
	_heading("Valley calendar")
	_calendar_lines(Festivals.FESTIVALS.duplicate())
	var camps: Array = Festivals.all().filter(func(f: Dictionary) -> bool: return f.has("camp"))
	if not camps.is_empty():
		_heading("High Sierra Camps calendar")
		_calendar_lines(camps)


func _calendar_lines(festivals: Array) -> void:
	festivals.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Festivals.days_until(a) < Festivals.days_until(b))
	for festival: Dictionary in festivals:
		var days := Festivals.days_until(festival)
		var soon := "Today!" if days == 0 else ("Tomorrow" if days == 1 else "In %d days" % days)
		var host := Festivals.host_of(festival)
		_check_line(Festivals.went_this_year(festival.id), "%s · %s" % [festival.name, soon],
			HEADING if days == 0 else Color.WHITE)
		_line("     %s. Hosted by %s." % [Festivals.when_text(festival), host.display_name if host else festival.host], DIM)
		if festival.id == "megatron" and Festivals.wants_boxes():
			_line("     Haul %d flattened boxes up from the Valley's recycling cages (%d so far)." % [Festivals.boxes_wanted(), Inventory.count(Festivals.BOX)], DIM)
		elif not Festivals.is_ready(festival) and festival.has("quest"):
			var quest := QuestLog.get_quest(festival.quest)
			if quest and not QuestLog.is_completed(quest.id):
				var giver := QuestLog.get_character(quest.giver)
				_line("     Needs \"%s\" first, from %s." % [quest.title, giver.display_name if giver else quest.giver], DIM)


## How the field log (FieldLog) is coming along, group by group; the
## animals themselves are on the Wildlife tab.
func _field_log() -> void:
	_heading("Field log: %d of %d animals" % [FieldLog.count(), FieldLog.total()])
	var parts := PackedStringArray()
	for group: String in FieldLog.GROUPS:
		parts.append("%s %d of %d" % [FieldLog.GROUP_NAMES[group], FieldLog.count_in(group), FieldLog.total_in(group)])
	_line(", ".join(parts) + ". Every one is on the Wildlife tab (N).", DIM)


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
		_check_line(true, "%s · %s" % [call.title, call.who], Color(0.827, 0.894, 0.541))
		_line("     " + call.done, DIM)


## The guidebook's tick list: every route, its grade, the gear it needs, and
## whether you've topped it out. A * marks the routes the main story needs.
func _guidebook() -> void:
	if not QuestLog.has_guidebook():
		_heading("Guidebook")
		_line("You don't have one yet. The Mountain Shop in Curry Village sells them.", DIM)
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
		_check_line(entry.ticked, "%s%s  %s%s" % [route.display_name, star, route.grade, medal_text], Color(0.827, 0.894, 0.541) if entry.ticked else Color.WHITE)
		if entry.ticked and medal < Achievements.GOLD:
			_line("     Next: %s" % Achievements.next_medal_text(route, medal), DIM)
		if not entry.ticked:
			var need: String = Guidebook.gear_text(route)
			if entry.ready:
				_line("     Needs %s. You're ready." % need, DIM)
			else:
				_line("     Needs %s. Still missing: %s." % [need, ", ".join(entry.missing)], DIM)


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
		_line("%s, %s" % [era.title, era.years], Color(0.827, 0.894, 0.541))
		_line("     " + era.text, DIM)
		var names := PackedStringArray()
		for route_id: String in era.routes:
			var route := _route(route_id)
			if route != null:
				names.append(route.display_name + (" (ticked)" if QuestLog.has_climbed(route_id) else ""))
		if not names.is_empty():
			_line("     In your book: " + ", ".join(names), DIM)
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
			_line("%s: %s" % [perk.name, perk.effect], Color(0.827, 0.894, 0.541))
			_line("     " + perk.flavor + (" (Placeholder pending tribal review.)" if perk.get("review", false) else ""), DIM)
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
	if not QuestLog.is_completed(QuestLog.FINALE_QUEST) and QuestLog.is_completed("clark_register"):
		var leads := GuardianSearch.board_count()
		_line("The cave under the Royal Arches waits on (%d of %d leads found so far):" % [leads.x, leads.y], DIM)
		for need: Dictionary in StoryTree.finale_needs():
			_check_line(need.done, "%s: %s" % [need.branch, need.quest.title], DIM)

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
		flow.custom_minimum_size.x = LINE_WIDTH
		for character in asking:
			var who := HBoxContainer.new()
			who.add_theme_constant_override("separation", 4)
			who.add_child(_face(character.display_name, 24))
			var name_label := Label.new()
			var home := character.home_now(QuestLog.is_completed)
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
	title.custom_minimum_size.x = LINE_WIDTH - 56
	title.add_theme_color_override("font_color", HEADING)
	words.add_child(title)
	var objective := Label.new()
	objective.text = BoardRequests.objective(entry)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective.custom_minimum_size.x = LINE_WIDTH - 56
	objective.add_theme_color_override("font_color", Color(0.827, 0.894, 0.541) if entry.have >= int(note.count) else DIM)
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
	title.add_theme_color_override("font_color", Color(1, 0.831, 0.541))
	words.add_child(title)
	var step := Label.new()
	step.text = Rescues.objective() + " The team takes over at %d PM." % (Rescues.NIGHTFALL - 12)
	step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	step.custom_minimum_size.x = LINE_WIDTH - 56
	words.add_child(step)
	row.add_child(words)
	_add_card(row)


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
	var title := Label.new()
	title.text = quest.title + ("  · from %s" % giver.display_name if giver else "")
	var followed := _following()
	if followed != null and followed.id == quest.id:
		title.text += "  · on your map"
	title.add_theme_color_override("font_color", Color(1, 0.831, 0.541))
	words.add_child(title)
	var step := Label.new()
	step.text = objective
	step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	step.custom_minimum_size.x = LINE_WIDTH - 56
	words.add_child(step)
	row.add_child(words)
	_add_card(row)


## Wraps a quest, note or rescue row inside a recessed dark-wood card.
func _add_card(content: Control) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _card_style)
	card.custom_minimum_size.x = LINE_WIDTH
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
	var picture := TextureRect.new()
	picture.texture = Portraits.for_speaker(speaker)
	picture.custom_minimum_size = Vector2(side, side)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
		_slot_section("%s (%d of %d)" % [place[0].to_upper() + place.substr(1), found, pages.size()], pages, "")
	var rare := Herbarium.rare_count(Herbarium.RARE)
	var very_rare := Herbarium.rare_count(Herbarium.VERY_RARE)
	_line("Rare finds: %d of %d, %d of %d of them very rare. Rare plants glint gold." % [rare[0], rare[1], very_rare[0], very_rare[1]], DIM)
	_transect(true)
	_heading("The lost Guardian")
	var clues := Herbarium.clues()
	if clues.is_empty():
		_line("The old sheets in the press are labeled \"Collected for the Guardian of Yosemite.\" Nobody knows who that was.", DIM)
	for clue in clues:
		_line(clue)


## What a slot shows for [param plant]: its name and drawing, and either its
## natural history and where you found it, or where and when to look.
func _pressed(plant: Dictionary) -> Dictionary:
	if not Herbarium.has(plant.id):
		return {"name": plant.name, "count": 1, "icon": Herbarium.icon(plant.id), "facts": "%s · not yet pressed" % Herbarium.rarity_name(plant),
			"description": "Look in: " + Herbarium.hint(plant), "dim": true}
	var entry: Dictionary = Herbarium.pressed[plant.id]
	var found: String = " Found at %s." % entry.where if str(entry.get("where", "")) != "" else ""
	return {"name": plant.name, "count": 1, "icon": Herbarium.icon(plant.id), "facts": "%s · %s" % [plant.latin, Herbarium.rarity_name(plant)],
		"description": "%s%s %s" % [plant.note, found, Naturalist.zone_line(plant.id)], "dim": false}


## The life zones, foothills to the passes, with how many of each zone's
## plants (or animals) you have: Grinnell's transect up the Merced and
## the Tuolumne, kept as a running tally.
func _transect(plants: bool) -> void:
	_heading("Up the transect: the life zones")
	for zone: Dictionary in Naturalist.ZONES:
		var got: Array[int] = Naturalist.plants_in(zone.id) if plants else Naturalist.animals_in(zone.id)
		_line("%s (%s), %s: %d of %d" % [zone.name, zone.now, zone.feet, got[0], got[1]], DIM if got[0] < got[1] else Color(0.827, 0.894, 0.541))


# ---------------------------------------------------------------- the Wildlife tab

## The wildlife journal: every animal in the field log as a slot, by group.
## One not yet found is a shadow of itself, and says where and when to look.
func _wildlife_page() -> void:
	for group: String in FieldLog.GROUPS:
		var pages: Array[Dictionary] = []
		for animal: Dictionary in FieldLog.in_group(group):
			pages.append(_logged(animal))
		_slot_section("%s (%d of %d)" % [FieldLog.GROUP_NAMES[group], FieldLog.count_in(group), FieldLog.total_in(group)], pages, "")
	_transect(false)
	if FieldLog.count() == FieldLog.total():
		_line("Every animal in the book. The Valley's naturalists would be proud.", Color(0.827, 0.894, 0.541))
	else:
		_line("Walk up slowly to get a good look; running scares things off. Stand still a while to listen.", DIM)


## What a slot shows for [param animal]: its picture, and either its
## natural history and where you found it, or where and when to look.
func _logged(animal: Dictionary) -> Dictionary:
	var how: String = {"seen": "seen", "heard": "heard", "caught": "caught on a fly rod"}.get(animal.how, "")
	if not FieldLog.has(animal.id):
		return {"name": "%s (not yet %s)" % [animal.name, how], "count": 1, "icon": FieldLog.icon(animal.id),
			"facts": FieldLog.seasons_text(animal.seasons), "description": "Look: " + animal.hint, "dim": true}
	var entry: Dictionary = FieldLog.seen[animal.id]
	var found: String = " First %s at %s." % [how, entry.where] if str(entry.get("where", "")) != "" else ""
	return {"name": animal.name, "count": 1, "icon": FieldLog.icon(animal.id),
		"facts": "%s · %s" % [animal.latin, FieldLog.seasons_text(animal.seasons)],
		"description": "%s%s %s" % [animal.note, found, Naturalist.zone_line(animal.id)], "dim": false}


# ---------------------------------------------------------------- the Logbook tab

## Achievements, then the collection log: summits, climbs sent, fish caught.
func _logbook_page() -> void:
	_achievements()
	_places_found()
	_vistas_seen()
	_high_sierra_camps()
	_landmarks_log()
	_happenings_seen()
	_trail_stories()
	_finds()
	_registers()
	_sketchbook()
	_rock_notes()
	_summits()
	_sends()
	_fish()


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
			var count := " (%d of %d)" % [p[0], p[1]] if p[1] > 1 else ""
			_check_line(false, "%s · %s%s" % [achievement.name, achievement.how, count], DIM)


## Places discovered, area by area (Discoveries): how many of each area's
## places you've walked to, and the names of those you have.
func _places_found() -> void:
	_heading("Places discovered: %d of %d" % [Discoveries.count(), Discoveries.total()])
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
			_line("     " + str(landmark.note), DIM)
		elif Landmarks.is_sighted(landmark.id):
			_check_line(false, "%s · seen from %s" % [landmark.name, Landmarks.sighted[landmark.id]], DIM)
			_line("     " + str(landmark.get("seen", "")), DIM)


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
			_line("     " + str(sketch.text), DIM)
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
			_line("     " + str(note.text), DIM)


## The Happenings you've seen through (Happenings), area by area: the
## ones seen by name, and how many more each area has.
func _happenings_seen() -> void:
	_heading("Happenings: %d of %d" % [Happenings.count(), Happenings.total()])
	if Happenings.count() == 0:
		_line("Things go on around the park that no quest sends you to. Wander, and see what's up.", DIM)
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
		_check_line(false, "%s · %s" % [tale.title, TrailTales.who_of(tale.id)], Color.WHITE)
		_line("     \"%s\"" % TrailTales.lead_of(tale.id), DIM)
	for tale: Dictionary in rumored:
		_line("Heard on the trail: \"%s\"" % tale.hearsay, DIM)


## Trail stories told and people met out on the trail (TrailTales).
func _trail_stories() -> void:
	_heading("Trail stories: %d of %d" % [TrailTales.finished_count(), TrailTales.all_tales().size()])
	var any := false
	for tale: Dictionary in TrailTales.all_tales():
		if TrailTales.is_finished(tale.id):
			_check_line(true, "%s · %s" % [tale.title, tale.who], DONE)
			_line("     " + str(tale.ending), DIM)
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
		_line(("Seen: " if Finds.is_cache(find) else "Heard: ") + str(find.rumor), DIM)


## The summits you've stood on, highest first, and how to reach the rest.
func _summits() -> void:
	_heading("Summits: %d of %d" % [Achievements.summit_count(), Achievements.SUMMITS.size()])
	for summit: Dictionary in Achievements.SUMMITS:
		var title := "%s, %s ft" % [summit.name, _thousands(summit.feet)]
		if Achievements.on_summit(summit.id):
			var when := Achievements.day_text(int(Achievements.summits[summit.id].day))
			_check_line(true, title + (" · %s" % when if when != "" else ""), DONE)
			_line("     " + summit.note, DIM)
		else:
			_check_line(false, "%s · %s" % [title, summit.how], DIM)


## Every route you've topped out, in guidebook order: how often, your
## cleanest and fastest send, and the day of the first.
func _sends() -> void:
	var routes := 0
	for route in Guidebook.routes():
		if Achievements.sends.has(route.id):
			routes += 1
	_heading("Climbs sent: %d %s, %d route%s · %d gold" % [Achievements.send_count(), "send" if Achievements.send_count() == 1 else "sends",
		routes, "" if routes == 1 else "s", Achievements.medal_count(Achievements.GOLD)])
	if routes == 0:
		_line("Top out on a route and it goes in here, with how many times you've sent it, your cleanest go and your fastest.", DIM)
		return
	for route in Guidebook.routes():
		if not Achievements.sends.has(route.id):
			continue
		var entry: Dictionary = Achievements.sends[route.id]
		var times := int(entry.count)
		_check_line(true, "%s  %s · %s · %s" % [route.display_name, route.grade, "sent once" if times == 1 else "sent %d times" % times,
			Achievements.MEDALS[clampi(int(entry.get("medal", Achievements.BRONZE)), Achievements.BRONZE, Achievements.GOLD)]], DONE)
		var facts := PackedStringArray()
		var falls := int(entry.falls)
		if falls == 0:
			facts.append("no falls")
		elif falls > 0:
			facts.append("fewest falls: %d" % falls)
		var fastest := Achievements.time_text(int(entry.minutes))
		if fastest != "":
			facts.append("fastest: %s" % fastest)
		var first := Achievements.day_text(int(entry.first_day))
		if first != "":
			facts.append("first: %s" % first)
		if not facts.is_empty():
			var text := ", ".join(facts)
			_line("     %s%s." % [text.left(1).to_upper(), text.substr(1)], DIM)


## Every kind of fish: how many you've landed, the biggest and the trophies,
## or where to try for one you haven't.
func _fish() -> void:
	_heading("Fish caught: %d" % Achievements.fish_count())
	for one: Dictionary in Fishing.FISH:
		var animal := FieldLog.get_animal(one.id)
		var fish_name: String = animal.get("name", one.id)
		if not Achievements.fish.has(one.id):
			_check_line(false, "%s · %s" % [fish_name, animal.get("hint", "")], DIM)
			continue
		var entry: Dictionary = Achievements.fish[one.id]
		var line := "%s · %d caught" % [fish_name, int(entry.count)]
		if int(entry.biggest) > 0:
			line += ", biggest %d in" % int(entry.biggest)
		if int(entry.trophies) > 0:
			line += ", %d %s" % [int(entry.trophies), "trophy" if int(entry.trophies) == 1 else "trophies"]
		_check_line(true, line, DONE)
		var first := PackedStringArray()
		for part: String in [str(entry.where), Achievements.day_text(int(entry.first_day))]:
			if part != "":
				first.append(part)
		if not first.is_empty():
			_line("     First one: %s." % ", ".join(first), DIM)


## The gear in your bag, or on the rack at camp ([param at_camp]), as slots:
## cams a slot per size, each with its own colored icon.
static func gear_slots(at_camp: bool) -> Array[Dictionary]:
	var gear: Array[Dictionary] = []
	for item: GearData in Gear.GEAR:
		if item.generic:
			continue
		var n := Gear.cached_count(item.id) if at_camp else Gear.carried(item.id)
		var room := Gear.bulk(item.id)
		var facts := "" if room == 0 else "Takes %d room" % room
		if n > 0:
			gear.append({"name": item.display_name, "count": n, "icon": item.icon, "facts": facts, "description": item.description})
	return gear


## 8842 -> "8,842".
static func _thousands(n: int) -> String:
	var text := str(n)
	return text if text.length() <= 3 else text.left(text.length() - 3) + "," + text.right(3)


# ---------------------------------------------------------------- the Backpack tab

func _backpack_page() -> void:
	_slot_section("Gear bag (%d of %d filled)" % [Gear.bag_used(), Gear.bag_room()], gear_slots(false), "None yet.")
	if Gear.any_cached():
		_slot_section("On the gear rack at camp", gear_slots(true), "")

	var foods := FoodDB.edible_in_inventory()
	var meals: Array[Dictionary] = []
	for id in foods:
		meals.append(_carried(id))
	_slot_section("Food (%d energy)" % FoodDB.carried_energy(), meals, "Nothing ready to eat. Forage, or cook at a campfire.")

	var others := Inventory.items.keys().filter(func(id: String) -> bool: return ItemDB.get_item(id) != null and not foods.has(id))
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
	flow.custom_minimum_size.x = LINE_WIDTH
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
	if item.count > 1:
		var count := Label.new()
		count.text = str(item.count)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		# small, in the bottom-right corner, ringed in dark: clear of the art
		count.size_flags_horizontal = Control.SIZE_SHRINK_END
		count.size_flags_vertical = Control.SIZE_SHRINK_END
		count.add_theme_font_size_override("font_size", 8)
		count.add_theme_color_override("font_outline_color", Color("2a1b14"))
		count.add_theme_constant_override("outline_size", 4)
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(count)
	_slots.append(slot)
	_slot_items.append(item)
	return slot


func _on_slot_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_cursor = index
		_refresh_cursor()


## Moves the Backpack's cursor one slot left or right, or to the nearest slot
## in the row above or below.
func move_cursor(step: Vector2i) -> void:
	if _slots.is_empty():
		return
	var target := _cursor
	if step.x != 0:
		target = clampi(_cursor + step.x, 0, _slots.size() - 1)
	else:
		var here := _slots[_cursor].get_global_rect().get_center()
		var nearest := INF
		for i in _slots.size():
			var there := _slots[i].get_global_rect().get_center()
			var rows := (there.y - here.y) * step.y
			# The closest row first, then the closest slot along it.
			var distance := rows * 1000.0 + absf(there.x - here.x)
			if rows >= 1.0 and distance < nearest:
				nearest = distance
				target = i
	if target == _cursor:
		if step.y < 0:
			_scroll.scroll_vertical = 0 # back up to the first heading
		elif step.y > 0:
			scroll_by(SCROLL_STEP * 2) # on to whatever is written under the slots
		return
	_cursor = target
	Sound.play("ui_move")
	_refresh_cursor()
	_scroll.ensure_control_visible(_slots[_cursor])


## Marks the slot under the cursor and describes it under the page.
func _refresh_cursor() -> void:
	for i in _slots.size():
		_slots[i].add_theme_stylebox_override("panel", _slot_chosen_style if i == _cursor else _slot_style)
	if _slots.is_empty():
		_detail_name.text = "Your pack is empty." if _tab == Tab.BACKPACK else ""
		_detail_text.text = ""
		return
	var item := _slot_items[_cursor]
	_detail_name.text = item.name if item.count == 1 else "%s x%d" % [item.name, item.count]
	if item.facts != "":
		_detail_name.text += "   (%s)" % item.facts
	_detail_text.text = item.description


# ---------------------------------------------------------------- page pieces

## A section heading: a gap above (but not at the top of the page), the
## title in gold, and a thin rule under it.
func _heading(text: String) -> void:
	if _body.get_child_count() > 0:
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
	rule.custom_minimum_size = Vector2(LINE_WIDTH, 1)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return rule


## A strip that fades the page into the panel at its top or bottom edge.
func _edge_fade(holder: Control, top: bool) -> TextureRect:
	return MenuInput.edge_fade(holder, top, 8.0)


## A line with a drawn checkbox in front of it (ticked or not).
func _check_line(ticked: bool, text: String, color := Color.WHITE) -> void:
	_line("     " + text, color)
	MenuInput.badge(_body.get_child(_body.get_child_count() - 1), MenuInput.checkbox_texture(ticked))


func _line(text: String, color := Color.WHITE) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(LINE_WIDTH, 0)
	label.add_theme_color_override("font_color", color)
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
