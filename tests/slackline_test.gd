extends Node
## Headless test of the Camp 4 slacklines: the balance (a body tipping on a
## webbing that swings), soft knees, the warning before a gust, flow, the
## poses you hold, push further and stand up out of, medals, the screen and its
## keys (picking a line, the six-pack of King Cobra for the first full walk of the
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
	test_webbing_swings()
	test_gait()
	test_gusts()
	test_flow()
	test_poses()
	test_pushing_on()
	test_medals()
	test_catching()
	test_bets()
	await test_screen()
	await test_keys()
	test_perk()
	await test_camp_4()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


## A steady hand: push against the lean, and against the way it's moving.
static func balance(state: SlacklineState) -> float:
	return clampf(-(state.lean * 2.5 + state.lean_speed * 0.8), -1.0, 1.0)


## A state halfway along with everything still and flow at x1.
static func calm(seed := 1, line_id := "camp4") -> SlacklineState:
	var s := SlacklineState.new(seed, line_id)
	s.progress = 0.4
	s.lean = 0.0
	s.lean_speed = 0.0
	return s


## Steps [param s] on for [param seconds] with a steady hand.
static func hold(s: SlacklineState, seconds: float, walk := 0.0, down := false) -> void:
	for i in int(seconds / DT):
		s.step(DT, balance(s), walk, down)


## Waits for the pose [param s] is in to stick. False if it's lost first.
static func stick(s: SlacklineState) -> bool:
	for i in int(6.0 / DT):
		if s.stuck or not s.posing():
			break
		s.step(DT, balance(s), 0.0)
	return s.stuck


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
	# the state drives it: you step when you choose to
	var s := SlacklineState.new(5, "camp4")
	hold(s, 2.0)
	check(s.progress == 0.0 and s.gait.steps == 0, "you stand still until you step")
	hold(s, 4.0, 1.0)
	check(s.gait.steps >= 4 and s.progress > 0.05, "a walk takes steps (%d)" % s.gait.steps)
	var at := s.progress
	hold(s, 1.0)
	check(is_equal_approx(s.progress, at) and not s.walking, "let go and you stop")
	hold(s, 1.0, 1.0, true)
	check(s.progress - at < 0.01, "you can't step with your knees soft")


func test_rules() -> void:
	for l: Dictionary in SlacklineState.LINES:
		var idle := SlacklineState.new(1, l.id)
		for i in int(60.0 / DT):
			idle.step(DT, 0.0, 1.0)
		check(idle.status == SlacklineState.Status.FELL and absf(idle.lean) == 1.0 and idle.fell_to != 0 and idle.time > 2.0,
			"hands off on %s, you tip and fall (after %.1f s)" % [l.name, idle.time])
	var wrong := SlacklineState.new(2)
	for i in int(20.0 / DT):
		wrong.step(DT, signf(wrong.lean), 1.0)
	check(wrong.status == SlacklineState.Status.FELL and wrong.time < 5.0, "leaning into the tip throws you off faster (%.1f s)" % wrong.time)
	# somebody with ordinary hands, a beat late
	var times := []
	for l: Dictionary in SlacklineState.LINES:
		var wins := 0
		var took := 0.0
		for seed in 12:
			var s := SlacklineState.new(seed, l.id)
			SlackPilot.new(seed).walk(s)
			if s.status == SlacklineState.Status.WALKED:
				wins += 1
				took += s.time
		check(wins >= 11, "ordinary hands walk %s (%d/12)" % [l.name, wins])
		times.append(took / maxf(wins, 1.0))
		check(times[-1] >= float(l.walk_time) * 0.9 and times[-1] < float(l.walk_time) * 2.2, "%s takes about %d seconds (%.1f)" % [l.name, int(l.walk_time), times[-1]])
	check(times[0] < times[1] and times[1] < times[2], "each line is longer than the last")
	# slow hands: fine on the short line, not on the long one
	var falls := {}
	for id in ["short", "long"]:
		falls[id] = 0
		for seed in 12:
			var s := SlacklineState.new(seed, id)
			var slow := SlackPilot.new(seed)
			slow.delay = 0.3
			slow.slack = 0.2
			slow.clumsy = 0.12
			slow.walk(s)
			if s.status == SlacklineState.Status.FELL:
				falls[id] += 1
	check(falls.short < falls.long and falls.short <= 5, "slow hands fall off the long line far more than the short one (%d and %d of 12)" % [falls.short, falls.long])
	check(is_equal_approx(SlacklineState.new(4).sag(), 0.0), "the line doesn't sag at the tree")
	check(SlacklineState.line_by_id("nope").id == "camp4", "an unknown line is the Camp 4 line")
	# the rules don't depend on how fast the screen draws
	var a := calm(3)
	var b := calm(3)
	a.lean = 0.2
	b.lean = 0.2
	for i in 60:
		a.step(1.0 / 60.0, 0.0, 0.0)
	for i in 30:
		b.step(1.0 / 30.0, 0.0, 0.0)
	check(absf(a.lean - b.lean) < 0.02, "it tips the same at 60 frames a second and at 30 (%.3f, %.3f)" % [a.lean, b.lean])


