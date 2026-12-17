extends Node
## Headless test of the story's chapters (Chapters): which chapter the quests
## say the story is in, the title cards (one for the newest chapter, after
## any sighting, never over a conversation), what is saved, and that an old
## save is caught up without a card. Also the shape of the year the chapters
## describe: the high country comes in the first summer, before the Nose.
## Run: godot --headless --path . res://tests/chapters_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://chapters_test_save.json"
	SaveManager.delete_save()
	Engine.time_scale = 10.0
	test_table()
	test_index()
	test_year_shape()
	await test_cards()
	await test_old_save()
	SaveManager.delete_save()
	get_tree().quit(failures)


func _new_world() -> Node:
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child.call_deferred(world)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	return world


func _drop(world: Node) -> void:
	world.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _begin(quest_id: String) -> void:
	QuestLog.active[quest_id] = 0
	QuestLog.changed.emit()


## Every chapter has a title, a line that fits the band, and (after the
## first) a quest that opens it and a painted view that exists.
func test_table() -> void:
	check(Chapters.CHAPTERS.size() == Chapters.NUMBERS.size(), "a number word for every chapter (%d)" % Chapters.CHAPTERS.size())
	var ids := {}
	for i in Chapters.CHAPTERS.size():
		var chapter: Dictionary = Chapters.CHAPTERS[i]
		ids[chapter.id] = true
		var line: String = chapter.line
		check(chapter.title != "" and line.length() > 20 and line.length() <= 140, "%s has a title and a short line (%d characters)" % [chapter.id, line.length()])
		check(not "—" in line and not "–" in line and not " - " in line, "%s: no dashes (house style)" % chapter.id)
		if i == 0:
			continue
		check(chapter.get("feast", false) or QuestLog.get_quest(str(chapter.get("begun", ""))) != null, "%s opens on a real quest" % chapter.id)
		var spec := Chapters.card_spec(i)
		var painted: Dictionary = spec.get("painted", {})
		check(VistaPicture.has_view(str(painted.get("view", ""))), "%s's card has a painted view (%s)" % [chapter.id, painted.get("view", "")])
		var file := FileAccess.open("res://assets/vistas/%s/view.json" % painted.get("view", ""), FileAccess.READ)
		var view: Dictionary = JSON.parse_string(file.get_as_text()) if file else {}
		check(view.get("anchors", {}).has(painted.get("center", "")), "%s's view is centered on a landmark it has (%s)" % [chapter.id, painted.get("center", "")])
		check(spec.title == "Chapter %s" % Chapters.NUMBERS[i] and spec.big_title == chapter.title and spec.lines.size() == 1, "%s's card says its number, title and line" % chapter.id)
	check(ids.size() == Chapters.CHAPTERS.size(), "chapter ids are unique")
	check(Chapters.heading(3) == "Chapter 4 of 8: The High Country", "the Journal's heading (%s)" % Chapters.heading(3))


func test_index() -> void:
	NewGame.reset()
	check(Chapters.index_now() == 0, "a new game is in chapter one")
	QuestLog.completed.append_array(["clark_register", "shop_guidebook", "shop_outfit", "partner_apron"])
	check(Chapters.index_now() == 0, "the first tick is still chapter one")
	QuestLog.active["leonard_belay"] = 0
	check(Chapters.index_now() == 1, "Leonard's rope opens The Rim")
	QuestLog.active.erase("leonard_belay")
	QuestLog.completed.append_array(["leonard_belay", "eichorn_apron"])
	QuestLog.active["eichorn_spires"] = 0
	check(Chapters.index_now() == 2, "the Spire opens Domes and Walls")
	QuestLog.active["muir_cathedral"] = 0
	check(Chapters.index_now() == 3, "Muir opens The High Country")
	QuestLog.active["harding_summit"] = 0
	check(Chapters.index_now() == 4, "Harding opens The Nose")
	QuestLog.active.clear()
	QuestLog.completed.append_array(["muir_cathedral", "harding_summit"])
	QuestLog.active["clark_last_page"] = 0
	check(Chapters.index_now() == 5, "then The Last Page")
	QuestLog.active["lost_guardian"] = 0
	check(Chapters.index_now() == 6, "then The Lost Guardian")
	QuestLog.active.clear()
	QuestLog.completed.append("lost_guardian")
	check(Chapters.index_now() == 6, "the cave alone isn't the Guardian's Year")
	QuestLog.unlocks.append(GuardianFeast.FEAST_DONE)
	GuardianFeast.morning_after = true
	check(Chapters.index_now() == 6, "nor the supper, until you've slept")
	GuardianFeast.morning_after = false
	check(Chapters.index_now() == 7, "the morning after is The Guardian's Year")
	NewGame.reset()


