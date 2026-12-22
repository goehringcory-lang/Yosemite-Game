extends Node
## Headless test of the dynamic slackline tricks: the bounce on the webbing
## (start, pump, die away), the line rebounding, the jump 180, butt bounce, tuck
## grab and jump mount, combos, and that the old walk still works.
## Run: godot --headless --path . res://tests/slackline_bounce_test.tscn
## Exit code is the number of failed checks.

const DT := 1.0 / 60.0

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	test_physics()
	test_pumping()
	test_tricks()
	test_mount()
	test_combo_and_walk()
	test_settles_everywhere()
	test_no_farming()
	test_lost_in_the_air()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


## A steady hand, as in slackline_test.
static func balance(s: SlacklineState) -> float:
	return clampf(-(s.lean * 2.5 + s.lean_speed * 0.8), -1.0, 1.0)


## A state standing still mid-line, so the bounce is the only thing moving it.
static func calm_state(seed := 1, line := "camp4") -> SlacklineState:
	var s := SlacklineState.new(seed, line)
	s.progress = 0.5
	s.lean = 0.0
	s.lean_speed = 0.0
	return s


## Runs [param seconds], with the steady hand, pumping at the bottom if asked.
## Returns the highest the body got.
static func run_for(s: SlacklineState, seconds: float, pump := false, on_step := Callable()) -> float:
	var top := 0.0
	for i in int(seconds / DT):
		if pump and s.bounce.active and not s.bounce.air and s.bounce.y < -0.5 and absf(s.bounce.vy) < 12.0:
			s.jump()
		if on_step.is_valid():
			on_step.call(s)
		s.step(DT, balance(s), 0.0)
		s.take_events()
		top = maxf(top, s.bounce.y)
		if s.status != SlacklineState.Status.WALKING:
			break
	return top


func test_physics() -> void:
	var s := calm_state()
	check(not s.bounce.active and s.bounce.y == 0.0, "standing still, no bounce")
	check(s.jump() and s.bounce.active, "the jump key starts a bounce when you're steady")
	var air_seen := false
	var low := 0.0
	var top := 0.0
	var ring_seen := false
	for i in int(5.0 / DT):
		s.step(DT, balance(s), 0.0)
		air_seen = air_seen or s.bounce.air
		low = minf(low, s.bounce.y)
		top = maxf(top, s.bounce.y)
		if s.bounce.air and s.bounce.dip < -0.3:
			ring_seen = true
	check(air_seen and top > 2.0, "the body leaves the line (%.1f px up)" % top)
	check(low < -2.0, "and loads the line on the way back (%.1f px down)" % low)
	check(ring_seen, "the webbing springs above rest while the body is in the air")
	check(not s.bounce.active, "unpumped, the bounce dies away on its own")
	check(is_equal_approx(s.bounce.dip, 0.0), "and the line is still again")
	var steady := calm_state(2)
	steady.lean = 0.5
	check(not steady.jump(), "you can't start a bounce when you're already leaning")
	var tree := SlacklineState.new(3)
	check(not tree.jump(), "nor from the first step")
	var walker := calm_state(21)
	walker.jump()
	run_for(walker, 1.0)
	check(walker.bounce.active and walker.progress == 0.5, "bouncing doesn't walk you along")


func test_pumping() -> void:
	var good := calm_state(4)
	good.jump()
	var top := run_for(good, 6.0, true)
	check(top >= 8.0, "pumping in time builds a real hop (%.1f px)" % top)
	check(good.bounce.active, "and keeps it going")
	# a press while still dropping fights the bounce
	var bad := calm_state(5)
	bad.jump()
	var hits := 0
	var bad_top := 0.0
	for i in int(6.0 / DT):
		if bad.bounce.active and not bad.bounce.air and bad.bounce.vy < -20.0:
			bad.jump()
			hits += 1
		bad.step(DT, balance(bad), 0.0)
		bad.take_events()
		bad_top = maxf(bad_top, bad.bounce.y)
	check(hits > 0 and bad_top < top * 0.6, "pressing on the way down kills it (%.1f vs %.1f)" % [bad_top, top])
	var cap := calm_state(6)
	cap.jump()
	check(run_for(cap, 10.0, true) < 16.0, "the hop height is capped")
	# a soft long line is softer under you than a tight short one
	var soft := calm_state(7, "long")
	soft.progress = 0.5
	soft.jump()
	var tight := calm_state(7, "short")
	tight.jump()
	var low_soft := 0.0
	var low_tight := 0.0
	for i in int(1.5 / DT):
		soft.step(DT, balance(soft), 0.0)
		tight.step(DT, balance(tight), 0.0)
		low_soft = minf(low_soft, soft.bounce.y)
		low_tight = minf(low_tight, tight.bounce.y)
	check(low_soft < low_tight, "the long line gives more under you (%.1f px, the short %.1f)" % [-low_soft, -low_tight])


