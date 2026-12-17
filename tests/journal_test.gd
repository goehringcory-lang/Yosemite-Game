extends Node
## Headless test of the Journal's frame: chapters on the long tabs (named on
## a strip, turned with Left/Right, LT/RT, or the slot cursor running on),
## the Overview (a row per collection, a hint under the page, E/A opens the
## row's page and Back comes back to it once), and that no page, chapter or
## hint line runs off the panel, on the keyboard or the pad.
## Run: godot --headless --path . res://tests/journal_test.tscn
## Exit code is the number of failed checks. Uses its own save file.

const SAVE_PATH := "user://journal_test_save.json"

var failures := 0
var journal: Journal


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = SAVE_PATH
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await _frames(3)
	journal = get_tree().get_first_node_in_group("journal")
	await test_chapters()
	await test_overview()
	await test_slot_chapters()
	await test_guidance()
	await test_fits()
	journal.close()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _key(keycode: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await get_tree().process_frame


func _action(action: StringName) -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await get_tree().process_frame


func _trigger(axis: JoyAxis) -> void:
	for value in [1.0, 0.0]:
		var event := InputEventJoypadMotion.new()
		event.axis = axis
		event.axis_value = value
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await get_tree().process_frame


## The chapter's lines that show (the others stay on the page, hidden).
func _shown_text() -> String:
	var parts := PackedStringArray()
	for node in journal._body.get_children():
		if node is Label and node.visible:
			parts.append(node.text)
	return "\n".join(parts)


func test_chapters() -> void:
	journal.open()
	await _frames(2)
	check(journal.tab() == Journal.Tab.JOURNAL and journal.chapter_count() == 5 and journal.chapter() == 0,
		"J opens the Journal on its Overview, the first of five chapters")
	check(journal._chapter_strip.visible and journal._chapter_labels.size() == 5 and journal.chapter_name(1) == "Home", "the chapter strip names them")
	await _action("ui_right")
	check(journal.chapter() == 1 and _shown_text().contains("Your homestead") and not _shown_text().contains("Year 1 (now)"),
		"Right turns to Home, which shows only the homestead")
	await _action("ui_right")
	await _action("ui_right")
	await _action("ui_right")
	await _action("ui_right")
	check(journal.chapter() == 4 and journal.chapter_name(4) == "Calendar", "the chapters stop at the last one, the Calendar, not round to the first")
	await _trigger(JOY_AXIS_TRIGGER_LEFT)
	check(journal.chapter() == 3 and journal.chapter_name(3) == "People", "LT turns back a chapter")
	await _trigger(JOY_AXIS_TRIGGER_RIGHT)
	check(journal.chapter() == 4, "RT turns on")
	await _action("logbook")
	check(journal.tab() == Journal.Tab.LOGBOOK and journal.chapter() == 0 and journal.chapter_name(0) == "Climbs", "the Logbook starts at Climbs")
	await _action("logbook")
	check(not journal.is_open(), "the tab's own key closes the book")
	journal.open()
	check(journal.chapter() == 0, "and it opens fresh, on the Overview")
	journal.close()
	await _frames(2)


func _all_text(node: Node, parts: PackedStringArray) -> void:
	for child in node.get_children():
		if child is Label and child.visible:
			parts.append(child.text)
		_all_text(child, parts)


func test_guidance() -> void:
	# a quest whose next step is out in the park says where, under the step
	var shown := 0
	var said := 0
	for quest: QuestData in QuestLog.QUESTS:
		if quest.steps.is_empty() or QuestLog.active.has(quest.id) or QuestLog.is_completed(quest.id):
			continue
		QuestLog.active[quest.id] = 0
		var target := QuestTarget.for_quest(quest)
		var name := MapFog.region_name(str(target.get("region", "")))
		if str(target.get("where", "")) == "step" and name != "" and name != str(target.region) \
				and not QuestLog.objective_text(quest).containsn(name):
			journal.open(Journal.Tab.QUESTS)
			await _frames(1)
			var parts := PackedStringArray()
			_all_text(journal._body, parts)
			var text := "\n".join(parts)
			if text.contains(quest.title):
				shown += 1
				if text.contains("Where: " + name):
					said += 1
				if shown >= 3:
					QuestLog.active.erase(quest.id)
					break
		QuestLog.active.erase(quest.id)
	check(shown > 0 and said == shown, "quest cards for steps away from the giver say where (%d of %d)" % [said, shown])
	journal.open_at(Journal.Tab.JOURNAL, "Calendar")
	await _frames(2)
	check(_shown_text().contains("full moon"), "the Calendar explains the moon dots")
	check(Camp.residency_line().contains("things to reach") or Camp.residency_line().contains("thing to reach") or Camp.residency_line().contains("a winter"),
		"the homestead line says what the next step is (%s)" % Camp.residency_line())
	journal.open_at(Journal.Tab.JOURNAL, "People")
	await _frames(2)
	check(_shown_text().contains("Toward Night Trail: 0 of 5"), "the Happenings page shows the way to the Night Trail perk")
	journal.close()
	await _frames(2)


func test_overview() -> void:
	journal.open()
	await _frames(2)
	var names: Array = journal._overview.map(func(r: Dictionary) -> String: return r.name)
	for want in ["Homestead", "Plants pressed", "Animals logged", "Fish", "Climbs ticked", "Landmarks", "Achievements"]:
		check(want in names, "the Overview has a row for %s" % want)
	check(journal._detail.visible and journal._detail_text.text == journal._overview[0].hint and journal._detail_text.text != "",
		"the row under the cursor gives a hint under the page (%s)" % journal._detail_text.text)
	check(journal._footer.text.contains("Open"), "the footer says E opens a row (%s)" % journal._footer.text)
	var plants := names.find("Plants pressed")
	for i in plants:
		await _action("ui_down")
	check(journal._overview_cursor == plants, "Down moves the cursor down the rows")
	await _action("ui_accept")
	check(journal.tab() == Journal.Tab.PRESS, "E opens the row's page: the Press Book")
	await _action("ui_cancel")
	check(journal.is_open() and journal.tab() == Journal.Tab.JOURNAL and journal.chapter() == 0 and journal._overview_cursor == plants,
		"Back returns to the Overview, on the same row")
	var fish := names.find("Fish")
	journal._overview_cursor = fish
	journal.follow_overview()
	await _frames(1)
	check(journal.tab() == Journal.Tab.WILDLIFE and journal.chapter_name(journal.chapter()) == "Fish" and journal._slot_items[journal._cursor].name.contains("Trout"),
		"the Fish row opens the Wildlife tab at its fish, cursor on the first")
	await _action("ui_cancel")
	await _action("ui_cancel")
	check(not journal.is_open(), "a second Back closes the book")


func test_slot_chapters() -> void:
	journal.open(Journal.Tab.WILDLIFE)
	await _frames(2)
	check(journal.chapter_name(0) == "Birds" and journal.chapter() == 0, "Wildlife opens on its birds")
	var birds := FieldLog.total_in("bird")
	journal._cursor = birds - 1
	journal._refresh_cursor()
	journal.move_cursor(Vector2i(1, 0))
	await _frames(1)
	check(journal._cursor == birds and journal.chapter_name(journal.chapter()) == "Mammals", "Right past the last bird runs on into the mammals' chapter")
	journal.move_cursor(Vector2i(-1, 0))
	await _frames(1)
	check(journal.chapter() == 0 and journal._cursor == birds - 1, "and Left runs back")
	await _trigger(JOY_AXIS_TRIGGER_RIGHT)
	check(journal.chapter() == 1 and journal._cursor == birds, "RT turns a chapter and puts the cursor on its first slot")
	journal.close()
	await _frames(2)


## Every tab and chapter, on the keyboard and the pad: the panel on screen,
## the footer inside it, no line wider than the page, the Overview on one page.
func test_fits() -> void:
	for pad in [false, true]:
		Settings.prompts = Settings.Prompts.GAMEPAD if pad else Settings.Prompts.KEYBOARD
		for tab in Journal.Tab.size():
			journal.open(tab as Journal.Tab)
			for chapter in maxi(1, journal.chapter_count()):
				journal.show_chapter(chapter)
				await _frames(2)
				var where := "%s%s (%s)" % [Journal.TAB_NAMES[tab], " · " + journal.chapter_name(chapter) if journal.chapter_count() > 0 else "", "pad" if pad else "keys"]
				var panel := journal._panel.get_global_rect()
				check(Rect2(Vector2.ZERO, Vector2(480, 270)).encloses(panel) and panel.size.y <= Journal.PANEL_SIZE.y + 1,
					"%s: the panel stays on screen (%s)" % [where, panel])
				check(journal._footer.get_minimum_size().x + journal._more.get_minimum_size().x <= Journal.PANEL_SIZE.x - 8, "%s: the footer fits (%s)" % [where, journal._footer.text])
				check(journal._body.get_minimum_size().x <= Journal.LINE_WIDTH + 8, "%s: nothing is wider than the page (%d)" % [where, journal._body.get_minimum_size().x])
				if tab == Journal.Tab.JOURNAL and chapter == 0:
					check(journal._body.get_minimum_size().y <= journal._scroll.size.y, "the Overview fits on one page (%d of %d)" % [journal._body.get_minimum_size().y, journal._scroll.size.y])
			journal.close()
			await _frames(1)
	Settings.prompts = Settings.Prompts.AUTO
