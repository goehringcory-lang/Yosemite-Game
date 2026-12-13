extends Node
## Headless test of the Camp 4 slacklines: the balance rules on each line,
## the warnings before a buck or a gust, flow, tricks and medals, the screen
## (picking a line, the six-pack of King Cobra for the first full walk of the
## Camp 4 line and only the first, best scores, the long line opening), the
## Slackliner's Feet perk, and the sign at Camp 4 that opens it all.
## Run: godot --headless --path . res://tests/slackline_test.tscn
## Exit code is the number of failed checks. Uses its own save file.

const DT := 1.0 / 60.0
const SWAN_SLAB := preload("res://data/routes/swan_slab.tres")
const KIT := {"climbing_shoes": 1, "chalk_bag": 1, "quickdraw": 5, "belay_device": 1}

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	SaveManager.save_path = "user://slackline_test_save.json"
	SaveManager.delete_save()
	Inventory.start_new_game()
	QuestLog.start_new_game()
	Perks.start_new_game()
	test_rules()
	test_gait()
	test_warnings()
	test_flow_and_tricks()
	test_static_tricks()
	test_medals()
	await test_screen()
	test_perk()
	await test_camp_4()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


## A steady hand: push against the lean, and against the way it's moving.
static func balance(state: SlacklineState) -> float:
	return clampf(-(state.lean * 2.5 + state.lean_speed * 0.8), -1.0, 1.0)


## Walks [param state] to the end with [param pilot] and returns the status.
## [param tricks] starts every trick it can.
static func run(state: SlacklineState, pilot: Callable, tricks := false) -> int:
	for i in int(200.0 / DT):
		if tricks and state.can_trick():
			state.start_trick()
		state.step(DT, pilot.call(state))
		if state.status != SlacklineState.Status.WALKING:
			break
	return state.status


## Feet: planted, hip-centred, one swinging, in step with the walk.
func test_gait() -> void:
	var g := SlackGait.new(20.0, 22.0)
	check(is_equal_approx(g.step_time(), 22.0 * SlackGait.STRIDE / 20.0), "a step takes the time the body needs for one stride")
	# over one steady step the hip covers exactly one stride
	var covered := 0.0
	var dt := 1.0 / 240.0
	var t := 0.0
	while t < g.step_time() - dt * 0.5:
		covered += g.drive(dt, 0.0, true) * dt / 22.0 * 20.0
		t += dt
	check(absf(covered - SlackGait.STRIDE) < 0.02, "a step carries the body one stride (%.3f m)" % covered)
	g = SlackGait.new(20.0, 22.0)
	check(absf(float(g.foot(0).along) + float(g.foot(1).along)) < 0.001, "at rest the hip is centred between the feet")
	check(is_equal_approx(float(g.foot(0).load) + float(g.foot(1).load), 1.0), "all your weight is on the feet")
	var apart_min := 9.0
	var apart_max := 0.0
	var lifted := false
	var always_loaded := true
	var skating := 0.0
	var prev_world := {}
	var body := 0.0
	var planted: Array[int] = []
	for i in 600:
		var m := g.drive(1.0 / 60.0, 0.0, true)
		body += m / 60.0 / 22.0 * 20.0
		for e in g.take_events():
			if e.kind == "plant":
				planted.append(int(e.foot))
		var a: float = g.foot(0).along
		var b: float = g.foot(1).along
		apart_min = minf(apart_min, absf(a - b))
		apart_max = maxf(apart_max, absf(a - b))
		lifted = lifted or float(g.foot(0).lift) > 0.9
		always_loaded = always_loaded and absf(float(g.foot(0).load) + float(g.foot(1).load) - 1.0) < 0.001
		# a foot that carries weight and isn't swinging stays put in the world
		for f in 2:
			var ft: Dictionary = g.foot(f)
			if g.swing == f:
				prev_world.erase(f)
			elif float(ft.lift) == 0.0:
				var world: float = body + float(ft.along)
				if prev_world.has(f) and prev_world[f].swing == g.swing:
					skating = maxf(skating, absf(world - float(prev_world[f].world)))
				prev_world[f] = {"world": world, "swing": g.swing}
	check(apart_max <= SlackGait.STRIDE * 2.01 and apart_min < 0.1, "the feet pass each other along the line (%.2f..%.2f m apart)" % [apart_min, apart_max])
	check(lifted and always_loaded, "each foot lifts clear, and the weight always adds up")
	check(skating < 0.01, "a planted foot doesn't skate on the webbing (%.3f m)" % skating)
	check(planted.size() >= 8 and planted[0] != planted[1], "feet plant in turn (%d plants)" % planted.size())
	# balance sets the pace; a stall freezes the step
	var calm := SlackGait.new()
	var wobbly := SlackGait.new()
	for i in 120:
		calm.drive(1.0 / 60.0, 0.0, true)
		wobbly.drive(1.0 / 60.0, 0.5, true)
	check(wobbly.step_pace < calm.step_pace * 0.8, "leaning toward the edge slows you (%.2f vs %.2f)" % [wobbly.step_pace, calm.step_pace])
	var held := SlackGait.new()
	held.p = 0.5
	held.drive(0.1, 0.7, false)
	check(held.mode == SlackGait.Mode.HOVER and is_equal_approx(held.p, 0.5), "a stall mid-step hovers the foot over the line")
	held.p = 0.95
	held.drive(0.1, 0.7, false)
	check(held.mode == SlackGait.Mode.SETTLE, "and between steps you just settle")
	# the state drives it: wobbling makes you timid, and you can step back
	var s := SlacklineState.new(5, "camp4")
	for i in 240:
		s.step(DT, balance(s))
	check(s.gait.steps >= 4 and s.progress > 0.05, "a walk takes steps (%d)" % s.gait.steps)
	var at := s.progress
	var pts := s.score
	for i in 120:
		s.step(DT, balance(s), true)
	check(s.progress < at and s.backing, "holding back walks you backwards")
	var back_pts := s.score
	var edge := s.progress
	for i in 600:
		s.step(DT, balance(s))
		if s.progress > at or s.status != SlacklineState.Status.WALKING:
			break
	check(s.score - back_pts < 90 or s.progress < at + 0.01, "ground you've already covered scores nothing twice")
	check(back_pts >= pts - 1, "stepping back doesn't cost points")
	check(edge >= 0.0, "you can't go back past the tree")
	var tree := SlacklineState.new(6, "short")
	for i in 600:
		tree.step(DT, balance(tree), true)
	check(tree.progress == 0.0 and tree.status == SlacklineState.Status.WALKING, "at the first tree there's no going back")


