extends Node
## Headless test of the Merced Lake volleyball court: the rules of a pickup
## game (VolleyballRally) played by a steady bot and by nobody, the screen
## (VolleyballScreen), the court and its marker at Merced Lake, and the camp
## crew's evening game there (CampCrews).
## Run: godot --headless --path . res://tests/volleyball_test.tscn
## Exit code is the number of failed checks. Uses its own save file.

const DT := 1.0 / 60.0

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	SaveManager.save_path = "user://volleyball_test_save.json"
	SaveManager.delete_save()
	QuestLog.start_new_game()
	Friendship.start_new_game()
	test_rules()
	await test_screen()
	test_court_in_camp()
	test_crew_evening()
	await test_play()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


## A player: goes to where the ball will come down when it's theirs, back
## to the middle of the front court otherwise, and swings on a perfect
## touch. [param skill] 0..1 is how often a ball is read right; a misread
## one is judged off by up to 45 pixels, and swung at as soon as it's in reach.
static func bot(r: VolleyballRally, rng: RandomNumberGenerator, skill: float, mind: Dictionary) -> void:
	if r.your_serve():
		r.press()
		return
	var goal := 195.0
	if r.phase == VolleyballRally.Phase.FLIGHT and r.next_player == 0:
		var key := "%d/%d/%s" % [r.rallies, r.your_touches, r.next_kind]
		if mind.get("key", "") != key:
			mind.key = key
			mind.off = 0.0 if rng.randf() < skill else rng.randf_range(-45.0, 45.0)
		var y := VolleyballRally.SET_PEAK_Y if r.next_kind == "spike" else VolleyballRally.CONTACT_Y
		var x := r.predict_x(y)
		if x != INF:
			goal = x + float(mind.off)
		var q := r.press_quality()
		if q == "perfect" or (q != "" and (float(mind.off) != 0.0 or r.ball.y > y + 8.0)):
			r.press()
	var d := goal - r.xs[0]
	r.move(0.0 if absf(d) < 2.0 else signf(d))


static func play(seed: int, skill: float) -> VolleyballRally:
	var r := VolleyballRally.new(seed)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + 99
	var mind := {}
	for i in int(900.0 / DT):
		if r.is_over():
			break
		if skill > 0.0:
			bot(r, rng, skill, mind)
		r.step(DT)
	return r


func test_rules() -> void:
	var wins := 0
	var total_rallies := 0
	var perfect := 0
	var touches := 0
	for seed in 12:
		var r := play(seed, 1.0)
		check(r.is_over(), "seed %d: a game with a steady player finishes (%d-%d after %d rallies)" % [seed, r.score[0], r.score[1], r.rallies])
		if r.won():
			wins += 1
		total_rallies += r.rallies
		perfect += r.your_perfect
		touches += r.your_touches
	print("steady player: won %d of 12, %.1f rallies a game, %d of %d touches perfect" % [wins, total_rallies / 12.0, perfect, touches])
	check(wins >= 8, "a steady player wins most games (%d of 12)" % wins)
	var casual := 0
	for seed in 12:
		var g := play(100 + seed, 0.5)
		if g.won():
			casual += 1
	print("casual player: won %d of 12" % casual)
	check(casual >= 2 and casual <= 10, "a casual player wins some and loses some (%d of 12)" % casual)
	var idle := play(3, 0.0)
	check(idle.is_over() and not idle.won(), "nobody at the ball loses (%d-%d)" % idle.score)
	check(idle.score[0] < 4, "and wins hardly a point (%d)" % idle.score[0])


func test_screen() -> void:
	var screen := VolleyballScreen.new()
	screen.setup([{"name": "Dutch", "look": VolleyballCourt.look_of("hsc_merced_lake_manager")},
		{"name": "Theo", "look": VolleyballCourt.look_of("hsc_merced_lake_housekeeper")}], {}, 4)
	add_child(screen)
	await get_tree().process_frame
	check(screen.rally != null and screen.rally.score == [0, 0], "the screen opens on a new game")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var mind := {}
	for i in int(600.0 / DT):
		if screen.rally.is_over():
			break
		bot(screen.rally, rng, 1.0, mind)
		screen.rally.step(DT)
	await get_tree().process_frame
	check(screen.games == 1, "a game played on the screen counts (%d-%d)" % screen.rally.score)
	check(screen.minutes() >= 10 + 7 * 3, "and takes game time (%d minutes)" % screen.minutes())
	var got := []
	screen.finished.connect(func(won: bool, games: int) -> void: got.append([won, games]))
	screen.leave()
	check(got.size() == 1 and got[0][1] == 1, "leaving reports the games played")


