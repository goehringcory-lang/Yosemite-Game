extends Node
## Headless test of the title screen (scripts/ui/title_screen.gd) and the
## credits (scripts/ui/credits.gd): the menu with and without a save, New Game
## asking before it starts over, Settings and Credits opening and closing by
## keys, the credits carrying the required map data and license notices, and
## SaveManager starting fresh without losing the old save.
## Run: godot --headless --path . res://tests/title_test.tscn
## Exit code is the number of failed checks. Uses its own save and settings files.

const SAVE_PATH := "user://title_test_save.json"
const SETTINGS_PATH := "user://title_test_settings.cfg"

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
	test_project()
	test_credits_text()
	await test_without_save()
	await test_with_save()
	await test_fresh_start()
	await test_slots()
	await test_intro()
	await test_way_in()
	await test_end_credits()
	test_reset_all()
	SaveManager.delete_save()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_project() -> void:
	check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/ui/title_screen.tscn", "the game opens on the title screen")
	check(ResourceLoader.exists(TitleScreen.WORLD_SCENE), "the title screen's world scene exists")


func test_credits_text() -> void:
	var credits := Credits.credits_bbcode()
	check(credits.contains("Map data © OpenStreetMap contributors") and credits.contains("Open Database License (ODbL)"), "the credits carry the OpenStreetMap credit the ODbL requires")
	check(credits.contains("USGS 3D Elevation Program"), "the credits name the elevation data")
	check(credits.contains("Noto Sans") and credits.contains("SIL Open Font License"), "the credits name the font and its license")
	check(credits.contains("Godot Engine"), "the credits name the engine")
	var licenses := Credits.licenses_bbcode()
	check(licenses.contains("Permission is hereby granted"), "the Licenses page has Godot's license text")
	check(licenses.contains("Noto Project Authors") and licenses.contains("SIL OPEN FONT LICENSE Version 1.1"), "the Licenses page has the font's full license")
	check(licenses.contains("FreeType"), "the Licenses page lists the libraries built into Godot")
	check(FileAccess.file_exists(Credits.FONT_LICENSE), "the font's license file is in the project")


func _open_title() -> TitleScreen:
	var title: TitleScreen = load("res://scenes/ui/title_screen.tscn").instantiate()
	add_child(title)
	await get_tree().process_frame
	return title


func test_without_save() -> void:
	var title := await _open_title()
	check(TitleScreen.Option.CONTINUE not in title.options(), "with no save there is no Continue")
	check(title.cursor_option() == TitleScreen.Option.NEW_GAME, "and the cursor starts on New Game")
	check(Sound.ambience() == "title", "the title screen plays its ambience")
	_press("move_up")
	check(title.cursor_option() == TitleScreen.Option.QUIT, "Up from the top wraps round to Quit")
	_press("move_down")
	_press("move_down")
	_press("interact")
	check(title._pause.is_open() and title._pause.page() == PauseMenu.Page.SETTINGS, "Settings opens the Settings page on its own")
	check(title.is_covered(), "and the title menu steps back under it")
	_press("move_right")
	check(Settings.text_speed == Settings.TextSpeed.FAST, "the Settings page works from the title screen")
	for i in PauseMenu.Setting.CONTROLS:
		_press("move_down")
	_press("interact")
	check(title._pause.page() == PauseMenu.Page.CONTROLS, "Controls opens from the Settings page")
	_press("ui_cancel")
	check(title._pause.page() == PauseMenu.Page.SETTINGS and title._pause._settings_cursor == PauseMenu.Setting.CONTROLS, "and Esc goes back to Settings")
	_press("move_down")
	_press("interact")
	check(not title._pause.is_open() and title._menu.visible, "Back on Settings returns to the title menu")
	_press("interact")
	_press("ui_cancel")
	check(not title._pause.is_open(), "and so does Esc")
	_press("move_down")
	_press("interact")
	check(title._credits.is_open() and title._credits.page() == Credits.Page.CREDITS, "Credits opens the credits")
	_press("move_right")
	check(title._credits.page() == Credits.Page.LICENSES, "Right turns to the Licenses page")
	_press("move_left")
	check(title._credits.page() == Credits.Page.CREDITS, "Left turns back")
	_press("ui_cancel")
	check(not title._credits.is_open() and title._menu.visible, "Esc closes the credits")
	title.queue_free()
	await get_tree().process_frame


