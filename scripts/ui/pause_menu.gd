class_name PauseMenu
extends CanvasLayer
## Esc (gamepad Start) pauses the game. World adds one. Four pages:
##   Main: Resume, Save game, Settings, Controls, Quit to title, Quit to
##     desktop, and your current goal
##   Settings: text speed, full screen, window size, button prompts, font,
##     graphics, the volumes, and the way to Controls
##   Controls: each control's key, which you can change, and its gamepad button
##   Saves: the save slots, to save into (or, from the title screen, to load
##     or to start a new game in)
## Up/Down choose, E (A) selects, Left/Right change a setting, Esc (B) goes back.
## The title screen opens the Settings page on its own with open_settings(),
## and the Saves page with open_slots().

signal closed
## The title screen's Load game or New Game picked slot [param slot]: the
## slot is set on SaveManager (and New Game has called start_fresh()), so the
## World can start.
signal slot_chosen(slot: int)

enum Page { MAIN, SETTINGS, CONTROLS, SLOTS }
## What the Saves page is for.
enum SlotMode { SAVE, LOAD, NEW }

enum Option { RESUME, SAVE, SETTINGS, CONTROLS, LOOK, REPORT, QUIT_TITLE, QUIT }
const OPTIONS := ["Resume", "Save game", "Settings", "Controls", "Your look", "Report a problem", "Quit to title", "Quit to desktop"]
const QUIT_FAILED := "The game couldn't be saved (is the disk full?). Press again to leave anyway."
const QUIT_CONFIRM := "Quit? Your game is saved on the way out. Press again to quit."
const QUIT_SAVED := "Quit? Your game is saved. Press again to quit."
const TITLE_CONFIRM := "To the title? Your game is saved on the way out. Press again."
const TITLE_SAVED := "To the title? Your game is saved. Press again."
enum Setting { TEXT_SPEED, TEXT_SIZE, FULLSCREEN, WINDOW_SIZE, VSYNC, PROMPTS, TIPS, REPLAY_LESSONS, TIMING, HOLD_TAPS, CLIMB_MOVES, RUNOUT_FEAR, VIBRATION, PAUSE_AWAY, AUTO_RUN, FONT, GRAPHICS, WIND, SCREEN_SHAKE, REDUCE_FLASHES, CAMERA_MOVES, WAYFINDING, COMPASS, ARRIVAL_TITLES, CAPTIONS, MASTER_VOLUME, MUSIC_VOLUME, EFFECTS_VOLUME, AMBIENCE_VOLUME, CONTROLS, BACK }
const SETTING_NAMES := ["Text speed", "Text size", "Full screen", "Window size", "VSync", "Button prompts", "Tips", "Replay lessons", "Activity timing", "Hold to tap", "Climbing moves", "Runout fear", "Vibration", "Pause when away", "Auto-run", "Font", "Graphics", "Wind", "Screen shake", "Reduce flashes", "Camera moves", "Signposts", "Compass", "Region titles", "Captions", "Volume", "Music", "Sound effects", "Ambience", "Controls", "Back"]
const SETTING_HELP := [
	"How fast conversations appear. Press E (A) to show a page at once.",
	"How big the game's letters are: conversations, the screen's cards, the Journal, the map, shops and these menus. Lists show fewer lines at the bigger sizes.",
	"Fill covers the whole screen. Pixel perfect keeps every pixel the same size, with a border where the screen isn't a whole multiple of 960 x 540.",
	"The window's size, in whole steps of 960 x 540.",
	"Waits for the screen's refresh before drawing each frame, so the picture never tears. Turn it off if the game feels slow to answer.",
	"Which buttons hints name. Auto follows the last device you used.",
	"The first day's card under the clock, and the short lesson card the first time you try fishing, skiing, a trade and the rest.",
	"Press E (A) to bring back every first-time lesson card: each shows again the next time you try its activity. Needs Tips on.",
	"How much room climbing cruxes, casting, reeling, the cables, trail work and the slackline give you. Relaxed and Gentle slow them down and widen the green.",
	"On a climbing crux that wants quick taps, hold the key instead.",
	"You pick each hold with the arrows. Simple picks the best hold and hips for you. Tap twice is the same as Reach.",
	"Climb far past a place you could have put gear and your legs shake and your arms pump fast until you fall. Light eases it; Off turns it off.",
	"A controller rumbles on a fall, a crux, a fish on the line, and a quest done.",
	"The game pauses when you switch to another window.",
	"Run without holding the run key; hold it to walk instead.",
	"Smooth letters are easiest to read; pixel letters match the art.",
	"Low uses a simpler renderer for older computers. A change takes effect when you next start the game.",
	"Trees and plants sway and gusts cross the grass. Off keeps them still.",
	"The view gives a small shake at a few big moments: thunder, a wax box flaring, a big fish landed. Off keeps it still.",
	"Lightning, a wax box's flare and the camera's flash become a faint glow instead of a bright flash.",
	"The view looks ahead as you walk, opens out at the big lookouts, frames who you talk to and pauses at the first sight of a view. Off keeps it centered on you.",
	"Little signs at the screen's edge point to Half Dome, El Capitan and the other landmarks, a ? to places you haven't found, and a pin to whatever you track on the park map.",
	"A small compass across the top while you walk: north, the pin you track and its distance, and the signposts, places and landmarks near you. Off brings back the signs at the screen's edge. Needs Signposts on.",
	"Show a region's name across the screen the first time you arrive.",
	"Words for sounds you might miss: thunder, a bird calling from one side, a door, a fall, a fire catching.",
	"How loud the whole game is.",
	"The songs for each season, the night, and the title screen.",
	"Footsteps, climbing, and menus.",
	"Birds, crickets, wind, rain, campfires, and waterfalls.",
	"See every control, and change which key does what.",
	"Back to the pause menu.",
]
## The Controls page's rows after the keys.
## How many keys the Controls page lists in its left column (the right
## column takes the rest).
const CONTROLS_PER_COLUMN := 11
const CONTROLS_RESET := "Reset keys"
const CONTROLS_BACK := "Back"
const CONTROLS_NOTE := "Menus also take the arrows, Enter, and Esc. Climbing: E eats or chalks up, Esc retreats."
## The same note when playing on a gamepad, whose buttons stay as they are.
const CONTROLS_NOTE_PAD := "These are the keyboard's keys; a gamepad's buttons stay put. B goes back, Start closes the menu."
const LISTEN_TEXT := "Press a key for %s. Esc keeps the old one."
const RESERVED_TEXT := "Esc, Enter, Tab and the arrows stay with the menus, and C and X stay second keys for Use and Talk."
## A line that plays at the chosen text speed while Text speed is selected.
const SPEED_SAMPLE := "Sample: The granite glows gold at dusk."
const HEADING := MenuInput.HEADING
const DIM := MenuInput.DIM
const PANEL_POS := Vector2(30, 16)
const PANEL_SIZE := Vector2(420, 238)
## The shortest the panel gets when it fits a short page.
const PANEL_MIN_HEIGHT := 150.0
## Settings rows on screen at once at the Normal text size (see
## _settings_rows). The list scrolls with the cursor past that.
const SETTINGS_SHOWN := 13
## Keys on screen at once on the Controls page when they stand in one column
## (the bigger text sizes), at the Normal size's row height.
const CONTROLS_SHOWN := 9
## The width of the card beside the pause menu's choices.
const CARD_WIDTH := 132.0
const NAME_WIDTH := 96
const VOLUME_SETTINGS := [Setting.MASTER_VOLUME, Setting.MUSIC_VOLUME, Setting.EFFECTS_VOLUME, Setting.AMBIENCE_VOLUME]

