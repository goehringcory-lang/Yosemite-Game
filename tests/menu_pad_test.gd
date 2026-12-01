extends Node
## Headless test that every menu works on a gamepad alone, with no dead
## ends: A picks, B goes back (and never picks, though the field shares B with
## use_tool and run), Start closes a menu or, on the title, picks. Covers the
## title screen and the pages over it (Settings, Saves, credits, character
## screen), the pause menu, the dialogue box's choices, and the journal.
## Run: godot --headless --path . res://tests/menu_pad_test.tscn
## Exit code is the number of failed checks. Uses its own save and settings files.

const SAVE_PATH := "user://menu_pad_test_save.json"
const SETTINGS_PATH := "user://menu_pad_test_settings.cfg"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	Settings.path = SETTINGS_PATH
	Settings.load_settings()
	SaveManager.save_path = SAVE_PATH
	SaveManager.delete_save()
	test_confirm_and_back()
	await test_title()
	await test_creator()
	await test_pause()
	await test_dialogue()
	await test_journal()
	await test_motion()
	SaveManager.delete_save()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _button(index: JoyButton, pressed := true) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = pressed
	return event


## Presses and lets go of a gamepad button, then lets a frame pass.
func _pad(index: JoyButton) -> void:
	Input.parse_input_event(_button(index))
	Input.flush_buffered_events()
	Input.parse_input_event(_button(index, false))
	Input.flush_buffered_events()
	await get_tree().process_frame


func test_confirm_and_back() -> void:
	check(MenuInput.confirm(_button(JOY_BUTTON_A)), "A is confirm")
	check(not MenuInput.confirm(_button(JOY_BUTTON_B)), "B is never confirm, though it is use_tool in the field")
	check(MenuInput.back(_button(JOY_BUTTON_B)) and MenuInput.back(_button(JOY_BUTTON_START)), "B and Start are back")
	check(MenuInput.is_pad_back(_button(JOY_BUTTON_B)) and not MenuInput.is_pad_back(_button(JOY_BUTTON_A)), "is_pad_back is B alone")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	key.pressed = true
	check(not MenuInput.is_pad_back(key), "a key is never the pad's back")


func _open_title() -> TitleScreen:
	var title: TitleScreen = load(TitleScreen.SCENE).instantiate()
	add_child(title)
	await get_tree().process_frame
	title.finish_intro()
	return title


func test_title() -> void:
	MenuInput.pad_in_use = false
	var title := await _open_title()
	await _pad(JOY_BUTTON_DPAD_DOWN)
	check(MenuInput.pad_in_use and title._footer.text.contains("[A] Select"), "a pad press puts the title's hints on the pad (%s)" % title._footer.text)
	check(title.cursor_option() == TitleScreen.Option.SETTINGS, "D-pad Down moves the cursor")
	await _pad(JOY_BUTTON_B)
	check(not title.is_covered() and title.cursor_option() == TitleScreen.Option.QUIT, "B on the title picks nothing and puts the cursor on Quit")
	await _pad(JOY_BUTTON_DPAD_UP)
	await _pad(JOY_BUTTON_DPAD_UP)
	check(title.cursor_option() == TitleScreen.Option.SETTINGS, "back up to Settings")
	await _pad(JOY_BUTTON_A)
	check(title._pause.is_open() and title._pause.page() == PauseMenu.Page.SETTINGS and title.is_covered(), "A opens Settings and the menu steps back")
	await _pad(JOY_BUTTON_B)
	check(not title._pause.is_open() and not title.is_covered(), "B on Settings goes back to the title")
	await _pad(JOY_BUTTON_START)
	check(title._pause.is_open(), "Start on the title picks too")
	await _pad(JOY_BUTTON_START)
	check(not title._pause.is_open(), "and Start closes the page")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	check(title.cursor_option() == TitleScreen.Option.CREDITS, "on to Credits")
	await _pad(JOY_BUTTON_A)
	check(title._credits.is_open() and title.is_covered(), "A opens the credits")
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(title._credits.page() == Credits.Page.LICENSES, "RB turns to the Licenses")
	await _pad(JOY_BUTTON_B)
	check(not title._credits.is_open() and not title.is_covered(), "B closes the credits")
	# the menu comes back into place after stepping back
	await get_tree().create_timer(TitleScreen.UNCOVER_TIME + 0.1).timeout
	check(title._menu.visible and is_equal_approx(title._menu.modulate.a, 1.0) and title._menu.position == TitleScreen.MENU_POS, "and the menu is back in place")
	title.queue_free()
	await get_tree().process_frame


func test_creator() -> void:
	var title := await _open_title()
	title.select(TitleScreen.Option.NEW_GAME)
	var creator := title._creator
	check(creator.is_open(), "New game opens the character screen")
	var name := PlayerLook.player_name
	await _pad(JOY_BUTTON_A)
	check(not creator._editing and PlayerLook.player_name != name, "A on the name draws another name on a pad (no typing box)")
	check(creator._footer_text().contains("Pick a name") and not creator._footer_text().contains("Type"), "and its hint says so")
	await _pad(JOY_BUTTON_START)
	check(creator.is_open() and creator._cursor == creator._rows.size() - 1, "Start goes to the Start row without losing the look")
	await _pad(JOY_BUTTON_B)
	check(not creator.is_open() and not title.is_covered(), "B leaves the character screen for the title")
	title.queue_free()
	await get_tree().process_frame