func test_with_save() -> void:
	FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_string("{}")
	var title := await _open_title()
	check(title.options()[0] == TitleScreen.Option.CONTINUE, "with a save, Continue comes first")
	check(title.options()[1] == TitleScreen.Option.LOAD, "then Load game")
	check(title.cursor_option() == TitleScreen.Option.CONTINUE, "and the cursor starts on it")
	_press("move_down")
	_press("move_down")
	_press("interact")
	check(title._pause.is_open() and title._pause.page() == PauseMenu.Page.SLOTS and title._pause._slot_mode == PauseMenu.SlotMode.NEW,
		"New Game opens the save slots to pick one")
	check(title._pause._slot_cursor == 1, "the cursor starts on the first empty slot")
	check(not SaveManager._fresh and not title._starting, "and nothing changes yet")
	_press("move_up")
	_press("interact")
	check(title._pause._slot_confirm == 1 and not title._starting, "starting over in a used slot asks first")
	_press("ui_cancel")
	check(not title._pause.is_open() and title._menu.visible and not SaveManager._fresh, "Esc takes it back to the title menu")
	_press("move_up")
	_press("interact")
	check(title._pause.is_open() and title._pause._slot_mode == PauseMenu.SlotMode.LOAD and title._pause._slot_cursor == 0,
		"Load game opens the slots on the newest save")
	_press("move_down")
	_press("interact")
	check(title._pause.is_open() and not title._starting, "an empty slot doesn't load")
	_press("ui_cancel")
	title.queue_free()
	await get_tree().process_frame


## Three slots, each its own file: slot 1 is the old save.json, Continue picks
## the newest, and the menus show the date and place without loading.
func test_slots() -> void:
	SaveManager.save_path = SAVE_PATH
	for n in range(1, SaveManager.SLOTS + 1):
		SaveManager.delete_slot(n)
	check(SaveManager.slot_path(1) == SAVE_PATH, "slot 1 is the save file from before slots")
	check(SaveManager.slot_path(2) != SAVE_PATH and SaveManager.slot_path(2).ends_with("_2.json"), "slot 2 has its own file (%s)" % SaveManager.slot_path(2))
	check(not SaveManager.any_save() and SaveManager.latest_slot() == 0 and SaveManager.first_empty_slot() == 1, "no slots used at first")
	FileAccess.open(SaveManager.slot_path(1), FileAccess.WRITE).store_string(JSON.stringify({"clock": {"day": 4, "season": 1, "year": 2, "minutes": 14 * 60 + 15},
		"summary": {"place": "Curry Village", "saved_at": 1000}}))
	FileAccess.open(SaveManager.slot_path(3), FileAccess.WRITE).store_string(JSON.stringify({"clock": {"day": 1}, "summary": {"saved_at": 2000}}))
	var info := SaveManager.slot_info(1)
	check(info.get("date") == "Summer 4 (Thu), Year 2" and info.get("time") == "2:15 PM" and info.get("place") == "Curry Village",
		"a slot's date, time and place read from its file (%s)" % info)
	check(SaveManager.slot_info(2).is_empty() and SaveManager.first_empty_slot() == 2, "an empty slot has nothing to show")
	check(SaveManager.latest_slot() == 3, "the newest save is the one Continue picks")
	FileAccess.open(SaveManager.slot_path(2), FileAccess.WRITE).store_string("not json")
	check(SaveManager.slot_info(2).get("broken", false), "a broken file says so instead of crashing")
	SaveManager.slot = 3
	check(SaveManager.save_path == SaveManager.slot_path(3) and SaveManager.has_save(), "the current slot is what saves and loads")
	var title := await _open_title()
	title.select(TitleScreen.Option.CONTINUE)
	check(SaveManager.slot == 3 and title._starting, "Continue carries on the newest game")
	title.queue_free()
	await get_tree().process_frame
	# Rolling backup: overwriting a valid save keeps a .bak copy that recovers if primary corrupts.
	SaveManager.slot = 1
	GameClock.day = 7
	check(SaveManager.save_game(), "first save writes slot 1")
	GameClock.day = 8
	check(SaveManager.save_game() and FileAccess.file_exists(SaveManager.backup_path(1)), "second save keeps a .bak copy of the previous valid save")
	FileAccess.open(SaveManager.slot_path(1), FileAccess.WRITE).store_string("{corrupt")
	var recovered_info := SaveManager.slot_info(1)
	check(not recovered_info.get("broken", false) and str(recovered_info.get("date", "")).contains(" 7 "), "slot_info falls back to the backup save when primary is corrupt (%s)" % recovered_info)
	GameClock.day = 1
	check(SaveManager.load_game() and GameClock.day == 7, "load_game recovers from the backup save when primary is corrupt")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.slot_path(1)))
	GameClock.day = 1
	check(SaveManager.has_save() and SaveManager.load_game() and GameClock.day == 7, "a slot with only its backup left still loads")
	for n in range(1, SaveManager.SLOTS + 1):
		SaveManager.delete_slot(n)
	check(not FileAccess.file_exists(SaveManager.backup_path(1)), "delete_slot removes the backup file too")
	SaveManager.save_path = SAVE_PATH