var _panel: PanelContainer
var _title: Label
var _footer: Label
## True from open() to close(); the panel stays up a moment longer as it fades out.
var _open := false
var _pages: Array[Control] = []
var _page := Page.MAIN
var _option_labels: Array[Label] = []
var _goal_label: Label
var _card_date: Label
var _card_name: Label
var _card_face: TextureRect
## The character screen, opened from "Your look" (in a game only).
var _creator: CharacterCreator
var _help_title: Label
var _card_stats: Label
var _setting_names: Array[Label] = []
var _settings_top := 0
var _more_label: Label
## Volume setting -> its slider bar.
var _sliders: Dictionary = {}
var _setting_values: Array[Label] = []
var _help_label: Label
var _sample_label: Label
var _sample_shown := 0.0
var _device_headers: Array[Label] = []
## Controls page: a name, key and pad label per binding, then Reset and Back.
var _control_names: Array[Label] = []
var _control_keys: Array[Label] = []
var _control_note: Label
var _controls_cursor := 0
## The binding (an index into Settings.BINDINGS) waiting for a key, or -1.
var _listening := -1
var _controls_message := ""
## Controls was opened from the Settings page, so Back goes there.
var _controls_from_settings := false
## Saves page: two lines per slot, then Back.
var _slot_labels: Array[Label] = []
var _slot_details: Array[Label] = []
var _slot_back: Label
var _slot_note: Label
var _slot_mode := SlotMode.SAVE
var _slot_cursor := 0
## The slot waiting for a second press before it's written over (0: none).
var _slot_confirm := 0
## Opened by open_slots(): backing out of Saves closes the menu.
var _slots_only := false
var _cursor := 0
var _settings_cursor := 0
var _confirm_quit := false
## The save on the way out failed, and the menu has said so.
var _quit_unsaved := false
## "Saved at 2:15 PM." after Save game, until the menu closes.
var _save_note := ""
## Nothing has happened since the last save from this menu, so quitting loses nothing.
var _just_saved := false
var _was_paused := false
## Opened by open_settings(): backing out of Settings closes the menu.
var _settings_only := false
## The bar behind the chosen row (it glides, see MenuGlide), and the
## plain style every other row gets (it keeps the rows' text in the same place).
var _select_style: StyleBoxTexture
var _plain_style: StyleBoxEmpty
## Lines a page can do without, in the order they go, when its words at a
## bigger Text size would make it taller than the screen: page -> controls.
var _optional: Dictionary = {}
## The Controls page's key rows (name, key, pad) and its "More below." note.
var _control_rows: Array = []
var _controls_top := 0
var _controls_more: Label
## Rows the list on this page gave up so the page fits the screen at this
## Text size (see _fit_panel).
var _rows_cut := 0
## The fewest rows a scrolling list keeps.
const MIN_ROWS := 3


func _ready() -> void:
	layer = 28
	UiScale.layer(self)
	add_to_group("pause_menu")
	Settings.ensure_loaded()
	Settings.apply(get_window())
	# in the field the world dims behind the menu; the title has its own veil
	if not get_parent() is TitleScreen:
		MenuInput.add_shade(self)
	add_to_group(UiText.GROUP)
	_build()


## The panel as wide as its words need at this Text size: the designed width
## at Normal, up to the whole screen at the bigger sizes.
func _panel_width() -> float:
	return UiText.px_up_to(PANEL_SIZE.x, UiScale.SCREEN.x - 8.0)


## The card beside the lists: wider with the letters, as far as the list
## beside it leaves room.
func _card_width() -> float:
	return UiText.px_up_to(CARD_WIDTH, 164.0)


## Settings rows on screen at once at this Text size.
func _settings_rows() -> int:
	return maxi(MIN_ROWS, UiText.rows(SETTINGS_SHOWN) - _rows_cut)


## Keys on screen at once on the Controls page: all of them in two columns,
## or the few that fit in one.
func _controls_rows() -> int:
	var keys := Settings.page_bindings()
	if not _controls_one_column():
		return keys
	return clampi(UiText.rows(CONTROLS_SHOWN) - _rows_cut, MIN_ROWS, keys)


## True when the Controls page stands its keys in one column, a few at a
## time: two columns side by side don't fit the bigger letters.
func _controls_one_column() -> bool:
	return UiText.big()


## The Text size changed (see UiText.relayout): the pages are built again at
## the new size, the menu staying on the page and row it was on.
func text_size_changed() -> void:
	var was_visible := _panel.visible
	var top := _settings_top
	_panel.queue_free()
	remove_child(_panel)
	_build()
	_panel.visible = was_visible
	_settings_top = top
	for i in _pages.size():
		_pages[i].visible = i == _page
		MenuInput.settle_page(_pages[i])
	_title.text = ["Paused", "Settings", "Controls", _slots_title()][_page]
	_refresh()
	_fit_panel.call_deferred()


func _build() -> void:
	_pages.clear()
	_option_labels.clear()
	_setting_names.clear()
	_setting_values.clear()
	_sliders.clear()
	_device_headers.clear()
	_control_names.clear()
	_control_keys.clear()
	_control_rows.clear()
	_slot_labels.clear()
	_slot_details.clear()
	_optional.clear()
	_panel = PanelContainer.new()
	UiInk.on_paper(_panel)
	_panel.position = Vector2(roundf((UiScale.SCREEN.x - _panel_width()) / 2.0), PANEL_POS.y)
	_panel.custom_minimum_size = Vector2(_panel_width(), PANEL_SIZE.y)
	_panel.size = _panel.custom_minimum_size
	_panel.visible = false
	add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	_panel.add_child(column)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", MenuInput.TITLE_SIZE)
	_title.add_theme_color_override("font_color", UiInk.TITLE)
	# a brass tab on the panel's top-left edge, the page's name sitting in it
	MenuInput.title_tab(_title)
	column.add_child(_title)
	column.add_child(_spacer(2))
	_select_style = _style("res://assets/ui/select.png", 3.0)
	_select_style.content_margin_left = 2.0
	_select_style.expand_margin_top = 1.0
	_select_style.expand_margin_bottom = 1.0
	_plain_style = StyleBoxEmpty.new()
	_plain_style.content_margin_left = 2.0
	_pages.append(_build_main())
	_pages.append(_build_settings())
	_pages.append(_build_controls())
	_pages.append(_build_slots())
	for page in _pages:
		column.add_child(page)
	var filler := Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(filler)
	_footer = ButtonHints.new()
	_footer.add_theme_color_override("font_color", DIM)
	column.add_child(_footer)


## A nine-slice style from a texture, with its corners [param margin] pixels in.
func _style(path: String, margin: float) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = FineArt.tex(path)
	style.texture_margin_left = margin
	style.texture_margin_top = margin
	style.texture_margin_right = margin
	style.texture_margin_bottom = margin
	return style


