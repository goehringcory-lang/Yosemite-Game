extends Node
## Headless test of the two branches past the trailheads: Ansel Adams's camera
## (Monolith from the Diving Board, "The High Trip" with its plate box at Glen
## Aulin and the Wilderness riddles at the back of his list, then his John
## Muir Trail book mailed from Tuolumne) and Ranger Hodges's permit for the
## John Muir Trail in the park, Happy Isles to Donohue Pass (ThroughHike).
## Also: each Wilderness picture can be found in its area, the sightings at
## the end of both, the cabin pieces, and saving the walk.
## Run: godot --headless --path . res://tests/wilderness_branches_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func said(lines: Array[Dictionary], text: String) -> bool:
	return lines.any(func(l: Dictionary) -> bool: return text in l.text)


func _ready() -> void:
	SaveManager.save_path = "user://wilderness_branches_test_save.json"
	SaveManager.delete_save()
	test_definitions()
	test_wilderness_shots()
	await test_plate_box()
	test_high_trip()
	test_muir_trail()
	test_through_hike()
	test_save()
	test_sightings()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func new_game(season := GameClock.Season.SUMMER) -> void:
	NewGame.reset()
	GameClock.season = season
	GameClock.day = 3
	GameClock.minutes = 10 * 60


func listed(ids: Array) -> void:
	for id: String in ids:
		Photos.listed[id] = {"day": 1, "title": "test"}


func test_definitions() -> void:
	for id: String in ["ansel_high_trip", "ansel_muir_trail", "hodges_through_hike"]:
		var quest := QuestLog.get_quest(id)
		check(quest != null and RegisterPages.HISTORY.has(id), "%s is a quest with a Register note" % id)
		check(quest != null and RegisterPages.PAGES.any(func(p: Dictionary) -> bool: return p.quest == id), "and a page in the Register (%s)" % id)
	check(QuestLog.get_quest("ansel_diving_board").title == "Monolith", "the Diving Board quest is Monolith, after the picture")
	check(QuestLog.get_quest("ansel_monolith").title != "Monolith", "and the Apron climb has a name of its own")
	var plate := ItemDB.get_item("ansel_plate_box")
	check(plate != null and plate.icon != null, "Ansel's plate box is an item with an icon")
	var wild := Photos.in_group(Photos.WILDERNESS)
	check(wild.size() == 11 and Photos.WILDERNESS in Photos.GROUPS, "Ansel's list has 11 Wilderness pictures (%d)" % wild.size())
	check(wild.all(func(e: Dictionary) -> bool: return e.get("riddle", false) and e.has("regions")), "each a riddle, in an area of its own")
	var trail := wild.filter(func(e: Dictionary) -> bool: return e.get("trail", false)).map(func(e: Dictionary) -> String: return e.id)
	check(trail == Photos.TRAIL_SHOTS, "five of them are the John Muir Trail, in trail order (%s)" % str(trail))
	for id: String in Photos.TRAIL_SHOTS:
		var entry := Photos.get_entry(id)
		check(ThroughHike.stage_of(entry.regions[0]) > 0, "%s is on the trail Hodges's permit walks" % id)


## Every Wilderness picture names a place that's really in its area, and
## inside the map, so a camera can frame it.
func test_wilderness_shots() -> void:
	for entry: Dictionary in Photos.in_group(Photos.WILDERNESS):
		var region_id: String = entry.regions[0]
		var scene: PackedScene = load("res://scenes/regions/%s.tscn" % region_id)
		check(scene != null, "%s's area exists (%s)" % [entry.id, region_id])
		if scene == null:
			continue
		var region: Region = scene.instantiate()
		add_child(region)
		var names := region.get_places().map(func(p: Place) -> String: return p.display_name)
		var found := false
		for tag: String in entry.any:
			var place_name := tag.trim_prefix("place:")
			if place_name in names:
				found = true
		check(found, "%s: one of %s is a place in %s" % [entry.id, str(entry.any), region_id])
		var view := {"region": region_id, "subjects": []}
		for place: Place in region.get_places():
			view.subjects.append({"kind": "place", "id": place.display_name, "name": place.display_name, "at": place.global_position})
		check(Photos.answers(entry, view), "a picture there with the place in the frame answers %s" % entry.id)
		view.region = "yosemite_village"
		check(not Photos.answers(entry, view), "and the same place named anywhere else doesn't (%s)" % entry.id)
		region.queue_free()


