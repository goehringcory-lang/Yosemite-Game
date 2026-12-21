extends Node
## Every menu, card and HUD message at its worst (a 12-letter "WWWW" name, the
## longest names and longest lists the game has) must stay inside the 480x270
## menu screen. The picture is laid out on that screen whatever the window is
## (Stretch is "keep": a wider window gets bars, not more room), so this test
## also checks the window sizes players really have still show the whole of it:
## the visible area keeps the 960x540 shape and the menu layers cover it.
## Needs a window for the window-size part (it is skipped headless); the screens
## themselves are checked either way.
## Run: godot --headless --path . res://tests/ui_fit_test.tscn
## Exit code is the number of failed checks. Uses its own save and settings files.

const SAVE_PATH := "user://ui_fit_test_save.json"
const SETTINGS_PATH := "user://ui_fit_test_settings.cfg"
## The long name the game allows: twelve of the widest letter.
const WIDE_NAME := "WWWWWWWWWWWW"
const WINDOW_SIZES := [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1920, 1080), Vector2i(2560, 1440),
	Vector2i(3440, 1440), Vector2i(1280, 800), Vector2i(960, 540)]

var failures := 0
var _shots := 0
var world: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


## Scans every UI layer; each problem is its own failed check.
func fits(where: String) -> void:
	await _frames(3)
	# A page that has just been switched to slides in from the side
	# (MenuInput.slide_page, 0.14 s): a few frames in, it can still be up to
	# 14 px off its place, past the screen's edge. Whether the slide is done
	# by now depends on how fast the frames come, so check every page where
	# it comes to rest, not wherever the slide happens to be.
	_settle_slides(get_tree().root)
	var problems := UiFitScan.scan(get_tree().root)
	check(problems.is_empty(), "%s stays on screen" % where)
	for line in problems:
		# "FAIL" first, so tests/run_all.sh's summary in a CI log shows which box
		print("FAIL    " + line)
	var inks := UiInkScan.scan(get_tree().root)
	check(inks.is_empty(), "%s is in ink that reads on what it sits on" % where)
	for line in inks:
		print("FAIL    " + line)
	_shoot(where)


## UI_FIT_SHOTS=/some/folder (with a window) saves a picture of each screen
## as it is checked, to look over what the scanner can't see: letters cut off
## inside a box, drawn text, crowding.
func _shoot(where: String) -> void:
	var dir := OS.get_environment("UI_FIT_SHOTS")
	if dir == "" or DisplayServer.get_name() == "headless":
		return
	_shots += 1
	get_viewport().get_texture().get_image().save_png("%s/%03d_%s.png" % [dir, _shots, where.to_snake_case().validate_filename().left(60)])


func _settle_slides(node: Node) -> void:
	if node is Control and node.has_meta("slide_tween"):
		MenuInput.settle_page(node)
	for child in node.get_children():
		_settle_slides(child)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	await get_tree().process_frame
	Settings.path = SETTINGS_PATH
	Settings.load_settings()
	SaveManager.save_path = SAVE_PATH
	SaveManager.delete_save()
	PlayerLook.set_player_name(WIDE_NAME)
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await _frames(4)
	# UI_FIT_ONLY=pause,journal runs just those parts (while working on one)
	var only := OS.get_environment("UI_FIT_ONLY").split(",", false)
	for part: String in ["scanner", "hud", "pause", "journal", "dialogue", "day_summary", "park_guide", "map", "lessons",
			"toasts", "album", "report_and_camera", "title", "windows"]:
		if only.is_empty() or part in only:
			await call("test_" + part)
	SaveManager.delete_save()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


## The scanner has to see a problem when there is one.
func test_scanner() -> void:
	var layer := CanvasLayer.new()
	UiScale.layer(layer)
	add_child(layer)
	var label := Label.new()
	label.text = "This text runs off the right edge of the screen"
	label.position = Vector2(440, 100)
	layer.add_child(label)
	var panel := Panel.new()
	panel.position = Vector2(-10, 20)
	panel.size = Vector2(50, 50)
	layer.add_child(panel)
	await _frames(2)
	var problems := UiFitScan.scan(get_tree().root)
	check(problems.size() >= 2, "the scanner flags a label and a box past the edges (%d found)" % problems.size())
	panel.visible = false
	label.position = Vector2(10, 100)
	await _frames(2)
	check(UiFitScan.scan(get_tree().root).is_empty(), "and nothing once they are back on screen")
	layer.queue_free()


func test_hud() -> void:
	await fits("the HUD at rest")
	var hud := get_tree().get_first_node_in_group("hud") as HUD
	hud.show_message("A very long message about everything that has happened today in the Valley and what it means for you and your friends at Camp Four.")
	await fits("a long HUD message")
	hud.show_info("The Long Title Of A Place With Many Words", "A long page of text. ".repeat(30))
	await fits("a long info card")