func _build_main() -> Control:
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 8)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 2)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.add_child(page)
	for option in OPTIONS:
		var label := _label(option)
		page.add_child(label)
		_option_labels.append(label)
	var gap := _spacer(8)
	page.add_child(gap)
	var goal_heading := _label("Goal", HEADING)
	page.add_child(goal_heading)
	_goal_label = _label("")
	_goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal_label.custom_minimum_size.x = _panel_width() - 16 - _card_width() - 8
	page.add_child(_goal_label)
	var note_gap := _spacer(4)
	page.add_child(note_gap)
	var note := _label("Save here any time. Going to bed saves too.", DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = _goal_label.custom_minimum_size.x
	page.add_child(note)
	both.add_child(_build_card())
	# with bigger letters the choices come first: the note goes, then the goal
	# (the Quests page and the card under the clock say it too)
	_optional[both] = [note, note_gap, goal_heading, _goal_label, gap, _card_name, _card_face.get_parent()]
	return both


## The card beside the pause menu, like the player's page in Stardew Valley's
## menu: your face, the day, and how your time in the Valley is going.
func _build_card() -> Control:
	var card := _card_panel()
	card.custom_minimum_size.x = _card_width()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	card.add_child(column)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", MenuInput.portrait_frame(3.0))
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# the same warm wash every portrait sits on (Portraits.backdrop)
	var wash := TextureRect.new()
	wash.texture = Portraits.backdrop("", 48)
	wash.custom_minimum_size = Vector2(48, 48)
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.add_child(wash)
	var face := TextureRect.new()
	_card_face = face
	face.texture = Portraits.for_speaker("You")
	face.custom_minimum_size = Vector2(48, 48)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	frame.add_child(face)
	frame.visible = face.texture != null
	column.add_child(frame)
	_card_name = _label("", HEADING)
	_card_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_card_name)
	_card_date = _label("", HEADING)
	_card_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_card_date)
	_card_stats = _label("")
	_card_stats.add_theme_constant_override("line_spacing", 0)
	column.add_child(_card_stats)
	return card


## What the card says: today, and a tally of the game so far.
static func card_text() -> PackedStringArray:
	var gear := 0
	for id: String in Gear.owned:
		gear += int(Gear.owned[id])
	var friends := 0
	var hearts := 0
	for id: String in Friendship.points:
		var h := Friendship.hearts(id)
		hearts += h
		if h > 0:
			friends += 1
	return PackedStringArray([
		"Food: %d energy" % Barter.food_purse(),
		"Gear: %d piece%s" % [gear, "" if gear == 1 else "s"],
		"Friends: %d (%d hearts)" % [friends, hearts],
		"Quests done: %d" % QuestLog.completed.size(),
		"Climbs: %d" % QuestLog.climbed.size(),
	])


func _build_settings() -> Control:
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 8)
	var page := VBoxContainer.new()
	# Rows sit close so thirteen settings and the hint line fit; the rest
	# scroll into view with the cursor (see _scroll_settings).
	page.add_theme_constant_override("separation", 0)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.add_child(page)
	for i in SETTING_NAMES.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var name_label := _label(SETTING_NAMES[i])
		name_label.custom_minimum_size.x = UiText.px(NAME_WIDTH)
		row.add_child(name_label)
		if i in VOLUME_SETTINGS:
			# a slider bar for each volume, ten notches, filled to the level
			var bar := Control.new()
			bar.custom_minimum_size = Vector2(52, 8)
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bar.draw.connect(_draw_slider.bind(bar, i))
			row.add_child(bar)
			_sliders[i] = bar
		var value := _label("")
		row.add_child(value)
		page.add_child(row)
		_setting_names.append(name_label)
		_setting_values.append(value)
	# what the chosen setting does, in a card beside the list
	var card := _card_panel()
	card.custom_minimum_size.x = _card_width()
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	card.add_child(column)
	_help_title = _label("", HEADING)
	column.add_child(_help_title)
	_help_label = _label("", DIM)
	_help_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help_label.custom_minimum_size.x = _card_width() - 14
	column.add_child(_help_label)
	_sample_label = _label(SPEED_SAMPLE)
	_sample_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sample_label.custom_minimum_size.x = _card_width() - 14
	column.add_child(_sample_label)
	# gold, like the journal's "More below": it tells you the list scrolls
	_more_label = _label("", HEADING)
	column.add_child(_more_label)
	both.add_child(card)
	return both


## The framed card used beside the pause menu's and settings' lists.
func _card_panel() -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", MenuInput.card_style(7.0, 5.0, 5.0, 5.0))
	return card


func _build_controls() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 0)
	# the keys in two columns side by side, so all of them fit the screen;
	# with bigger letters, one column that scrolls with the cursor
	var sides := 1 if _controls_one_column() else 2
	var grid := GridContainer.new()
	grid.columns = 3 if sides == 1 else 7
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 0)
	page.add_child(grid)
	for side in sides:
		if side == 1:
			grid.add_child(_spacer_x(10))
		grid.add_child(_label(""))
		for header in ["Keyboard", "Gamepad"]:
			var label := _label(header, HEADING)
			grid.add_child(label)
			_device_headers.append(label)
	var count := Settings.page_bindings()
	var per_column := count if sides == 1 else CONTROLS_PER_COLUMN
	_control_names.resize(count)
	_control_keys.resize(count)
	_control_rows.resize(count)
	for row in per_column:
		for side in sides:
			var i := row + side * per_column
			if side == 1:
				grid.add_child(_spacer_x(10))
			if i >= count:
				for n in 3:
					grid.add_child(_label(""))
				continue
			var b: Dictionary = Settings.BINDINGS[i]
			var name_label := _label(b.name)
			grid.add_child(name_label)
			_control_names[i] = name_label
			var key := ButtonHints.new()
			key.custom_minimum_size = Vector2(UiText.px(30), UiText.px(12))
			grid.add_child(key)
			_control_keys[i] = key
			var pad := _label(b.pad, DIM)
			grid.add_child(pad)
			_control_rows[i] = [name_label, key, pad]
	# (two columns of eleven keys leave no room for the gaps)
	if sides == 1:
		page.add_child(_spacer(2))
	var actions_row := HBoxContainer.new()
	actions_row.add_theme_constant_override("separation", 18)
	for text in [CONTROLS_RESET, CONTROLS_BACK]:
		var label := _label(text)
		actions_row.add_child(label)
		_control_names.append(label)
	# gold, like the Settings card's: it tells you the keys scroll
	_controls_more = _label("", HEADING)
	_controls_more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_controls_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	actions_row.add_child(_controls_more)
	page.add_child(actions_row)
	var note_gap := _spacer(2 if sides == 1 else 0)
	page.add_child(note_gap)
	_control_note = _label("", DIM)
	_control_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_control_note.custom_minimum_size.x = _panel_width() - 16
	page.add_child(_control_note)
	return page


## Shows the keys around the cursor when they stand in one column, and says
## when there are more above or below.
func _scroll_controls() -> void:
	var keys := Settings.page_bindings()
	var shown := _controls_rows()
	var last := maxi(keys - shown, 0)
	var at := mini(_controls_cursor, keys - 1)
	_controls_top = clampi(clampi(_controls_top, at - shown + 1, at), 0, last)
	for i in _control_rows.size():
		for control: Control in _control_rows[i]:
			control.visible = i >= _controls_top and i < _controls_top + shown
	var more: Array[String] = []
	if _controls_top > 0:
		more.append("above")
	if _controls_top < last:
		more.append("below")
	_controls_more.text = "More %s." % " and ".join(more) if not more.is_empty() else ""


## The keys on screen now on the Controls page: the first, and how many.
func controls_shown() -> Vector2i:
	return Vector2i(_controls_top, _controls_rows())


func _spacer_x(width: int) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size.x = width
	return spacer


func _build_slots() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 0)
	for n in SaveManager.SLOTS:
		var label := _label("")
		page.add_child(label)
		_slot_labels.append(label)
		var detail := _label("", DIM)
		page.add_child(detail)
		_slot_details.append(detail)
		page.add_child(_spacer(3))
	var back_gap := _spacer(4)
	page.add_child(back_gap)
	_slot_back = _label("")
	page.add_child(_slot_back)
	var note_gap := _spacer(4)
	page.add_child(note_gap)
	_slot_note = _label("", DIM)
	_slot_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_slot_note.custom_minimum_size.x = _panel_width() - 16
	page.add_child(_slot_note)
	_optional[page] = [note_gap, back_gap]
	return page


