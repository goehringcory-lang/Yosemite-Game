extends Node
## People from the past pass away once their stories are done, and leave a
## gravestone to look back at (Memorials, Gravestone): who it can happen to,
## when, the stones in their places, that the dead never speak, their yearly
## work and heart scenes at the stone, the festivals they held, who ties in on
## their climbs, the finale without them, and saves from before all this.
## Run: godot --headless --path . res://tests/memorials_test.tscn
## Exit code is the number of failed checks.

const NATIVE := ["tenaya", "maggie_howard", "lucy_telles", "maria_lebrado", "carrie_bethel"]

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	_check_who()
	_check_when()
	_check_waits()
	_check_words()
	_check_stone_quests()
	_check_festivals()
	_check_others()
	_check_finale()
	_check_saves()
	await _check_stones()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func new_game() -> void:
	NewGame.reset()
	GameClock.paused = true
	GameClock.year = 1
	GameClock.season = GameClock.Season.SPRING
	GameClock.day = 3
	GameClock.minutes = 10 * 60


func finish(ids: Array) -> void:
	for id: String in ids:
		if not QuestLog.is_completed(id):
			QuestLog.completed.append(id)
			QuestLog.done_year[id] = GameClock.year


func finish_everything() -> void:
	finish(QuestLog.QUESTS.map(func(q: QuestData) -> String: return q.id))
	QuestLog.final_entry = 0
	QuestLog.unlocks.append(GuardianFeast.FEAST_DONE)


func spoken_by(lines: Array[Dictionary], who: String) -> bool:
	return lines.any(func(line: Dictionary) -> bool: return line.speaker == who)


func _check_who() -> void:
	new_game()
	var historical := QuestLog.CHARACTERS.map(func(c: CharacterData) -> String: return c.id)
	for id: String in Memorials.SITES:
		check(id in historical, "%s is one of the Register's people from the past" % id)
	for id: String in historical:
		check(Memorials.can_pass(id), "%s has a stone" % id)
	for c: CharacterData in QuestLog.STAFF + QuestLog.ONE_OFF:
		check(not Memorials.can_pass(c.id), "%s, living or invented, never passes away" % c.id)


func _check_when() -> void:
	new_game()
	GameClock.start_new_day()
	check(Memorials.gone.is_empty(), "nobody passes in a new game")
	finish(["bestor_arches"])
	check(not Memorials.is_done("bestor_robinson"), "Bestor Robinson stays while Eichorn's quest still needs him")
	finish(["eichorn_spires"])
	check(Memorials.is_done("bestor_robinson"), "then nothing needs him")
	QuestLog.active["bestor_arches"] = 0
	check(not Memorials.is_done("bestor_robinson"), "nobody passes with a quest of theirs under way")
	QuestLog.active.clear()
	var told := [""]
	var listen := func(id: String) -> void: told[0] = id
	Memorials.passed.connect(listen)
	GameClock.start_new_day()
	Memorials.passed.disconnect(listen)
	check(Memorials.is_gone("bestor_robinson") and told[0] == "bestor_robinson", "he passes away that night")
	var news := Memorials.take_news()
	check(news.size() == 2 and "Bestor Robinson" in news[0].text and "Curry Village" in news[1].text, "the morning says who, and where the stone is")
	check(Memorials.take_news().is_empty(), "once")
	check(Memorials.day_text("bestor_robinson") == "Spring 5, year 1", "the day is kept: %s" % Memorials.day_text("bestor_robinson"))


func _check_waits() -> void:
	new_game()
	finish(["mccauley_firefall"])
	finish(QuestLog.QUESTS.filter(func(q: QuestData) -> bool:
		return q.steps.any(func(s: Dictionary) -> bool: return s.get("target", "") == "james_mccauley")).map(func(q: QuestData) -> String: return q.id))
	Friendship.points["james_mccauley"] = 300
	check(HeartScenes.ready_for("james_mccauley") == 3, "McCauley has a scene to share")
	GameClock.start_new_day()
	check(not Memorials.is_gone("james_mccauley"), "so he waits for you to hear it")
	for i in Memorials.SCENE_NIGHTS:
		GameClock.start_new_day()
	check(Memorials.is_gone("james_mccauley"), "but not for ever")
	check(HeartScenes.ready_for("james_mccauley") == 3, "and the scene is still there to hear, at the stone")
	new_game()
	finish_everything()
	QuestLog.unlocks.erase(GuardianFeast.FEAST_DONE)
	GameClock.start_new_day()
	check(Memorials.gone.is_empty(), "nobody passes in the middle of the Guardian's supper")
	QuestLog.unlocks.append(GuardianFeast.FEAST_DONE)
	GameClock.start_new_day()
	check(Memorials.gone.size() == Memorials.PER_NIGHT, "a finished save says its goodbyes a morning at a time")
	for i in 30:
		GameClock.start_new_day()
	check(Memorials.gone.size() == Memorials.SITES.size(), "until everyone whose stories are done is gone")


