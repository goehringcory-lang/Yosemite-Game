extends Node
## Headless test of the story's shape (StoryTree): the trunk (the search for
## the lost Guardian) and the branches that grow off it, Clark's two trunk
## beats (Asking After the Guardian, Under the Arches), the gap that only
## talks of a tin box once Clark has, the cave's read-back of sightings by
## branch, a gathering of only the people you met, and the last page
## pointing at what the cave still waits on.
## Run: godot --headless --path . res://tests/story_tree_test.tscn
## Exit code is the number of failed checks.

var failures := 0
var world: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	Park.open_world = false
	SaveManager.save_path = "user://story_tree_test_save.json"
	SaveManager.delete_save()
	world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child.call_deferred(world)
	await get_tree().process_frame
	await get_tree().process_frame

	test_shape()
	test_asking_after()
	await test_gap_and_arches()
	test_read_back()
	test_gathering()
	test_last_page()

	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func new_game() -> void:
	NewGame.reset()
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 3
	GameClock.minutes = 10 * 60


func finish(ids: Array) -> void:
	for id: String in ids:
		QuestLog.active.erase(id)
		if not QuestLog.is_completed(id):
			QuestLog.completed.append(id)


## Every quest up to [param id] in its chain of requirements.
func finish_chain(id: String) -> void:
	var quest := QuestLog.get_quest(id)
	for r: String in quest.requires:
		finish_chain(r)
	finish([id])


func said(lines: Array, words: String) -> bool:
	return lines.any(func(l) -> bool: return (l.text if l is Dictionary else String(l)).contains(words))


func test_shape() -> void:
	new_game()
	for id: String in StoryTree.TRUNK:
		var quest := QuestLog.get_quest(id)
		if quest:
			check(quest.giver == "galen_clark", "the trunk quest %s is Galen Clark's" % id)
	check(StoryTree.branch_of("partner_apron") == "climbing" and StoryTree.branch_of("enid_press") == "naturalist"
		and StoryTree.branch_of("ansel_brownie") == "camera" and StoryTree.branch_of("hodges_first_night") == "backcountry"
		and StoryTree.branch_of("lost_guardian") == "trunk" and StoryTree.branch_of("lamon_orchard") == "",
		"quests fall on the trunk, a branch, or neither")
	for branch: Dictionary in StoryTree.BRANCHES:
		check(StoryTree.progress(branch.id).y > 0, "the %s branch has quests" % branch.id)
	for sighting: Dictionary in GuardianSearch.SIGHTINGS:
		check(QuestLog.get_quest(sighting.quest) != null and StoryTree.branch_of(sighting.quest) != "",
			"the sighting after %s hangs on the trunk or a branch" % sighting.quest)
	var needs := StoryTree.finale_needs()
	check(not needs.is_empty() and needs.all(func(n: Dictionary) -> bool: return not n.done),
		"the cave lists what it waits on from the start (%d things)" % needs.size())
	check(needs.any(func(n: Dictionary) -> bool: return n.branch == "The Register"), "the Register's last page among them")
	# The camera stays optional, but its branch points somewhere from day one.
	finish(["clark_register"])
	var camera := StoryTree.next_step("camera")
	check(not camera.is_empty() and camera.quest.id == "ansel_brownie" and camera.objective.contains("Ansel Adams"),
		"the camera branch starts with Ansel Adams (%s)" % camera.get("objective", ""))
	var naturalist := StoryTree.next_step("naturalist")
	check(not naturalist.is_empty() and naturalist.quest.press_line, "the naturalist branch starts with the press")


func test_asking_after() -> void:
	new_game()
	finish_chain("eichorn_apron")
	finish(["enid_press", "hodges_patrol", "lamon_orchard", "clark_big_trees"])
	var lines := QuestLog.talk_to("galen_clark")
	check(QuestLog.active.has("clark_asking_after") and said(lines, "Asking After the Guardian"),
		"after the rim, Clark asks you to ask after the Guardian")
	for who: String in ["james_lamon", "jennie_curry", "enid_michael"]:
		check(QuestLog.marker_for(who) == "!", "%s has something to tell you" % who)
		QuestLog.talk_to(who)
	check(QuestLog.current_step(QuestLog.get_quest("clark_asking_after")).get("type") == "return", "three witnesses heard")
	lines = QuestLog.talk_to("galen_clark")
	check(QuestLog.is_completed("clark_asking_after") and said(lines, "four ways"), "and Clark names the four ways the Guardians went")
	check(said(lines, "Best's Studio") and said(lines, "permit"), "pointing at the camera and a night out")


