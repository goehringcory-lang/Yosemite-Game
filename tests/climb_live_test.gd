extends Node
## Headless test of what makes a climb live: the last-second save (SaveCheck),
## the throw (ThrowCheck), what the wall does while you're on it
## (WallMoments), the cruxes played on the wall (ClimbCruxStage), and whole
## routes climbed on the real screen by a player who only presses keys, a
## little late and a little off (ClimbLiveBot).
## Run: godot --headless --path . res://tests/climb_live_test.tscn
## Exit code is the number of failed checks.

const DT := 1.0 / 60.0
const Stage := preload("res://scripts/climb/art/climb_crux_stage.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	Settings.timing = Settings.Timing.STANDARD
	Settings.hold_taps = false
	Settings.climb_moves = Settings.ClimbMoves.REACH
	GameClock.paused = true
	test_save_check()
	test_throw_check()
	test_saves()
	test_throws()
	test_moment_plans()
	test_moments()
	test_reach_of_the_body()
	await test_keys()
	await test_play()
	print("\nOK: %d failure(s)" % failures)
	get_tree().quit(failures)


func _kit(route: RouteData) -> void:
	Gear.owned = {"climbing_shoes": 1, "chalk_bag": 1, "harness": 1, "quickdraw": 8, "rope": 1, "cam": 8}
	for id: String in route.required_gear:
		Gear.owned[id] = maxi(int(Gear.owned.get(id, 0)), int(route.required_gear[id]))
	Inventory.items.clear()
	Inventory.add("trail_mix", 4)
	Inventory.add("acorn_cake", 4)
	GameClock.minutes = 9 * 60


## The rules alone, as the screen sets them: live, and waiting on the checks.
func _state(id := "nutcracker", seed := 3) -> ClimbState:
	var route: RouteData = load("res://data/routes/%s.tres" % id)
	_kit(route)
	var s := ClimbState.new(route, seed)
	s.interactive = true
	s.live = true
	s.conditions = WallWeather.CALM.duplicate()
	return s


func _screen(id := "nutcracker", seed := 3) -> ClimbMinigame:
	var route: RouteData = load("res://data/routes/%s.tres" % id)
	_kit(route)
	var game: ClimbMinigame = load("res://scenes/climb/climb_minigame.tscn").instantiate()
	game.setup(route, seed)
	game.state.conditions = WallWeather.CALM.duplicate()
	add_child(game)
	# Stepped by hand, so a slow machine plays the same climb.
	game.set_process(false)
	game.skip_intro()
	game._scout_t = -1.0
	game.moments.plan.clear()
	return game


# ---------------------------------------------------------------- the checks

func test_save_check() -> void:
	var s := SaveCheck.new()
	check(s.prompts == (["left", "right", "up"] as Array[String]), "the feet go back on, then the hand")
	check(SaveCheck.new(1.0, 1.0, 1).prompts[0] == "right", "...the other foot first on another day")
	for m: String in s.prompts.duplicate():
		s.step(0.3, {})
		s.press(m)
	check(s.result == "perfect", "three quick arrows and you've caught it")
	var slow := SaveCheck.new()
	for m: String in slow.prompts.duplicate():
		slow.step(0.7, {})
		slow.press(m)
	check(slow.result == "good", "slower still holds (%s)" % slow.result)
	var wrong := SaveCheck.new()
	wrong.press("up")
	check(wrong.done == 0 and is_equal_approx(wrong.time_left, wrong.time_total - SaveCheck.FUMBLE), "a wrong arrow costs time, not the climb")
	wrong.step(SaveCheck.SECONDS, {})
	check(wrong.result == "slip", "and time runs out")
	check(SaveCheck.new(1.5, 0.8).time_total > SaveCheck.SECONDS, "the Timing setting gives you longer")


func test_throw_check() -> void:
	var t := ThrowCheck.new(0.2)
	while t.charge < t.center:
		t.step(DT, {})
	t.let_go()
	check(t.result in ["perfect", "good"], "let go in the green and you catch it (%s)" % t.result)
	var short := ThrowCheck.new(0.2)
	while short.charge < short.green_from() - 0.1:
		short.step(DT, {})
	short.let_go()
	check(short.result == "slip" and short.detail == "short", "too early comes up short")
	var over := ThrowCheck.new(0.2)
	over.step(2.0, {})
	check(over.result == "slip" and over.detail == "over", "hold it too long and your feet blow off")
	var tap := ThrowCheck.new(0.2)
	tap.step(DT, {})
	tap.let_go()
	check(tap.result == "cancel", "a tap just stands you back up")
	check(ThrowCheck.new(0.2, 1.0, 2).center > ThrowCheck.new(0.2).center, "a hold further over takes more spring")


# ---------------------------------------------------------------- the rules

func test_saves() -> void:
	var s := _state()
	s.row = 3
	s.stamina = 0
	s.peel("spent")
	check(s.pending.get("kind", "") == "save" and s.falls == 0, "you're coming off: one hand is still on")
	check(s.make_check() is SaveCheck, "...and that's a check to play")
	s.resolve_crux("good")
	check(s.falls == 0 and s.saves == 1 and s.row == 3 and s.stamina == ClimbState.SAVE_STAMINA and s.pending.is_empty(), "held it: still on the wall with a little left")
	s.peel("spent")
	check(s.falls == 1 and s.pending.is_empty(), "one save a pitch: the next is a fall")
	s = _state()
	s.row = 3
	s.peel("crux")
	s.resolve_crux("slip")
	check(s.falls == 1 and s.saves == 0, "miss the save and you fall")
	s = _state()
	s.live = false
	s.row = 3
	s.peel("spent")
	check(s.falls == 1, "a climb nobody is playing has no saves")
	var boulder := _state("midnight_lightning")
	check(not boulder.can_save(), "no saves over the pads: falling off boulders is the game")


## Up [param s] until it can throw toward one side, or 99.
func _to_a_throw(s: ClimbState) -> int:
	for i in 60:
		for dx in [0, -1, 1]:
			if s.can_throw(dx):
				return dx
		if not s.pending.is_empty():
			s.resolve_crux("good")
			continue
		s.stamina = ClimbState.MAX_STAMINA
		for dx in [0, -1, 1]:
			if not s.hold_at(s.row + 1, s.col + dx).is_empty():
				s.move(dx)
				break
	return 99


func test_throws() -> void:
	var s := _state()
	var dx := _to_a_throw(s)
	check(dx != 99, "there's something to throw for on Nutcracker")
	if dx == 99:
		return
	var from := s.row
	var at := s.throw_target(dx)
	var stamina := s.stamina
	var cost := s.throw_cost(dx)
	check(s.start_throw(dx) and s.pending.kind == "throw" and s.row == from, "a throw starts with a crouch")
	s.resolve_crux("cancel")
	check(s.pending.is_empty() and s.stamina == stamina and s.throws == 0, "standing back up costs nothing")
	s.start_throw(dx)
	s.resolve_crux("good")
	check(s.row == from + 2 and s.col == at.x and s.stuck_throws == 1, "stick it and you're two rows up on the big hold")
	check(s.stamina == stamina - cost, "...for what it said it would cost (%d)" % cost)
	s = _state()
	dx = _to_a_throw(s)
	s.start_throw(dx)
	s.resolve_crux("slip")
	check(s.pending.get("kind", "") == "save", "miss it and you're hanging by one hand")
	# Never past a crux, off the ledge or onto the next one.
	var bad := 0
	for id in ["nutcracker", "snake_dike", "astroman", "separate_reality"]:
		var st := _state(id)
		for r in range(0, st.top_row + 1):
			for c in ClimbState.COLUMNS:
				st.row = r
				st.col = c
				for d in [-1, 0, 1]:
					if st.can_throw(d) and (r + 1 in st.crux_rows() or r + 2 in st.crux_rows() or r + 2 >= st.top_row or st.style() == "roof"):
						bad += 1
	check(bad == 0, "you can't throw past a crux, across a roof or to the ledge (%d)" % bad)
	s = _state()
	s.live = false
	check(_to_a_throw(s) == 99, "a climb nobody is playing never throws")


# ---------------------------------------------------------------- the wall

func test_moment_plans() -> void:
	var bad := 0
	var kinds := {}
	var loose := 0
	var loose_on_line := 0
	for id in ["nutcracker", "royal_arches", "snake_dike", "steck_salathe", "the_nose", "swan_slab", "midnight_lightning", "lyell_glacier"]:
		for seed in 4:
			var s := _state(id, seed)
			var m := WallMoments.new()
			for p in mini(s.route.pitches.size(), 8):
				s.pitch = p
				s._start_pitch()
				m.plan_pitch(s, seed)
				if m.plan.size() > 2 or ((s.route.boulder or s.is_snow()) and not m.plan.is_empty()):
					bad += 1
				for r: int in m.plan:
					kinds[m.plan[r]] = true
					if r in s.crux_rows() or r >= s.top_row:
						bad += 1
					if s.route.top_rope and m.plan[r] == "rock":
						bad += 1
				for r: int in s.holds:
					for c: int in s.holds[r]:
						if s.holds[r][c].get("loose", false):
							loose += 1
							if int(s.line.get(r, -1)) == c or r in s.crux_rows():
								loose_on_line += 1
	check(bad == 0, "a moment or two a pitch, never on a crux, a boulder or snow, and no stones on a top rope (%d)" % bad)
	check(["rock", "gust", "swifts", "frog"].all(func(k: String) -> bool: return kinds.has(k)), "all sorts turn up (%s)" % [kinds.keys()])
	check(loose > 0 and loose_on_line == 0, "loose holds are out there (%d), never on the line that has to go" % loose)


func test_moments() -> void:
	# Stones: in the open, tucked in, and climbed clear of.
	for how in ["open", "tucked", "clear"]:
		var s := _state()
		s.row = 3
		s.col = 2
		s.pump = 2
		var m := WallMoments.new()
		m.start("rock", s)
		check(m.is_danger(), "stones coming down (%s)" % how)
		var before := s.stamina
		for i in 200:
			m.step(DT, how == "tucked", 2.0 if how != "clear" else 3.0, s)
		var types := m.take_events().map(func(e: Dictionary) -> String: return e.type)
		match how:
			"open":
				check("hit" in types and s.stamina == before - WallMoments.ROCK_COST and s.pump == 3, "out in the open they hurt")
			"tucked":
				check("tucked" in types and s.stamina == before and s.pump == 2, "tucked in they go over you")
			"clear":
				check("dodged" in types and s.stamina == before and s.pump == 1, "a column over they miss, and it perks you up")
	# A gust, hung out in and tucked in from.
	var s := _state()
	s.row = 3
	var full := s.stamina
	var m := WallMoments.new()
	m.start("gust", s)
	for i in 240:
		m.step(DT, true, 2.0, s)
	check(s.stamina == full and m.active.is_empty() and m.handled == 1, "Down holds you in through a gust")
	m.start("gust", s)
	for i in 240:
		m.step(DT, false, 2.0, s)
	check(s.stamina < full, "hanging out in it wears you down (-%d)" % (full - s.stamina))
	# The Simple climbing setting: it all happens, and none of it costs.
	full = s.stamina
	for kind in ["rock", "gust"]:
		m.start(kind, s)
		for i in 240:
			m.step(DT, false, 2.0, s, true)
	check(s.stamina == full, "with Climbing moves on Simple the wall can't hurt you")
	# A loose hold.
	s = _state()
	s.row = 3
	s.col = s.holds[3].keys()[0]
	s.holds[3][s.col]["loose"] = true
	m = WallMoments.new()
	m.arrive(s)
	check(m.active.get("kind", "") == "loose", "grab a loose hold and it starts to go")
	for i in 240:
		m.step(DT, false, 2.0, s)
	check(s.pending.get("kind", "") == "save" and s.hold_at(3, s.col).get("broken", false), "stay on it and it comes off in your hand")
	# Off a loose hold some other way (a fall): it can't drop you again.
	s = _state()
	s.row = 3
	s.col = s.holds[3].keys()[0]
	s.holds[3][s.col]["loose"] = true
	m = WallMoments.new()
	m.arrive(s)
	s.row = 1
	for i in 240:
		m.step(DT, false, 2.0, s)
	check(s.falls == 0 and s.pending.is_empty() and m.active.is_empty(), "a loose hold you've left doesn't throw you off")


## Every arm and leg in the crux poses reaches where its marker is drawn: the
## hand is what you're watching, so it has to be there.
func test_reach_of_the_body() -> void:
	var worst := 0.0
	for right in [true, false]:
		for i in 21:
			var data := {"kind": "timing", "style": "crack", "pos": i / 20.0, "right": right}
			var shift := Stage.body(data, 0.0)
			var pose := Stage.pose(data, {}, shift, 0.0)
			var hand: Vector2 = pose["hr" if right else "hl"]
			var shoulder := (ClimberHD.SHOULDER_R if right else ClimberHD.SHOULDER_L) / ClimberHD.K
			worst = maxf(worst, hand.distance_to(shoulder))
	var foot := 0.0
	for i in 21:
		var data := {"kind": "timing", "style": "slab", "pos": i / 20.0}
		var shift := Stage.body(data, 0.0)
		var pose := Stage.pose(data, {}, shift, 0.0)
		for side in ["r", "l"]:
			foot = maxf(foot, (pose["f" + side] as Vector2).distance_to((ClimberHD.HIP_R if side == "r" else ClimberHD.HIP_L) / ClimberHD.K))
	check(foot <= (ClimberHD.THIGH + ClimberHD.SHIN) / ClimberHD.K + 1.0, "...and the feeling foot in the leg's (%.1f px)" % foot)
	check(worst <= (ClimberHD.UPPER_ARM + ClimberHD.FOREARM) / ClimberHD.K + 0.5, "the feeling hand is always in arm's reach (%.1f px)" % worst)


# ---------------------------------------------------------------- the screen

func test_keys() -> void:
	var game := _screen()
	await get_tree().process_frame
	var s := game.state
	var dx := _to_a_throw(s)
	game._after_action(Vector3i(s.col, s.row, s.pitch))
	game._move_t = 1.0
	game._phase = ClimbMinigame.Phase.CLIMB
	game._crux = {}
	game.moments.active = {}
	s.events.clear()
	var from := s.row
	var bot := ClimbLiveBot.new()
	bot.press(game, "assist")
	bot.press(game, bot._arrow(dx))
	check(game._crux.get("kind", "") == "throw", "Shift and an arrow crouch for a throw")
	var guard := 0
	while game._crux.get("kind", "") == "throw" and game._crux.check.charge < game._crux.check.center and guard < 200:
		game._process(DT)
		guard += 1
	bot.hold(game, [])
	check(s.row == from + 2 and game._move_kind == "leap", "let go in the green and the climber leaps (row %d to %d)" % [from, s.row])
	for i in 60:
		game._process(DT)
	await get_tree().process_frame
	await _test_throw_with_hold_to_tap()
	await _test_let_go_under_the_card()
	# Coming off, and the arrows that put you back on.
	if s.status == ClimbState.Status.CLIMBING:
		s.pending = {}
		game._phase = ClimbMinigame.Phase.CLIMB
		game._crux = {}
		s._saved_this_pitch = false
		var before := Vector3i(s.col, s.row, s.pitch)
		s.peel("spent")
		game._after_action(before)
		for i in 20:
			game._process(DT)
		check(game._crux.get("kind", "") == "save", "coming off plays the save")
		for i in 3:
			var save := game._crux.get("check") as SaveCheck
			if save:
				bot.tap(game, {"left": "move_left", "right": "move_right", "up": "move_up"}[save.next()])
		check(s.saves == 1 and s.falls == 0 and game._phase == ClimbMinigame.Phase.CLIMB, "Left, Right and Up put you back on")
		# Tucking in.
		game._move_t = 1.0
		game.moments.start("gust", s)
		bot.press(game, "move_down")
		game._process(DT)
		check(game.tucked, "holding Down tucks you in")
		bot.hold(game, [])
		game._process(DT)
		check(not game.tucked, "...and letting go doesn't")
	game.queue_free()
	await get_tree().process_frame


## Whole routes, by the keys alone.
## Hold to tap once wrote its timer over where a throw lands, so the leap
## couldn't be drawn (a script error every frame, which fails the run).
func _test_throw_with_hold_to_tap() -> void:
	var game := _screen()
	await get_tree().process_frame
	Settings.hold_taps = true
	var s := game.state
	var dx := _to_a_throw(s)
	s.start_throw(dx)
	game._start_crux()
	var land: Vector2 = game._crux.land
	game.step_check(DT, {})
	await get_tree().process_frame
	await get_tree().process_frame
	check(game._crux.get("land") is Vector2 and game._crux.land == land, "with Hold to tap on, a throw still knows where it lands")
	Settings.hold_taps = false
	game.queue_free()


## A key let go under the Paused card: the dyno or reach it was holding is
## taken back when the game carries on, not left to go off by itself.
func _test_let_go_under_the_card() -> void:
	var game := _screen()
	await get_tree().process_frame
	var look := LookAway.new()
	add_child(look)
	for held in [true, false]:
		game.state.pending = {"kind": "dyno", "name": "The wing", "row": 1, "cell": Vector2i(2, 1), "index": 1, "count": 1, "tries": 0, "pumped": false, "window": 0.2}
		game._start_crux()
		Input.action_press("use_tool")
		game._crux.holding = true
		game._crux.charge = 0.3
		look.hold()
		if not held:
			Input.action_release("use_tool")
		look.carry_on()
		check(game._crux.holding == held and (game._crux.charge > 0.0) == held, "a dyno %s" % ("still held under the Paused card goes on" if held else "let go under it is taken back"))
	Input.action_release("use_tool")
	game._phase = ClimbMinigame.Phase.CLIMB
	game._crux = {}
	game.state.pending = {}
	game.reaching = ClimbReach.new(0, "edge", "right")
	game._reach_action = "move_up"
	var ways := Settings.climb_moves
	Settings.climb_moves = Settings.ClimbMoves.REACH
	look.hold()
	look.carry_on()
	check(game.reaching == null, "and so is a reach")
	Settings.climb_moves = ways
	# Esc in the middle of a crux holds the game, as Start does.
	game.state.pending = {"kind": "timing", "name": "The slab", "window": 0.3, "row": 1, "cell": Vector2i(2, 1)}
	game._start_crux()
	game._crux_grace = 0.0
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	game._crux_input(esc)
	check(look.is_holding() and get_tree().paused, "Esc in a crux pauses")
	look.carry_on()
	look.queue_free()
	game.queue_free()


func test_play() -> void:
	for id: String in ["nutcracker", "snake_dike"]:
		seed(5)
		var game := _screen(id, 5)
		game._plan_moments()
		await get_tree().process_frame
		var bot := ClimbLiveBot.new(5)
		var t := 0.0
		while game.state.status == ClimbState.Status.CLIMBING and t < 240.0:
			bot.step(game, DT)
			game._process(DT)
			t += DT
			if int(t / DT) % 30 == 0:
				await get_tree().process_frame
		var s := game.state
		check(s.status == ClimbState.Status.TOPPED_OUT, "%s: topped out with the keys alone in %.0f s (%d throws stuck of %d, %d saves, %d falls, met %s)" % [id, t, s.stuck_throws, s.throws, s.saves, s.falls, bot.met])
		check(game.moments.handled > 0, "%s: the wall was alive on the way (%d)" % [id, game.moments.handled])
		bot.hold(game, [])
		game.queue_free()
		await get_tree().process_frame