func test_rules() -> void:
	var idle := SlacklineState.new(1)
	check(run(idle, func(_s: SlacklineState) -> float: return 0.0) == SlacklineState.Status.FELL, "hands off, you fall")
	check(idle.progress < 0.5 and absf(idle.lean) == 1.0 and idle.fell_to != 0, "and early, off to one side (%d%%)" % idle.percent())
	var wrong := SlacklineState.new(2)
	check(run(wrong, func(s: SlacklineState) -> float: return signf(s.lean)) == SlacklineState.Status.FELL, "leaning into the tip throws you off faster")
	for l: Dictionary in SlacklineState.LINES:
		var wins := 0
		for seed in 20:
			var s := SlacklineState.new(seed, l.id)
			if run(s, balance) == SlacklineState.Status.WALKED:
				wins += 1
		check(wins == 20, "a steady hand walks %s every time (%d/20)" % [l.name, wins])
	var times := []
	for l: Dictionary in SlacklineState.LINES:
		var timed := SlacklineState.new(3, l.id)
		run(timed, balance)
		times.append(timed.time)
		check(timed.time >= float(l.walk_time) and timed.time < float(l.walk_time) * 2.0, "%s takes about %d seconds (%.1f)" % [l.name, int(l.walk_time), timed.time])
	check(times[0] < times[1] and times[1] < times[2], "each line is longer than the last")
	check(is_equal_approx(SlacklineState.new(4).sag(), 0.0), "the line doesn't sag at the tree")
	check(SlacklineState.line_by_id("nope").id == "camp4", "an unknown line is the Camp 4 line")