func is_open() -> bool:
	return _open


func open() -> void:
	if is_open():
		return
	_cursor = 0
	_confirm_quit = false
	_quit_unsaved = false
	_save_note = ""
	_just_saved = false
	_settings_only = false
	_slots_only = false
	_listening = -1
	var hud := get_tree().get_first_node_in_group("hud") as HUD
	if hud and not hud.device_changed.is_connected(_refresh):
		hud.device_changed.connect(_refresh)
	_open = true
	_show_page(Page.MAIN)
	_panel.visible = true
	MenuInput.pop_in(_panel)
	_was_paused = GameClock.paused
	GameClock.paused = true
	_set_player_can_act(false)
	Rumble.stop()


## Opens straight onto the Settings page; Back closes the menu.
func open_settings() -> void:
	open()
	_settings_only = true
	_show_page(Page.SETTINGS)


## Opens straight onto the Saves page, for the title screen's Load game
## (SlotMode.LOAD) or New Game (SlotMode.NEW); Back closes the menu.
func open_slots(mode: SlotMode) -> void:
	open()
	_slots_only = true
	_show_slots(mode)


## Turns to the Saves page, the cursor on the slot that makes sense: the one
## being played (Save), the newest (Load), or the first empty one (New Game).
func _show_slots(mode: SlotMode) -> void:
	_slot_mode = mode
	_slot_confirm = 0
	_save_note = ""
	var n := SaveManager.slot
	match mode:
		SlotMode.LOAD:
			n = SaveManager.latest_slot()
		SlotMode.NEW:
			n = SaveManager.first_empty_slot()
	_slot_cursor = clampi(n, 1, SaveManager.SLOTS) - 1
	_show_page(Page.SLOTS)


func close() -> void:
	if not is_open():
		return
	_open = false
	MenuInput.pop_out(_panel)
	Sound.play("ui_close")
	GameClock.paused = _was_paused
	_set_player_can_act(true)
	closed.emit()


## Sizes the panel to the page showing, centered on the screen, so a short
## page isn't a tall board with its bottom half empty.
func _fit_panel() -> void:
	var width := _panel_width()
	var most := UiScale.SCREEN.y - 8.0
	# a page too tall for the screen at this Text size gives up the lines it
	# can do without, one at a time
	var spare: Array = _optional.get(_pages[_page], [])
	for control: Control in spare:
		control.visible = true
		control.remove_meta("no_room")
	if _page == Page.MAIN:
		_refresh()
		(_card_face.get_parent() as Control).visible = _card_face.texture != null
	_panel.custom_minimum_size = Vector2(width, 0)
	_face_size(48.0)
	for control: Control in spare:
		if _panel.get_combined_minimum_size().y + 6.0 <= most:
			break
		if control == _card_face.get_parent():
			# the face stays, smaller
			_face_size(32.0)
			continue
		control.visible = false
		control.set_meta("no_room", true)
	# and a scrolling list shows fewer rows, measured with the longest words
	# its page ever holds, so the panel keeps one height as the cursor moves
	_rows_cut = 0
	if _page == Page.SETTINGS or (_page == Page.CONTROLS and _controls_one_column()):
		while true:
			if _page == Page.SETTINGS:
				_scroll_settings()
				# the card's words are fitted to the list's height afterwards
				_help_label.text = ""
				_more_label.text = "More above and below."
				_more_label.visible = true
			else:
				_scroll_controls()
				_control_note.remove_theme_font_size_override("font_size")
				_control_note.text = CONTROLS_NOTE
			var rows := _settings_rows() if _page == Page.SETTINGS else _controls_rows()
			if _panel.get_combined_minimum_size().y + 6.0 <= most or rows <= MIN_ROWS:
				break
			_rows_cut += 1
	var height := clampf(_panel.get_combined_minimum_size().y + 6.0, minf(PANEL_MIN_HEIGHT, most), most)
	_panel.size = Vector2(width, height)
	_panel.custom_minimum_size = _panel.size
	_panel.position = Vector2(roundf((UiScale.SCREEN.x - width) / 2.0), roundf((UiScale.SCREEN.y - height) / 2.0))
	_panel.pivot_offset = _panel.size / 2.0
	if _page == Page.SETTINGS or _page == Page.CONTROLS:
		_refresh()


func _face_size(side: float) -> void:
	for picture: Control in _card_face.get_parent().get_children():
		picture.custom_minimum_size = Vector2(side, side)


## Shows the SETTINGS_SHOWN rows around the cursor, and says in the card
## when there are more above or below.
func _scroll_settings() -> void:
	var shown := _settings_rows()
	var last := maxi(_setting_names.size() - shown, 0)
	_settings_top = clampi(clampi(_settings_top, _settings_cursor - shown + 1, _settings_cursor), 0, last)
	for i in _setting_names.size():
		_setting_names[i].get_parent().visible = i >= _settings_top and i < _settings_top + shown
	var more: Array[String] = []
	if _settings_top > 0:
		more.append("above")
	if _settings_top < last:
		more.append("below")
	_more_label.text = "More %s." % " and ".join(more) if not more.is_empty() else ""
	_more_label.visible = not more.is_empty()


## The settings rows on screen now: the first, and how many.
func settings_shown() -> Vector2i:
	return Vector2i(_settings_top, mini(_settings_rows(), _setting_names.size()))


## The page showing now (Page.MAIN, SETTINGS or CONTROLS).
func page() -> Page:
	return _page


func _show_page(which: Page) -> void:
	if which != _page and _open:
		MenuInput.slide_page(_pages[which], 1 if which > _page else -1)
	elif which != _page:
		MenuInput.settle_page(_pages[which])
	_page = which
	for i in _pages.size():
		_pages[i].visible = i == which
	_title.text = ["Paused", "Settings", "Controls", _slots_title()][which]
	_fit_panel.call_deferred()
	if which == Page.SETTINGS:
		_settings_cursor = 0
		_restart_sample()
	if which == Page.CONTROLS:
		_controls_cursor = 0
		_listening = -1
		_controls_message = ""
	_refresh()


func _slots_title() -> String:
	return ["Save game", "Load game", "New game"][_slot_mode]


func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		if event.is_action_pressed("pause") and _player_can_act():
			get_viewport().set_input_as_handled()
			var hud := get_tree().get_first_node_in_group("hud") as HUD
			if hud and hud.info_panel.visible:
				hud.hide_info() # Esc closes the sign you're reading first
			else:
				open()
		return
	get_viewport().set_input_as_handled()
	if _creator and _creator.is_open():
		return
	if _listening >= 0:
		_listen_input(event)
		return
	if event.is_action_pressed("ui_cancel"):
		Sound.play("ui_back")
		_back()
		return
	if event.is_action_pressed("pause"):
		# Start shuts the whole menu from any page (B steps back one).
		Sound.play("ui_back")
		close()
		return
	match _page:
		Page.MAIN:
			_main_input(event)
		Page.SETTINGS:
			_settings_input(event)
		Page.CONTROLS:
			_controls_input(event)
		Page.SLOTS:
			_slots_input(event)