func _check_words() -> void:
	new_game()
	finish_everything()
	for id: String in Memorials.SITES:
		var who := QuestLog.get_character(id)
		Friendship.answers["%s:3" % id] = 0
		Memorials.pass_away(id)
		var stone := Memorials.inscription(id)
		check(who.display_name in stone and not ".." in stone and not ", ," in stone, "%s's stone: %s" % [id, stone])
		var pages := Memorials.history(id)
		check(pages.size() >= 3 and Array(pages).all(func(p: String) -> bool: return p.strip_edges() != ""), "%s: %d pages to look back on" % [id, pages.size()])
		check(not Array(pages).any(func(p: String) -> bool: return Memorials.WRITERS_NOTE in p), "and none is a note to the writers")
		check("passed away on" in pages[-2 if id in NATIVE else -1], "they say when")
		check((pages[-1] == Memorials.STILL_HERE) == (id in NATIVE), "and at a Native character's stone, that their people are still here")
		check(Memorials.stories_with(id).size() > 0, "and the quests are named")
	# climbs shared
	QuestLog.climbed.assign(Guidebook.routes().map(func(r: RouteData) -> String: return r.id))
	check(Array(Memorials.history("warren_harding")).any(func(p: String) -> bool: return "held your rope on the Nose" in p), "Harding's stone remembers the Nose")


func _check_stone_quests() -> void:
	new_game()
	finish_everything()
	Memorials.pass_away("james_lamon")
	Memorials.pass_away("james_mccauley")
	# nothing to see to: the stone's own choices, and no small talk
	check(QuestLog.talk_to("james_lamon").is_empty(), "with nothing to do, nobody at a grave speaks")
	# yearly work comes round, and is taken up at the stone
	GameClock.year = 2
	GameClock.season = GameClock.Season.FALL
	GameClock.day = 2
	check(QuestLog.marker_for("james_lamon") == "!", "a yearly job of Lamon's comes round")
	var offer := QuestLog.available_from("james_lamon")
	var lines := QuestLog.talk_to("james_lamon")
	check(QuestLog.active.has(offer.id), "and is taken up at the stone (%s)" % offer.id)
	check(not spoken_by(lines, "James Lamon"), "without a word from Lamon")
	check("Now it falls to you" in lines[0].text, "it says why: %s" % lines[0].text)
	check(QuestTarget.region_of("james_lamon") == "lamon_homestead", "the map points at the stone")
	check("grave" in QuestLog._who_and_where("james_lamon"), "and so do the words")
	# a yearly quest of somebody else's that sends you to someone gone
	GameClock.season = GameClock.Season.SUMMER
	var firefall := QuestLog.get_quest("curry_summer_firefall")
	for i in firefall.steps.size():
		if firefall.steps[i].get("target", "") == "james_mccauley":
			QuestLog.active[firefall.id] = i
			break
	var before := int(QuestLog.active[firefall.id])
	lines = QuestLog.talk_to("james_mccauley")
	check(int(QuestLog.active.get(firefall.id, 99)) > before, "a quest that sends you to McCauley goes on at the stone")
	check(not lines.is_empty() and not spoken_by(lines, "James McCauley"), "and McCauley says nothing")
	# someone gone doesn't get the last word through anybody living
	var said: Array[Dictionary] = [{"speaker": "Jennie Curry", "text": "Hello."}, {"speaker": "James Lamon", "text": "Hello."}]
	var kept := Memorials.quiet(said)
	check(kept.size() == 2 and kept[1].speaker == "" and "James Lamon" in kept[1].text, "the living speak, the dead are thought of")


func _check_festivals() -> void:
	new_game()
	for id: String in ["enid_michael", "jennie_curry"]:
		Memorials.pass_away(id)
	for festival: Dictionary in Festivals.FESTIVALS:
		check(not Memorials.can_pass(festival.host) or not festival.get("memorial", []).is_empty(), "%s can go on without its host" % festival.name)
	GameClock.day = 12
	var lines := Festivals.talk_to("enid_michael")
	check(Festivals.went_this_year("wildflower_walk") and not spoken_by(lines, "Enid Michael"), "the Wildflower Walk is held at Enid's stone")
	check(Festivals.hours_text(Festivals.get_festival("wildflower_walk")) == "9 AM to 1 PM, at Sentinel Dome", Festivals.hours_text(Festivals.get_festival("wildflower_walk")))


func _check_others() -> void:
	new_game()
	for id: String in Memorials.SITES:
		Friendship.points[id] = 500
		Memorials.pass_away(id)
	for route: RouteData in Guidebook.routes():
		var look := ClimbProfiles.belayer_look(route)
		check(not Memorials.is_gone(look.id), "somebody living belays on %s (%s)" % [route.id, look.id])
	for season in 4:
		for day in range(1, 28, 3):
			GameClock.season = season
			GameClock.day = day
			BoardRequests.refresh()
			for id: String in BoardRequests.posted:
				check(not Memorials.is_gone(BoardRequests.get_note(id).giver), "%s isn't from someone gone" % id)
	check(Journal.friend_note("john_muir") != "", "the Journal's friends say so")


