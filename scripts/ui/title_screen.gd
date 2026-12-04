class_name TitleScreen
extends Control
## The first screen: the game's name over a painted view of the Valley, and
## Continue and Load game (when there is a save), New Game (by way of the
## character screen, CharacterCreator), Settings, Credits and Quit. Up/Down choose, E (A) or Enter selects. Continue carries
## on the game saved most recently; Load game and New Game open the pause
## menu's Saves page on its own, to pick one of the save slots; Settings opens
## its Settings page (with Controls inside); Credits opens the credits.
##
## Behind it all is a pixel painting of the Valley (assets/ui/title_background.png):
## El Capitan, Half Dome far off, Bridalveil Fall, which shimmers. Small
## clouds drift over it and now and then a pair of ravens glides across
## (TitleSky). On opening, the picture fades up, the logo drops in, and the
## menu fades in under it; any key finishes that at once.

const WORLD_SCENE := "res://scenes/world/world.tscn"
const SCENE := "res://scenes/ui/title_screen.tscn"
const SCREEN := Vector2(480, 270)
const BACKGROUND := "res://assets/ui/title_background.png"
## Where Bridalveil Fall is in the background, for the shimmer: the middle of
## the water at its lip and where it meets the mist, and its half width there.
const FALL_TOP := Vector2(381.5, 147)
const FALL_BOTTOM := Vector2(371.5, 186)
const FALL_HALF_WIDTH := Vector2(1, 1)

enum Option { CONTINUE, NEW_GAME, SETTINGS, CREDITS, QUIT, LOAD }
const OPTION_NAMES := ["Continue", "New game", "Settings", "Credits", "Quit", "Load game"]
const HEADING := Color(1, 0.831, 0.541)
const DIM := Color(0.961, 0.933, 0.878, 0.6)
const MENU_POS := Vector2(176, 128)
const MENU_WIDTH := 128.0
## The veil over the painting while a page is open on the title, and how long
## the menu takes to step back under it and come forward again.
const VEIL := Color(0.055, 0.035, 0.03, 0.55)
const COVER_TIME := 0.14
const UNCOVER_TIME := 0.22
## How far the menu sinks as it steps back (it rises back into place).
const COVER_DROP := 6.0

var _options: Array[int] = []
var _labels: Array[Label] = []
var _cursor := 0
var _starting := false
var _time := 0.0
var _shimmer: Control
var _menu: PanelContainer
var _hint: Label
var _footer: Label
var _footer_band: PanelContainer
var _fade: ColorRect
var _select_style: StyleBoxTexture
var _plain_style: StyleBoxEmpty
var _pause: PauseMenu
var _credits: Credits
## "Who's arriving?", between picking New Game and the game starting.
var _creator: CharacterCreator
## The logo and tagline, which drop in when the screen opens.
var _logo: Control
var _intro: Tween
## Whether the clock was stopped before the title came up (see _enter_tree).
var _clock_was_paused := false
## A soft dark veil over the painting while a page (Settings, Saves, the
## credits, the character screen) is open over the title, so the page reads
## and the menu under it steps back rather than blinking out.
var _veil: ColorRect
var _covered := false
var _cover_tween: Tween


## The clock waits while the title is up, and goes back as it was when the
## title goes: otherwise it ran on behind the menu, so a new game started
## hours into its first day, or (after a quarter of an hour) at the 2 AM
## curfew with the clock stopped there.
func _enter_tree() -> void:
	_clock_was_paused = GameClock.paused
	GameClock.paused = true


func _exit_tree() -> void:
	GameClock.paused = _clock_was_paused