## Gets the body into the air high enough for a trick, then does it.
static func hop_to_height(s: SlacklineState) -> void:
	if not s.bounce.active:
		s.jump()
	for i in int(8.0 / DT):
		if s.bounce.active and not s.bounce.air and s.bounce.y < -0.5 and absf(s.bounce.vy) < 12.0:
			s.jump()
		s.step(DT, balance(s), 0.0)
		s.take_events()
		if s.bounce.air and s.bounce.vy > 20.0 and s.bounce.y > 3.0 and s.bounce.height > 7.0:
			return


## Does [param id]'s trick from the top of a hop; returns the trick event or {}.
static func do_trick(s: SlacklineState, stick: int, pilot := Callable()) -> Dictionary:
	hop_to_height(s)
	var started := s.dynamic_trick(stick)
	if not started:
		return {}
	for i in int(4.0 / DT):
		s.step(DT, balance(s), 0.0)
		for e in s.take_events():
			if e.kind == "trick":
				return e
			if e.kind == "trick_fail":
				return {}
		if s.status != SlacklineState.Status.WALKING:
			return {}
	return {}


func test_tricks() -> void:
	var s := calm_state(8)
	check(not s.dynamic_trick(0), "no air trick when you're not bouncing")
	var turn := do_trick(s, 0)
	check(not turn.is_empty() and turn.name == "Jump 180", "a jump 180 lands")
	check(s.bounce.facing == -1, "and leaves you facing back down the line")
	check(int(turn.get("points", 0)) > 0 and s.trick_points > 0, "and scores")
	var butt := calm_state(9)
	var be := do_trick(butt, 1)
	check(not be.is_empty() and be.name == "Butt bounce", "a butt bounce lands (sit, rebound, stand)")
	check(butt.bounce.facing == 1 and not butt.bounce.seat, "and you end standing")
	var grab := calm_state(10)
	var ce := do_trick(grab, -1)
	check(not ce.is_empty() and ce.name == "Tuck grab", "a tuck grab lands")
	check(int(SlacklineState.trick_by_id("grab").points) > int(SlacklineState.trick_by_id("butt_bounce").points) and int(ce.points) > 0, "and is worth more than the butt bounce")
	# too low
	var low := calm_state(11)
	low.jump()
	var denied := false
	for i in int(2.0 / DT):
		low.step(DT, 0.0 if absf(low.lean) < 0.3 else balance(low), 0.0)
		for e in low.take_events():
			if e.kind == "too_low":
				denied = true
		if low.bounce.air and low.bounce.y > 0.5 and low.bounce.vy < -5.0 and low.bounce.y < 1.5:
			low.dynamic_trick(0)
		if low.status != SlacklineState.Status.WALKING:
			break
	check(denied or low.trick.is_empty(), "a hop too low for the trick is refused")
	# flailing: no steady hand mid-trick bails it
	var bail := calm_state(12)
	hop_to_height(bail)
	bail.dynamic_trick(0)
	bail.lean = 0.75
	bail.lean_speed = 0.0
	bail.step(DT, 0.0)
	var evs := bail.take_events()
	var failed := false
	for e in evs:
		if e.kind == "trick_fail":
			failed = true
	check(failed and bail.trick.is_empty() and bail.bounce.tuck == "", "wobbling past the limit bails the trick")


func test_mount() -> void:
	var m := SlacklineState.new(15, "camp4")
	check(m.jump_mount(), "the jump mount works before the first step")
	var got := {}
	for i in int(3.0 / DT):
		m.step(DT, balance(m))
		for e in m.take_events():
			if e.kind == "trick":
				got = e
	check(not got.is_empty() and got.name == "Jump mount", "and scores if you stay on")
	var late := calm_state(16)
	late.time = 1.0
	check(not late.jump_mount(), "no jump mount once you're walking")


func test_combo_and_walk() -> void:
	var s := calm_state(17)
	var first := do_trick(s, 0)
	var second := do_trick(s, 0)
	check(not first.is_empty() and not second.is_empty(), "two tricks in a row land")
	check(int(second.combo) == 2 and int(second.points) >= int(first.points) * 3 / 2 - 1, "the second one is a combo worth more (x%d, %d vs %d)" % [second.combo, second.points, first.points])
	var off := calm_state(18)
	var a := do_trick(off, 0)
	run_for(off, 6.0)
	check(off.bounce.combo == 0, "the combo ends if you wait too long")
	# the plain walk still works with the bounce around: hop, settle, walk to the end
	for line in ["short", "camp4", "long"]:
		var w := SlacklineState.new(19, line)
		var hops := 0
		var res := 0
		for i in int(300.0 / DT):
			if w.progress > 0.3 and hops == 0 and w.can_trick() and absf(w.lean) < 0.2:
				w.jump()
				hops = 1
			w.step(DT, balance(w), 1.0)
			w.take_events()
			if w.status != SlacklineState.Status.WALKING:
				res = w.status
				break
		check(res == SlacklineState.Status.WALKED, "a bounce on %s doesn't stop you finishing the walk" % line)
	# turned round in the air, you walk on backwards
	var back := calm_state(20)
	do_trick(back, 0)
	run_for(back, 6.0)
	var before := back.progress
	for i in int(3.0 / DT):
		back.step(DT, balance(back), 1.0)
	check(back.facing == -1 and back.progress > before, "turned round, you walk on backwards")
	do_trick(back, 0)
	check(back.facing == 1, "another jump 180 turns you round")