## The heart of it: the line is alive under your feet, and pushes back.
func test_webbing_swings() -> void:
	var s := calm(1)
	for i in 12:
		s.step(DT, 1.0, 0.0)
	check(s.lean > 0.0 and s.sway < 0.0, "push right and you go right, the webbing goes left (%.2f, %.2f)" % [s.lean, s.sway])
	# let go: it swings through the middle and back, dying away
	var swung := calm(1)
	swung.sway = 0.8
	var crossed := 0
	var side := 1.0
	var late := 0.0
	for i in int(8.0 / DT):
		swung.step(DT, balance(swung), 0.0)
		if signf(swung.sway) != side and absf(swung.sway) > 0.02:
			side = signf(swung.sway)
			crossed += 1
		if i > int(6.0 / DT):
			late = maxf(late, absf(swung.sway))
	check(crossed >= 2 and late < 0.4, "a swinging line crosses the middle and dies down (%d times, %.2f left)" % [crossed, late])
	# a swinging line moves the body
	var moved := calm(1)
	moved.sway = 1.0
	var most := 0.0
	for i in 60:
		moved.step(DT, 0.0, 0.0)
		most = maxf(most, absf(moved.lean))
	check(most > 0.05, "and it tips whoever is standing on it (%.2f)" % most)
	# soft knees
	var stiff := calm(1)
	var soft := calm(1)
	for st in [stiff, soft]:
		st.sway = 0.9
		hold(st, 1.2, 0.0, st == soft)
	check(absf(soft.sway) + absf(soft.sway_speed) * 0.2 < (absf(stiff.sway) + absf(stiff.sway_speed) * 0.2) * 0.5, "soft knees quiet the line")
	var tall := calm(1)
	var low := calm(1)
	hold(low, 0.5, 0.0, true)
	for st in [tall, low]:
		st.lean = 0.4
		st.lean_speed = 0.0
		st.sway = 0.0
		st.sway_speed = 0.0
		for i in 40:
			st.step(DT, 0.0, 0.0, st == low)
	check(low.lean < tall.lean, "and slow a tip (%.2f vs %.2f)" % [low.lean, tall.lean])
	# each step sets it going
	var walk := SlacklineState.new(2, "camp4")
	walk.progress = 0.3
	var steps := 0
	var swing := 0.0
	for i in int(6.0 / DT):
		walk.step(DT, balance(walk), 1.0)
		swing = maxf(swing, absf(walk.sway))
		for e in walk.take_events():
			if e.kind == "step":
				steps += 1
	check(steps >= 4 and swing > 0.1, "every step sets the line swinging (%d steps, %.2f)" % [steps, swing])
	# riding a big swing pays
	var ride := calm(3, "long")
	var rides := 0
	for i in int(10.0 / DT):
		ride.sway_speed += signf(ride.sway_speed) * 2.4 * DT
		ride.lean *= 0.9
		ride.step(DT, 0.0, 0.0)
		for e in ride.take_events():
			if e.kind == "ride":
				rides += 1
	check(rides > 0 and rides <= SlacklineState.RIDE_MAX and ride.trick_points > 0, "riding a big swing side to side pays (%d)" % rides)


func test_gusts() -> void:
	var counts := {}
	for id in ["camp4", "long"]:
		var s := SlacklineState.new(6, id)
		s.progress = 0.2
		counts[id] = 0
		for i in int(30.0 / DT):
			var w := s.warning()
			s.step(DT, balance(s), 0.0)
			for e in s.take_events():
				if e.kind == "gust":
					counts[id] += 1
					if w.is_empty() or w.side != e.side:
						check(false, "every gust is warned of, on the side it blows")
	check(counts.camp4 == 0 and counts.long >= 2, "the wind blows on the long line only (%d gusts in 30 s)" % counts.long)
	var s := calm(7, "long")
	s._gust_side = 1.0
	s._gust_left = 1.0
	s._next_gust = 99.0
	for i in 40:
		s.step(DT, 0.0, 0.0)
	check(s.lean > 0.05, "a gust from the left tips you right (%.2f)" % s.lean)