func test_warnings() -> void:
	# a buck is felt coming, on the side it throws you
	var s := SlacklineState.new(5)
	s.progress = 0.3
	var seen := {}
	for i in int(20.0 / DT):
		var w := s.warning()
		s.step(DT, balance(s))
		for e in s.take_events():
			if e.kind == "buck" and not w.is_empty() and w.kind == "buck":
				seen[w.side == e.side] = true
		if s.status != SlacklineState.Status.WALKING:
			break
	check(seen.get(true, false) and not seen.get(false, false), "every buck is warned of, on the side it throws you")
	# only the long line gusts
	var calm := SlacklineState.new(6, "camp4")
	var windy := SlacklineState.new(6, "long")
	var gusts := [0, 0]
	for st in [calm, windy]:
		st.progress = 0.2
		for i in int(30.0 / DT):
			st.step(DT, balance(st))
			for e in st.take_events():
				if e.kind == "gust":
					gusts[0 if st == calm else 1] += 1
			if st.status != SlacklineState.Status.WALKING:
				break
	check(gusts[0] == 0 and gusts[1] >= 2, "the wind blows on the long line only (%d gusts in 30 s)" % gusts[1])
	# leaning into a warned buck before it lands keeps you steadier
	var met := _buck_test(true)
	var ignored := _buck_test(false)
	check(met < ignored, "meeting a buck you were warned of keeps you steadier (%.2f vs %.2f)" % [met, ignored])


## How far a hard buck throws you, with or without leaning into it early.
func _buck_test(meet: bool) -> float:
	var s := SlacklineState.new(7)
	s.progress = 0.5
	s.lean = 0.0
	s.lean_speed = 0.0
	s._buck_side = 1.0
	s._buck_kick = 1.2
	s._next_buck = SlacklineState.BUCK_WARN
	var worst := 0.0
	for i in int(1.2 / DT):
		var push := balance(s)
		var w := s.warning()
		# the last moments before it lands: lean against it
		if meet and not w.is_empty() and float(w.t) > 0.6:
			push = -1.0
		s.step(DT, push)
		worst = maxf(worst, absf(s.lean))
	return worst


func test_flow_and_tricks() -> void:
	var s := SlacklineState.new(8, "short")
	check(s.flow() == 1, "flow starts at x1")
	s.steady_time = SlacklineState.FLOW_STEPS[0]
	check(s.flow() == 2, "steady for a while: x2")
	s.steady_time = SlacklineState.FLOW_STEPS[1]
	check(s.flow() == 3, "and longer: x3")
	s.lean = SlacklineState.STEADY_LEAN + 0.05
	s._score_balance(DT)
	check(s.flow() == 1 and s.wobbles == 1, "a wobble starts flow over")
	# tricks need you steady, and some way along
	var t := SlacklineState.new(9, "camp4")
	check(not t.start_trick(), "no trick on the first steps")
	t.progress = 0.3
	t.lean = SlacklineState.CENTER + 0.05
	check(not t.start_trick(), "no trick while you're wobbling")
	t.lean = 0.0
	t.lean_speed = 0.0
	t.steady_time = SlacklineState.FLOW_STEPS[0]
	check(t.start_trick() and t.trick.id == "drop_knee", "steady: the first trick is a drop knee")
	var at := t.progress
	while not t.trick.is_empty():
		t.step(DT, balance(t))
	check(is_equal_approx(t.progress, at), "you don't walk on during a trick")
	check(t.tricks_landed == 1 and t.trick_points == 150 * 2, "landed at x2 flow: %d points" % t.trick_points)
	check(not t.can_trick(), "a rest before the next")
	var events := t.take_events().map(func(e: Dictionary) -> String: return e.kind)
	check("trick" in events, "landing a trick is an event")
	# bailing a trick when you wobble
	var b := SlacklineState.new(10, "camp4")
	b.progress = 0.3
	b.lean = 0.0
	b.lean_speed = 0.0
	b.start_trick()
	b.lean = SlacklineState.STEADY_LEAN + 0.02
	b.step(DT, 0.0)
	check(b.trick.is_empty() and b.tricks_landed == 0 and b.next_trick == 0, "wobble mid-trick and you bail it")
	# spacing: tricks can't be strung forever
	var most := 0
	for seed in 10:
		var r := SlacklineState.new(seed, "camp4")
		run(r, balance, true)
		most = maxi(most, r.tricks_landed)
	check(most > 2 and most <= int(1.0 / SlacklineState.TRICK_SPACING) + 1, "a line holds a handful of tricks, not endless ones (%d)" % most)


## One trick on a fresh state, attempted by [param pilot] from a calm start.
## Returns true if it landed.
static func try_trick(id: String, line_id: String, seed: int, pilot: Callable) -> bool:
	var s := SlacklineState.new(seed, line_id)
	s.progress = 0.3
	s.lean = 0.0
	s.lean_speed = 0.0
	s.steady_time = 0.0
	for i in SlacklineState.TRICKS.size():
		if SlacklineState.TRICKS[s.next_trick % SlacklineState.TRICKS.size()].id == id:
			break
		s.next_trick += 1
	if not s.start_trick():
		return false
	for i in int(6.0 / DT):
		s.step(DT, pilot.call(s))
		if s.trick.is_empty() or s.status != SlacklineState.Status.WALKING:
			break
	return s.tricks_landed == 1


