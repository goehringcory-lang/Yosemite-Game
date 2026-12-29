extends Node
## Headless test of skiing at Badger Pass: Marit Solberg's quest at the
## Nordic Center ("Kick and Glide", winter only) and the skis it gives, the
## Eagle chair's season, hours and skis check (SkiArea, SkiLift), the rules of
## a run (SkiState: steering, turns and flow, tumbles, the slow zone, a medal
## at the bottom) and the ski screen (SkiMinigame) from the ride up to the
## results card. Then Nic Fiore's lesson ("Where Do the Beginners Ski?"),
## which a run down the green finishes, the lessons after it up to the ski test
## (each asks for something a run shows, SkiState.shown), and what the
## cross-country skis he gives open (SkiTouring, PlayerSkis, SnowBank).
## Run: godot --headless --path . res://tests/ski_test.tscn
## Exit code is the number of failed checks.

const DT := 1.0 / 60.0
const FIORE_QUEST := "fiore_beginners"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://ski_test_save.json"
	SaveManager.delete_save()
	test_definitions()
	test_quest()
	test_fiore()
	test_season()
	test_runs()
	test_tumbles_and_slow_zone()
	test_lessons()
	test_fair()
	await test_screen()
	await test_touring()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func new_game(season: int, day := 10) -> void:
	NewGame.reset()
	GameClock.season = season
	GameClock.day = day
	GameClock.minutes = 10 * 60


func test_definitions() -> void:
	var quest := QuestLog.get_quest(SkiArea.QUEST)
	check(quest != null and quest.giver == "marit_solberg", "Marit Solberg gives Kick and Glide")
	var marit := QuestLog.get_character("marit_solberg")
	check(marit != null and marit.staff and marit in QuestLog.STAFF and not marit.sources.is_empty(), "Marit is invented staff, with sources")
	check(Gear.get_gear(SkiArea.SKIS) != null and Gear.get_gear(SkiArea.SKIS).icon != null, "the skis are gear, with an icon")
	check(ItemDB.get_item("snow_thermometer") != null and ItemDB.get_item("snow_thermometer").icon != null, "the snow thermometer is an item, with an icon")
	check(HeartScenes.SCENES.has("marit_solberg") and HeartScenes.SCENES.marit_solberg.has(3) and HeartScenes.SCENES.marit_solberg.has(5), "Marit has 3- and 5-heart scenes")
	check(SmallTalk.all_lines("marit_solberg").size() >= 10, "Marit has everyday talk")
	var overlay: Node = load("res://scenes/story/content/badger_pass.tscn").instantiate()
	var npc := overlay.get_node_or_null("MaritSolberg") as NPC
	check(npc != null and npc.character == marit, "Marit stands by the lodge at Badger Pass")
	var lift := overlay.get_node_or_null("EagleLiftLoading")
	check(lift is SkiLift, "the Eagle chair's loading ramp is a SkiLift")
	var pickup := overlay.get_node_or_null("SummitMeadowThermometer") as StoryPickup
	check(pickup != null and pickup.item_id == "snow_thermometer", "the thermometer is out at Summit Meadow")
	var region: Node2D = load("res://scenes/regions/badger_pass.tscn").instantiate()
	var meadow := region.get_node("Markers/summit_meadow") as Marker2D
	check(pickup.position.distance_to(meadow.position) < 96.0, "...by the Summit Meadow marker")
	var eagle := region.get_node("Entities/EagleLift") as Node2D
	check(absf(lift.position.x - eagle.position.x) < 8.0 and lift.position.y < eagle.position.y, "the loading ramp is at the lodge end of the Eagle lift line")
	region.free()
	overlay.free()


func test_quest() -> void:
	new_game(GameClock.Season.SUMMER)
	check(QuestLog.available_from("marit_solberg") == null, "not offered in summer")
	check(QuestLog.waiting_for_season("marit_solberg") == QuestLog.get_quest(SkiArea.QUEST), "in summer Marit says to come back when it snows")
	GameClock.season = GameClock.Season.WINTER
	check(QuestLog.available_from("marit_solberg") == QuestLog.get_quest(SkiArea.QUEST), "offered in winter, with nothing before it")
	QuestLog.talk_to("marit_solberg")
	check(QuestLog.active.get(SkiArea.QUEST) == 0, "talking to Marit starts it")
	QuestLog.talk_to("marit_solberg")
	check(QuestLog.active.get(SkiArea.QUEST) == 0, "nothing turns in without the thermometer")
	Inventory.add("snow_thermometer")
	GameClock.minutes = 18 * 60
	QuestLog.talk_to("marit_solberg")
	check(QuestLog.active.get(SkiArea.QUEST) == 1 and Inventory.count("snow_thermometer") == 0, "the thermometer is handed back")
	QuestLog.talk_to("marit_solberg")
	check(QuestLog.active.get(SkiArea.QUEST) == 1, "class is over at four")
	check(not SkiArea.has_skis(), "no skis yet")
	GameClock.minutes = 10 * 60
	QuestLog.talk_to("marit_solberg")
	check(QuestLog.is_completed(SkiArea.QUEST), "helping with the class finishes it")
	check(Gear.count(SkiArea.SKIS) == 1 and SkiArea.has_skis(), "and Marit hands over the skis")