func test_flow() -> void:
	var s := SlacklineState.new(8, "short")
	check(s.flow() == 1, "flow starts at x1")
	s.steady_time = SlacklineState.FLOW_STEPS[0]
	check(s.flow() == 2, "steady for a while: x2")
	s.steady_time = SlacklineState.FLOW_STEPS[1]
	check(s.flow() == 3, "and longer: x3")
	s.lean = SlacklineState.STEADY_LEAN + 0.05
	s._score_balance(DT)
	check(s.flow() == 2 and s.wobbles == 1, "a wobble knocks flow down a step")
	s.lean = 0.0
	s._score_balance(DT)
	s.lean = SlacklineState.STEADY_LEAN + 0.05
	s._score_balance(DT)
	check(s.flow() == 1, "and another starts it over")
	var still := calm(9)
	hold(still, 5.0)
	check(still.flow() == 1, "standing about doesn't build it")
	var near := calm(10)
	near.lean = SlacklineState.EDGE + 0.03
	near.step(DT, -1.0, 0.0)
	near.take_events()
	hold(near, 2.0)
	check(near.close_calls == 1 and near.score >= SlacklineState.CLOSE_CALL_POINTS, "saving yourself at the edge is a close call, and pays")


## Poses: struck when steady, held till they stick, and yours once you stand
## up again.
func test_poses() -> void:
	var t := SlacklineState.new(9, "camp4")
	check(not t.start_trick(), "no pose on the first steps")
	t.progress = 0.3
	t.lean = SlacklineState.CENTER + 0.05
	check(not t.start_trick(), "or while you're wobbling")
	# what you're doing picks the pose
	check(SlacklineState.chain_for(1.0, false) == "stand" and SlacklineState.chain_for(0.0, true) == "low" and SlacklineState.chain_for(0.0, false) == "turn",
		"stepping, crouching and standing still each lead to their own poses")
	var firsts := {}
	for c in ["stand", "low", "turn"]:
		firsts[t.pose_at(c, 0).id] = true
	check(firsts.has("one_foot") and firsts.has("drop_knee") and firsts.has("exposure"), "a flamingo, a drop knee, an exposure turn %s" % [firsts.keys()])
	var s := calm(2)
	s.steady_time = SlacklineState.FLOW_STEPS[0]
	var at := s.progress
	check(s.start_trick("low") and s.trick.id == "drop_knee" and not s.stuck, "steady: down you go")
	check(stick(s), "hold it and it sticks")
	check(s.pot == 100 * 2 and s.trick_points == 0, "the points go in the pot, at x2 flow (%d)" % s.pot)
	hold(s, 0.3, 1.0)
	check(is_equal_approx(s.progress, at), "you don't walk on in a pose")
	check(s.stand_up() and not s.posing() and s.trick_points == 200 and s.tricks_landed == 1, "stand up and they're yours (%d)" % s.trick_points)
	check(s.take_events().any(func(e: Dictionary) -> bool: return e.kind == "trick" and e.points == 200), "and it's an event")
	check(not s.can_trick(), "a rest, and a few steps, before the next")
	# standing up too soon keeps nothing but costs nothing
	var soon := calm(3)
	soon.start_trick("low")
	soon.step(DT, 0.0, 0.0)
	soon.stand_up()
	check(soon.trick_points == 0 and soon.tricks_landed == 0 and not soon.posing(), "standing up before it sticks is no trick")
	# losing it loses the pot
	var lost := calm(4)
	lost.start_trick("low")
	stick(lost)
	var pot := lost.pot
	lost.take_events()
	lost.lean = SlacklineState.POSE_LIMIT + 0.02
	lost.step(DT, 0.0, 0.0)
	check(lost.trick_points == 0 and not lost.posing() and lost.take_events().any(func(e: Dictionary) -> bool: return e.kind == "trick_fail" and e.lost == pot),
		"wobble out of it and the pot is gone (%d)" % pot)
	# the same again pays less
	var rep := calm(5)
	for i in 2:
		rep._trick_rest = 0.0
		rep._trick_from = 0.0
		rep.steady_time = 0.0
		rep.lean = 0.0
		rep.lean_speed = 0.0
		rep.start_trick("low")
		stick(rep)
		rep.stand_up()
	check(rep.tricks_landed == 2 and rep.trick_points == 150, "the same pose twice pays half the second time (%d)" % rep.trick_points)
	# every pose can be held, from the start of its own chain
	for pose: Dictionary in SlacklineState.TRICKS:
		if str(pose.kind) != "static":
			continue
		var wins := 0
		for seed in 8:
			var p := calm(seed, "camp4")
			p._enter(pose)
			if stick(p):
				wins += 1
		check(wins >= 6, "%s holds for a steady hand (%d/8)" % [pose.name, wins])
		check(not SlackTrickPoses.held(pose.id, 1.0, 0.0, SlackBalance.new().pose()).is_empty(), "and %s has a look" % str(pose.name).to_lower())
	check(SlackTrickPoses.held("nope", 1.0, 0.0, {}).is_empty(), "an unknown pose has none")