func test_pause() -> void:
	var pause := get_tree().get_first_node_in_group("pause_menu") as PauseMenu
	if pause == null:
		pause = PauseMenu.new()
		add_child(pause)
		await _frames(2)
	pause.open()
	await fits("the pause menu")
	for page in [PauseMenu.Page.SETTINGS, PauseMenu.Page.CONTROLS]:
		pause._show_page(page)
		await fits("pause page %d" % page)
		if page == PauseMenu.Page.SETTINGS:
			for i in PauseMenu.Setting.size():
				pause._settings_cursor = i
				pause._refresh()
				await fits("Settings row %d" % i)
	for mode in [PauseMenu.SlotMode.SAVE, PauseMenu.SlotMode.LOAD, PauseMenu.SlotMode.NEW]:
		pause._show_slots(mode)
		await fits("Saves page (mode %d)" % mode)
	pause.close()


func test_journal() -> void:
	var journal := get_tree().get_first_node_in_group("journal") as Journal
	for tab in Journal.Tab.size():
		journal.open(tab as Journal.Tab)
		for chapter in maxi(1, journal.chapter_count()):
			journal.show_chapter(chapter)
			await fits("Journal %s %d" % [Journal.TAB_NAMES[tab], chapter])
		journal.close()


func test_dialogue() -> void:
	var icon: Texture2D = load("res://assets/ui/next.png")
	var box := DialogueBox.open(self)
	box.choose("Which way? " + "More words. ".repeat(12), ["A very long option that goes on and on about the trail to the top of the falls and back again", "Short", "Done"], "Wendell Archibald Fitzgerald-Montgomery the Third of Camp Four")
	box.reveal_all()
	await fits("a dialogue box with a long name and option")
	box.close()
	# a plain line of speech, as long as the game ever says in one page
	box = DialogueBox.open(self)
	box._show(WIDE_NAME, "WWWWW MMMMM ".repeat(18).left(DialogueBox.PAGE_CHARS), [], "neutral")
	box.reveal_all()
	await fits("a long line of speech from a speaker with the widest name")
	box.close()
	# a shop: a card with long costs and what they'd take
	var card := {"title": "Mid nuts", "rows": [
		[null, "Costs 24 of the 701 your pack is worth here", false],
		[null, "They'd take 3 Brown Trout, 2 Pilot Bread, 4 Trail Mix, and 12 off your tab", false],
		[null, "2 left over goes on your tab", false]],
		"facts": "You have 0 · one swap a day",
		"note": "A set of mid-sized wired nuts on one carabiner. Wedge one in a crack's narrowing."}
	box = DialogueBox.open(self)
	box.choose("Your pack is worth 701 in trade here. What do you want?",
		["Mid nuts · costs 24", "Cam #0.5 · costs 50", "70 m rope · costs 104", "Sell some spare gear", "Done"],
		"Marty Kessler", [icon, icon, icon, null, null], [card, card, card, null, null])
	box.reveal_all()
	await fits("a shop with a card")
	box.close()
	# a campfire with more dishes than fit at once
	var dishes := []
	var cards := []
	for i in 16:
		dishes.append("Dish number %d" % (i + 1))
		cards.append(card)
	dishes.append("Leave")
	cards.append(null)
	box = DialogueBox.open(self)
	box.choose("Campfire. What will you make? You're carrying plenty of food and the fire is hot and ready to cook on tonight.", dishes, "", [], cards, 12)
	box.reveal_all()
	await fits("a campfire with sixteen dishes")
	box.close()
	# a shop of long names: two-line options, a card and a face
	var goods := []
	var pics := []
	var shop_cards := []
	for i in 12:
		goods.append("Big Wall Supply Kit number %d with spare webbing · costs %d" % [i + 1, 40 + i])
		pics.append(icon)
		shop_cards.append(card)
	box = DialogueBox.open(self)
	box.choose("Your pack is worth 701 in trade here. What do you want?", goods, "Marty Kessler", pics, shop_cards, 9)
	box.reveal_all()
	# the box gives up a row a frame until it fits (and, at the bigger text
	# sizes, draws a tall card's words a step smaller)
	await _frames(12)
	await fits("a shop of twelve long names")
	box.close()


func test_day_summary() -> void:
	var log := DayLog.new()
	log.name = "TestLog"
	for i in 14:
		log.ticks.append("A Route With A Very Long Name Number %d" % i)
		log.quests.append("A Quest Called Something Very Long Indeed %d" % i)
		log.perks.append("Perk With A Long Name %d" % i)
		log.recipes.append("Recipe With A Long Name %d" % i)
		log.friends.append("%s Fitzgerald-Montgomery (5 hearts)" % WIDE_NAME)
		log.animals.append("Long-Tailed Weasel %d" % i)
	var page := DaySummary.open(self, log)
	await _frames(4)
	page._done = true
	for control in page._queue:
		control.visible = true
	await fits("the day summary at its longest")
	page.queue_free()
	log.free()
	await _frames(2)