func test_static_tricks() -> void:
	# the dynamic tricks (bounces, jumps, surf) have their own test and keys
	var tricks := SlacklineState.TRICKS.filter(func(t: Dictionary) -> bool: return str(t.get("kind", "static")) != "dynamic")
	var ids := tricks.map(func(t: Dictionary) -> String: return t.id)
	check(ids.size() >= 9 and ids.size() == ids.duplicate().filter(func(i: String) -> bool: return ids.count(i) == 1).size(), "nine or more tricks, none repeated (%d)" % ids.size())
	for want in ["drop_knee", "sit", "one_foot", "foot_plant", "kneel_free", "buddha", "exposure", "lie_down"]:
		check(want in ids, "the trick list has %s" % want)
	var all_ok := true
	for t: Dictionary in tricks:
		if str(t.get("kind", "")) != "static" or not t.has("pose") or float(t.time) <= 0.0 or int(t.points) <= 0:
			all_ok = false
	check(all_ok, "every trick says what kind it is and which pose it wears")
	# a steady pilot lands every trick on the short line... except the ones that need height
	for t: Dictionary in tricks:
		var line := "camp4" if int(t.get("min_meters", 0)) > 10 else "short"
		var wins := 0
		for seed in 10:
			if try_trick(t.id, line, seed, balance):
				wins += 1
		check(wins >= 7, "%s lands for a steady hand (%d/10)" % [t.name, wins])
	# harder tricks ask more: a half-hearted pilot (weaker pushes) loses the hard ones first
	var lazy := func(s: SlacklineState) -> float: return balance(s) * 0.3
	var easy := 0
	var hard := 0
	for seed in 20:
		if try_trick("drop_knee", "camp4", seed, lazy):
			easy += 1
		if try_trick("lie_down", "camp4", seed, lazy):
			hard += 1
	check(easy > hard, "a drop knee is easier to hold than lying down (%d vs %d of 20)" % [easy, hard])
	var by_points := tricks.duplicate()
	by_points.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.points) < int(b.points))
	check(by_points[0].id == "drop_knee" and by_points[-1].id == "lie_down", "the drop knee pays least and lying down most")
	# some tricks want a high line
	var lo := SlacklineState.new(1, "short")
	lo.progress = 0.3
	for i in tricks.size():
		check(lo.next_trick_info().get("min_meters", 0) <= 10, "the short line never picks a trick that needs height (%s)" % lo.next_trick_info().id)
		lo.pick_trick(1)
	var hi := SlacklineState.new(1, "long")
	var seen := {}
	for i in tricks.size():
		seen[hi.next_trick_info().id] = true
		hi.pick_trick(1)
	check(seen.size() == tricks.size(), "the long line offers every trick (%d)" % seen.size())
	# up and down choose the trick, in both directions, and start_trick does the chosen one
	var pick := SlacklineState.new(2, "camp4")
	var first := str(pick.next_trick_info().id)
	var second := str(pick.pick_trick(1).id)
	check(second != first and str(pick.pick_trick(-1).id) == first, "picking steps forward and back through the tricks")
	pick.pick_trick(-1)
	var last_id := str(pick.next_trick_info().id)
	check(last_id == str(tricks[-1].id), "picking backward from the first wraps to the last")
	pick.progress = 0.3
	check(pick.start_trick() and str(pick.trick.id) == last_id, "E does the trick you picked")
	# the same trick twice running pays less
	var rep := SlacklineState.new(3, "camp4")
	rep.progress = 0.3
	rep.steady_time = 0.0
	rep.start_trick()
	while not rep.trick.is_empty():
		rep.step(DT, balance(rep))
	var first_pay := rep.trick_points
	rep._trick_rest = 0.0
	rep._trick_from = 0.0
	rep.next_trick = 0
	rep.progress = 0.4
	rep.take_events()
	var flow_now := rep.flow()
	rep.start_trick()
	while not rep.trick.is_empty():
		rep.step(DT, balance(rep))
	var again := rep.trick_points - first_pay
	var paid := rep.take_events().filter(func(e: Dictionary) -> bool: return e.kind == "trick")
	check(rep.tricks_landed == 2 and not paid.is_empty() and paid[-1].repeat and again <= int(150 * SlacklineState.REPEAT_PAYS) * maxi(flow_now, rep.flow()),
		"landing the same trick again pays less (%d then %d)" % [first_pay, again])
	# every pose is something to draw, and starts and ends standing
	for t: Dictionary in tricks:
		var id := str(t.id)
		var mid := SlackTrickPoses.pose(id, 0.5)
		var start := SlackTrickPoses.pose(id, 0.0)
		var end := SlackTrickPoses.pose(id, 1.0)
		check(not mid.is_empty() and not SlackTrickPoses.held(id, 0.5, 0.0).is_empty(), "%s has a pose" % id)
		check(is_equal_approx(float(start.drop), 0.0) and is_equal_approx(float(end.drop), 0.0) and SlackTrickPoses.envelope(0.0) == 0.0 and SlackTrickPoses.envelope(1.0) == 0.0 and SlackTrickPoses.envelope(0.5) == 1.0,
			"%s eases in from standing and out again" % id)
	var sit := SlackTrickPoses.pose("buddha", 0.5)
	check(float(sit.drop) > 18.0, "a Buddha sit rests on the line, well below standing")
	check(float(SlackTrickPoses.pose("lie_down", 0.7).roll) > 1.2, "lying down rolls the body flat")
	check(float(SlackTrickPoses.pose("lie_down", 0.0).roll) == 0.0, "and starts upright")
	var turned := SlackTrickPoses.pose("turnaround", 0.8)
	check(float(turned.yaw) < -0.5, "a turnaround ends facing the other way")