## E again pushes a stuck pose further, for more, with more to lose.
func test_pushing_on() -> void:
	var s := calm(2)
	s.start_trick("stand")
	check(s.push_on() and s.trick.id == "one_foot", "pressed early, it waits for the pose to stick")
	for i in int(3.0 / DT):
		s.step(DT, balance(s), 0.0)
		if s.trick.get("id", "") == "foot_plant":
			break
	check(s.trick.id == "foot_plant" and s.chain.size() == 1, "then goes on to the next: a tree pose")
	stick(s)
	check(s.push_on() and s.trick.id == "handstand", "and on up into a handstand")
	check(stick(s) and s.next_pose().is_empty() and not s.push_on(), "as far as it goes")
	var pot := s.pot
	s.stand_up()
	check(s.trick_points == int(round(pot * 1.5)) and s.tricks_landed == 3, "three deep pays half as much again (%d from %d)" % [s.trick_points, pot])
	check(calm(1, "short").pose_at("stand", 2).is_empty(), "nobody does handstands on the short line")
	# further out is harder to hold
	var tremble := []
	for id in ["one_foot", "handstand"]:
		var t := SlacklineState.trick_by_id(id)
		tremble.append(float(t.shake) * float(t.tip) / float(t.push))
	check(tremble[0] < tremble[1], "a handstand shakes more than a flamingo")
	# turned round, the walk is backwards and pays more
	var turn := calm(3)
	turn.start_trick("turn")
	stick(turn)
	turn.push_on()
	check(stick(turn) and turn.facing < 0, "a turnaround leaves you facing the way you came")
	turn.stand_up()
	var before := turn.distance_points
	var from := turn.progress
	turn.steady_time = 0.0
	turn.lean = 0.0
	turn.lean_speed = 0.0
	for i in int(1.5 / DT):
		turn.step(DT, balance(turn), 1.0)
	var rate := (turn.distance_points - before) / maxf(turn.progress - from, 0.0001) / SlacklineState.DISTANCE_POINTS
	check(turn.progress > from and rate >= SlacklineState.SWITCH_PAYS - 0.01, "walking on backwards pays half as much again (x%.2f)" % rate)


func test_medals() -> void:
	var l := SlacklineState.line_by_id("camp4")
	check(SlacklineState.medal_for(l, 99999, false) == 0, "no medal without crossing")
	check(SlacklineState.medal_for(l, 0, true) == 1, "crossing is bronze")
	check(SlacklineState.medal_for(l, l.silver, true) == 2 and SlacklineState.medal_for(l, l.gold, true) == 3, "silver and gold by score")
	for line: Dictionary in SlacklineState.LINES:
		var plain := 0
		var golds := 0
		for seed in 6:
			var a := SlacklineState.new(seed, line.id)
			SlackPilot.new(seed).walk(a)
			plain = maxi(plain, a.medal())
			var b := SlacklineState.new(seed, line.id)
			tricky(seed).walk(b)
			if b.medal() == 3:
				golds += 1
		check(plain >= 1 and plain < 3 and golds >= 4, "%s: steady walking alone isn't gold, poses are (%d; %d of 6 gold)" % [line.name, plain, golds])


## Ordinary hands that go two poses deep in each chain.
static func tricky(seed: int) -> SlackPilot:
	var p := SlackPilot.new(seed)
	p.chains = ["low", "stand", "turn", "low", "stand"]
	p.deep = 2
	return p