func test_plate_box() -> void:
	new_game()
	var overlay: PackedScene = load(StoryContent.path_for("glen_aulin"))
	check(overlay != null, "Glen Aulin has a story overlay")
	if overlay == null:
		return
	var root := overlay.instantiate()
	add_child(root)
	await get_tree().process_frame
	var box: StoryPickup = root.get_node_or_null("AnselPlateBox")
	check(box != null and box.item_id == "ansel_plate_box" and box.while_quest == "ansel_high_trip", "the plate box waits at Glen Aulin for The High Trip")
	if box:
		var at: Vector2 = load("res://scenes/regions/glen_aulin.tscn").instantiate().get_node("Markers/hsc_glen_aulin_kitchen").position
		check(box.position.distance_to(at) < 64, "by the camp kitchen")
		check(not box.visible, "before the quest, there's nothing on the bench")
		QuestLog.active["ansel_high_trip"] = 0
		QuestLog.changed.emit()
		check(box.visible, "with the quest open, the box is there")
		QuestLog.active.erase("ansel_high_trip")
		QuestLog.changed.emit()
	root.queue_free()


func test_high_trip() -> void:
	new_game()
	QuestLog.completed.append_array(["ansel_brownie", "ansel_portfolio", "ansel_monolith", "hodges_first_night", "ansel_diving_board", "ansel_high_country", "ansel_exhibition", "ansel_sunrise", "ansel_winter_horsetail"])
	GameClock.season = GameClock.Season.WINTER
	var lines := QuestLog.talk_to("ansel_adams")
	check(not QuestLog.active.has("ansel_high_trip") and said(lines, "snow"), "in winter Ansel waits for the mules to go up")
	GameClock.season = GameClock.Season.SUMMER
	lines = QuestLog.talk_to("ansel_adams")
	check(QuestLog.active.has("ansel_high_trip") and said(lines, "Glen Aulin"), "in summer he sends his plates up to Glen Aulin")
	listed(["white_cascade", "mount_hoffmann", "tenaya_lake"])
	QuestLog.talk_to("ansel_adams")
	check(QuestLog.active.get("ansel_high_trip") == 0, "without the plate box nothing moves on")
	Inventory.add("ansel_plate_box")
	QuestLog.talk_to("ansel_adams")
	check(QuestLog.active.get("ansel_high_trip") == 1, "with it, he asks for the pictures")
	check(QuestLog.objective_text(QuestLog.get_quest("ansel_high_trip")).contains("3 of 4"), "the quest list counts Wilderness pictures only (%s)" % QuestLog.objective_text(QuestLog.get_quest("ansel_high_trip")))
	listed(["half_dome", "deer", "bird"])
	QuestLog.talk_to("ansel_adams")
	check(QuestLog.active.has("ansel_high_trip"), "Valley pictures don't count for it")
	listed(["merced_lake"])
	QuestLog.talk_to("ansel_adams")
	check(QuestLog.is_completed("ansel_high_trip"), "four Wilderness pictures finish The High Trip")


func test_muir_trail() -> void:
	new_game()
	QuestLog.completed.append_array(["ansel_brownie", "ansel_portfolio", "ansel_monolith", "hodges_first_night", "ansel_diving_board", "ansel_high_country", "ansel_exhibition", "ansel_sunrise", "ansel_winter_horsetail", "ansel_high_trip"])
	var lines := QuestLog.talk_to("ansel_adams")
	check(QuestLog.active.has("ansel_muir_trail") and said(lines, "Washington"), "then the John Muir Trail book, for Washington")
	listed(["liberty_cap", "long_meadow", "cathedral_lakes", "lyell_fork"])
	var quest := QuestLog.get_quest("ansel_muir_trail")
	check(QuestLog.objective_text(quest).contains("4 of 5"), "the quest list counts the trail's five (%s)" % QuestLog.objective_text(quest))
	QuestLog.talk_to("ansel_adams")
	check(QuestLog.active.get("ansel_muir_trail") == 0, "four of five isn't the book")
	listed(["donohue_pass"])
	QuestLog.talk_to("ansel_adams")
	check(QuestLog.active.get("ansel_muir_trail") == 1, "all five, and he wants them mailed")
	lines = QuestLog.talk_to("michael_kochakji")
	check(said(lines, "Secretary of the Interior"), "Kochakji sends them registered to Washington")
	lines = QuestLog.talk_to("ansel_adams")
	check(QuestLog.is_completed("ansel_muir_trail") and said(lines, "President"), "and Ansel hears the President kept it")
	check(Camp.has("pass_print"), "his print of your Donohue Pass goes on the cabin wall")