func _ready() -> void:
	add_to_group("title_screen")
	size = SCREEN
	scale = Vector2(UiScale.FACTOR, UiScale.FACTOR)
	Settings.ensure_loaded()
	Settings.apply(get_window())
	_build_background()
	_build_title()
	_veil = ColorRect.new()
	_veil.color = VEIL
	_veil.size = SCREEN
	_veil.modulate.a = 0.0
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)
	_build_menu()
	_play_intro()
	_pause = PauseMenu.new()
	_pause.closed.connect(_refresh)
	_pause.slot_chosen.connect(_on_slot_chosen)
	add_child(_pause)
	_creator = CharacterCreator.new()
	_creator.done.connect(_start_new)
	_creator.cancelled.connect(_on_creator_cancelled)
	add_child(_creator)
	_credits = Credits.new()
	_credits.closed.connect(_refresh)
	add_child(_credits)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.size = SCREEN
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_intro.tween_property(_fade, "color:a", 0.0, 0.6)
	Sound.set_ambience("title")
	_refresh()


func _build_background() -> void:
	var background := TextureRect.new()
	background.texture = load(BACKGROUND)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE # the painting is 32px-grade (960x540)
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.size = SCREEN
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	add_child(TitleSky.new())
	# Drawn on its own node so it stays above the background.
	_shimmer = Control.new()
	_shimmer.size = SCREEN
	_shimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shimmer.draw.connect(_draw_shimmer)
	add_child(_shimmer)


## The logo: the name in carved gold letters, a deep dark extrusion under
## them, a lighter gold on the top half of each letter like a sign catching
## the sun, and a small pixel divider above the tagline.
const LOGO_TOP := 22.0
const LOGO_SIZE := 38
const GOLD_LIGHT := Color("ffd48a")
const GOLD_DEEP := Color("d8a63b")
const LOGO_INK := Color("2a1b14")
const LOGO_EXTRUDE := Color("6b4829")


## Fades the menu up after the logo has dropped into place.
const INTRO_LOGO_DELAY := 0.35
const INTRO_LOGO_TIME := 0.8
const INTRO_MENU_DELAY := 0.9
const INTRO_MENU_TIME := 0.5
const INTRO_ROW_TIME := 0.2
const INTRO_ROW_STEP := 0.05


func _play_intro() -> void:
	_logo.modulate.a = 0.0
	_logo.position.y = -14.0
	_menu.modulate.a = 0.0
	_footer_band.modulate.a = 0.0
	_intro = create_tween().set_parallel(true)
	_intro.tween_property(_logo, "modulate:a", 1.0, INTRO_LOGO_TIME * 0.6).set_delay(INTRO_LOGO_DELAY)
	_intro.tween_property(_logo, "position:y", 0.0, INTRO_LOGO_TIME).set_delay(INTRO_LOGO_DELAY) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for node: CanvasItem in [_menu, _footer_band]:
		_intro.tween_property(node, "modulate:a", 1.0, INTRO_MENU_TIME).set_delay(INTRO_MENU_DELAY)
	# the lines come in one after another as the frame fades up
	for i in _labels.size():
		_labels[i].modulate.a = 0.0
		_intro.tween_property(_labels[i], "modulate:a", 1.0, INTRO_ROW_TIME) \
			.set_delay(INTRO_MENU_DELAY + 0.1 + i * INTRO_ROW_STEP)


## True while the logo and menu are still coming in.
func intro_playing() -> bool:
	return _intro != null and _intro.is_running()


## Jumps the opening to its end (any key does this).
func finish_intro() -> void:
	if not intro_playing():
		return
	_intro.kill()
	_logo.modulate.a = 1.0
	_logo.position.y = 0.0
	_menu.modulate.a = 1.0
	_footer_band.modulate.a = 1.0
	for label in _labels:
		label.modulate.a = 1.0
	_fade.color.a = 0.0