## Coming off: once a walk a quick hand catches the line, for nothing but the
## chance to go on.
func test_catching() -> void:
	var s := calm()
	s.steady_time = 7.0
	s.lean = 0.99
	s.lean_speed = 2.0
	while s.slip <= 0.0 and s.status == SlacklineState.Status.WALKING:
		s.step(DT, 0.0, 0.0)
	check(s.slip > 0.0 and s.status == SlacklineState.Status.WALKING, "going over the edge leaves a moment")
	check(not s.can_trick() and not s.jump(), "too late for tricks")
	var before := s.score
	check(s.catch_line() and s.posing() and absf(s.lean) < 0.5, "a catch sits you on the webbing")
	check(s.flow() == 1 and s.score == before, "it costs your flow, and pays nothing")
	for i in 90:
		s.step(DT, balance(s), 0.0)
	check(s.stuck and s.pot == 0 and s.next_pose().is_empty(), "sat there steady, nothing in the pot")
	var tricks := s.tricks_landed
	check(s.stand_up() and s.trick.is_empty() and s.tricks_landed == tricks and s.trick_points == 0, "and up on your feet again")
	for i in 60:
		s.step(DT, balance(s), 0.0)
	check(s.close_calls == 0, "it isn't a close call")
	s.lean = 0.99
	s.lean_speed = 2.0
	for i in 30:
		s.step(DT, 0.0, 0.0)
	check(s.status == SlacklineState.Status.FELL and not s.catch_line(), "the second time, you're off")
	var slow := calm()
	slow.lean = 0.99
	slow.lean_speed = 2.0
	for i in 60:
		slow.step(DT, 0.0, 0.0)
	check(slow.status == SlacklineState.Status.FELL, "and off the first time if you do nothing")


## The climbers' bets: one at a time, each won once, and only for doing it.
func test_bets() -> void:
	Perks.start_new_game()
	for id: String in SlackDares.DARES:
		check(not SlacklineState.line_by_id(id).is_empty() and SlacklineState.line_by_id(id).id == id, "%s has bets on it" % id)
		for d: Dictionary in SlackDares.DARES[id]:
			for key: String in ["stick", "land", "kept"]:
				if d.has(key) and SlacklineState.trick_by_id(d[key]).is_empty():
					check(false, "%s names a real trick" % d.id)
				elif d.has(key) and int(SlacklineState.line_by_id(id).meters) < int(SlacklineState.trick_by_id(d[key]).get("min_meters", 0)):
					check(false, "%s can be done on its line" % d.id)
	var bets := SlackDares.new()
	bets.offer("camp4")
	check(bets.dare.id == "tree", "the first bet on the Camp 4 line")
	var s := calm()
	check(not bets.see({"kind": "stuck", "id": "foot_plant"}, s), "a tree pose too soon wins nothing")
	s.progress = 0.6
	check(not bets.see({"kind": "stuck", "id": "one_foot"}, s), "nor does another pose")
	check(bets.see({"kind": "stuck", "id": "foot_plant"}, s) and bets.won, "past halfway it wins the bet")
	check(not bets.see({"kind": "stuck", "id": "foot_plant"}, s), "once")
	bets.keep()
	check(SlackDares.count("camp4") == Vector2i(1, 4), "and it's counted")
	bets.offer("camp4")
	check(bets.dare.id == "sit", "then the next bet")
	bets.offer("short")
	Perks.note(SlackDares.key("short", "knee"))
	bets.offer("short")
	s.wobbles = 1
	check(bets.dare.id == "clean" and not bets.see({"kind": "walked"}, s), "a wobble loses the clean walk")
	s.wobbles = 0
	check(bets.see({"kind": "walked"}, s), "a steady one wins it")
	bets.offer(SlacklineState.TRAVEL)
	check(bets.dare.is_empty(), "nobody bets on your own line")
	Perks.start_new_game()


func _open_screen(seed := 7) -> SlacklineMinigame:
	var screen: SlacklineMinigame = load("res://scripts/slackline/slackline_minigame.gd").new()
	screen.setup(seed)
	get_tree().root.add_child(screen)
	await get_tree().process_frame
	return screen


func test_screen() -> void:
	var before := Inventory.count("king_cobra")
	var screen := await _open_screen()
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
	check(screen.state.tricks_landed > 0 and screen._trick_summary().contains(" x"), "the poses landed are listed by name (%s)" % screen._trick_summary())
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
	press(screen, "ui_cancel")
	check(screen.state.status == SlacklineState.Status.FELL and screen._stepped_off, "Esc steps off the line")
	for i in 150:
		screen._process(DT)
	check(screen._phase == SlacklineMinigame.Phase.RESULT and screen.last_medal == 0, "stepping off is no medal")
	check(SlacklineMinigame.best_for("camp4") == best, "and doesn't touch the best")
	var result := [null]
	screen.finished.connect(func(walked: bool) -> void: result[0] = walked)
	check(screen.minutes() == 3 * SlacklineMinigame.MINUTES_PER_WALK, "three walks took %d minutes" % screen.minutes())
	screen.leave()
	check(result[0] == true, "leaving reports the line walked")
	await get_tree().process_frame

	var again := await _open_screen()
	check(again.walked, "next visit, the line's already been walked")
	check(again.begin("long"), "and the long line can be walked")
	again.leave()
	await get_tree().process_frame