## The year the chapters describe: Muir takes you in the first summer (he
## doesn't wait on the Nose, which waits on the fall's acorns), the Rounds
## follow him, and the last page waits on both the ice and the Nose.
func test_year_shape() -> void:
	var muir := QuestLog.get_quest("muir_cathedral")
	check(not "harding_summit" in muir.requires, "Muir doesn't wait on the Nose")
	var need := {}
	var todo: Array = Array(QuestLog.get_quest("clark_guardian_rounds").requires)
	while not todo.is_empty():
		var id: String = todo.pop_back()
		if need.has(id):
			continue
		need[id] = true
		todo.append_array(Array(QuestLog.get_quest(id).requires))
	check(not need.has("harding_summit") and not need.has("tabuce_acorns"), "the Guardian's Rounds can be walked in the first summer, before the fall's acorns")
	check(QuestLog.get_quest("clark_guardian_rounds").is_offered_in(GameClock.Season.SUMMER), "and Clark gives them in summer")
	var last := QuestLog.get_quest("clark_last_page")
	check("harding_summit" in last.requires and "muir_glacier" in last.requires, "the last page waits on the Nose and the ice")
	var order: Array = QuestLog.QUESTS.map(func(q: QuestData) -> String: return q.id)
	check(order.find("clark_guardian_rounds") < order.find("harding_summit"), "the story's card leads to the high country before the Nose")
	# the card in summer, with the Valley's ladder done: Muir, not a wait
	NewGame.reset()
	for id in ["clark_register", "shop_guidebook", "shop_outfit", "partner_apron", "clark_cave", "leonard_belay", "eichorn_apron",
			"eichorn_spires", "salathe_steel", "robbins_clean", "johnson_astroman", "robbins_roof"]:
		QuestLog.completed.append(id)
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 2
	var main := QuestLog.main_objective()
	check(main.get("quest") != null and main.quest.id == "muir_cathedral" and "John Muir" in main.objective, "in summer after the roof the card says to find Muir (%s)" % main.get("objective", ""))
	check(not QuestLog.snowed_in(), "and nothing is snowed in")
	GameClock.season = GameClock.Season.SPRING
	GameClock.day = 20
	main = QuestLog.main_objective()
	check("reopens on Summer 1" in main.objective and "still closed by snow" in main.objective, "in spring it says when the road opens (%s)" % main.objective)
	check(QuestLog.snowed_in(), "and your bed will take you through to the thaw")
	QuestLog.completed.append_array(["muir_cathedral", "muir_glacier", "clark_guardian_rounds"])
	GameClock.season = GameClock.Season.SUMMER
	main = QuestLog.main_objective()
	check(main.quest.id == "harding_summit" and "acorns in fall" in main.objective, "with the high country done, it's the Nose, and the acorns (%s)" % main.objective)
	GameClock.season = GameClock.Season.WINTER
	check(not QuestLog.snowed_in(), "a winter with the high country done isn't snowed in")
	NewGame.reset()


func test_cards() -> void:
	NewGame.reset()
	var world := await _new_world()
	var chapters: Chapters = get_tree().get_first_node_in_group("chapters")
	check(chapters != null and chapters.reached == 0 and chapters.waiting == -1, "a new game: chapter one, and no card waiting")
	await _wait(3.0)
	check(not chapters.is_playing(), "chapter one has no card (the opening is its card)")
	# without a window, a card is a line on the HUD
	_begin("leonard_belay")
	check(chapters.reached == 1 and chapters.waiting == 1, "taking on Leonard's quest queues The Rim")
	await _wait(4.0)
	check(chapters.waiting == -1 and not chapters.is_playing() and world.player.can_act, "headless, it's said and done")
	check(Chapters.heading_now(get_tree()) == "Chapter 2 of 8: The Rim", "the Journal names it (%s)" % Chapters.heading_now(get_tree()))
	# with the card
	Chapters.cards_when_headless = true
	var box := DialogueBox.open(world.player)
	QuestLog.completed.append_array(["leonard_belay", "eichorn_apron"])
	_begin("eichorn_spires")
	_begin("muir_cathedral")
	check(chapters.reached == 3 and chapters.waiting == 3, "skipping ahead queues only the newest chapter")
	await _wait(4.0)
	check(not chapters.is_playing(), "a card waits for the conversation to end")
	box.close()
	await _wait(1.0)
	check(not chapters.is_playing(), "and a moment more")
	await _wait(4.0)
	check(chapters.is_playing() and not world.player.can_act and GameClock.paused, "then it plays: the player and the clock hold")
	var vista: StoryVista = chapters.get_child(0) if chapters.get_child_count() > 0 else null
	check(vista != null and vista.spec.big_title == "The High Country" and vista.spec.title == "Chapter Four", "it's The High Country's card")
	if vista:
		vista.advance()
		vista.advance()
		vista.close()
	await _wait(3.0)
	check(not chapters.is_playing() and world.player.can_act and not GameClock.paused, "and the game is yours again")
	check(chapters.waiting == -1, "one card, once")
	# saved
	var saved := chapters.save_data()
	chapters.reached = 0
	chapters.load_data(saved)
	check(chapters.reached == 3 and chapters.waiting == -1, "the chapter is saved")
	# the chapter never goes back
	QuestLog.active.erase("muir_cathedral")
	QuestLog.changed.emit()
	check(chapters.reached == 3, "and never goes back")
	Chapters.cards_when_headless = false
	await _drop(world)


## A save from before the chapters were shown: caught up, with no card.
func test_old_save() -> void:
	NewGame.reset()
	for id in ["clark_register", "shop_guidebook", "shop_outfit", "partner_apron", "clark_cave", "leonard_belay", "eichorn_apron", "eichorn_spires"]:
		QuestLog.completed.append(id)
	QuestLog.active["harding_summit"] = 0
	# (a node of its own: a World made here would start a new game)
	var chapters := Chapters.new()
	add_child(chapters)
	await get_tree().process_frame
	await get_tree().process_frame
	check(chapters.reached == 4 and chapters.waiting == -1, "an old save is caught up to its chapter (%d) with no card" % chapters.reached)
	QuestLog.active["clark_last_page"] = 0
	QuestLog.changed.emit()
	check(chapters.reached == 5 and chapters.waiting == 5, "and the next chapter it reaches gets its card")
	chapters.queue_free()
	await get_tree().process_frame
	NewGame.reset()