func _logo_label(text: String, color: Color, outline: int, at: Vector2) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", LOGO_SIZE)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", LOGO_INK)
	label.add_theme_constant_override("outline_size", outline)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = at
	label.size = Vector2(SCREEN.x, 50)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _build_title() -> void:
	_logo = Control.new()
	_logo.size = SCREEN
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo)
	var name: String = ProjectSettings.get_setting("application/config/name")
	# the extrusion: the letters stacked downward in dark wood
	for dy in [4, 3, 2]:
		_logo.add_child(_logo_label(name, LOGO_EXTRUDE, 8, Vector2(0, LOGO_TOP + dy)))
	_logo.add_child(_logo_label(name, GOLD_DEEP, 6, Vector2(0, LOGO_TOP)))
	# the lit top half of each letter, clipped to the upper part of the line
	var lit := Control.new()
	lit.clip_contents = true
	lit.position = Vector2(0, LOGO_TOP)
	lit.size = Vector2(SCREEN.x, 27)
	lit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lit.add_child(_logo_label(name, GOLD_LIGHT, 0, Vector2.ZERO))
	_logo.add_child(lit)
	# a divider: two gold rules either side of a small diamond
	var divider := Control.new()
	divider.position = Vector2(SCREEN.x / 2.0 - 60, LOGO_TOP + 56)
	divider.size = Vector2(120, 5)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider.draw.connect(func() -> void:
		for side in [Rect2(0, 2, 52, 1), Rect2(68, 2, 52, 1)]:
			divider.draw_rect(side.grow(1), LOGO_INK)
			divider.draw_rect(side, GOLD_DEEP)
		var d := PackedVector2Array([Vector2(60, -1), Vector2(64, 3), Vector2(60, 7), Vector2(56, 3)])
		divider.draw_colored_polygon(d, LOGO_INK)
		divider.draw_colored_polygon(PackedVector2Array([Vector2(60, 0), Vector2(63, 3), Vector2(60, 6), Vector2(57, 3)]), GOLD_LIGHT))
	_logo.add_child(divider)
	var tagline := Label.new()
	tagline.text = ProjectSettings.get_setting("application/config/description")
	_on_band(tagline, LOGO_TOP + 63, _logo)