## Every season's Yosemite Guide, every page (the happenings page is the
## longest in spring and winter).
func test_park_guide() -> void:
	var was := [GameClock.season, GameClock.day]
	for season in 4:
		GameClock.season = season
		GameClock.day = 1
		var view := GuideView.open(world.player, ParkGuide.issue())
		await _frames(3)
		for page in view.page_count():
			view.show_page(page)
			await fits("the %s Yosemite Guide, page %d" % [GameClock.SEASON_NAMES[season], page + 1])
		view.close()
		await _frames(10)
	GameClock.season = was[0]
	GameClock.day = was[1]


func test_map() -> void:
	var map := get_tree().get_first_node_in_group("park_map") as ParkMap
	var region: Region = world.get("region") if world.get("region") != null else null
	if map and region:
		map.open(region, Vector2(480, 270), false)
		await fits("the park map")
		map.close()


## The window sizes players have: the picture keeps its 960x540 shape and the
## menu layers keep covering it.
func test_lessons() -> void:
	Settings.tips = true
	for id: String in Lessons.LESSONS:
		for pad in [false, true]:
			Settings.prompts = Settings.Prompts.GAMEPAD if pad else Settings.Prompts.KEYBOARD
			Lessons.stop(id)
			Lessons.begin(id)
			Lessons._waiting = false
			for step: Dictionary in Lessons.LESSONS[id].steps:
				Lessons._on_card = step.id
				Lessons._last_text = ""
				await _frames(2)
				var card := Lessons._card
				card.modulate.a = 1.0
				var problems := UiFitScan.scan(get_tree().root)
				check(problems.is_empty(), "lesson %s, step %s (%s) stays on screen" % [id, step.id, "pad" if pad else "keys"])
				for line in problems:
					print("      " + line)
			Lessons.stop(id)
	Settings.prompts = Settings.Prompts.AUTO


func test_toasts() -> void:
	var hud := get_tree().get_first_node_in_group("hud") as HUD
	var icon: Texture2D = load("res://assets/ui/next.png")
	for i in 5:
		hud.toasts.notify("long%d" % i, icon, "The Longest Item Name In The Whole Game %d With Extra Words" % i, 12)
	await get_tree().create_timer(1.0).timeout
	await fits("a stack of item toasts with long names")
	for entry in hud.toasts._cards:
		entry.card.queue_free()
	hud.toasts._cards.clear()
	await _frames(2)


func test_album() -> void:
	var album := get_tree().get_first_node_in_group("photo_album") as PhotoAlbum
	if album == null:
		return
	for page in [PhotoAlbum.Page.ALBUM, PhotoAlbum.Page.LIST]:
		album.open(page)
		await fits("the photo album, page %d" % page)
	album.close()


func test_report_and_camera() -> void:
	var report := get_tree().get_first_node_in_group("problem_report") as ProblemReport
	if report:
		report.open()
		await fits("the problem report")
		report.close()
	var camera := get_tree().get_first_node_in_group("camera_view") as CameraView
	if camera:
		camera.open()
		camera._subject.text = "A Subject With A Very Long Name That Goes On And On Like The Valley Itself"
		camera._note.text = "A long note about the light, the shadows, and everything in the frame today."
		camera._status.text = "Film 24 of 24 · Wide lens · Golden hour light on the face of the cliff"
		await fits("the camera viewfinder")
		camera.close()


## The title screen and the screens that open from it.
func test_title() -> void:
	var title: TitleScreen = load("res://scenes/ui/title_screen.tscn").instantiate()
	add_child(title)
	await _frames(3)
	title.finish_intro()
	await fits("the title screen")
	title.select(TitleScreen.Option.NEW_GAME)
	await fits("the character screen")
	var creator := title._creator
	for row in creator._rows.size():
		creator._cursor = row
		creator._refresh()
		await fits("the character screen, row %d" % row)
	title._creator.close()
	title.select(TitleScreen.Option.CREDITS)
	await fits("the credits")
	title.queue_free()
	await _frames(2)


func test_windows() -> void:
	if DisplayServer.get_name() == "headless":
		print("SKIP  window sizes (needs a window)")
		return
	var window := get_window()
	for size: Vector2i in WINDOW_SIZES:
		window.size = size
		await _frames(3)
		check(window.size == size, "%s: the window took its size (%s)" % [size, window.size])
		var visible := get_viewport().get_visible_rect().size
		check(visible == Vector2(960, 540), "%s: the visible area is the 960x540 picture (%s)" % [size, visible])
		# where the picture lands in the window: all of it, none of it cut off
		var drawn: Rect2 = get_viewport().get_final_transform() * Rect2(Vector2.ZERO, visible)
		check(Rect2(Vector2.ZERO, Vector2(size)).grow(0.5).encloses(drawn) and drawn.size.x > size.x * 0.4 and drawn.size.y > size.y * 0.4,
			"%s: the whole picture lands inside the window (%s)" % [size, drawn])
		await fits("the HUD at %s" % size)