func test_fresh_start() -> void:
	FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_string(JSON.stringify({"nodes": {"World": {"region": "wawona"}}}))
	check(SaveManager.peek_node("World").get("region") == "wawona", "a save is there to start with")
	SaveManager.start_fresh()
	check(SaveManager.peek_node("World").is_empty() and not SaveManager.load_game(), "after New Game the old save isn't loaded")
	check(SaveManager.has_save(), "but it stays on disk until the first sleep")
	var world: Node = load(TitleScreen.WORLD_SCENE).instantiate()
	add_child(world)
	await get_tree().process_frame
	check(world.region.region_id == Park.HOME_REGION, "the new game starts at home (%s)" % world.region.region_id)
	SaveManager.save_game()
	check(not SaveManager._fresh and SaveManager.load_game(), "the first save is the new game's, and loads again")
	world.queue_free()
	await get_tree().process_frame


## The opening: the logo and menu come in, any key finishes that at once, and
## the sky has its clouds and, now and then, ravens.
func test_intro() -> void:
	var title := await _open_title()
	check(title.intro_playing() and title._logo.modulate.a < 0.5 and title._menu.modulate.a < 0.5, "the logo and menu come in when the title opens")
	var sky: TitleSky = title.find_children("*", "TitleSky", true, false)[0]
	check(sky != null and not sky.ravens_flying(), "the sky starts with no ravens")
	_press("move_down")
	check(not title.intro_playing() and title._logo.modulate.a == 1.0 and title._menu.modulate.a == 1.0 and title._fade.color.a == 0.0, "a key finishes the opening at once")
	check(title.cursor_option() != title.options()[0], "and still moves the cursor")
	sky._process(TitleSky.FIRST_RAVENS + 0.1)
	check(sky.ravens_flying(), "ravens cross the sky soon after")
	sky._process((TitleSky.SCREEN.x + 100.0) / TitleSky.RAVEN_SPEED)
	check(not sky.ravens_flying(), "and are gone once across")
	check(TitleSky._cloud_shape(30, 1).size() > 4, "the clouds have a shape")
	check(title._view != null and title._view.view_id == TitleScreen.VIEW and not sky.clouds,
		"behind it is the painted Tunnel View, whose own clouds stand in for the drawn ones")
	check(is_equal_approx(title._pan, 1.0), "and the view has come to rest at the end of its pan")
	var logo := title._logo.get_node("Logo") as TextureRect
	check(logo.texture == FineArt.tex(TitleScreen.LOGO) and logo.scale == Vector2.ONE and logo.position == logo.position.round()
		and logo.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "the logo is the drawn one, one art pixel to a screen pixel, on whole pixels")
	title.queue_free()
	await get_tree().process_frame