## Sets [param label] on a carved dark band with brass trim across the picture
## at [param y], so its letters stay crisp over the painting without a heavy outline.
func _on_band(label: Label, y: float, parent: Node = self) -> PanelContainer:
	var band := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.09, 0.065, 0.72)
	style.border_color = Color(0.76, 0.58, 0.3, 0.75)
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 1.0
	style.content_margin_bottom = 1.0
	style.anti_aliasing = false
	band.add_theme_stylebox_override("panel", style)
	label.add_theme_color_override("font_outline_color", Color(0.165, 0.106, 0.078))
	label.add_theme_constant_override("outline_size", 2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	band.add_child(label)
	band.position.y = y
	# centred whenever it knows its width
	var centre := func() -> void: band.position.x = roundf((SCREEN.x - band.size.x) / 2.0)
	band.resized.connect(centre)
	parent.add_child(band)
	centre.call_deferred()
	return band


func _build_menu() -> void:
	_select_style = MenuInput.nine_slice("res://assets/ui/select.png", 3.0)
	_select_style.content_margin_left = 2.0
	_select_style.expand_margin_top = 1.0
	_select_style.expand_margin_bottom = 1.0
	# the bar reaches past the line instead of padding it (see MenuGlide)
	_select_style.content_margin_top = 0.0
	_select_style.content_margin_bottom = 0.0
	_plain_style = StyleBoxEmpty.new()
	_plain_style.content_margin_left = 2.0
	_menu = PanelContainer.new()
	_menu.position = MENU_POS
	_menu.custom_minimum_size.x = MENU_WIDTH
	# a little more room under the last line, clear of the frame
	var frame := _menu.get_theme_stylebox("panel").duplicate() as StyleBox
	frame.content_margin_bottom = 7.0
	frame.content_margin_top = 5.0
	_menu.add_theme_stylebox_override("panel", frame)
	add_child(_menu)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	_menu.add_child(column)
	if SaveManager.latest_slot() > 0:
		_options.append(Option.CONTINUE)
	if SaveManager.any_save():
		_options.append(Option.LOAD)
	_options.append_array([Option.NEW_GAME, Option.SETTINGS, Option.CREDITS, Option.QUIT])
	for option in _options:
		var label := Label.new()
		column.add_child(label)
		_labels.append(label)
	_hint = Label.new()
	_hint.add_theme_color_override("font_color", HEADING)
	_hint.add_theme_color_override("font_outline_color", Color(0.165, 0.106, 0.078))
	_hint.add_theme_constant_override("outline_size", 2)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.position = Vector2(40, 228)
	_hint.size = Vector2(SCREEN.x - 80, 16)
	add_child(_hint)
	_footer = ButtonHints.new()
	_footer.add_theme_color_override("font_color", Color(0.961, 0.933, 0.878, 0.8))
	_footer_band = _on_band(_footer, SCREEN.y - 17)


## The options on the menu now, in order (Continue only with a save).
func options() -> Array[int]:
	return _options


func cursor_option() -> int:
	return _options[_cursor]


func _process(delta: float) -> void:
	_time += delta
	_shimmer.queue_redraw()


## Bridalveil shimmers, as on the climbing screen: three streams of bright
## flecks running down the water.
func _draw_shimmer() -> void:
	for y in range(int(FALL_TOP.y), int(FALL_BOTTOM.y), 3):
		var t := inverse_lerp(FALL_TOP.y, FALL_BOTTOM.y, y)
		var mid := lerpf(FALL_TOP.x, FALL_BOTTOM.x, t)
		var half := lerpf(FALL_HALF_WIDTH.x, FALL_HALF_WIDTH.y, t)
		for stream in 3:
			var phase := _time * 7.0 + y * 0.21 + stream * 1.1
			if fmod(phase, 3.0) >= 1.0:
				continue
			var x := mid + (stream - 1) * half * 0.7 + sin(_time * 3.0 + y * 0.3 + stream) * 1.2
			_shimmer.draw_rect(Rect2(Vector2(roundf(x), y), Vector2(1, 2)), Color(0.961, 0.933, 0.878, 0.8))


## Hints on the title (and the pages over it) follow the device in hand.
func _input(event: InputEvent) -> void:
	if MenuInput.note_device(event):
		_refresh()
		_pause._refresh()
		_credits.refresh_footer()
		_creator._refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		finish_intro() # the menu works at once; a key just hurries the opening
	if _starting or _pause.is_open() or _credits.is_open() or _creator.is_open():
		return
	var step := MenuInput.vertical(event)
	if step != 0:
		get_viewport().set_input_as_handled()
		_cursor = wrapi(_cursor + step, 0, _options.size())
		Sound.play("ui_move")
		_refresh()
	elif MenuInput.confirm(event) or (event.is_action_pressed("pause") and not event.is_action_pressed("ui_cancel")):
		# (Start picks too, as on a console title screen)
		get_viewport().set_input_as_handled()
		select(cursor_option())
	elif MenuInput.is_pad_back(event) or event.is_action_pressed("ui_cancel"):
		# There's nothing behind the title to go back to: back puts the
		# cursor on Quit, as on a console, and a second press is still only a
		# move (quitting always takes a confirm).
		get_viewport().set_input_as_handled()
		var quit := _options.find(Option.QUIT)
		if _cursor != quit:
			_cursor = quit
			Sound.play("ui_back")
			_refresh()


## Does what the menu option does (Option.CONTINUE, NEW_GAME, ...).
func select(option: int) -> void:
	_cursor = maxi(_options.find(option), 0)
	if _cursor < _labels.size():
		MenuInput.press(_labels[_cursor])
	match option:
		Option.CONTINUE:
			Sound.play("ui_select")
			SaveManager.slot = maxi(SaveManager.latest_slot(), 1)
			_start()
		Option.LOAD:
			Sound.play("ui_select")
			_pause.open_slots(PauseMenu.SlotMode.LOAD)
		Option.NEW_GAME:
			Sound.play("ui_select")
			if not SaveManager.any_save():
				# the first game goes in slot 1 without asking
				SaveManager.slot = 1
				SaveManager.start_fresh()
				_creator.open()
			else:
				_pause.open_slots(PauseMenu.SlotMode.NEW)
		Option.SETTINGS:
			Sound.play("ui_select")
			_pause.open_settings()
		Option.CREDITS:
			Sound.play("ui_select")
			_credits.open()
		Option.QUIT:
			get_tree().quit()
	_refresh()


## A slot was picked on the Saves page: a game to load starts at once, and
## a new one goes by way of the character screen.
func _on_slot_chosen(_slot: int) -> void:
	if _pause._slot_mode == PauseMenu.SlotMode.NEW:
		_creator.open()
		_refresh()
	else:
		_start()


## Backing out of the character screen: no new game after all, so Continue
## and Load game still find the saves that are there.
func _on_creator_cancelled() -> void:
	SaveManager.cancel_fresh()
	_refresh()


## Out of the character screen: a new game, which opens with the arrival
## in the Valley (Opening).
func _start_new() -> void:
	_start(true)


## new_game: a New Game from here, which the World greets with the opening.
## Set only as the scene really changes, so a title screen freed mid-fade
## (as tests do) leaves no opening waiting for the next World.
func _start(new_game := false) -> void:
	_starting = true
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, 0.5)
	await tween.finished
	Opening.from_title = new_game
	get_tree().change_scene_to_file(WORLD_SCENE)