func test_gap_and_arches() -> void:
	new_game()
	finish(["clark_register", "partner_apron", "eichorn_apron", "robbins_clean", "salathe_steel", "johnson_astroman"])
	check(GuardianSearch.sightings().size() >= 4 and GuardianGap.stage() == 0,
		"sightings alone don't make the gap talk of a tin box nobody's mentioned")
	finish_chain("harding_summit")
	finish_chain("clark_grove_sprigs")
	finish(["clark_asking_after", "clark_big_trees", "hodges_bear_season"])
	check(GuardianGap.stage() == 1, "Clark's tin box sets cold air coming out of the gap")
	QuestLog.talk_to("galen_clark")
	check(QuestLog.active.has("clark_under_arches"), "then Clark sends you to look at the gap (%s)" % [QuestLog.active.keys()])
	world._enter_region("the_ahwahnee", "cave_mouth")
	await get_tree().process_frame
	var mouth: GuardianGap = world.region.find_child("GuardianCaveMouth", true, false)
	mouth.interact(world.player)
	check(QuestLog.is_unlocked(GuardianGap.VISITED) and world.region.region_id == "the_ahwahnee",
		"looking at it while he's asked counts, and you don't go in")
	Park.open_world = true
	QuestLog.unlocks.erase(GuardianGap.VISITED)
	check(mouth.is_unlocked(), "in the open world the gap would let you in")
	Park.open_world = false
	QuestLog.mark_event(GuardianGap.VISITED)
	var lines := QuestLog.talk_to("galen_clark")
	check(QuestLog.is_completed("clark_under_arches") and said(lines, "high camps"),
		"and he says the cave waits on the book, the press and the high camps")


func test_read_back() -> void:
	new_game()
	for sighting: Dictionary in GuardianSearch.SIGHTINGS:
		finish([sighting.quest])
	var back := GuardianMirror.read_back()
	check(back[back.size() - 1] == "Every sighting, the whole time.", "the read-back ends on every sighting")
	check(said(back, "On the walls:") and said(back, "In the press book:") and said(back, "the headlamp on the Nose"),
		"grouped by branch (%s)" % [back])
	check(not said(back, "Nobody has seen"), "Clark's opening news isn't read back as a sighting")
	new_game()
	finish(["harding_summit"])
	back = GuardianMirror.read_back()
	check(back.size() == 2 and not said(back, "Through the lens"), "only the sightings you have are read back")


func test_gathering() -> void:
	new_game()
	var lines := GuardianMirror.gathering_lines()
	check(said(lines, "It was you all along") and said(lines, "pending tribal review"), "Clark and the narrator always speak")
	check(not said(lines, "Kick, and glide"), "someone you never met doesn't speak in the cave")
	Friendship.add("marit_solberg", 1)
	check(said(GuardianMirror.gathering_lines(), "Kick, and glide"), "someone you did meet does")
	check(GuardianMirror.tally().begins_with("You finished with"), "the closing line tallies the branches")


func test_last_page() -> void:
	new_game()
	finish_chain("clark_last_page")
	var lines := QuestLog.write_final_entry(0)
	check(said(lines, "Still waiting: ") and said(lines, "Enid Michael"),
		"the last page points at what the cave still waits on (%s)" % [lines.map(func(l): return l.text)])
	# (the camps' Rounds is a main-line step of its own; with it walked, the
	# step names what's left)
	if QuestLog.get_quest("clark_guardian_rounds"):
		finish(["clark_guardian_rounds"])
	var main := QuestLog.main_objective()
	check(not main.is_empty() and main.objective.contains("Royal Arches"), "and so does the main story's step (%s)" % main.get("objective", ""))