## However hard you were bouncing and wherever you stand, letting go lets the
## line go quiet, or you could never walk on. (A hop of a few px used to feed
## itself for ever near the ends of a line.)
func test_settles_everywhere() -> void:
	var stuck := []
	for line: Dictionary in SlacklineState.LINES:
		for at: float in [0.08, 0.2, 0.35, 0.5, 0.65, 0.8, 0.9]:
			for pumps: int in [0, 1, 3, 6]:
				var s := calm_state(30 + pumps, line.id)
				s.progress = at
				s.jump()
				var given := 0
				var quiet := 0.0
				while s.bounce.active and quiet < 9.0:
					s.lean = 0.0 # only the bounce is on trial
					s.lean_speed = 0.0
					if given < pumps and not s.bounce.air and s.bounce.y < -0.5 and absf(s.bounce.vy) < 12.0:
						s.jump()
						given += 1
						quiet = 0.0
					s.step(DT, 0.0, 0.0)
					s.take_events()
					quiet += DT
				if s.bounce.active:
					stuck.append("%s %.2f x%d" % [line.id, at, pumps])
	check(stuck.is_empty(), "let go of a bounce and it settles, anywhere on any line %s" % [stuck])


## Jumping on the spot can't stand in for a walk: the combo stops growing, only
## a few tricks pay before you must move on, and hops have one purse.
func test_no_farming() -> void:
	var s := calm_state(40)
	var paid := []
	for i in 9:
		s.lean = 0.0
		s.lean_speed = 0.0
		var e := do_trick(s, 0)
		if not e.is_empty():
			paid.append(int(e.points))
	check(paid.size() >= 6, "plenty of jump 180s land in one place (%d)" % paid.size())
	check(paid.slice(SlacklineState.AIR_PER_SPOT).all(func(n: int) -> bool: return n == 0), "but only the first few pay %s" % [paid])
	check(paid.max() <= 300 * 3 * SlackBounce.COMBO_MAX, "and the combo has a top (%d)" % paid.max())
	s.bounce.active = false
	s.bounce.combo_t = 0.0
	s.progress += SlacklineState.TRICK_SPACING + 0.01
	s.lean = 0.0
	s.lean_speed = 0.0
	check(int(do_trick(s, -1).get("points", 0)) > 0, "further along they pay again")
	var hopper := calm_state(41, "long")
	hopper.jump()
	run_for(hopper, 60.0, true, func(st: SlacklineState) -> void:
		st.lean = 0.0
		st.lean_speed = 0.0)
	check(hopper.bounce.height > 0.0 and hopper.trick_points <= SlacklineState.BOUNCE_POINTS_MAX, "a minute of plain hops earns no more than the cap (%d)" % hopper.trick_points)


## The lean getting away from you in the air.
func test_lost_in_the_air() -> void:
	# on the very step it lands, the trick is already yours
	var s := calm_state(42)
	hop_to_height(s)
	s.dynamic_trick(0)
	while s.bounce.air and s.bounce.y + s.bounce.ld + s.bounce.vy * SlacklineState.MAX_STEP > 0.0:
		s.lean = 0.0
		s.lean_speed = 0.0
		s.step(SlacklineState.MAX_STEP, 0.0, 0.0)
	s.take_events()
	s.lean = 0.7
	s.lean_speed = 0.0
	var before := s.time
	for i in 3:
		if s.trick.is_empty():
			break
		s.bounce.y = -s.bounce.ld
		s.step(SlacklineState.MAX_STEP, 0.0, 0.0)
	var kinds := s.take_events().map(func(e: Dictionary) -> String: return e.kind)
	check(s.time > before and s.trick.is_empty() and ("trick" in kinds) != ("trick_fail" in kinds), "landing just as the lean goes ends the trick once %s" % [kinds])
	# a jump mount you lost doesn't pay when you come down
	var m := SlacklineState.new(43, "camp4")
	m.jump_mount()
	m.lean = 0.7
	m.lean_speed = 0.0
	m.step(DT, 0.0, 0.0)
	m.lean = 0.0
	m.lean_speed = 0.0
	var paid := false
	for i in int(2.0 / DT):
		m.step(DT, balance(m), 0.0)
		for e in m.take_events():
			paid = paid or e.kind == "trick"
	check(not paid and m.tricks_landed == 0, "a jump mount you lost in the air pays nothing")