## Back from the page showing: to the page that opened it, or closed.
func _back() -> void:
	match _page:
		Page.MAIN:
			close()
		Page.SETTINGS:
			if _settings_only:
				close()
			else:
				_cursor = Option.SETTINGS
				_show_page(Page.MAIN)
		Page.CONTROLS:
			if _controls_from_settings:
				_controls_from_settings = false
				_show_page(Page.SETTINGS)
				_settings_cursor = Setting.CONTROLS
				_refresh()
			else:
				_cursor = Option.CONTROLS
				_show_page(Page.MAIN)
		Page.SLOTS:
			if _slots_only:
				close()
			else:
				_cursor = Option.SAVE
				_show_page(Page.MAIN)


func _main_input(event: InputEvent) -> void:
	var step := MenuInput.vertical(event)
	if step != 0:
		_cursor = wrapi(_cursor + step, 0, OPTIONS.size())
		_confirm_quit = false
		_quit_unsaved = false
		Sound.play("ui_move")
		_refresh()
	elif MenuInput.confirm(event):
		Sound.play("ui_select")
		MenuInput.press(_option_labels[_cursor])
		match _cursor:
			Option.RESUME:
				close()
			Option.SAVE:
				_show_slots(SlotMode.SAVE)
			Option.SETTINGS:
				_show_page(Page.SETTINGS)
			Option.CONTROLS:
				_controls_from_settings = false
				_show_page(Page.CONTROLS)
			Option.LOOK:
				open_look()
			Option.REPORT:
				var report := get_tree().get_first_node_in_group("problem_report") as ProblemReport
				if report:
					report.open()
			Option.QUIT_TITLE:
				if _confirm_quit and (_save_before_leaving() or _quit_unsaved):
					quit_to_title()
				elif _confirm_quit:
					_quit_unsaved = true # said so; one more press goes anyway
					_refresh()
				else:
					_confirm_quit = true
					_refresh()
			Option.QUIT:
				if _confirm_quit and (_save_before_leaving() or _quit_unsaved):
					get_tree().quit()
				elif _confirm_quit:
					_quit_unsaved = true # said so; one more press goes anyway
					_refresh()
				else:
					_confirm_quit = true
					_refresh()


## Opens the character screen on the look you have, over the menu. Done
## puts the new look on (in the world, on the card here and everywhere your
## face shows); Esc leaves you as you were.
func open_look() -> void:
	if _creator == null:
		_creator = CharacterCreator.new()
		# a new look isn't in the save yet
		_creator.done.connect(func() -> void: _just_saved = false)
		_creator.done.connect(_on_look_closed)
		_creator.cancelled.connect(_on_look_closed)
		add_child(_creator)
	_panel.visible = false
	_creator.open(true)


func _on_look_closed() -> void:
	var player := _player()
	if player:
		player.apply_look()
	_panel.visible = _open
	_refresh()


## Saves the game on the way out (quit to title or to the desktop), so what
## was done since the last night's sleep isn't lost. False if the file
## couldn't be written.
func _save_before_leaving() -> bool:
	var auto := get_tree().get_first_node_in_group("auto_save") as AutoSave
	return auto == null or auto.save_for_quit() or not auto.failed


## Leaves the game for the title screen: the screen fades to black, every
## autoload goes back to a new game's state (NewGame.reset_all), so whatever
## is played next starts clean, and the title screen comes up.
func quit_to_title() -> void:
	_open = false
	_panel.visible = false
	# the pixel wipe every change of scene uses; the title opens out of it
	var fade := ColorRect.new()
	fade.color = Color(HUD.WIPE_COLOR, 0.0)
	fade.size = UiScale.SCREEN
	var wipe := ShaderMaterial.new()
	wipe.shader = preload("res://assets/shaders/pixel_wipe.gdshader")
	wipe.set_shader_parameter("rect_size", UiScale.SCREEN)
	fade.material = wipe
	add_child(fade)
	await Transition.run(self, Transition.COVER_TIME, func(t: float) -> void: fade.color.a = t)
	SaveManager.clear_pending()
	SaveManager._fresh = false # Continue loads the save on disk again
	NewGame.reset_all()
	get_tree().change_scene_to_file(TitleScreen.SCENE)


## Saves the game where the player stands, in the slot being played, and
## notes the time on the menu.
func save_game() -> void:
	_just_saved = SaveManager.save_game()
	if _just_saved:
		_save_note = "Saved in slot %d at %s." % [SaveManager.slot, GameClock.get_time_string()]
	else:
		_save_note = "Couldn't save. Check that the game can write to its save folder."
	_refresh()


func _slots_input(event: InputEvent) -> void:
	var rows := SaveManager.SLOTS + 1 # the slots, then Back
	var step := MenuInput.vertical(event)
	if step != 0:
		_slot_cursor = wrapi(_slot_cursor + step, 0, rows)
		_slot_confirm = 0
		Sound.play("ui_move")
		_refresh()
	elif MenuInput.confirm(event):
		if _slot_cursor >= SaveManager.SLOTS:
			Sound.play("ui_back")
			_back()
			return
		choose_slot(_slot_cursor + 1)


## Does what the Saves page does with slot [param n]: saves into it, loads
## it, or starts a new game in it. Writing over another game asks first.
func choose_slot(n: int) -> void:
	_slot_cursor = n - 1
	var used := SaveManager.slot_used(n)
	match _slot_mode:
		SlotMode.SAVE:
			if used and n != SaveManager.slot and _slot_confirm != n:
				_slot_confirm = n
				Sound.play("ui_select")
				_refresh()
				return
			_slot_confirm = 0
			var previous_slot := SaveManager.slot
			SaveManager.slot = n
			Sound.play("ui_select")
			save_game()
			if not _just_saved:
				SaveManager.slot = previous_slot
				_refresh()
		SlotMode.LOAD:
			if not used or SaveManager.slot_info(n).get("broken", false):
				Sound.play("ui_back")
				return
			Sound.play("ui_select")
			SaveManager.slot = n
			close()
			slot_chosen.emit(n)
		SlotMode.NEW:
			if used and _slot_confirm != n:
				_slot_confirm = n
				Sound.play("ui_select")
				_refresh()
				return
			Sound.play("ui_select")
			SaveManager.slot = n
			SaveManager.start_fresh()
			close()
			slot_chosen.emit(n)


func _controls_input(event: InputEvent) -> void:
	var rows := Settings.page_bindings() + 2 # the keys, Reset keys, Back
	var step := MenuInput.vertical(event)
	var side := MenuInput.horizontal(event)
	var keys := Settings.page_bindings()
	if side != 0:
		var was := _controls_cursor
		if _controls_cursor < keys:
			# Left/Right cross between the two columns of keys
			var other := _controls_cursor + side * CONTROLS_PER_COLUMN
			if _controls_one_column():
				pass # one column: nothing to cross to
			elif other >= 0 and other < keys:
				_controls_cursor = other
			elif side > 0:
				_controls_cursor = keys - 1
		else:
			# Reset keys and Back sit side by side
			_controls_cursor = keys + 1 if _controls_cursor == keys else keys
		if _controls_cursor != was:
			Sound.play("ui_move")
			_controls_message = ""
			_refresh()
	elif step != 0:
		_controls_cursor = wrapi(_controls_cursor + step, 0, rows)
		_controls_message = ""
		Sound.play("ui_move")
		_refresh()
	elif MenuInput.confirm(event):
		Sound.play("ui_select")
		if _controls_cursor == rows - 1:
			_back()
		elif _controls_cursor == rows - 2:
			reset_keys()
		else:
			_listening = _controls_cursor
			_controls_message = ""
			_refresh()