func test_medals() -> void:
	var l := SlacklineState.line_by_id("camp4")
	check(SlacklineState.medal_for(l, 99999, false) == 0, "no medal without crossing")
	check(SlacklineState.medal_for(l, 0, true) == 1, "crossing is bronze")
	check(SlacklineState.medal_for(l, l.silver, true) == 2 and SlacklineState.medal_for(l, l.gold, true) == 3, "silver and gold by score")
	for line: Dictionary in SlacklineState.LINES:
		var plain := 0
		var trick := 0
		for seed in 10:
			var a := SlacklineState.new(seed, line.id)
			run(a, balance)
			plain = maxi(plain, a.medal())
			var b := SlacklineState.new(seed, line.id)
			run(b, balance, true)
			trick = maxi(trick, b.medal())
		check(plain < 3 and trick == 3, "%s: steady walking alone isn't gold, tricks with flow are (%d, %d)" % [line.name, plain, trick])


func test_screen() -> void:
	var before := Inventory.count("king_cobra")
	var screen: SlacklineMinigame = load("res://scripts/slackline/slackline_minigame.gd").new()
	screen.setup(7)
	get_tree().root.add_child(screen)
	await get_tree().process_frame
	check(not screen.walked and screen.attempts == 0 and screen._phase == SlacklineMinigame.Phase.SELECT, "the screen opens on the line picker")
	check(SlacklineState.LINES[screen._chosen].id == "short", "it offers the short line first")
	check(not SlacklineMinigame.is_open("long") and not screen.begin("long"), "the long line isn't strung yet")
	check(screen.begin("camp4") and screen._phase == SlacklineMinigame.Phase.READY, "picking the Camp 4 line steps you on")
	screen.go()
	await _walk(screen)
	check(screen.walked and screen.won_prize and screen.prize_now, "walking the whole line wins")
	check(Inventory.count("king_cobra") == before + 6, "a six-pack of King Cobra (%d)" % (Inventory.count("king_cobra") - before))
	check(QuestLog.is_unlocked(SlacklineMinigame.WON), "and it's remembered in the save")
	check(screen._phase == SlacklineMinigame.Phase.RESULT and screen.last_medal >= 1, "the results card shows a medal")
	check(screen._result.has("detail") and screen._result.has("best_before") and screen._best_before == 0, "the results card carries the trick summary and the earlier best")
	check(screen.state.tricks_landed == 0 or screen._trick_summary().contains(" x"), "the tricks landed are listed by name")
	check(Lessons.text_for("slackline", "lean").contains("/"), "the lean lesson names both keys")
	check(SlacklineMinigame.best_for("camp4") == screen.state.score and screen.new_best, "the score is kept as the best (%d)" % SlacklineMinigame.best_for("camp4"))
	check(SlacklineMinigame.medal_for("camp4") == screen.last_medal, "and the medal")
	check(SlacklineMinigame.is_open("long"), "the long line opens")
	check(Perks.stat("slackline_crossings") == 1, "the crossing is counted")
	screen.begin("camp4")
	screen.go()
	await _walk(screen)
	check(Inventory.count("king_cobra") == before + 6 and not screen.prize_now, "walking it again doesn't give another six-pack")
	# a worse walk doesn't lower the best
	var best := SlacklineMinigame.best_for("camp4")
	screen.begin("camp4")
	screen.go()
	screen._process(DT)
	Input.action_press("ui_cancel")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	screen._input(esc)
	Input.action_release("ui_cancel")
	check(screen.state.status == SlacklineState.Status.FELL, "Esc steps off the line")
	for i in 120:
		screen._process(DT)
	check(screen._phase == SlacklineMinigame.Phase.RESULT and screen.last_medal == 0, "stepping off is no medal")
	check(SlacklineMinigame.best_for("camp4") == best, "and doesn't touch the best")
	var result := [null]
	screen.finished.connect(func(walked: bool) -> void: result[0] = walked)
	check(screen.minutes() == 3 * SlacklineMinigame.MINUTES_PER_WALK, "three walks took %d minutes" % screen.minutes())
	screen.leave()
	check(result[0] == true, "leaving reports the line walked")
	await get_tree().process_frame

	var again: SlacklineMinigame = load("res://scripts/slackline/slackline_minigame.gd").new()
	get_tree().root.add_child(again)
	await get_tree().process_frame
	check(again.walked, "next visit, the line's already been walked")
	check(again.begin("long"), "and the long line can be walked")
	again.leave()
	await get_tree().process_frame