## The roll at the end of the story: what it says, that it holds the game, and
## that Esc ends it and gives the game back.
func test_end_credits() -> void:
	var text := "\n".join(EndCredits.lines().map(func(l: Array) -> String: return l[1]))
	check(text.contains("Map data © OpenStreetMap contributors") and text.contains("Open Database License (ODbL)"), "the end credits carry the OpenStreetMap credit too")
	check(text.contains("Cory Goehring") and text.contains("Godot Engine") and text.ends_with(EndCredits.LAST_LINE), "and who made it, the engine, and a thank-you last")
	var named := 0
	for character: CharacterData in QuestLog.CHARACTERS:
		if character.needs_tribal_review:
			check(not EndCredits.register_names().has(character.display_name), "%s waits on tribal review and isn't listed" % character.display_name)
		else:
			named += 1
	check(named > 0 and EndCredits.register_names().size() == named, "everyone else in the Register is named (%d)" % named)
	check(EndCredits.staff_names().size() == QuestLog.STAFF.size(), "and the valley's people today")
	GameClock.paused = false
	Sound.set_ambience("world")
	var roll := EndCredits.roll(get_tree())
	var ended := [false]
	roll.finished.connect(func() -> void: ended[0] = true)
	for i in 10:
		await get_tree().process_frame
	check(roll.is_rolling() and GameClock.paused and Sound.ambience() == "title", "the roll holds the clock and plays the title music")
	check(roll.scrolled() > 0.0, "and climbs")
	check(roll._end < INF and roll._end > EndCredits.SCREEN.y, "and knows where it ends")
	_press("ui_cancel")
	check(not roll.is_rolling(), "Esc skips it")
	await get_tree().create_timer(EndCredits.FADE_OUT + 0.3).timeout
	check(ended[0] and not GameClock.paused and Sound.ambience() == "world", "and the game comes back as it was")
	check(get_tree().get_nodes_in_group("end_credits").is_empty(), "and the roll is gone")


## The way into a saved game: the title fades, the loading card covers the
## screen with the pixel wipe and loads the world in the background; a title
## freed before the world is ready leaves no change of scene behind.
func test_way_in() -> void:
	FileAccess.open(SaveManager.slot_path(2), FileAccess.WRITE).store_string(JSON.stringify({
		"clock": {"day": 12, "season": 2, "year": 1, "minutes": 16 * 60 + 30}, "summary": {"place": "Cook's Meadow", "saved_at": 5000}}))
	var info := SaveManager.slot_info(2)
	check(info.get("season") == 2 and info.get("day") == 12 and is_equal_approx(float(info.get("hour")), 16.5),
		"a slot tells its season, day and hour, to light pictures by (%s)" % info)
	check(TitleScreen.last_season() == 2, "the title is lit in the season of the last game saved")
	check(TitleScreen.continue_line() == "Fall 12  ·  Cook's Meadow", "Continue says where it carries on (%s)" % TitleScreen.continue_line())
	var title := await _open_title()
	title.finish_intro()
	check(title._save_line != null and title._save_line.text == TitleScreen.continue_line(), "and shows it under Continue")
	var scene := get_tree().current_scene
	title.select(TitleScreen.Option.CONTINUE)
	var card: LoadingCard = null
	for i in 200:
		await get_tree().process_frame
		card = get_tree().get_first_node_in_group("loading_card") as LoadingCard
		if card:
			break
	check(card != null, "Continue puts up the loading card")
	# the title fades while the wipe is still closing over it
	await get_tree().create_timer(0.4).timeout
	check(title._logo.modulate.a < 0.1, "and fades the title under it")
	if card:
		var shader := (card._cover.material as ShaderMaterial).shader
		check(shader.resource_path.ends_with("pixel_wipe.gdshader") and card.layer > 40, "which covers everything with the pixel wipe")
		check(card._postcard != null and card._postcard.view_id != "", "with a postcard of a painted view")
	title.queue_free()
	for i in 1200:
		await get_tree().process_frame
		if not is_instance_valid(card):
			break
	check(not is_instance_valid(card) and get_tree().current_scene == scene, "a title freed mid-way leaves the scene as it was, and the card goes")
	SaveManager.delete_slot(2)


## Quit to title puts everything back to a new game's start.
func test_reset_all() -> void:
	GameClock.day = 9
	GameClock.minutes = 15 * 60
	GameClock.paused = true
	Inventory.items["granola_bar"] = 3
	QuestLog.completed.append("some_quest")
	NewGame.reset_all()
	check(GameClock.day == 1 and GameClock.minutes == GameClock.DAY_START_HOUR * 60 and not GameClock.paused, "the clock goes back to the first morning")
	check(Inventory.items.is_empty() and QuestLog.completed.is_empty(), "and the backpack and quests are empty")
	check(ResourceLoader.exists(TitleScreen.SCENE), "the title screen to go back to exists")


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	var release := InputEventAction.new()
	release.action = action
	Input.parse_input_event(release)
	Input.flush_buffered_events()
