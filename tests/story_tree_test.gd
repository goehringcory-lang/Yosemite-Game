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
	await test_cave_discovery()
	test_old_save_skips_the_discovery()
	test_asking_after()
	await test_gap_and_arches()
	await test_cave_sealed_until_the_end()
	test_cave_rumors()
	test_read_back()
	test_gathering()
	test_last_page()
	test_rounds_out_of_season()
	test_winter_keeps_the_story_warm()
	test_mystery_holds()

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


## Just after the first climb, Clark sends you to find "something" behind the
## Ahwahnee without saying what. You find a cave stacked shut, he tells you
## the Guardian is said to sleep in the rocks, you go back and can't get in,
## and he sends you off to learn about the Guardian. Nobody talks of the cave
## before he does, and the Quests tab tells the rest as a story.
func test_cave_discovery() -> void:
	new_game()
	finish(["clark_register"])
	check(QuestLog.available_from("galen_clark") == null or QuestLog.available_from("galen_clark").id != QuestLog.CAVE_QUEST,
		"no cave before the first climb")
	check(StoryTree.cave_story().is_empty(), "and the Quests tab says nothing of a cave yet")
	finish_chain("partner_apron")
	var main := QuestLog.main_objective()
	check(not main.is_empty() and main.quest.id == QuestLog.CAVE_QUEST and main.objective.contains("Galen Clark"),
		"after the first climb, the story's next step is Clark (%s)" % main.get("objective", ""))
	var intro := QuestLog.talk_to("galen_clark")
	var quest := QuestLog.get_quest(QuestLog.CAVE_QUEST)
	check(QuestLog.active.has(quest.id) and said(intro, "behind the Ahwahnee") and not said(intro, "cave"),
		"he sends you behind the Ahwahnee, and doesn't say it's a cave")
	check(CaveRumors.stage() == 0, "nobody talks of a cave yet")
	var target := QuestTarget.for_quest(quest)
	check(target.get("region", "") == "the_ahwahnee", "the map points behind the Ahwahnee (%s)" % target)

	world._enter_region("the_ahwahnee", "cave_mouth")
	await get_tree().process_frame
	var mouth: GuardianGap = world.region.find_child("GuardianCaveMouth", true, false)
	check(GuardianGap.look_text() == GuardianGap.FOUND_LOOK and GuardianGap.FOUND_LOOK.contains("cave"), "you find a cave, stacked shut")
	check(Tracker._step_spot(world.region, quest.id).distance_to(world.region.to_local(mouth.global_position)) < 1.0,
		"and the pointer leads to it")
	mouth.interact(world.player)
	check(QuestLog.is_unlocked(GuardianGap.SEEN) and not mouth.is_unlocked(), "looking finds it, and it stays shut")
	var lines := QuestLog.talk_to("galen_clark")
	check(said(lines, "asleep somewhere in its rocks") and int(QuestLog.active.get(quest.id, -1)) == 1,
		"Clark says the Guardian is said to sleep in the rocks, and sends you to try to get in")
	check(CaveRumors.stage() == 1, "now people talk of it too")
	check(mouth.get_prompt().begins_with("Try to get into"), "the stones are there to try")
	mouth.interact(world.player)
	for _i in 3:
		await get_tree().process_frame
	check(QuestLog.is_unlocked(GuardianGap.TRIED) and world.region.region_id == "the_ahwahnee" and not mouth.is_unlocked(),
		"they won't give: you can't get in")
	lines = QuestLog.talk_to("galen_clark")
	check(QuestLog.is_completed(quest.id) and said(lines, "knew more about the Guardian") and said(lines, "Go and ask"),
		"Clark says to learn more about the Guardian, and to go and ask")
	var story := StoryTree.cave_story()
	check(story.size() == 4 and story[0].text.contains("won't let you in") and not story.any(func(e: Dictionary) -> bool: return e.done),
		"the Quests tab tells what the cave waits on as a story (%s)" % [story])
	check(not story.any(func(e: Dictionary) -> bool: return e.text.contains("leads")), "with no tally of leads")
	check(GuardianGap.journal_line().contains("won't give"), "and the case board remembers the stones that wouldn't give")