func _check_finale() -> void:
	new_game()
	for id: String in Memorials.SITES:
		Friendship.points[id] = 100
	Friendship.points["wren_alvarez"] = 100
	var everyone := GuardianMirror.gathering_lines()
	check(spoken_by(everyone, "Royal Robbins"), "with everyone alive they all speak in the cave")
	Memorials.pass_away("royal_robbins")
	var lines := GuardianMirror.gathering_lines()
	check(not spoken_by(lines, "Royal Robbins"), "someone who has passed doesn't")
	check("Royal Robbins is here only as a lantern" in lines[-3].text and lines[-1].speaker == "Galen Clark", "there's a lantern, and Clark still ends it")
	Memorials.pass_away("warren_harding")
	check("Warren Harding are here only as lanterns" in GuardianMirror.gathering_lines()[-3].text, "or two")
	Friendship.points["tenaya"] = 10
	check(not "lantern" in GuardianMirror.native_keepers_line(), "Tenaya is in the cave while he lives")
	Memorials.pass_away("tenaya")
	Friendship.points.erase("maggie_howard")
	check("lantern" in GuardianMirror.native_keepers_line(), "and has a lantern after: %s" % GuardianMirror.native_keepers_line())
	check(GuardianFeast.arrival_lines().size() == 3, "and they're given seats at the supper")
	# the whole cast in the cave, and at the fire
	var cave := Node2D.new()
	add_child(cave)
	var mirror := GuardianMirror.new()
	cave.add_child(mirror)
	mirror.gather()
	check(get_tree().get_nodes_in_group("guardian_lanterns").size() == 3, "three lanterns in the cave")
	check(get_tree().get_nodes_in_group("guardian_crowd").all(func(n: NPC) -> bool: return not Memorials.is_gone(n.character.id)), "and nobody gone in the crowd")
	cave.free()


func _check_saves() -> void:
	new_game()
	Memorials.pass_away("nic_fiore")
	var data: Dictionary = JSON.parse_string(JSON.stringify(Memorials.save_data()))
	Memorials.start_new_game()
	check(not Memorials.is_gone("nic_fiore"), "a new game has everyone back")
	Memorials.load_data(data)
	check(Memorials.is_gone("nic_fiore") and Memorials.take_news().size() == 2, "a save keeps who's gone, and news not yet told")
	Memorials.load_data({})
	check(Memorials.gone.is_empty(), "a save from before this has nobody gone")
	Memorials.load_data({"gone": {"wren_alvarez": {}, "nobody": 3}})
	check(Memorials.gone.is_empty(), "and a damaged one can't take the living")


## Every stone, in its own region: hidden while they live, there once they've
## gone, on open ground, in reach, and the person not beside it.
func _check_stones() -> void:
	new_game()
	Settings.tips = false
	var regions := {}
	for id: String in Memorials.SITES:
		regions.get_or_add(Memorials.region_of(id), []).append(id)
	for region_id: String in regions:
		var region: Region = load("res://scenes/regions/%s.tscn" % region_id).instantiate()
		add_child(region)
		StoryContent.attach(region)
		await get_tree().physics_frame
		await get_tree().physics_frame
		for id: String in regions[region_id]:
			var stone := region.entities.get_node_or_null("Gravestone_" + id) as Gravestone
			check(stone != null and not stone.visible and stone.collision_layer == 0, "%s's stone is out of sight while they live" % id)
			if stone == null:
				continue
			Memorials.pass_away(id)
			await get_tree().physics_frame
			await get_tree().physics_frame
			check(stone.visible and stone.collision_layer == 1 and stone.get_node("Hitbox").monitorable, "and stands in %s after" % region_id)
			for node in region.find_children("*", "NPC", true, false):
				if node.character and node.character.id == id:
					check(not node.visible and not node.is_here(), "%s isn't there any more" % id)
			# room to stand in front of it, and nothing on the same spot
			var space := region.get_world_2d().direct_space_state
			var query := PhysicsShapeQueryParameters2D.new()
			query.shape = RectangleShape2D.new()
			query.shape.size = Vector2(16, 8)
			query.collision_mask = 1
			query.exclude = [stone.get_rid()]
			for at: Vector2 in [Vector2(0, -3), Vector2(0, 14)]:
				query.transform = Transform2D(0, stone.global_position + at)
				var hit := space.intersect_shape(query, 1).filter(func(h: Dictionary) -> bool: return not h.collider is NPC)
				check(hit.is_empty(), "%s's stone is clear at %s%s" % [id, at, "" if hit.is_empty() else " (in the way: %s)" % hit[0].collider.name])
			# and you can walk up to it from where you come in
			var grid := WalkGrid.of(region)
			var start := region.get_spawn("arrival")
			if start == null:
				start = region.get_spawn(str(Memorials.SITES[id].spot))
			check(not grid.route(grid.nearest_open(start.global_position), grid.nearest_open(stone.global_position + Vector2(0, 20))).is_empty(), "%s's stone can be walked to" % id)
			if Memorials.SITES[id].has("node"):
				check(not region.entities.get_node(Memorials.SITES[id].node).visible, "the old marker gives way to it")
		region.free()
		await get_tree().process_frame
