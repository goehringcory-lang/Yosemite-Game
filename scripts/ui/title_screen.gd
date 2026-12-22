class_name TitleScreen
extends Control
## The first screen: the game's name over Tunnel View at the end of the day,
## and Continue and Load game (when there is a save), New Game (by way of the
## character screen, CharacterCreator), Settings, Credits and Quit. Up/Down
## choose, E (A) or Enter selects. Continue carries on the game saved most
## recently; Load game and New Game open the pause menu's Saves page on its
## own, to pick one of the save slots; Settings opens its Settings page (with
## Controls inside); Credits opens the credits.
##
## Behind it all is the view from Tunnel View painted from the real terrain
## (VistaPicture, assets/vistas/vista_tunnel_view), lit for golden hour in
## the season of the last game saved: its clouds drift, Bridalveil runs, the
## light breathes a little, and now and then a pair of ravens glides across
## (TitleSky). The first time it opens, the pixel wipe opens on El Capitan,
## the view pans slowly across to the valley's notch and stops; the drawn
## logo (assets/ui/logo.png, tools/ui/make_logo.py) lands, then the menu
## fades in over the dark slope on the right, with no box, on a dithered
## shade. Any key finishes that at once. Coming back from a game, it opens
## at rest. Starting a game fades the logo and menu, and the way in is a
## LoadingCard (the wipe, a postcard of the park, the hiker walking while
## the world loads).

const WORLD_SCENE := "res://scenes/world/world.tscn"
const SCENE := "res://scenes/ui/title_screen.tscn"
const SCREEN := Vector2(480, 270)
## The old painting, shown only if the painted view is missing.
const BACKGROUND := "res://assets/ui/title_background.png"
const VIEW := "vista_tunnel_view"
const LOGO := "res://assets/ui/logo.png"
## Golden hour, and how far the light breathes either side of it (hours)
## over BREATHE_TIME seconds. Never a whole day: midday is flat.
const HOUR := 18.6
const BREATHE := 0.25
const BREATHE_TIME := 48.0
## The view's camera (the panorama's top left, in screen pixels) where the
## opening pan starts, on El Capitan, and where it comes to rest, with the
## notch of the valley and Bridalveil left of centre and the dark forested
## slope under the menu on the right.
const PAN_FROM := Vector2(0, -30)
const PAN_TO := Vector2(-72, -12)
const PAN_TIME := 7.5

enum Option { CONTINUE, NEW_GAME, SETTINGS, CREDITS, QUIT, LOAD }
const OPTION_NAMES := ["Continue", "New game", "Settings", "Credits", "Quit", "Load game"]
const HEADING := Color(1, 0.831, 0.541)
const DIM := Color(0.961, 0.933, 0.878, 0.6)
const INK := Color("2b1b2a")
const SHADE := Color(0.067, 0.059, 0.09)
const PLUM := Color("1a1220")
## Continue's save line: warm cream, on a plate of its own.
const SAVE_LINE := Color("d8c8a8")
## The menu's top left, over the dark slope on the right.
const MENU_POS := Vector2(362, 150)
const MENU_WIDTH := 96.0
## The height the menu's lines take at the Normal text size.
const MENU_ROOM := 110.0
## Where the logo sits, in the sky above El Capitan.
const LOGO_POS := Vector2(26, 16)
## The veil over the painting while a page is open on the title, and how long
## the menu takes to step back under it and come forward again.
const VEIL := Color(0.055, 0.035, 0.03, 0.65)
const COVER_TIME := 0.14
const UNCOVER_TIME := 0.22
## How far the menu sinks as it steps back (it rises back into place).
const COVER_DROP := 6.0

## Whether the long opening has played this run: coming back to the title
## from a game opens it at rest.
static var opened_before := false