## While a key is wanted: the next key pressed is the binding's (Esc keeps
## the old key). Gamepad buttons and the mouse are ignored.
func _listen_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		if event.is_action_pressed("ui_cancel") and not event is InputEventKey:
			_listening = -1
			_refresh()
		return
	var key := event as InputEventKey
	var physical := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	if physical == KEY_ESCAPE:
		Sound.play("ui_back")
		_listening = -1
		_refresh()
		return
	bind_key(_listening, physical)


## Puts binding [param index] (into Settings.BINDINGS) on [param physical],
## saves, and tells the HUD so its hints name the new key.
func bind_key(index: int, physical: int) -> void:
	_listening = -1
	var b: Dictionary = Settings.BINDINGS[index]
	if Settings.set_key(b.id, physical):
		Sound.play("ui_select")
		_controls_message = "%s is now %s." % [b.name, Settings.key_label(physical)]
		_keys_changed()
	else:
		Sound.play("ui_back")
		_controls_message = RESERVED_TEXT
		_refresh()


func reset_keys() -> void:
	Settings.reset_keys()
	_controls_message = "Every key is back as it started."
	_keys_changed()


func _keys_changed() -> void:
	Settings.save()
	var hud := get_tree().get_first_node_in_group("hud") as HUD
	if hud:
		hud.refresh_settings()
	_refresh()


func _settings_input(event: InputEvent) -> void:
	var step := MenuInput.vertical(event)
	if step != 0:
		_settings_cursor = wrapi(_settings_cursor + step, 0, SETTING_NAMES.size())
		Sound.play("ui_move")
		_restart_sample()
		_refresh()
		return
	var change := MenuInput.horizontal(event)
	if change == 0 and MenuInput.confirm(event) and _settings_cursor == Setting.CONTROLS:
		Sound.play("ui_select")
		_controls_from_settings = true
		_show_page(Page.CONTROLS)
		return
	if change == 0 and MenuInput.confirm(event):
		if _settings_cursor == Setting.BACK:
			Sound.play("ui_back")
			if _settings_only:
				close()
				return
			_cursor = OPTIONS.find("Settings")
			_show_page(Page.MAIN)
			return
		change = 1
		# E steps a volume up, and from 100% round to Off (Left/Right stop at
		# the ends, so Left from Off never jumps to full).
		if _settings_cursor in [Setting.MASTER_VOLUME, Setting.MUSIC_VOLUME, Setting.EFFECTS_VOLUME, Setting.AMBIENCE_VOLUME] \
				and _volume(_settings_cursor) >= Settings.MAX_VOLUME:
			change = -Settings.MAX_VOLUME
	if change != 0:
		change_setting(_settings_cursor, change)
		if _settings_cursor < _setting_values.size():
			MenuInput.press(_setting_values[_settings_cursor])


## Steps setting [param which] (a Setting) by [param step], then saves and applies it.
func change_setting(which: int, step: int) -> void:
	match which:
		Setting.TEXT_SPEED:
			Settings.text_speed = wrapi(Settings.text_speed + step, 0, Settings.TextSpeed.size()) as Settings.TextSpeed
			_restart_sample()
		Setting.TEXT_SIZE:
			Settings.text_size = wrapi(Settings.text_size + step, 0, Settings.TextSize.size()) as Settings.TextSize
			Settings.apply_font()
			# every screen that is up lays itself out again, this one too
			UiText.relayout.call_deferred(get_tree())
		Setting.FONT:
			Settings.pixel_font = not Settings.pixel_font
			Settings.apply_font()
		Setting.GRAPHICS:
			var order := Settings.GRAPHICS_ORDER
			Settings.graphics = order[wrapi(order.find(Settings.graphics) + step, 0, order.size())]
			# picking Auto again looks afresh at how the game runs here
			Settings.auto_low = false
		Setting.FULLSCREEN:
			var count := Settings.FULLSCREEN_NAMES.size()
			Settings.set_fullscreen_choice(wrapi(Settings.fullscreen_choice() + step, 0, count))
		Setting.WINDOW_SIZE:
			if Settings.fullscreen:
				return
			Settings.window_scale = clampi(Settings.window_scale + step, Settings.MIN_SCALE, Settings.max_window_scale())
		Setting.VSYNC:
			Settings.vsync = not Settings.vsync
		Setting.PROMPTS:
			Settings.prompts = wrapi(Settings.prompts + step, 0, Settings.Prompts.size()) as Settings.Prompts
		Setting.TIPS:
			Settings.tips = not Settings.tips
		Setting.REPLAY_LESSONS:
			if Lessons.learned_count() > 0:
				Lessons.replay()
				Sound.play("ui_select")
		Setting.TIMING:
			Settings.timing = wrapi(Settings.timing + step, 0, Settings.Timing.size()) as Settings.Timing
		Setting.HOLD_TAPS:
			Settings.hold_taps = not Settings.hold_taps
		Setting.CLIMB_MOVES:
			Settings.climb_moves = wrapi(Settings.climb_moves + step, 0, Settings.ClimbMoves.size()) as Settings.ClimbMoves
		Setting.RUNOUT_FEAR:
			Settings.runout_fear = wrapi(Settings.runout_fear + step, 0, Settings.RunoutFear.size()) as Settings.RunoutFear
		Setting.VIBRATION:
			Settings.vibration = not Settings.vibration
			if Settings.vibration:
				Rumble.play("crux") # so you feel what you turned on
			else:
				Rumble.stop()
		Setting.PAUSE_AWAY:
			Settings.pause_away = not Settings.pause_away
		Setting.AUTO_RUN:
			Settings.auto_run = not Settings.auto_run
		Setting.WIND:
			Settings.wind = not Settings.wind
		Setting.SCREEN_SHAKE:
			Settings.screen_shake = not Settings.screen_shake
		Setting.REDUCE_FLASHES:
			Settings.reduce_flashes = not Settings.reduce_flashes
		Setting.CAMERA_MOVES:
			Settings.camera_moves = not Settings.camera_moves
		Setting.WAYFINDING:
			Settings.wayfinding = not Settings.wayfinding
		Setting.COMPASS:
			Settings.compass = not Settings.compass
		Setting.ARRIVAL_TITLES:
			Settings.arrival_titles = not Settings.arrival_titles
		Setting.CAPTIONS:
			Settings.captions = not Settings.captions
			if Settings.captions:
				Captions.note("door") # so you see what you turned on
		Setting.MASTER_VOLUME:
			Settings.master_volume = clampi(Settings.master_volume + step, 0, Settings.MAX_VOLUME)
		Setting.MUSIC_VOLUME:
			Settings.music_volume = clampi(Settings.music_volume + step, 0, Settings.MAX_VOLUME)
		Setting.EFFECTS_VOLUME:
			Settings.effects_volume = clampi(Settings.effects_volume + step, 0, Settings.MAX_VOLUME)
		Setting.AMBIENCE_VOLUME:
			Settings.ambience_volume = clampi(Settings.ambience_volume + step, 0, Settings.MAX_VOLUME)
		_:
			return
	Settings.save()
	Settings.apply(get_window())
	Sound.apply_volumes()
	if which in [Setting.MASTER_VOLUME, Setting.EFFECTS_VOLUME]:
		Sound.play("ui_select", 0.0, 0.0) # a sample at the new level
	else:
		Sound.play("ui_select", -4.0, 0.03) # a click for the choice changed
	var hud := get_tree().get_first_node_in_group("hud") as HUD
	if hud:
		hud.refresh_settings()
	_refresh()


func _process(delta: float) -> void:
	if not is_open() or _page != Page.SETTINGS or not _sample_label.visible:
		return
	var cps := Settings.chars_per_second()
	if cps <= 0.0 or _sample_shown >= SPEED_SAMPLE.length():
		_sample_label.visible_characters = -1
		return
	_sample_shown += delta * cps
	_sample_label.visible_characters = int(_sample_shown)