## True while a page (Settings, Saves, credits, the character screen) is
## open over the title, and the menu has stepped back under it.
func is_covered() -> bool:
	return _covered


## The menu steps back under a page opening over it: it fades and sinks a
## little while a veil darkens the painting, then hides. When the page
## closes it all comes back the other way, the menu rising into place.
func _set_covered(covered: bool) -> void:
	if covered == _covered:
		return
	_covered = covered
	finish_intro()
	if _cover_tween and _cover_tween.is_valid():
		_cover_tween.kill()
	var parts: Array[CanvasItem] = [_menu, _hint, _footer_band]
	var time := COVER_TIME if covered else UNCOVER_TIME
	_cover_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cover_tween.tween_property(_veil, "modulate:a", 1.0 if covered else 0.0, time)
	for part in parts:
		if not covered:
			part.visible = true
		_cover_tween.tween_property(part, "modulate:a", 0.0 if covered else 1.0, time)
	_cover_tween.tween_property(_menu, "position:y", MENU_POS.y + (COVER_DROP if covered else 0.0), time) \
		.set_ease(Tween.EASE_IN if covered else Tween.EASE_OUT)
	if covered:
		_cover_tween.chain().tween_callback(func() -> void:
			for part in parts:
				part.visible = false)


func _refresh() -> void:
	_set_covered(_pause.is_open() or _credits.is_open() or _creator.is_open())
	for i in _labels.size():
		var chosen := i == _cursor
		_labels[i].text = "   " + OPTION_NAMES[_options[i]]
		MenuInput.mark(_labels[i], chosen)
		_labels[i].add_theme_color_override("font_color", HEADING if chosen else Color.WHITE)
		_labels[i].add_theme_stylebox_override("normal", _plain_style)
	# the bar glides to the chosen line, as on the pause menu
	if _cursor >= 0 and _cursor < _labels.size():
		MenuGlide.of(_labels[_cursor].get_parent() as Control, _select_style).go_to(_labels[_cursor])
	_hint.text = ""
	var tree := get_tree()
	_footer.text = "[%s] Choose   [%s] Select" % [MenuInput.button(tree, "Up/Down", "D-pad"), MenuInput.button(tree, "E", "A")]