## A save from before the cave quest that's past it counts it done.
func test_old_save_skips_the_discovery() -> void:
	new_game()
	QuestLog.load_data({"completed": ["clark_register", "partner_apron", "leonard_belay", "eichorn_apron"]})
	check(QuestLog.is_completed(QuestLog.CAVE_QUEST), "an old hand isn't sent off to discover the cave")
	new_game()
	QuestLog.load_data({"completed": ["clark_register", "partner_apron"]})
	check(not QuestLog.is_completed(QuestLog.CAVE_QUEST) and QuestLog.available_from("galen_clark").id == QuestLog.CAVE_QUEST,
		"one just off the first climb gets it from Clark")


func test_asking_after() -> void:
	new_game()
	finish_chain("eichorn_apron")
	finish([QuestLog.CAVE_QUEST, "enid_press", "hodges_patrol", "lamon_orchard", "clark_big_trees"])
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
	finish(["clark_register", "partner_apron", QuestLog.CAVE_QUEST, "eichorn_apron", "robbins_clean", "salathe_steel", "johnson_astroman"])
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
	check(not mouth.is_unlocked(), "even in the open world the gap stays stacked shut")
	Park.open_world = false
	QuestLog.mark_event(GuardianGap.VISITED)
	var lines := QuestLog.talk_to("galen_clark")
	check(QuestLog.is_completed("clark_under_arches") and said(lines, "packers"),
		"and he says the cave waits on the book, the press and one thing more he'll ask the packers about")


## The gap in the talus stays stacked shut, in the open world too, until
## every quest the ending needs is done and Clark sends you in; then the
## stones are set aside, you go in, and the looking-glass tells you.
func test_cave_sealed_until_the_end() -> void:
	new_game()
	Park.open_world = true
	world._enter_region("the_ahwahnee", "cave_mouth")
	await get_tree().process_frame
	var mouth: GuardianGap = world.region.find_child("GuardianCaveMouth", true, false)
	var sprite: Sprite2D = mouth.get_node("Sprite")
	check(not mouth.is_unlocked() and mouth.get_prompt().begins_with("Look at"), "on a new open-world game the gap is shut")
	check(sprite.texture == GuardianGap.SEALED_TEXTURE, "and you can see it's stacked shut with stones")
	mouth.interact(world.player)
	for _i in 3:
		await get_tree().process_frame
	check(world.region.region_id == "the_ahwahnee", "trying the gap leaves you outside")
	check(GuardianGap.LOOKS[0].contains("stacked") and GuardianGap.LOOKS.all(func(t: String) -> bool: return t.length() < 320),
		"with a short line about the stones")

	# Everything but the camps' Rounds: still shut.
	var finale := QuestLog.get_quest(QuestLog.FINALE_QUEST)
	for id: String in finale.requires:
		if id != "clark_guardian_rounds":
			finish_chain(id)
	QuestLog.final_entry = 0
	check(QuestLog.available_from("galen_clark") == null or QuestLog.available_from("galen_clark").id != QuestLog.FINALE_QUEST,
		"Clark won't send you in while a quest the ending needs is open")
	check(not mouth.is_unlocked(), "and the gap stays shut")

	# Every quest the ending needs: Clark sends you in, and the stones are gone.
	finish_chain("clark_guardian_rounds")
	# (and Clark's own errands on the way, so the end is what he offers next)
	for quest: QuestData in QuestLog.QUESTS:
		if quest.giver == "galen_clark" and quest.id != QuestLog.FINALE_QUEST:
			finish([quest.id])
	var offered := QuestLog.available_from("galen_clark")
	check(offered != null and offered.id == QuestLog.FINALE_QUEST, "with all of them done, Clark offers the end")
	var intro := QuestLog.talk_to("galen_clark")
	check(QuestLog.active.has(QuestLog.FINALE_QUEST) and said(intro, "set the stones aside"), "and says he's set the stones aside")
	await get_tree().process_frame
	check(mouth.is_unlocked() and sprite.texture == GuardianGap.OPEN_TEXTURE, "the gap is open now")
	mouth.interact(world.player)
	for _i in 30:
		await get_tree().process_frame
		if world.region.region_id == "guardian_cave":
			break
	check(world.region.region_id == "guardian_cave", "you go in")
	var looking := " ".join(GuardianMirror.LOOKING)
	check(looking.contains("The Lost Guardian of Yosemite is you"), "and the looking-glass tells you you're the Lost Guardian")
	var found := QuestLog.find_guardian()
	check(not found.is_empty() and QuestLog.is_completed(QuestLog.FINALE_QUEST), "looking in it finishes the story")
	Park.open_world = false