## The card beside the settings is as tall as the list. A long explanation
## at a bigger Text size is drawn a step smaller if it wouldn't fit (never
## smaller than Normal), so the card never pushes the menu off the screen.
func _fit_help() -> void:
	var card := _help_label.get_parent().get_parent() as Control
	var list := _setting_names[0].get_parent().get_parent() as Control
	var words := _help_label.text
	_help_label.text = ""
	_help_label.remove_theme_font_size_override("font_size")
	var room := list.get_combined_minimum_size().y - card.get_combined_minimum_size().y + _help_label.get_minimum_size().y
	_help_label.text = words
	UiText.fit_label(_help_label, _help_label.custom_minimum_size.x, maxf(room, 20.0))


func _restart_sample() -> void:
	_sample_shown = 0.0
	_sample_label.visible_characters = 0 if Settings.chars_per_second() > 0.0 else -1


func _refresh() -> void:
	for i in _option_labels.size():
		var text: String = OPTIONS[i]
		if i == Option.SAVE and _save_note != "":
			text += "   " + _save_note
		elif i == Option.QUIT and _confirm_quit and i == _cursor:
			text = QUIT_FAILED if _quit_unsaved else QUIT_SAVED if _just_saved else QUIT_CONFIRM
		elif i == Option.QUIT_TITLE and _confirm_quit and i == _cursor:
			text = QUIT_FAILED if _quit_unsaved else TITLE_SAVED if _just_saved else TITLE_CONFIRM
		_set_choice(_option_labels[i], text, i == _cursor)
	_goal_label.text = HUD.objective_text() if HUD.objective_text() != "" else "Explore, and talk to people around the Valley."
	_card_face.texture = Portraits.for_speaker("You")
	_card_date.text = "%s, Year %d" % [GameClock.get_date_string(), GameClock.year]
	_card_name.text = PlayerLook.player_name
	_card_name.visible = PlayerLook.player_name != "" and not _card_name.has_meta("no_room")
	_card_stats.text = "\n".join(card_text())
	for i in _setting_names.size():
		_set_choice(_setting_names[i], SETTING_NAMES[i], i == _settings_cursor, [_setting_names[i].get_parent() as Control])
		_setting_values[i].text = _setting_value(i)
		if _sliders.has(i):
			_sliders[i].queue_redraw()
		_setting_values[i].modulate = UiInk.FADED if i == Setting.WINDOW_SIZE and Settings.fullscreen else Color.WHITE
	_scroll_settings()
	# "Press E (A)" names the button in use: the rebound key, or the pad's A
	_help_label.text = SETTING_HELP[_settings_cursor].replace("E (A)", MenuInput.button(get_tree(), "E", "A"))
	_help_title.text = SETTING_NAMES[_settings_cursor]
	if _settings_only and _settings_cursor == Setting.BACK:
		_help_label.text = "Back to the title screen."
	_sample_label.visible = _settings_cursor == Setting.TEXT_SPEED
	_fit_help()
	_refresh_controls()
	# reads each save from disk, so only for the page that shows them
	if _page == Page.SLOTS:
		_refresh_slots()
	# Mark the column for the device in use, in words as well as color.
	var gamepad := MenuInput.button(get_tree(), "k", "g") == "g"
	for i in _device_headers.size():
		var pad := i % 2 == 1
		_device_headers[i].text = ["Keyboard", "Gamepad"][i % 2]
		_device_headers[i].modulate = Color.WHITE if pad == gamepad else UiInk.FADED
	_footer.text = _footer_text()


func _refresh_controls() -> void:
	for i in _control_names.size():
		var text: String = Settings.BINDINGS[i].name if i < Settings.page_bindings() else [CONTROLS_RESET, CONTROLS_BACK][i - Settings.page_bindings()]
		var also: Array[Control] = []
		if i < _control_keys.size():
			# the bar runs over the row's key and pad columns too
			var key := _control_keys[i]
			also.append(key)
			also.append(key.get_parent().get_child(key.get_index() + 1) as Control)
		_set_choice(_control_names[i], text, i == _controls_cursor, also)
	_scroll_controls()
	for i in _control_keys.size():
		var id: String = Settings.BINDINGS[i].id
		_control_keys[i].text = "..." if i == _listening else "[%s]" % Settings.key_label(Settings.key_for(id))
		_control_keys[i].modulate = Color.WHITE if Settings.key_for(id) == int(Settings.BINDINGS[i].key) else Color(1.0, 0.8, 0.5)
	if _listening >= 0:
		_control_note.text = LISTEN_TEXT % Settings.BINDINGS[_listening].name
	elif _controls_message != "":
		_control_note.text = _controls_message
	elif ButtonHints.gamepad(get_tree()):
		_control_note.text = CONTROLS_NOTE_PAD
	else:
		_control_note.text = CONTROLS_NOTE
	if _controls_one_column():
		# the note keeps the two lines the page was measured with: longer
		# words are drawn a step smaller (never smaller than Normal)
		var two_lines := _control_note.get_theme_font("font").get_height(10) * 2.0 + 2.0
		_control_note.custom_minimum_size.y = two_lines
		UiText.fit_label(_control_note, _control_note.custom_minimum_size.x, two_lines)


## Each slot's two lines: "Slot 1   Spring 4 (Thu), Year 1" and where and
## when, or "Empty".
func _refresh_slots() -> void:
	for i in _slot_labels.size():
		var n := i + 1
		var info := SaveManager.slot_info(n)
		var text := "Slot %d   " % n
		var detail := ""
		if info.is_empty():
			text += "Empty"
			detail = "Start a new game here." if _slot_mode == SlotMode.NEW else "Nothing saved here yet."
		elif info.get("broken", false):
			text += "Can't be read"
		else:
			text += str(info.date)
			var parts := PackedStringArray()
			if str(info.place) != "":
				parts.append(str(info.place))
			parts.append(str(info.time))
			if str(info.get("name", "")) != "":
				parts.insert(0, str(info.name))
			if int(info.saved_at) > 0:
				parts.append("saved " + _when(int(info.saved_at)))
			detail = " · ".join(parts)
		if _slot_mode == SlotMode.SAVE and n == SaveManager.slot and not _slots_only:
			text += "   (this game)"
		if _slot_confirm == n:
			detail = "Press again to replace this game." if _slot_mode == SlotMode.SAVE else "Press again to start over here. The old game is replaced when you first sleep."
		_set_choice(_slot_labels[i], text, i == _slot_cursor, [_slot_details[i] as Control])
		_slot_details[i].text = "      " + detail
	_set_choice(_slot_back, "Back", _slot_cursor >= SaveManager.SLOTS)
	_slot_note.add_theme_color_override("font_color", HEADING if _save_note != "" else DIM)
	match _slot_mode:
		SlotMode.SAVE when _save_note != "":
			_slot_note.text = _save_note
		SlotMode.SAVE:
			_slot_note.text = "Save into any slot. Saving in another slot keeps this game there from now on, and going to bed saves there too."
		SlotMode.LOAD:
			_slot_note.text = "Pick a game to carry on."
		SlotMode.NEW:
			_slot_note.text = "Pick a slot for the new game. Each slot is its own game."


## "Nov 5, 7:24 PM" for a Unix time, in the computer's time zone.
static func _when(unix: int) -> String:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0))
	var d := Time.get_datetime_dict_from_unix_time(unix + bias * 60)
	const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	var hour := int(d.hour)
	return "%s %d, %d:%02d %s" % [MONTHS[int(d.month) - 1], int(d.day), 12 if hour % 12 == 0 else hour % 12, int(d.minute), "AM" if hour < 12 else "PM"]