## Nic Fiore, the real Badger Pass ski school director (1947 on): in the
## Register's cast, by the Eagle chair, and his lesson asks for the green run.
func test_fiore() -> void:
	var nic := QuestLog.get_character("nic_fiore")
	check(nic != null and nic in QuestLog.CHARACTERS and not nic.staff and not nic.sources.is_empty() and nic.legacy_year == 1947,
		"Nic Fiore is a historical person in the Register's cast, with sources")
	check(HeartScenes.SCENES.has("nic_fiore") and SmallTalk.all_lines("nic_fiore").size() >= 10, "Nic has everyday talk and heart scenes")
	check(RegisterPages.HISTORY.has(FIORE_QUEST) and not RegisterPages.on_completed(FIORE_QUEST).is_empty(), "his lesson writes a Register page, with a source note")
	var overlay: Node = load("res://scenes/story/content/badger_pass.tscn").instantiate()
	var npc := overlay.get_node_or_null("NicFiore") as NPC
	check(npc != null and npc.character == nic and npc.spot == "slopes", "Nic stands on the slopes at Badger Pass")
	overlay.free()
	# Kick and Glide is done (test_quest): in summer Nic waits for snow
	GameClock.season = GameClock.Season.SUMMER
	check(QuestLog.available_from("nic_fiore") == null, "no lesson without snow")
	GameClock.season = GameClock.Season.WINTER
	check(QuestLog.available_from("nic_fiore") == QuestLog.get_quest(FIORE_QUEST), "in winter, once you have skis, Nic offers his lesson")
	var lines := QuestLog.talk_to("nic_fiore")
	check(lines.any(func(l: Dictionary) -> bool: return "where do the beginners ski" in l.text.to_lower()), "he tells you what he asked in 1947")
	check(QuestLog.active.get(FIORE_QUEST) == 0, "and the lesson starts")
	QuestLog.talk_to("nic_fiore")
	check(QuestLog.active.get(FIORE_QUEST) == 0, "nothing to show him before a run")
	var chocolate := Inventory.count("chocolate_bar")
	QuestLog.mark_event(SkiMinigame.SKIED + "green")
	QuestLog.talk_to("nic_fiore")
	check(QuestLog.is_completed(FIORE_QUEST) and Inventory.count("chocolate_bar") > chocolate, "a run down the green finishes it")


## Nic's lessons, one after another: turns, manners, the test, the high snow.
func test_lessons() -> void:
	new_game(GameClock.Season.WINTER)
	QuestLog.completed.append_array(["clark_register", "solberg_kick_and_glide", FIORE_QUEST])
	Gear.add(SkiArea.SKIS)
	# showing off before he has asked doesn't count: he wants to see it
	QuestLog.mark_event(SkiMinigame.SKIED + "black")
	var chain := {
		"fiore_linked_turns": ["linked", "blue"],
		"fiore_slow_zone": ["slow_zone", "clean"],
		"fiore_ski_test": ["silver_blue", "black"],
	}
	for id: String in chain:
		check(not SkiTouring.has_skis(), "no cross-country skis before %s is done" % id)
		check(QuestLog.available_from("nic_fiore") == QuestLog.get_quest(id), "next Nic asks for %s" % id)
		QuestLog.talk_to("nic_fiore")
		check(SkiMinigame.nic_asks() != "", "the card at the top of the lift says what he asked")
		for event: String in chain[id]:
			QuestLog.talk_to("nic_fiore")
			check(not QuestLog.is_completed(id), "%s waits for %s" % [id, event])
			QuestLog.mark_event(SkiMinigame.SKIED + event)
			QuestLog.talk_to("nic_fiore")
		check(QuestLog.is_completed(id), "and both of them finish it")
	check(SkiTouring.has_skis() and SkiTouring.can_ski(), "the ski test earns the cross-country skis")
	check(SkiMinigame.nic_asks() == "", "and nothing's left to show him on the hill")
	check(QuestLog.available_from("nic_fiore") == QuestLog.get_quest("fiore_high_snow"), "then he sends you to see his mountains asleep")
	QuestLog.talk_to("nic_fiore")
	QuestLog.mark_event(SkiTouring.REACHED)
	QuestLog.talk_to("nic_fiore")
	check(QuestLog.is_completed("fiore_high_snow"), "skiing in to Tuolumne Meadows finishes it")


