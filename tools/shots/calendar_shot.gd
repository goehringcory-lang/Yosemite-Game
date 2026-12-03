extends Node
## Photographs the Journal's Calendar chapter (Calendar) partway through a
## first summer, with a good part of the year heard of: the boards read, a
## few festivals, a camp's party, a quest waiting for winter, Horsetail Fall
## seen. Shoots the chapter and SHOT_PAGES screenfuls further down, the
## Overview, and the Camp 4 board with its postings.
## Needs a window (not --headless). Environment:
##   SHOT_DIR    folder for the PNGs (default user://)
##   SHOT_PAGES  extra screenfuls to scroll and shoot (default 3)
## Run: SHOT_DIR=/tmp/shots xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . res://tools/shots/calendar_shot.tscn


func _ready() -> void:
	SaveManager.save_path = "user://calendar_shot_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await _frames(2)
	GameClock.minutes = 11 * 60
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 9
	GameClock.paused = true
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var pages := int(OS.get_environment("SHOT_PAGES")) if OS.get_environment("SHOT_PAGES") != "" else 3
	await world.go_to_region("curry_village", "arrival")
	await _frames(12)
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 9
	Calendar.read_board("RouteBoard")
	Calendar.read_board("TuolumneBoard")
	Calendar.read_board("WawonaBoard")
	Calendar.learn("festival:fourth_of_july", "from Jennie Curry", true)
	Calendar.learn("festival:sunrise_prom", "from the Ahwahnee's chef", true)
	Calendar.learn("festival:facelift", "from Wren Alvarez", true)
	Calendar.learn("festival:bracebridge", "from Ansel Adams", true)
	Calendar.learn("sky:firefall", "from Jennie Curry", true)
	Calendar.learn("sky:horsetail", "from Ansel Adams", true)
	Calendar.waiting_quest(QuestLog.get_quest("solberg_kick_and_glide"))
	await _frames(4)
	world.hud.message_label.modulate.a = 0.0
	var journal: Journal = get_tree().get_first_node_in_group("journal")
	journal.open_at(Journal.Tab.JOURNAL, "Calendar")
	await _frames(10)
	_save(dir, "calendar_1")
	for page in pages:
		journal.scroll_by(int(journal._scroll.size.y) - Journal.SCROLL_STEP)
		await _frames(6)
		_save(dir, "calendar_%d" % (page + 2))
	journal.show_chapter(0)
	await _frames(6)
	_save(dir, "calendar_overview")
	journal.close()
	await _frames(4)
	var board := BulletinBoard.new()
	board.name = "RouteBoard"
	board.title = "Camp 4 bulletin board"
	board.text = "Notes for partners and rides, mostly."
	add_child(board)
	board.interact(null)
	await _frames(10)
	world.hud.message_label.modulate.a = 0.0
	_save(dir, "calendar_board")
	get_tree().quit()


func _save(dir: String, shot_name: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, shot_name])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