func test_court_in_camp() -> void:
	var region: Region = load("res://scenes/regions/merced_lake.tscn").instantiate()
	add_child(region)
	StoryContent.attach(region)
	var court := region.entities.get_node_or_null("VolleyballCourt") as VolleyballCourt
	check(court != null, "the court is in the Merced Lake camp")
	var spot := region.entities.get_node_or_null("volleyball_court")
	check(spot is Marker2D and court and spot.position == court.position, "with the volleyball_court marker at its middle")
	if court:
		check(court.get_node_or_null("Hitbox") is Area2D, "and somewhere to stand to play")
		for name in ["Cookhouse", "CampfireRing", "TreeWhiteFir81"]:
			var n := region.entities.get_node_or_null(name) as Node2D
			if n:
				var r := Rect2(court.position - VolleyballCourt.COURT / 2.0, VolleyballCourt.COURT)
				check(not r.has_point(n.position), "%s isn't on the court" % name)
	var problems: PackedStringArray = HighSierraCamps.check()
	check(not Array(problems).any(func(p: String) -> bool: return p.begins_with("merced_lake")), "the camp's markers all check out (%s)" % ", ".join(problems))
	region.free()
	# the pickup game: after supper, while the camps are open
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 16
	GameClock.minutes = 20 * 60
	check(VolleyballCourt.game_on(), "the crew play at 8 PM in summer")
	GameClock.minutes = 15 * 60
	check(not VolleyballCourt.game_on(), "and not mid-afternoon")
	GameClock.season = GameClock.Season.WINTER
	GameClock.minutes = 20 * 60
	check(not VolleyballCourt.game_on(), "or in winter, when the camp's shut")
	GameClock.season = GameClock.Season.SUMMER


func test_crew_evening() -> void:
	var plans := CampCrews.plans()
	for id in ["hsc_merced_lake_manager", "hsc_merced_lake_housekeeper"]:
		var spots: Array = plans.get(id, {}).get("stops", []).map(func(s: Dictionary) -> String: return s.spot)
		check(spots.size() > 0 and spots[-1] == "volleyball_court", "%s ends the day on the court (%s)" % [id, ", ".join(spots)])
	var cook: Array = plans.get("hsc_merced_lake_cook", {}).get("stops", []).map(func(s: Dictionary) -> String: return s.spot)
	check(cook.size() > 0 and not cook.has("volleyball_court"), "the cook stays by the kitchen")
	var glen: Array = plans.get("hsc_glen_aulin_manager", {}).get("stops", []).map(func(s: Dictionary) -> String: return s.spot)
	check(glen.size() == CampCrews.DAYS.manager.stops.size(), "other camps' crews keep their day")


func test_play() -> void:
	var court := VolleyballCourt.new()
	add_child(court)
	var start := GameClock.minutes
	var points := Friendship.hearts("hsc_merced_lake_manager")
	court.play.call_deferred(self)
	await get_tree().process_frame
	await get_tree().process_frame
	var screen: VolleyballScreen = null
	for n in get_tree().root.get_children():
		if n is VolleyballScreen:
			screen = n
	check(screen != null and court.is_busy(), "playing opens the game screen")
	if screen:
		check(screen.crew[0].name == "Dutch" and screen.heckler.name == "Annie Cole", "against the manager, with the cook heckling")
		screen.rally.score = [6, 2]
		screen.rally.serving = 0
		var rng := RandomNumberGenerator.new()
		var mind := {}
		for i in int(300.0 / DT):
			if screen.rally.is_over():
				break
			bot(screen.rally, rng, 1.0, mind)
			screen.rally.step(DT)
		await get_tree().process_frame
		var won := screen.rally.won()
		screen.leave()
		await get_tree().process_frame
		check(not court.is_busy(), "leaving ends it")
		check(GameClock.minutes > start, "time passes for the game")
		check(Friendship.points.get("hsc_merced_lake_manager", 0) >= VolleyballCourt.PLAY_POINTS, "the crew like you better for it")
		check(QuestLog.is_unlocked(VolleyballCourt.WON) == won, "and a win is remembered")
	court.free()