## What he asks can be done without skiing like the autopilot: someone who
## reacts a quarter second late and misses one push in ten still shows it.
func test_fair() -> void:
	for ask: Array in [["blue", "linked", 0.8], ["blue", "slow_zone", 0.6], ["green", "clean", 0.15], ["blue", "silver_blue", 0.6], ["black", "black", 1.0]]:
		var got := 0
		for hill in 20:
			var s := SkiState.new(hill, ask[0])
			var rng := RandomNumberGenerator.new()
			rng.seed = hill
			var steer := 0.0
			var wait := 0.0
			while s.status != SkiState.Status.DOWN and s.time < 400.0:
				wait -= DT
				if wait <= 0.0:
					wait = 0.25
					var want := s.autopilot()
					steer = signf(want) if absf(want) > 0.3 and rng.randf() > 0.1 else 0.0
				var near := s.things.any(func(t: Dictionary) -> bool: return t.kind == "slow_zone" and absf(t.y - s.y) < t.r + 14.0)
				s.step(DT, steer, -1.0 if near and s.speed > 4.0 else 0.0)
			if ask[1] in s.shown():
				got += 1
		check(got >= 20 * ask[2], "a so-so skier shows '%s' on the %s in %d runs of 20" % [ask[1], ask[0], got])


## The skis in the world: on your feet up high, off in the Valley, and the
## snow across the Merced River Trail that only they cross.
func test_touring() -> void:
	new_game(GameClock.Season.WINTER, 12)
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	GameClock.season = GameClock.Season.WINTER
	GameClock.day = 12
	GameClock.minutes = 10 * 60
	await world.go_to_region("merced_river", "")
	GameClock.paused = true
	var player: Player = world.player
	var bank: SnowBank = null
	for child in world.region.get_children():
		if child is SnowBank:
			bank = child
	check(bank != null, "snow lies across the trail up to Echo Valley")
	if bank == null:
		return
	var gate := world.region.to_local(bank.exit.global_position) as Vector2
	player.global_position = world.region.to_global(Vector2(bank.position.x - 60, gate.y))
	for i in 5:
		await get_tree().physics_frame
	var stopped := player.move_and_collide(Vector2(50, 0), true)
	check(bank.visible and stopped != null and stopped.get_collider() == bank, "and on foot it stops you")
	player.global_position.x = bank.global_position.x + 12
	for i in 5:
		await get_tree().physics_frame
	stopped = player.move_and_collide(Vector2(-50, 0), true)
	check(stopped == null or stopped.get_collider() != bank, "coming down over the edge, it lets you by")
	Gear.add(SkiTouring.SKIS)
	player.global_position.x = bank.global_position.x - 60
	for i in 5:
		await get_tree().physics_frame
	stopped = player.move_and_collide(Vector2(50, 0), true)
	check(not bank.visible and (stopped == null or stopped.get_collider() != bank), "with cross-country skis the way is open")
	await world.go_to_region("curry_village", "")
	for i in 5:
		await get_tree().physics_frame
	check(not player.skis.on, "no skis on your feet in the Valley")
	await world.go_to_region("tuolumne_meadows", "")
	for i in 5:
		await get_tree().physics_frame
	check(player.skis.on and player.skis.visible, "in Tuolumne Meadows they're on")
	check(QuestLog.is_unlocked("skied_tuolumne"), "and getting there is noted for Nic")
	Gear.unpack(SkiTouring.SKIS)
	for i in 5:
		await get_tree().physics_frame
	check(not player.skis.on, "left at camp, they're not")
	world.queue_free()
	await get_tree().process_frame