## A press and release of [param action] sent to [param screen].
func press(screen: SlacklineMinigame, action: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		if down:
			Input.action_press(action)
		else:
			Input.action_release(action)
		screen._input(e)


## The keys, as somebody would press them.
func test_keys() -> void:
	var screen := await _open_screen(3)
	screen.set_process(false)
	screen.begin("camp4")
	screen.go()
	var s := screen.state
	for i in 30:
		s.lean = 0.0
		screen._process(DT)
	check(s.progress == 0.0, "nothing held, you stand there")
	Input.action_press("move_up")
	for i in 120:
		s.lean = 0.0
		screen._process(DT)
	var at := s.progress
	check(at > 0.0 and s.walking, "Up held walks (%.3f)" % at)
	Input.action_press("move_down")
	for i in 60:
		s.lean = 0.0
		screen._process(DT)
	Input.action_release("move_down")
	check(s.sink > 0.9 and s.progress - at < 0.02, "Down softens your knees, and stops you")
	Input.action_press("move_right")
	s.lean = 0.0
	s.lean_speed = 0.0
	for i in 20:
		screen._process(DT)
	Input.action_release("move_right")
	check(s.lean > 0.03 and s.effort > 0.0, "Right shifts your weight right (%.2f)" % s.lean)
	# E while stepping: the standing poses. Holding Up doesn't stand you up out
	# of one; a fresh press does.
	s.progress = 0.4
	s.sink = 0.0
	s.lean = 0.0
	s.lean_speed = 0.0
	press(screen, "interact")
	check(s.posing() and s.trick.id == "one_foot", "E while stepping lifts a foot")
	for i in 120:
		s.lean = 0.0
		s.lean_speed = 0.0
		screen._process(DT)
	check(s.posing() and s.stuck, "still holding Up, you stay in it till it sticks")
	check(screen._figure.pose.has("foot_r") and screen._doing == "one_foot", "and the walker holds the pose")
	Input.action_release("move_up")
	press(screen, "interact")
	check(s.trick.id == "foot_plant", "E again pushes it further")
	for i in 120:
		s.lean = 0.0
		s.lean_speed = 0.0
		screen._process(DT)
	press(screen, "move_up")
	screen._process(DT)
	check(not s.posing() and s.tricks_landed == 2 and s.trick_points > 0, "and a press of Up stands you up with the points (%d)" % s.trick_points)
	# a stick held over to balance wanders up and down a little: that's not Up
	# or Down
	var stood := s.progress
	Input.action_press("move_up", 0.35)
	screen._process(DT)
	check(not s.walking and s.progress == stood, "a stick a little way up doesn't walk you on")
	Input.action_release("move_up")
	Input.action_press("move_down", 0.35)
	s.sink = 0.0
	screen._process(DT)
	check(s.sink == 0.0, "nor a little way down soften your knees")
	Input.action_release("move_down")
	# Down and E: the low ones
	s._trick_rest = 0.0
	s._trick_from = 0.0
	s.progress = 0.6
	Input.action_press("move_down")
	s.lean = 0.0
	s.lean_speed = 0.0
	press(screen, "interact")
	Input.action_release("move_down")
	check(s.posing() and s.trick.id == "drop_knee", "Down and E drops a knee")
	s.stand_up()
	# space, and a jump
	s._trick_rest = 0.0
	s.lean = 0.0
	s.lean_speed = 0.0
	press(screen, "slack_jump")
	check(s.bounce.active, "the jump key starts a bounce")
	screen.leave()
	await get_tree().process_frame


## Walks the screen's line with ordinary hands and a few poses, the way the
## screen does each frame, until the walk ends.
func _walk(screen: SlacklineMinigame) -> void:
	var s := screen.state
	var pilot := tricky(3)
	pilot.delay = 0.12
	while s.status == SlacklineState.Status.WALKING and s.time < 200.0:
		pilot.step_quiet(s, DT)
		for e in s.take_events():
			screen._on_event(e)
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