var _options: Array[int] = []
var _labels: Array[Label] = []
var _cursor := 0
var _starting := false
var _time := 0.0
var _view: VistaPicture
var _sky: TitleSky
var _pan := 1.0
var _season := 0
var _menu: VBoxContainer
var _save_line: Label
var _scrim: ColorRect
var _hint: Label
var _footer: Label
var _footer_band: Control
var _version: Label
var _fade: ColorRect
var _select_style: StyleBox
var _plain_style: StyleBoxEmpty
var _pause: PauseMenu
var _credits: Credits
## "Who's arriving?", between picking New Game and the game starting.
var _creator: CharacterCreator
## The logo, which lands when the screen opens.
var _logo: Control
var _logo_glint: ShaderMaterial
var _glint_from := 0.0
var _intro: Tween
## Whether the clock was stopped before the title came up (see _enter_tree).
var _clock_was_paused := false
## A soft dark veil over the painting while a page (Settings, Saves, the
## credits, the character screen) is open over the title, so the page reads
## and the menu under it steps back rather than blinking out.
var _veil: ColorRect
var _covered := false
var _cover_tween: Tween
## The light's hour now (it slides to dusk as a new game begins).
var _hour := HOUR
var _dusk := 0.0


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
	clip_contents = true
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
	# the pixel wipe the whole game changes scene with, opening on the view
	_fade = ColorRect.new()
	_fade.color = Color(HUD.WIPE_COLOR, 1.0)
	_fade.size = SCREEN
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wipe := ShaderMaterial.new()
	wipe.shader = preload("res://assets/shaders/pixel_wipe.gdshader")
	wipe.set_shader_parameter("rect_size", SCREEN)
	_fade.material = wipe
	add_child(_fade)
	_play_intro()
	Sound.set_ambience("title")
	_refresh()
	_start_smoke_test()


## The Build workflow's check of a packaged game (--smoke-test=new|load).
## It lives on the root, as the title is freed when the world comes up.
func _start_smoke_test() -> void:
	var script := "res://scripts/ui/smoke_test.gd"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--smoke-test=") and not get_tree().root.has_node("SmokeTest"):
			get_tree().root.add_child.call_deferred(load(script).new())


## The season of the game saved last (spring when there is none), so the
## valley on the title is the one waiting for you.
static func last_season() -> int:
	var slot := SaveManager.latest_slot()
	if slot <= 0:
		return 0
	return int(SaveManager.slot_info(slot).get("season", 0))


func _build_background() -> void:
	_season = last_season()
	if VistaPicture.has_view(VIEW):
		_view = VistaPicture.new()
		_view.size = SCREEN
		add_child(_view)
		_view.show_view(VIEW)
		_light()
	else:
		var background := TextureRect.new()
		background.texture = load(BACKGROUND)
		background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE # the painting is 32px-grade (960x540)
		background.stretch_mode = TextureRect.STRETCH_SCALE
		background.size = SCREEN
		background.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(background)
	_sky = TitleSky.new()
	_sky.clouds = _view == null # the painted view has clouds of its own
	add_child(_sky)


## The view's camera at [param t] of the way along the pan (0..1), snapped to
## the screen's own pixels so the painting never shimmers as it moves.
func _set_pan(t: float) -> void:
	_pan = t
	if _view == null:
		return
	var step := 1.0 / float(UiScale.FACTOR)
	var at := PAN_FROM.lerp(PAN_TO, t)
	_view.set_camera((at / step).round() * step, 1.0)


func _light() -> void:
	if _view:
		_view.set_light(_hour, _season, {"clouds": 0.35})


## The logo: drawn lettering (not a font), at one art pixel per pixel.
func _build_title() -> void:
	_logo = Control.new()
	_logo.size = SCREEN
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo)
	var art := TextureRect.new()
	art.name = "Logo"
	art.texture = FineArt.tex(LOGO)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.position = LOGO_POS
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo_glint = ShaderMaterial.new()
	_logo_glint.shader = preload("res://assets/shaders/logo_glint.gdshader")
	_logo_glint.set_shader_parameter("logo_size", art.texture.get_size() * UiScale.FACTOR)
	_logo_glint.set_shader_parameter("clock", -100.0)
	art.material = _logo_glint
	_logo.add_child(art)


## The opening, the first time: the wipe opens on El Capitan, the view pans
## to the valley and rests, the logo lands, the menu fades in last. Coming
## back to the title later it's only the wipe and a quick fade.
const INTRO_WIPE_TIME := 0.9
const INTRO_LOGO_DELAY := 2.4
const INTRO_LOGO_TIME := 0.9
const INTRO_MENU_DELAY := 3.6
const INTRO_MENU_TIME := 0.6
const INTRO_ROW_TIME := 0.2
const INTRO_ROW_STEP := 0.06
## How far the logo drops into place, in pixels.
const LOGO_DROP := 6.0