## Talk of the Guardian's cave starts once Clark sends you out asking, says
## behind the Ahwahnee, grows with the gap, and stops once you're sent in.
func test_cave_rumors() -> void:
	new_game()
	var chef := QuestLog.get_character("ahwahnee_chef")
	var said_rumor := func(character: CharacterData) -> bool:
		var line: String = CaveRumors.line_for(character.id)
		return line != "" and SmallTalk.choices(character).any(func(o: Array) -> bool: return o[0] == line)
	check(CaveRumors.stage() == 0 and not said_rumor.call(chef), "no talk of a cave before Clark sends you asking")
	finish(["clark_register", "partner_apron"])
	check(CaveRumors.stage() == 0, "nor before Clark has told you of the cave behind the Ahwahnee")
	finish([QuestLog.CAVE_QUEST])
	check(CaveRumors.stage() == 1 and said_rumor.call(chef), "then people talk of the Guardian living in a cave")
	check(CaveRumors.line_for("ahwahnee_chef").contains("behind the hotel") and CaveRumors.line_for("dick_leonard").contains("behind the Ahwahnee"),
		"some say in the talus behind the Ahwahnee")
	check(CaveRumors.line_for("ahwahnee_chef").contains("scraps"), "coming out for the kitchen's scraps")
	var rng := RandomNumberGenerator.new()
	check(CaveRumors.trail_line(rng).contains("cave"), "and passersby on the trail pass it on")
	check(SmallTalk.AWAITING_REVIEW.all(func(id: String) -> bool: return CaveRumors.line_for(id) == ""), "the Native characters aren't given new lines")
	check(CaveRumors.all_lines().size() > 20 and Array(CaveRumors.all_lines()).all(func(t: String) -> bool: return not t.contains("tin box")),
		"nobody but Clark talks of a tin box")
	var quest_says := " ".join(QuestLog.get_quest("ahwahnee_chef_larder").outro) + " ".join(QuestLog.get_quest("lamon_orchard").outro)
	check(quest_says.contains("behind the hotel") and not quest_says.contains("cave"), "quests hint at the talus, but leave the cave to Clark")
	finish_chain("clark_grove_sprigs")
	check(CaveRumors.stage() == 2 and CaveRumors.line_for("wren_alvarez").contains("stacked"), "the talk grows: the gap is stacked shut")
	check(CaveRumors.line_for("jennie_curry") != "", "and someone with nothing new keeps to their last word")
	finish(["enid_full_press"])
	check(CaveRumors.stage() == 3 and CaveRumors.line_for("bridget_degnan").contains("Frost"), "then frost on the stones: nearly time")
	QuestLog.active[QuestLog.FINALE_QUEST] = 0
	check(CaveRumors.stage() == 0 and not said_rumor.call(chef), "and once Clark sends you in, the talk is done")
	QuestLog.active.erase(QuestLog.FINALE_QUEST)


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
	check(said(lines, "It was you all along") and not said(lines, "kept this valley longest"), "Clark and the narrator always speak, and no Native keeper you haven't met is named")
	Friendship.add("lucy_telles", 1)
	check(said(GuardianMirror.gathering_lines(), "Lucy Telles is here too"), "a Native keeper you've met is named by the narrator")
	lines = GuardianMirror.gathering_lines()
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