## "< Normal >" for a setting's current value.
func _setting_value(which: int) -> String:
	var value := ""
	match which:
		Setting.TEXT_SPEED:
			value = Settings.TEXT_SPEED_NAMES[Settings.text_speed]
		Setting.TEXT_SIZE:
			value = Settings.TEXT_SIZE_NAMES[Settings.text_size]
		Setting.FONT:
			value = "Pixel" if Settings.pixel_font else "Smooth"
		Setting.GRAPHICS:
			value = Settings.graphics_name()
			if Settings.graphics_pending():
				value += " (on restart)"
		Setting.FULLSCREEN:
			value = Settings.FULLSCREEN_NAMES[Settings.fullscreen_choice()]
		Setting.WINDOW_SIZE:
			if Settings.fullscreen:
				return "(full screen)"
			value = "%dx  (%d x %d)" % [Settings.window_scale, Settings.BASE_SIZE.x * Settings.window_scale, Settings.BASE_SIZE.y * Settings.window_scale]
		Setting.VSYNC:
			value = "On" if Settings.vsync else "Off"
		Setting.PROMPTS:
			value = Settings.PROMPT_NAMES[Settings.prompts]
		Setting.TIPS:
			value = "On" if Settings.tips else "Off"
		Setting.REPLAY_LESSONS:
			var n := Lessons.learned_count()
			return "%d learned" % n if n > 0 else "all to learn"
		Setting.TIMING:
			value = Settings.TIMING_NAMES[Settings.timing]
		Setting.HOLD_TAPS:
			value = "On" if Settings.hold_taps else "Off"
		Setting.CLIMB_MOVES:
			value = Settings.CLIMB_MOVE_NAMES[Settings.climb_moves]
		Setting.RUNOUT_FEAR:
			value = Settings.RUNOUT_FEAR_NAMES[Settings.runout_fear]
		Setting.VIBRATION:
			value = "On" if Settings.vibration else "Off"
		Setting.PAUSE_AWAY:
			value = "On" if Settings.pause_away else "Off"
		Setting.AUTO_RUN:
			value = "On" if Settings.auto_run else "Off"
		Setting.WIND:
			value = "On" if Settings.wind else "Off"
		Setting.SCREEN_SHAKE:
			value = "On" if Settings.screen_shake else "Off"
		Setting.REDUCE_FLASHES:
			value = "On" if Settings.reduce_flashes else "Off"
		Setting.CAMERA_MOVES:
			value = "On" if Settings.camera_moves else "Off"
		Setting.WAYFINDING:
			value = "On" if Settings.wayfinding else "Off"
		Setting.COMPASS:
			value = "On" if Settings.compass and Settings.wayfinding else "Off"
		Setting.ARRIVAL_TITLES:
			value = "On" if Settings.arrival_titles else "Off"
		Setting.CAPTIONS:
			value = "On" if Settings.captions else "Off"
		Setting.MASTER_VOLUME, Setting.MUSIC_VOLUME, Setting.EFFECTS_VOLUME, Setting.AMBIENCE_VOLUME:
			value = _volume_text(_volume(which))
		_:
			return ""
	return "‹  %s  ›" % value


## A volume's slider: ten beveled notches in a brass-rimmed track, gold up to
## the level on the chosen row.
func _draw_slider(bar: Control, which: int) -> void:
	var level := _volume(which)
	var chosen := which == _settings_cursor
	var on := Color("e08a2c") if chosen else Color("b98a52")
	var off := Color("ead8b0")
	bar.draw_rect(Rect2(0, 0, 52, 8), UiInk.OUTLINE)
	bar.draw_rect(Rect2(0, 7, 52, 1), Color("8a5c36"))
	bar.draw_rect(Rect2(51, 0, 1, 8), Color("8a5c36"))
	for n in Settings.MAX_VOLUME:
		var notch := Rect2(1 + n * 5, 1, 4, 6)
		if n < level:
			bar.draw_rect(notch, on)
			bar.draw_rect(Rect2(notch.position, Vector2(4, 1)), on.lightened(0.38))
			bar.draw_rect(Rect2(notch.position + Vector2(0, 5), Vector2(4, 1)), on.darkened(0.3))
		else:
			bar.draw_rect(notch, off)
			bar.draw_rect(Rect2(notch.position, Vector2(4, 1)), off.darkened(0.28))


## The level of volume setting [param which] (0 to Settings.MAX_VOLUME).
func _volume(which: int) -> int:
	match which:
		Setting.MASTER_VOLUME:
			return Settings.master_volume
		Setting.MUSIC_VOLUME:
			return Settings.music_volume
		Setting.EFFECTS_VOLUME:
			return Settings.effects_volume
	return Settings.ambience_volume


## "70%", or "Off" at 0.
func _volume_text(level: int) -> String:
	return "Off" if level <= 0 else "%d%%" % (level * 100 / Settings.MAX_VOLUME)


func _footer_text() -> String:
	var tree := get_tree()
	var choose := MenuInput.button(tree, "Up/Down", "D-pad")
	var ok := MenuInput.button(tree, "E", "A")
	var back := MenuInput.button(tree, "Esc", "B")
	match _page:
		Page.SETTINGS:
			# the Controls row opens a page and Back leaves: neither changes
			if _settings_cursor == Setting.CONTROLS:
				return "[%s] Choose   [%s] Open   [%s] Back" % [choose, ok, back]
			if _settings_cursor == Setting.BACK:
				return "[%s] Choose   [%s] Back" % [choose, ok]
			return "[%s] Choose   [%s] Change   [%s] Back" % [choose, MenuInput.button(tree, "Left/Right", "D-pad L/R"), back]
		Page.CONTROLS:
			if _listening >= 0:
				return "Press any key   [%s] Cancel" % back
			return "[%s] Choose   [%s] Change key   [%s] Back" % [MenuInput.button(tree, "Arrows", "D-pad"), ok, back]
		Page.SLOTS:
			return "[%s] Choose   [%s] %s   [%s] Back" % [choose, ok, ["Save here", "Load", "Start here"][_slot_mode], back]
	return "[%s] Choose   [%s] Select   [%s] Resume" % [choose, ok, back]


## A menu line: an arrow, gold and a highlight bar when chosen, so it shows without the color too.
func _set_choice(label: Label, text: String, chosen: bool, also: Array[Control] = []) -> void:
	label.text = "   " + text
	MenuInput.mark(label, chosen)
	label.add_theme_color_override("font_color", HEADING if chosen else UiInk.TEXT)
	# the bar behind the chosen line is one per page and glides between lines
	label.add_theme_stylebox_override("normal", _plain_style)
	if chosen:
		var page := _page_of(label)
		if page:
			MenuGlide.of(page, _select_style).go_to(label, also)


## The page that holds [param line], or null.
func _page_of(line: Control) -> Control:
	var node: Node = line
	while node and node != _panel:
		if node.get_parent() != null and _pages.has(node):
			return node as Control
		node = node.get_parent()
	return null


func _label(text: String, color := UiInk.TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	return label


func _spacer(height: int) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = height
	return spacer


func _player() -> Player:
	var world := get_tree().get_first_node_in_group("world")
	return world.player if world else null


func _player_can_act() -> bool:
	var player := _player()
	return player != null and player.can_act


func _set_player_can_act(value: bool) -> void:
	var player := _player()
	if player:
		player.can_act = value