func test_season() -> void:
	new_game(GameClock.Season.SUMMER)
	check(SkiArea.closed_reason() != "", "the lift is closed in summer")
	GameClock.season = GameClock.Season.FALL
	check(not SkiArea.in_season(), "and in fall")
	GameClock.season = GameClock.Season.SPRING
	check(not SkiArea.in_season(), "and in spring")
	# Most winter days have snow enough; a dry spell can keep the lifts shut.
	var open := 0
	var days := 0
	for year in [1, 2, 3]:
		for day in range(1, GameClock.DAYS_PER_SEASON + 1):
			days += 1
			if SkiArea.in_season(year, GameClock.Season.WINTER, day):
				open += 1
	print("      the lifts run %d of %d winter days over three years" % [open, days])
	check(open >= days / 2, "the lifts run on most winter days")
	var opening := -1
	for day in range(1, GameClock.DAYS_PER_SEASON + 1):
		if SkiArea.in_season(GameClock.year, GameClock.Season.WINTER, day):
			opening = day
			break
	check(opening > 0, "there's a ski day this winter")
	new_game(GameClock.Season.WINTER, maxi(opening, 1))
	check(SkiArea.closed_reason() == "", "a snowy winter morning: the Eagle chair is running")
	GameClock.minutes = 17 * 60
	check(SkiArea.closed_reason() != "", "after four the lifts are closed")
	GameClock.minutes = 8 * 60
	check(SkiArea.closed_reason() != "", "and before nine")


func test_runs() -> void:
	for run: Dictionary in SkiState.RUNS:
		var s := SkiState.new(3, run.id)
		while s.status != SkiState.Status.DOWN and s.time < 400.0:
			s.step(DT, s.autopilot())
			s.take_events()
		check(s.status == SkiState.Status.DOWN, "%s: a steady skier gets to the bottom (%.0f s)" % [run.id, s.time])
		check(s.time < 200.0, "%s: in a sensible time" % run.id)
		check(s.turns > 10 and s.best_flow > 1, "%s: linked turns build flow (%d turns, x%d)" % [run.id, s.turns, s.best_flow])
		check(s.medal() >= 1, "%s: any run to the bottom wins a medal (score %d)" % [run.id, s.score])
		var again := SkiState.new(3, run.id)
		while again.status != SkiState.Status.DOWN and again.time < 400.0:
			again.step(DT, again.autopilot())
		check(again.score == s.score and is_equal_approx(again.time, s.time), "%s: the same seed skis the same" % run.id)
	# Straight down, no turns: down, but slower scoring.
	var schuss := SkiState.new(4, "green")
	while schuss.status != SkiState.Status.DOWN and schuss.time < 400.0:
		schuss.step(DT, 0.0)
	check(schuss.status == SkiState.Status.DOWN and schuss.turns == 0, "straight down with no turns still gets you to the lodge")
	# Turned across the hill, you slow down.
	var across := SkiState.new(4, "blue")
	across.things.clear()
	across.speed = 10.0
	across.angle = SkiState.MAX_ANGLE
	across.step(0.5, 1.0)
	check(across.speed < 10.0, "across the fall line you slow")
	var plow := SkiState.new(4, "blue")
	plow.things.clear()
	plow.speed = 10.0
	plow.step(0.5, 0.0, -1.0)
	var ride := SkiState.new(4, "blue")
	ride.things.clear()
	ride.speed = 10.0
	ride.step(0.5, 0.0, 0.0)
	check(plow.speed < ride.speed, "a snowplow slows you")
	var tuck := SkiState.new(4, "black")
	tuck.things.clear()
	var upright := SkiState.new(4, "black")
	upright.things.clear()
	for i in 600:
		tuck.step(DT, 0.0, 1.0)
		upright.step(DT, 0.0, 0.0)
	check(tuck.y > upright.y, "a tuck goes faster")