func test_pause() -> void:
	var pause := PauseMenu.new()
	add_child(pause)
	await get_tree().process_frame
	pause.open()
	check(pause.get_node_or_null("MenuShade") != null and pause.get_node("MenuShade").visible, "in the field the world dims behind the pause menu")
	pause._cursor = PauseMenu.Option.SETTINGS
	await _pad(JOY_BUTTON_A)
	check(pause.page() == PauseMenu.Page.SETTINGS, "A opens Settings in the pause menu")
	await _pad(JOY_BUTTON_B)
	check(pause.is_open() and pause.page() == PauseMenu.Page.MAIN, "B steps back one page")
	pause._cursor = PauseMenu.Option.CONTROLS
	await _pad(JOY_BUTTON_A)
	check(pause.page() == PauseMenu.Page.CONTROLS and pause._control_note.text == PauseMenu.CONTROLS_NOTE_PAD, "Controls on a pad says the buttons stay put")
	await _pad(JOY_BUTTON_START)
	check(not pause.is_open(), "Start closes the whole menu from a page inside it")
	pause.queue_free()
	await get_tree().process_frame


func test_dialogue() -> void:
	var box := DialogueBox.open(self)
	await get_tree().process_frame
	var picked := [99]
	var ask := func() -> void: picked[0] = await box.choose("Buy it?", ["Yes", "No"])
	ask.call()
	await get_tree().process_frame
	box.reveal_all()
	await _pad(JOY_BUTTON_B)
	await get_tree().process_frame
	check(picked[0] == -1, "B declines a choice instead of picking the option under the cursor (%d)" % picked[0])
	var done := [false]
	var talk := func() -> void:
		await box.say([{"speaker": "Clark", "text": "Morning."}])
		done[0] = true
	talk.call()
	await get_tree().process_frame
	await _pad(JOY_BUTTON_B)
	await _pad(JOY_BUTTON_B)
	check(done[0], "B still reads on through a talk")
	box.close()
	await get_tree().process_frame


func test_journal() -> void:
	var journal := Journal.new()
	add_child(journal)
	await get_tree().process_frame
	journal.open()
	await get_tree().process_frame
	check(journal.is_open(), "the journal opens")
	await _pad(JOY_BUTTON_START)
	check(not journal.is_open(), "Start closes the journal")
	journal.queue_free()
	await get_tree().process_frame


## The menu motion stays short and never traps input: the highlight bar glides
## to the next line, pages slide in and settle, and the day page and the
## report card wear the same shade and title tab as the pause menu.
func test_motion() -> void:
	var pause := PauseMenu.new()
	add_child(pause)
	await get_tree().process_frame
	pause.open()
	await get_tree().create_timer(0.3).timeout
	var main: Control = pause._pages[PauseMenu.Page.MAIN]
	var glide := main.get_node_or_null("Glide") as MenuGlide
	check(glide != null and glide.visible, "the pause menu has a highlight bar")
	var first: Label = pause._option_labels[pause._cursor]
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await get_tree().process_frame
	var line: Label = pause._option_labels[pause._cursor]
	check(line != first and glide._tween != null and glide._tween.is_valid(), "moving the cursor sends the bar gliding")
	await get_tree().create_timer(0.3).timeout
	check(is_equal_approx(glide._rect.position.y, line.global_position.y - main.global_position.y), "and it settles on the new line")
	pause._cursor = PauseMenu.Option.SETTINGS
	await _pad(JOY_BUTTON_A)
	var settings: Control = pause._pages[PauseMenu.Page.SETTINGS]
	await get_tree().process_frame
	check(settings.modulate.a < 1.0 or settings.has_meta("slide_tween"), "a page turn slides in")
	await _pad(JOY_BUTTON_B)
	check(pause.page() == PauseMenu.Page.MAIN, "input isn't held while a page slides")
	await get_tree().create_timer(0.3).timeout
	check(is_equal_approx(main.modulate.a, 1.0) and is_equal_approx(settings.position.x, main.position.x), "pages come to rest")
	pause.close()
	pause.queue_free()
	var report := ProblemReport.new()
	add_child(report)
	await get_tree().process_frame
	report.open()
	await get_tree().process_frame
	check(report.get_node_or_null("MenuShade") != null and report._card.visible, "the report card opens over the shared shade")
	check(report._card.get_child(0).get_child(0).has_theme_stylebox_override("normal"), "and its title wears the brass tab")
	report.close()
	report.queue_free()
	var log := DayLog.new()
	var page := DaySummary.open(self, log)
	await get_tree().create_timer(0.3).timeout
	check(page.find_child("MenuShade", true, false) != null and page._panel.modulate.a > 0.9, "the day page opens over the shared shade")
	var gone := [false]
	page.closed.connect(func() -> void: gone[0] = true)
	page.press()
	check(gone[0] and not page.is_open(), "the day page closes at once, then fades away")
	await get_tree().create_timer(0.3).timeout
	check(not is_instance_valid(page) or page.is_queued_for_deletion(), "and is gone")
