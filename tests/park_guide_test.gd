extends Node
## Headless test of the Yosemite Guide (ParkGuide, GuideRack, GuideView): a
## new issue each season with the season's lead story, what's shut and when
## it opens (and what lies beyond), what's on now and coming up, what's in
## bloom and about, and a ranger's tip; reading it puts its dates on the
## calendar and marks the issue read; the morning word on a season's first
## day; racks beside the bulletin boards; turning the pages; and saving.
## Run: godot --headless --path . res://tests/park_guide_test.tscn
## Exit code is the number of failed checks.

var failures := 0
var world: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://park_guide_test_save.json"
	SaveManager.delete_save()
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await _frames(3)
	GameClock.paused = true
	GameClock.year = 1
	GameClock.season = GameClock.Season.SPRING
	GameClock.day = 2
	test_spring_issue()
	test_reading()
	test_summer_issue()
	test_reminder()
	await test_rack()
	await test_view()
	test_save()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _all_text(paper: Dictionary) -> String:
	var out := PackedStringArray()
	for page: Dictionary in paper.pages:
		for block: Dictionary in page.blocks:
			out.append(block.head)
			out.append_array(block.lines)
	return "\n".join(out)


func test_spring_issue() -> void:
	var paper := ParkGuide.issue()
	check(paper.pages.size() == 3 and paper.edition == "Spring, Year 1", "an issue has three pages and says which season it's for")
	var text := _all_text(paper)
	check(text.contains("The falls are at their fullest"), "spring's lead story is the falls")
	check(text.contains("Tioga Road: closed for snow until Summer 1") and text.contains("Beyond it: Tenaya Lake"), "the Tioga Road is shut till Summer 1, and the Guide says what's beyond it")
	check(text.contains("They open one by one from Summer 6"), "the High Sierra Camps say when they open")
	check(text.contains("The Wildflower Walk"), "the Wildflower Walk (Spring 12) is coming up")
	check(not text.contains("{"), "no date is left unfilled")
	check(paper.pages[2].blocks[0].lines.size() == ParkGuide.BLOOMS and paper.pages[2].blocks[1].lines.size() == ParkGuide.ANIMALS, "it names a few plants in bloom and animals about")
	for plant: Dictionary in ParkGuide.in_bloom(GameClock.Season.SPRING):
		check(Herbarium.in_season(plant, GameClock.Season.SPRING), "%s is in bloom in spring" % plant.name)
	check(ParkGuide.in_bloom(GameClock.Season.SPRING) == ParkGuide.in_bloom(GameClock.Season.SPRING), "the same plants all season")
	check(_all_text(ParkGuide.issue(GameClock.Season.WINTER)).contains("Snow on the Valley floor"), "winter's issue leads with the snow")


func test_reading() -> void:
	check(ParkGuide.new_issue_waiting(), "a new game has an issue waiting")
	ParkGuide.read()
	check(not ParkGuide.new_issue_waiting(), "reading it marks it read")
	check(Calendar.heard("road:tioga_road") == ParkGuide.HOW and Calendar.heard("hsc_season") == ParkGuide.HOW, "its dates go on the calendar, from the Yosemite Guide")
	check(Calendar.is_known("festival:wildflower_walk"), "and its festivals")


func test_summer_issue() -> void:
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 5
	check(ParkGuide.new_issue_waiting(), "a new season has a new issue")
	var text := _all_text(ParkGuide.issue())
	check(text.contains("The high country opens") and text.contains("Tioga Road: open through Fall 23"), "summer's issue says the high country is open: %s" % ParkGuide.roads_lines())
	check(text.contains("setup crew is out"), "the setup crew is out on Summer 5")
	GameClock.season = GameClock.Season.SPRING
	GameClock.day = 2


func test_reminder() -> void:
	GameClock.season = GameClock.Season.FALL
	GameClock.day = 1
	check(Calendar.reminders().size() > 0 and Calendar.reminders()[0].contains("Fall Yosemite Guide is out"), "the morning word says a new issue is out")
	ParkGuide.read()
	check(not "\n".join(Calendar.reminders()).contains("Yosemite Guide"), "but not once you've read it")
	GameClock.season = GameClock.Season.SPRING
	GameClock.day = 2


func test_rack() -> void:
	var village: Node = load("res://scenes/regions/yosemite_village.tscn").instantiate()
	add_child(village)
	await _frames(1)
	GuideRack.attach(village)
	GuideRack.attach(village)
	var racks := village.find_children("GuideRack_*", "", true, false)
	check(racks.size() == 1 and racks[0] is GuideRack, "a rack stands beside the Camp 4 board, once")
	var board := village.find_child("RouteBoard", true, false) as Node2D
	check(racks.size() == 1 and (racks[0] as Node2D).position.distance_to(board.position) < 40.0, "right beside it")
	check((racks[0] as GuideRack).get_prompt() == "Read: Yosemite Guide", "this season's issue is read already")
	village.queue_free()
	await _frames(1)


func test_view() -> void:
	var player: Player = world.player
	var view := GuideView.open(player, ParkGuide.issue())
	await _frames(2)
	check(not player.can_act and view.page == 0, "reading opens on the front page and holds the player")
	view.turn(1)
	check(view.page == 1, "the page turns")
	view.turn(5)
	view.turn(1)
	view.turn(1)
	check(view.page == 2, "and stops at the last page")
	view.close()
	await _frames(2)
	check(player.can_act, "folding it up lets the player go")


func test_save() -> void:
	var read := Calendar.guide_read.size()
	SaveManager.save_game()
	Calendar.start_new_game()
	check(Calendar.guide_read.is_empty(), "a new game forgets the issues read")
	SaveManager.load_game()
	check(Calendar.guide_read.size() == read and read >= 1, "they survive a save")