## Walks the screen's line with a steady hand, the way the screen does each
## frame, until the walk ends.
func _walk(screen: SlacklineMinigame) -> void:
	var s := screen.state
	for i in int(200.0 / DT):
		if s.can_trick():
			s.start_trick()
		s.step(DT, balance(s))
		for e in s.take_events():
			screen._on_event(e)
		if s.status != SlacklineState.Status.WALKING:
			break
	await get_tree().process_frame


func test_perk() -> void:
	var swan := ClimbState.new(SWAN_SLAB, 2, 7, KIT)
	var costs := _slab_costs(swan)
	Perks.note("slackline_crossings", 5 - Perks.stat("slackline_crossings") - 1)
	check(not Perks.has("slackliners_feet"), "4 crossings isn't enough for Slackliner's Feet")
	Perks.note("slackline_crossings")
	check(Perks.has("slackliners_feet"), "the 5th crossing earns Slackliner's Feet")
	var after := _slab_costs(ClimbState.new(SWAN_SLAB, 2, 7, KIT))
	var ok := true
	for i in costs.size():
		ok = ok and after[i] == maxi(costs[i] - 1, 1)
	check(ok and not costs.is_empty(), "Slackliner's Feet: slab moves cost 1 less (%s, was %s)" % [after, costs])
	check(not Perks.record("slackline_best_short", 0) and Perks.record("slackline_best_short", 10) and not Perks.record("slackline_best_short", 5),
		"Perks.record keeps the highest")


## What each hold on the first rows of [param state]'s pitch costs.
func _slab_costs(state: ClimbState) -> Array[int]:
	var out: Array[int] = []
	for r in range(1, 4):
		for c in 5:
			if not state.hold_at(r, c).is_empty():
				out.append(state.move_cost(r, c))
	return out


func test_camp_4() -> void:
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	GameClock.paused = true
	world._enter_region("yosemite_village", "camp_4")
	await get_tree().process_frame
	var spot: Node = world.region.find_child("SlacklineInfo", true, false)
	check(spot is SlacklineSpot, "the Camp 4 slackline can be walked")
	if spot is SlacklineSpot:
		check(spot.title == "Slackline" and "Camp 4" in spot.text, "and it keeps its sign")
		check(spot.get_prompt() == "Walk: Slackline", "the prompt says so")
	var lines: PackedStringArray = load("res://data/characters/visitors/visitor_dirtbag.tres").idle_lines
	check(Array(lines).any(func(l: String) -> bool: return "six-pack" in l), "a Camp 4 climber mentions the six-pack")
	world.queue_free()
	await get_tree().process_frame