func _walk(regions: Array) -> void:
	for region_id: String in regions:
		ThroughHike.walk_into(region_id)


func test_through_hike() -> void:
	new_game()
	QuestLog.completed.append_array(["hodges_patrol", "hodges_first_night", "hodges_pack_setup", "hodges_herbarium", "hodges_canyon", "hodges_bear_season", "hodges_patrol_log", "hodges_rescue_team"])
	var lines := QuestLog.talk_to("clare_hodges")
	check(QuestLog.active.has("hodges_through_hike") and said(lines, "Donohue Pass"), "Hodges writes a permit for Happy Isles to Donohue Pass")
	_walk(["little_yosemite_valley"])
	check(not ThroughHike.started(), "the walk starts at Happy Isles, not halfway")
	_walk(["happy_isles"])
	check(ThroughHike.stage == 0, "at Happy Isles it starts")
	_walk(["tuolumne_meadows", "lyell_canyon"])
	check(ThroughHike.stage == 0, "a drive up the Tioga Road skips nothing")
	_walk(["little_yosemite_valley"])
	ThroughHike.morning_in("little_yosemite_valley")
	_walk(["merced_lake"])
	ThroughHike.morning_in("merced_lake")
	_walk(["vogelsang", "lyell_canyon", "donohue_pass"])
	check(ThroughHike.stage == ThroughHike.STAGES.size() - 1 and ThroughHike.nights == 2, "the long way round by Merced Lake and Vogelsang counts, two nights out")
	check(ThroughHike.reach_pass() and QuestLog.is_unlocked(ThroughHike.DONE), "on the pass it's walked")
	check(QuestLog.is_unlocked(ThroughHike.UNBROKEN), "and never a morning under your own roof: in one go")
	lines = QuestLog.talk_to("clare_hodges")
	check(QuestLog.is_completed("hodges_through_hike") and said(lines, "wilderness"), "Hodges talks about the wilderness after")
	check(Camp.has("trail_permit"), "the stamped permit goes on the cabin wall")
	# In pieces, and too fast.
	new_game()
	QuestLog.active["hodges_through_hike"] = 0
	_walk(["happy_isles", "little_yosemite_valley", "sunrise_camp"])
	ThroughHike.morning_in("lamon_homestead")
	_walk(["cathedral_lakes", "lyell_canyon", "donohue_pass"])
	check(not ThroughHike.reach_pass(), "no nights out: not yet, camp and stand on the pass again")
	ThroughHike.morning_in("donohue_pass")
	ThroughHike.morning_in("tuolumne_meadows")
	check(ThroughHike.nights == 2, "a night on the pass and one at the meadows' backpackers' camp count")
	check(ThroughHike.reach_pass() and not QuestLog.is_unlocked(ThroughHike.UNBROKEN), "walked, in pieces: no gold star")
	check(ThroughHike.progress_text().contains("walked"), "the Journal says it's walked")
	ThroughHike.morning_in("lamon_homestead")
	check(ThroughHike.nights == 2, "after the pass, nothing more counts")


func test_save() -> void:
	new_game()
	QuestLog.active["hodges_through_hike"] = 0
	_walk(["happy_isles", "little_yosemite_valley"])
	ThroughHike.morning_in("little_yosemite_valley")
	ThroughHike.morning_in("yosemite_village")
	var data := ThroughHike.save_data()
	ThroughHike.start_new_game()
	check(not ThroughHike.started(), "a new game forgets the walk")
	ThroughHike.load_data(data)
	check(ThroughHike.stage == 1 and ThroughHike.nights == 1 and not ThroughHike.unbroken, "a save keeps where you got to, the nights, and the break")


func test_sightings() -> void:
	new_game()
	var ends := ["ansel_muir_trail", "hodges_through_hike"]
	for id: String in ends:
		check(GuardianSearch.SIGHTINGS.any(func(s: Dictionary) -> bool: return s.quest == id), "%s turns up a Guardian sighting" % id)
		check(GuardianMirror.SHORT.get(id, "") != "", "and the mirror has a few words for it (%s)" % id)
	check(StoryTree.branch_of("ansel_muir_trail") == "camera" and StoryTree.branch_of("hodges_through_hike") == "backcountry", "they end the camera and backcountry branches")
	QuestLog.completed.append_array(ends)
	var texts := GuardianSearch.sightings().map(func(s: Dictionary) -> String: return s.text)
	check(texts.any(func(t: String) -> bool: return "Donohue Pass" in t) and texts.any(func(t: String) -> bool: return "Secretary of the Interior" in t), "both are in the Journal once done")