func test_tumbles_and_slow_zone() -> void:
	var s := SkiState.new(5, "green")
	s.things.clear()
	s.things.append({"kind": "tree", "x": s.x, "y": s.y + 3.0, "r": 1.0, "seed": 1})
	s.speed = 6.0
	var tumbled := false
	for i in 120:
		s.step(DT, 0.0)
		for e in s.take_events():
			if e.kind == "tumble":
				tumbled = true
		if tumbled:
			break
	check(tumbled and s.tumbles == 1 and s.flow == 1, "skiing into a red fir is a tumble, and your flow's gone")
	var got_up := false
	for i in 200:
		s.step(DT, 0.0)
		for e in s.take_events():
			if e.kind == "up":
				got_up = true
	check(got_up and s.status == SkiState.Status.SKIING, "you get up and carry on: a tumble never ends the run")
	# The ski school's slow zone, too fast.
	var z := SkiState.new(5, "green")
	var zone: Dictionary = {}
	for t in z.things:
		if t.kind == "slow_zone":
			zone = t
	check(not zone.is_empty(), "the green run has the ski school's slow zone")
	z.things = [zone]
	z.y = float(zone.y) - float(zone.r) - 2.0
	z.x = z.center(z.y)
	z.speed = 9.0
	var warned := false
	for i in 120:
		z.step(DT, 0.0, 1.0)
		for e in z.take_events():
			if e.kind == "too_fast":
				warned = true
	check(warned, "too fast through the ski school: the instructor calls you on it")
	check(SkiState.new(5, "black").things.all(func(t: Dictionary) -> bool: return t.kind != "slow_zone"), "no ski school on the black")
	# The edge of the run: deep snow, then the trees.
	var edge := SkiState.new(6, "blue")
	edge.things.clear()
	edge.x = edge.center(edge.y) + edge.half_width(edge.y) + 5.0
	edge.angle = SkiState.MAX_ANGLE
	edge.speed = 8.0
	var hit_trees := false
	for i in 600:
		edge.step(DT, 1.0)
		for e in edge.take_events():
			if e.kind == "tumble" and e.what == "trees":
				hit_trees = true
		if hit_trees:
			break
	check(hit_trees, "ski off the side and you end up in the trees")
	# off the run: deep snow and the trees each warn once, before the tumble
	var warn := SkiState.new(6, "blue")
	warn.things.clear()
	warn.x = warn.center(warn.y) + warn.half_width(warn.y) + 1.0
	warn.angle = 0.5
	warn.speed = 4.0
	var seen := []
	for i in 3000:
		warn.step(DT, 0.0)
		for e in warn.take_events():
			seen.append(str(e.kind))
		if "tumble" in seen:
			break
	check(seen.count("deep_snow") == 1 and "tumble" in seen, "deep snow warns once on leaving the run")
	check(seen.count("trees_close") <= 1, "and the trees warn at most once")
	# skis laid across the hill and let go swing back, so one held key never strands you
	var held := SkiState.new(6, "green")
	held.things.clear()
	for i in 240:
		held.step(DT, -1.0)
	held.speed = 0.0
	for i in 240:
		held.step(DT, 0.0)
	check(absf(held.angle) < 1.0, "let go of the steering and the skis settle toward the fall line (%.2f)" % held.angle)
	var crawl := SkiState.new(6, "green")
	crawl.things.clear()
	crawl.angle = SkiState.MAX_ANGLE
	crawl.speed = 0.0
	var stalled := false
	for i in 300:
		crawl.step(DT, 1.0)
		for e in crawl.take_events():
			stalled = stalled or e.kind == "stalled"
	check(stalled, "held across the hill at a crawl, the screen says what to do")


func test_screen() -> void:
	new_game(GameClock.Season.WINTER)
	Perks.start_new_game()
	var game: SkiMinigame = load("res://scripts/ski/ski_minigame.gd").new()
	game.setup(9)
	add_child(game)
	await get_tree().process_frame
	check(game._phase == SkiMinigame.Phase.LIFT, "the screen opens on the ride up the Eagle chair")
	game._lift_t = 1.0
	await get_tree().process_frame
	await get_tree().process_frame
	check(game._phase == SkiMinigame.Phase.TOP, "at the top you pick a run")
	game.begin("green")
	check(game._phase == SkiMinigame.Phase.SKI and game.state.run.id == "green", "and push off down the green")
	for i in int(300.0 / DT):
		game.step(DT, game.state.autopilot())
		if game._phase != SkiMinigame.Phase.SKI:
			break
	check(game._phase == SkiMinigame.Phase.RESULT and game.runs == 1, "down at the lodge: the results card")
	check(QuestLog.is_unlocked(SkiMinigame.SKIED + "green"), "and the green run counts for Nic Fiore's lesson")
	check(Perks.stat("ski_medal_green") >= 1 and Perks.stat("ski_best_green") == game.state.score, "the medal and best score are kept")
	check(game.minutes() == SkiMinigame.MINUTES_PER_LAP, "a lap takes twenty minutes")
	check(game.another_chair(), "at ten in the morning there's time for another chair")
	GameClock.minutes = 15 * 60 + 50
	var late: SkiMinigame = load("res://scripts/ski/ski_minigame.gd").new()
	add_child(late)
	await get_tree().process_frame
	late.runs = 1
	check(not late.another_chair(), "at ten to four that was the last chair")
	late.leave()
	var ended := [-1]
	game.finished.connect(func(runs: int) -> void: ended[0] = runs)
	game.leave()
	check(ended[0] == 1, "leaving says how many runs you skied")
	await get_tree().process_frame