func _play_intro() -> void:
	var long := not opened_before
	opened_before = true
	var pace := 1.0 if long else 0.35
	_logo.modulate.a = 0.0
	_logo.position.y = -LOGO_DROP
	for node: CanvasItem in [_menu, _footer_band, _scrim, _version]:
		node.modulate.a = 0.0
	_intro = create_tween().set_parallel(true)
	_intro.tween_property(_fade, "color:a", 0.0, INTRO_WIPE_TIME * (1.0 if long else 0.6))
	if long:
		_set_pan(0.0)
		_intro.tween_method(_set_pan, 0.0, 1.0, PAN_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		_set_pan(1.0)
	_intro.tween_property(_logo, "modulate:a", 1.0, INTRO_LOGO_TIME * 0.6).set_delay(INTRO_LOGO_DELAY * pace)
	_intro.tween_method(func(y: float) -> void: _logo.position.y = roundf(y), -LOGO_DROP, 0.0, INTRO_LOGO_TIME) \
		.set_delay(INTRO_LOGO_DELAY * pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for node: CanvasItem in [_menu, _footer_band, _scrim, _version]:
		_intro.tween_property(node, "modulate:a", 1.0, INTRO_MENU_TIME).set_delay(INTRO_MENU_DELAY * pace)
	# the lines come in one after another
	for i in _labels.size():
		_labels[i].modulate.a = 0.0
		_intro.tween_property(_labels[i], "modulate:a", 1.0, INTRO_ROW_TIME) \
			.set_delay(INTRO_MENU_DELAY * pace + 0.1 + i * INTRO_ROW_STEP)
	_glint_from = (INTRO_LOGO_DELAY * pace + INTRO_LOGO_TIME + 0.6)


## True while the logo and menu are still coming in.
func intro_playing() -> bool:
	return _intro != null and _intro.is_running()


## Jumps the opening to its end (any key does this).
func finish_intro() -> void:
	if not intro_playing():
		return
	_intro.kill()
	_set_pan(1.0)
	_logo.modulate.a = 1.0
	_logo.position.y = 0.0
	for node: CanvasItem in [_menu, _footer_band, _scrim, _version]:
		node.modulate.a = 1.0
	for label in _labels:
		label.modulate.a = 1.0
	_fade.color.a = 0.0
	_glint_from = minf(_glint_from, _time + 0.6)


func _menu_label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", 2)
	label.add_theme_color_override("font_shadow_color", Color(SHADE, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _build_menu() -> void:
	# a soft plum shade under the menu, so the words read without a box
	_scrim = ColorRect.new()
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://assets/shaders/menu_shade.gdshader")
	shade.set_shader_parameter("tint", Color(PLUM, 0.55))
	shade.set_shader_parameter("reach", Vector2(70, 12))
	_scrim.material = shade
	add_child(_scrim)
	# the chosen line: a thin dark plate with a gold edge on its left
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(PLUM, 0.7)
	plate.border_color = Color(1, 0.78, 0.42)
	plate.border_width_left = 1
	plate.anti_aliasing = false
	plate.content_margin_left = 2.0
	plate.expand_margin_top = 1.0
	plate.expand_margin_left = 2.0
	plate.expand_margin_right = 2.0
	_select_style = plate
	_plain_style = StyleBoxEmpty.new()
	_plain_style.content_margin_left = 2.0
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 1)
	add_child(_menu)
	if SaveManager.latest_slot() > 0:
		_options.append(Option.CONTINUE)
	if SaveManager.any_save():
		_options.append(Option.LOAD)
	_options.append_array([Option.NEW_GAME, Option.SETTINGS, Option.CREDITS, Option.QUIT])
	for option in _options:
		var label := _menu_label("", Color.WHITE)
		_menu.add_child(label)
		_labels.append(label)
		if option == Option.CONTINUE:
			# where Continue goes: the day and the place of the last save
			_save_line = _menu_label(continue_line(), SAVE_LINE)
			_save_line.add_theme_font_size_override("font_size", 8)
			_save_line.add_theme_constant_override("outline_size", 1)
			var under := StyleBoxFlat.new()
			under.bg_color = Color(PLUM, 0.6)
			under.anti_aliasing = false
			under.content_margin_left = 12.0
			under.content_margin_right = 3.0
			_save_line.add_theme_stylebox_override("normal", under)
			_save_line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			_save_line.visible = _save_line.text != ""
			_menu.add_child(_save_line)
	_hint = Label.new()
	_hint.add_theme_color_override("font_color", HEADING)
	_hint.add_theme_color_override("font_outline_color", Color(0.165, 0.106, 0.078))
	_hint.add_theme_constant_override("outline_size", 2)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_hint)
	# the controls, small, bottom right; the version, small, bottom left
	_footer_band = Control.new()
	_footer_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer_band.size = SCREEN
	add_child(_footer_band)
	_footer = ButtonHints.new()
	_footer.add_theme_color_override("font_color", Color(0.961, 0.933, 0.878, 0.7))
	_footer.add_theme_color_override("font_outline_color", INK)
	_footer.add_theme_constant_override("outline_size", 2)
	_footer_band.add_child(_footer)
	_version = _menu_label(version_text(), Color(0.961, 0.933, 0.878, 0.45))
	_version.add_theme_font_size_override("font_size", 8)
	_version.add_theme_constant_override("outline_size", 1)
	_version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_version)
	add_to_group(UiText.GROUP)
	_place_menu()


## Where the menu's top left is at this Text size: MENU_POS at Normal; with
## bigger letters it starts further left and higher, so its longest line and
## its last line still end where they did.
func _menu_pos() -> Vector2:
	return Vector2(MENU_POS.x - (UiText.px(MENU_WIDTH) - MENU_WIDTH), MENU_POS.y - (UiText.px(MENU_ROOM) - MENU_ROOM))


## Puts the menu, its shade and the small print where the Text size wants them.
func _place_menu() -> void:
	var at := _menu_pos()
	_menu.position = at
	_menu.custom_minimum_size.x = UiText.px(MENU_WIDTH)
	_menu.size = Vector2.ZERO
	_scrim.position = Vector2(at.x - 32, at.y - 14)
	_scrim.size = SCREEN - _scrim.position
	(_scrim.material as ShaderMaterial).set_shader_parameter("rect_size", _scrim.size)
	_hint.position = Vector2(40, SCREEN.y - 16.0 - UiText.px(26))
	_hint.size = Vector2(SCREEN.x - 80, UiText.px(16))
	_footer.position = Vector2(6, SCREEN.y - 4.0 - UiText.px(12))
	_footer.size = Vector2(200, UiText.px(12))
	_version.size = Vector2(UiText.px(60), UiText.px(10))
	_version.position = Vector2(SCREEN.x - 6.0 - _version.size.x, SCREEN.y - 3.0 - _version.size.y)


## The Text size changed (Settings, opened from here).
func text_size_changed() -> void:
	_place_menu()


## "Summer 4 · Curry Village": where Continue carries on.
static func continue_line() -> String:
	var info := SaveManager.slot_info(maxi(SaveManager.latest_slot(), 1))
	if info.is_empty() or info.get("broken", false):
		return ""
	var date := str(info.get("date", "")).get_slice(" (", 0)
	var place := str(info.get("place", ""))
	return date if place == "" else "%s  ·  %s" % [date, place]


static func version_text() -> String:
	var v := str(ProjectSettings.get_setting("application/config/version", ""))
	return "v" + v if v != "" else ""


## The options on the menu now, in order (Continue only with a save).
func options() -> Array[int]:
	return _options


func cursor_option() -> int:
	return _options[_cursor]


func _process(delta: float) -> void:
	_time += delta
	# the light breathes a little around golden hour (or slides to dusk as
	# a new game begins)
	var hour := HOUR + sin(_time / BREATHE_TIME * TAU) * BREATHE + _dusk
	if absf(hour - _hour) > 0.01:
		_hour = hour
		_light()
	if _logo_glint:
		_logo_glint.set_shader_parameter("clock", _time - _glint_from)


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
## The logo and menu fade, and the LoadingCard takes it from there (it sets
## Opening.from_title only as the scene really changes, so a title screen
## freed mid-way, as tests do, leaves no opening waiting for the next World).
## A new game's view slides on toward dusk first, as the opening begins at
## the end of the day; otherwise the card starts straight away.
func _start(new_game := false) -> void:
	if _starting:
		return
	_starting = true
	# the world loads on a background thread while the title fades out
	ResourceLoader.load_threaded_request(WORLD_SCENE)
	finish_intro()
	var out := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	for node: CanvasItem in [_logo, _menu, _footer_band, _scrim, _version, _hint]:
		out.tween_property(node, "modulate:a", 0.0, 0.35)
	if new_game:
		out.tween_property(self, "_dusk", 0.7, 1.4)
		await out.finished
	# Continue and Load don't wait for the fade: the wipe closes over it
	var info := {} if new_game else SaveManager.slot_info(maxi(SaveManager.slot, 1))
	LoadingCard.go(self, WORLD_SCENE, info, new_game)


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
	var parts: Array[CanvasItem] = [_menu, _hint, _footer_band, _logo, _scrim, _version]
	var time := COVER_TIME if covered else UNCOVER_TIME
	_cover_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cover_tween.tween_property(_veil, "modulate:a", 1.0 if covered else 0.0, time)
	for part in parts:
		if not covered:
			part.visible = true
		_cover_tween.tween_property(part, "modulate:a", 0.0 if covered else 1.0, time)
	_cover_tween.tween_method(func(y: float) -> void: _menu.position.y = roundf(y), _menu.position.y, _menu_pos().y + (COVER_DROP if covered else 0.0), time) \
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