## The Rounds are only given while the camps are open (summer, and fall
## until the crews go down). The rest of the year the main story's
## card names what can be done now (the last page's side stories), not
## "talk to Galen Clark", and Clark says both: come back in summer, and who
## to go and see meanwhile.
func test_rounds_out_of_season() -> void:
	new_game()
	GameClock.season = GameClock.Season.FALL
	GameClock.day = HighSierraCamps.FALL_DAYS_OPEN + 5
	finish_chain("muir_glacier")
	finish_chain("muir_cathedral")
	var main := QuestLog.main_objective()
	check(not main.is_empty() and main.quest.id == "clark_last_page" and main.objective.contains("Tenaya"),
		"out of summer the card points past the Rounds to the last page's people (%s)" % main.get("objective", ""))
	# (Clark's other errands done, so he has only the Rounds to talk about)
	for quest: QuestData in QuestLog.QUESTS:
		if quest.giver == "galen_clark" and not quest.id in ["clark_guardian_rounds", "clark_last_page", "lost_guardian"]:
			finish([quest.id])
	var lines := QuestLog.talk_to("galen_clark")
	check(said(lines, "summer") and said(lines, "Tenaya Creek"), "and Clark says when to come back and who to see meanwhile (%s)" % [lines.map(func(l): return l.text)])
	finish_chain("clark_last_page")
	main = QuestLog.main_objective()
	check(not main.is_empty() and main.quest.id == "clark_guardian_rounds" and main.objective.begins_with("In summer or early fall, talk to Galen Clark"),
		"with only the Rounds left, the card says to come in summer (%s)" % main.get("objective", ""))
	GameClock.season = GameClock.Season.SUMMER
	main = QuestLog.main_objective()
	check(main.objective.begins_with("Talk to Galen Clark"), "and in summer, to go and see him (%s)" % main.objective)


## The Tioga Road shuts after the Nose, and the main story can't move till
## summer: Clark keeps it warm with a packers' tale in winter and a nudge in
## spring (seasonal story beats), and the gap stands bare in the snow.
func test_winter_keeps_the_story_warm() -> void:
	new_game()
	finish_chain("harding_summit")
	finish(["clark_cave", "clark_grove_sprigs"])
	var clark := QuestLog.get_character("galen_clark")
	var heard: Array = []
	var news := clark.latest_beat(QuestLog.is_completed, heard)
	check("El Capitan" in " ".join(news.get("lines", [])), "after the Nose, Clark's news is the Nose first")
	heard.append(news.key)
	GameClock.season = GameClock.Season.WINTER
	var winter := clark.latest_beat(QuestLog.is_completed, heard)
	check("packers" in " ".join(winter.get("lines", [])) and winter.key != news.key, "in winter he has a packers' tale to hold back (%s)" % winter.get("key", ""))
	heard.append(winter.key)
	check(clark.latest_beat(QuestLog.is_completed, heard).key in heard, "told once")
	GameClock.season = GameClock.Season.SPRING
	var spring := clark.latest_beat(QuestLog.is_completed, heard)
	check("first of summer" in " ".join(spring.get("lines", [])) and not spring.key in heard, "in spring he says when the road opens")
	GameClock.season = GameClock.Season.WINTER
	check(clark.latest_beat(QuestLog.is_completed, []).key == news.key, "the seasonal beat never hides news not yet told")
	finish(["muir_cathedral"])
	check(clark.latest_beat(QuestLog.is_completed, heard + [spring.key]).key in heard + [spring.key], "and stops once you've been up to Tuolumne")
	# the gap in the snow
	new_game()
	finish_chain("harding_summit")
	finish(["clark_cave"])
	GameClock.season = GameClock.Season.WINTER
	finish(["clark_grove_sprigs"])
	var look := GuardianGap.look_text()
	check("Snow" in look and "mist" in look and look.length() < 320, "in winter the gap stands bare in the snow, breathing mist")
	GameClock.season = GameClock.Season.SUMMER
	check(not "Snow" in GuardianGap.look_text(), "and not in summer")


## The answer stays the cave's: early lines never tell you it was you, and
## nobody mentions the camps' rounds before Clark hears of them.
func test_mystery_holds() -> void:
	var early := ""
	for beat: Dictionary in QuestLog.get_character("james_lamon").story_beats:
		early += " ".join(beat.lines)
	for step: Dictionary in QuestLog.get_quest("clark_asking_after").steps:
		early += " ".join(step.get("done", []))
	check(not "was you" in early and not "went up with" in early, "Lamon never says the speck was you")
	for id: String in ["clark_under_arches", "clark_cave", "clark_asking_after"]:
		var quest := QuestLog.get_quest(id)
		var text := " ".join(quest.intro) + " ".join(quest.outro)
		check(not "High Sierra Camps" in text and not "high camps" in text, "%s doesn't know of the rounds yet" % id)
	for lines: Array in StoryTree.CAVE_STORY.values():
		check(not "every summer" in " ".join(lines), "the Quests tab says most summers, never every summer")
	var register := QuestLog.get_quest("clark_register")
	check(register.title == "The Guardian's Register" and "nobody home" in register.intro[0], "Clark opens on the empty camp")
