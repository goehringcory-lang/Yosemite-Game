extends Node
## Headless test of climbing v2 falls and the partner (thread 7,
## scripts/climb/v2/falls): move risk (solid moves never fail, pump
## multiplies, named causes), the hidden meter, which pieces hold or pop,
## zippers capped on story routes, back-clipped draws, swings, ledges, no
## decking on story routes, cams walking and nuts welding, the partner's
## warnings and lines, the fall phase (back on, shake out, lower off, pull up
## the rope), a slip before every surprise, reasons, the fall's clock, the
## belay (cleaning, grades, minutes), snapshots, determinism, the overlay,
## and the scripted climber topping out with real falls.
## Everything except falls is pinned to its stub.
## Run: godot --headless --path . res://tests/climb_v2_falls_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	ClimbSystems.pin_stubs_except([&"falls"])
	test_registry()
	test_risk()
	test_meter()
	test_hold_chance()
	test_pop_and_catch()
	test_zipper_cap()
	test_back_clip()
	test_no_deck()
	test_ledge_and_swing()
	test_wear_and_cleaning()
	test_partner_warnings()
	test_fall_phase()
	test_fair_warning()
	test_reasons()
	test_clock()
	test_pull_up()
	test_high_point()
	test_snapshot()
	test_determinism()
	await test_overlay()
	test_bot_climbs()
	ClimbSystems.pins.clear()
	print("\nOK: %d failure(s)" % failures)
	get_tree().quit(failures)


static func fixture_route(pitches := 1) -> RouteData:
	var r := RouteData.new()
	r.id = "v2_fixture"
	r.display_name = "Fixture"
	r.grade = "5.8"
	r.protection = "bolts"
	var p: Array[int] = []
	for i in pitches:
		p.append(2)
	r.pitches = p
	return r


static func fixture_rack() -> V2Rack:
	var r := V2Rack.new()
	r.items.assign([
		{"id": "nut_mid", "kind": "nut", "width_min": 2, "width_max": 3, "count": 2, "name": "Nut"},
		{"id": "cam_075", "kind": "cam", "width_min": 3, "width_max": 3, "count": 1, "name": "#0.75"},
		{"id": "cam_1", "kind": "cam", "width_min": 4, "width_max": 4, "count": 2, "name": "#1"},
		{"id": "cam_2", "kind": "cam", "width_min": 5, "width_max": 5, "count": 2, "name": "#2"},
		{"id": "quickdraw", "kind": "draw", "width_min": -1, "width_max": -1, "count": 8, "name": "Quickdraw"},
		{"id": "sling", "kind": "sling", "width_min": -1, "width_max": -1, "count": 2, "name": "Sling"},
	])
	return r


func new_director(seed := 7, pitches := 1, story := true, device := true) -> ClimbDirector:
	var m := V2Modifiers.new()
	m.story = story
	m.has_device = device
	var d := ClimbDirector.new()
	d.setup(fixture_route(pitches), seed, m, fixture_rack())
	d.start()
	d.handle_verb(&"commit", true)
	return d


## A placed piece at [param pos], clipped, of [param quality].
func add_piece(s: ClimbSession, id: String, pos: Vector2, quality: float, kind := &"cam", gear_id := "cam_1") -> V2Piece:
	var p := V2Piece.new()
	p.id = id
	p.kind = kind
	p.pos = pos
	p.quality = quality
	p.gear_id = gear_id
	s.rack.take(gear_id)
	p.clipped = true
	s.pieces[id] = p
	s.rope.clipped.append(id)
	return p


## Puts the climber's hips at [param hip] (a test shortcut past the body).
func place_climber(s: ClimbSession, hip: Vector2) -> void:
	s.pose.hip = hip


func move_of(s: ClimbSession, hold_id: String, security: float, strain: float, pump := 0.0) -> V2Move:
	var m := V2Move.new()
	m.hold_id = hold_id
	m.valid = true
	m.security = security
	m.strain = strain
	m.reach = 0.6
	m.cost = V2Cost.make(pump)
	return m


func falls(d: ClimbDirector) -> ClimbFalls:
	return d.session.sys.falls as ClimbFalls


func test_registry() -> void:
	check(ClimbSystems.is_real(&"falls") and ClimbSystems.path_for(&"falls").ends_with("falls/falls.gd"), "the registry runs the real falls system")
	var d := new_director()
	check(d.session.sys.falls is ClimbFalls and d.session.sys.falls is FallSystem, "falls extends the FallSystem interface")
	check(d._phases[&"fall"] is ClimbFalls.FallPhase and d._phases[&"belay"] is ClimbFalls.BelayPhase, "falls supplies the fall and belay phases")


func test_risk() -> void:
	var d := new_director()
	var s := d.session
	var f := falls(d)
	var jug := move_of(s, "h0", 0.95, 0.1)
	check(f.risk_of(jug) == 0.0, "a fresh, secure move never fails (risk 0)")
	var hard := move_of(s, "h1", 0.25, 0.7)
	var fresh := f.risk_of(hard)
	s.effort.pump = 0.85
	var pumped := f.risk_of(hard)
	s.effort.pump = 0.0
	check(fresh > 0.0 and pumped > fresh * 2.0, "pump multiplies risk (fresh %.2f, pumped %.2f)" % [fresh, pumped])
	check(pumped <= FallsTuning.RISK_CAP, "risk short of pumped out is capped")
	s.effort.pump = 1.0
	check(f.risk_of(jug) == 1.0 and f.top_cause(jug) == "pump", "pumped out, any move fails, and pump is the cause")
	s.effort.pump = 0.0
	var snap := JSON.stringify(s.snapshot())
	for i in 5:
		d.preview("h1")
		f.risk_of(hard)
		f.causes(hard)
		f.danger_here()
	check(JSON.stringify(s.snapshot()) == snap, "risk, causes and the danger check are pure")
	var crux := move_of(s, "h1", 0.6, 0.3)
	var base := f.risk_of(crux)
	crux.crux_id = "crux_top"
	crux.in_sequence = false
	check(f.risk_of(crux) > base and f.top_cause(crux) == "sequence", "out of sequence on a crux adds risk and is named")
	var dyno := move_of(s, "h1", 0.6, 0.3)
	dyno.tags.append("dyno")
	dyno.reach = 1.0
	check(f.top_cause(dyno) == "dyno" and f.risk_of(dyno) >= FallsTuning.DYNO + FallsTuning.DYNO_OVERSHOOT - 0.01, "a full-stretch dyno is risky")
	s.mods.wet = 0.8
	check(f.risk_of(crux) > base, "wet rock adds risk")
	s.mods.wet = 0.0
	s.mods.assists.append("relaxed")
	check(f.risk_of(hard) < fresh, "the relaxed assist lowers risk")
	s.mods.assists.clear()
	var feet := move_of(s, "h1", 0.05, 0.1)
	check(f.top_cause(feet) == "feet", "no feet is named as the cause")
	var rest := move_of(s, "h1", 0.0, 1.0)
	rest.tags.append("rest")
	check(f.risk_of(rest) == 0.0, "a rest never fails")
	var m := d.preview("h1")
	check(m.risk == f.risk_of(m), "the director's preview fills move.risk")
	var cr := move_of(s, "h0", 0.95, 0.1)
	cr.crux_id = "c1"
	cr.in_sequence = false
	cr.crux_risk = 0.42
	check(absf(f.risk_of(cr) - 0.42) < 0.02 and f.top_cause(cr) == "sequence", "move.crux_risk is honored by ClimbFalls")
	var dcr := move_of(s, "h0", 0.95, 0.1)
	dcr.crux_id = "c2"
	dcr.in_sequence = true
	dcr.tags = PackedStringArray(["crux", "crux:dyno", "dyno"])
	dcr.crux_risk = 0.35
	check(absf(f.risk_of(dcr) - 0.35) < 0.02 and f.top_cause(dcr) == "dyno", "dyno crux_risk is honored with dyno cause")


func test_meter() -> void:
	var d := new_director()
	var s := d.session
	var f := falls(d)
	var m := move_of(s, "h1", 0.3, 0.6)
	m.risk = 0.2
	var pattern := []
	for i in 60:
		pattern.append(f.falls_now(m))
	var twice := false
	var longest := 0
	var run := 0
	for i in pattern.size():
		if pattern[i] and i > 0 and pattern[i - 1]:
			twice = true
		run = 0 if pattern[i] else run + 1
		longest = maxi(longest, run)
	check(not pattern[0] and not twice, "a 20% move never fails first go or twice running")
	check(pattern.count(true) >= 4 and longest <= 9, "...and can't be passed forever (%d falls in 60, longest run %d)" % [pattern.count(true), longest])
	var solid := move_of(s, "h0", 1.0, 0.0)
	solid.risk = 0.0
	var fell := false
	for i in 50:
		fell = f.falls_now(solid) or fell
	check(not fell, "solid moves never fall")
	var out := move_of(s, "h0", 1.0, 0.0)
	out.risk = 1.0
	check(f.falls_now(out) and str(s.note(&"falls").cause) != "", "risk 1 always falls and keeps a cause")


func test_hold_chance() -> void:
	check(ClimbFalls.hold_chance(0.85, 1.0) == 1.0, "a bomber piece (0.8+) never pops")
	check(ClimbFalls.hold_chance(0.75, 0.5) == 1.0 and ClimbFalls.hold_chance(0.2, 0.6) == 0.0, "clear margins hold or pop for sure")
	var mid := ClimbFalls.hold_chance(0.55, 0.55)
	check(absf(mid - 0.5) < 0.01 and ClimbFalls.hold_chance(0.6, 0.55) > mid, "near the line it's a coin weighted by the margin")
	var d := new_director()
	var s := d.session
	var f := falls(d)
	add_piece(s, "c", Vector2(3, 3), 0.55)
	var low := f.severity(Vector2(3, 3.6), "c")
	var high := f.severity(Vector2(3, 6.5), "c")
	check(high > low, "a longer fall loads the piece harder (%.2f vs %.2f)" % [low, high])
	s.mods.has_device = false
	check(f.severity(Vector2(3, 6.5), "c") > high, "no belay device: a harder catch")
	s.mods.has_device = true
	check(f.severity(Vector2(5, 6.5), "c") > high, "a sideways fall loads it harder")
	check(f.holds("bolt_1", Vector2(3, 9)) == 1.0, "bolts always hold")


func test_pop_and_catch() -> void:
	var d := new_director()
	var s := d.session
	var bolt := s.piece("bolt_2")
	bolt.clipped = true
	s.rope.clipped.append("bolt_2")
	add_piece(s, "bad", Vector2(3.2, 9.0), 0.1)
	place_climber(s, Vector2(3.2, 10.0))
	var fall := d.take_fall()
	check(fall.popped == PackedStringArray(["bad"]) and s.piece("bad").popped and fall.caught_by == "bolt_2", "a bad cam pops and the bolt below catches")
	check(not s.rope.clipped.has("bad"), "the popped piece comes off the rope")
	var expect := s.sys.rope.drop_to(fall.from_pos, "bolt_2")
	check(absf(fall.drop_m - expect) < 0.01, "the drop is to the catching piece (%.1f m)" % fall.drop_m)
	check(fall.partner_line.contains("#1"), "the partner names the piece that popped: %s" % fall.partner_line)
	check(s.phase == &"fall" and s.result.falls == 1 and bolt.loaded == 1, "you hang on the rope and the bolt took the load")
	check(fall.cost.pump > 0.0 and fall.cost.minutes > 0, "the fall costs pump and time")
	var good := new_director()
	var gs := good.session
	add_piece(gs, "sweet", Vector2(3, 4.0), 0.9)
	place_climber(gs, Vector2(3, 5.0))
	var gf := good.take_fall()
	check(gf.popped.is_empty() and gf.caught_by == "sweet", "a sweet cam holds")


func test_zipper_cap() -> void:
	var d := new_director()
	var s := d.session
	add_piece(s, "a", Vector2(3, 2.5), 0.05)
	add_piece(s, "b", Vector2(3, 4.0), 0.05)
	add_piece(s, "c", Vector2(3, 5.5), 0.05)
	place_climber(s, Vector2(3, 7.0))
	var fall := d.take_fall()
	check(fall.popped == PackedStringArray(["c", "b"]) and fall.caught_by == "a", "story route: two pieces zip, the third always holds")
	check(fall.partner_line != "", "the partner says something about the zipper: %s" % fall.partner_line)
	var d2 := new_director(7, 1, false)
	var s2 := d2.session
	add_piece(s2, "a", Vector2(3, 2.5), 0.05)
	add_piece(s2, "b", Vector2(3, 4.0), 0.05)
	add_piece(s2, "c", Vector2(3, 5.5), 0.05)
	place_climber(s2, Vector2(3, 7.0))
	var f2 := d2.take_fall()
	check(f2.popped.size() == 3 and f2.caught_by == "", "other routes can zip three")


func test_back_clip() -> void:
	var outs := 0
	var straight := 0
	for seed in 40:
		var d := new_director(seed)
		var s := d.session
		var bolt := s.piece("bolt_2")
		bolt.clipped = true
		bolt.back_clipped = true
		s.rope.clipped.append("bolt_2")
		place_climber(s, Vector2(4.2, 8.5))
		var fall := d.take_fall()
		if fall.popped.has("bolt_2"):
			outs += 1
			if seed == 0 or outs == 1:
				check(not bolt.popped and not bolt.clipped and fall.caught_by == "", "a back-clipped draw lets the rope out (the bolt stays in the rock)")
		var d2 := new_director(seed)
		var s2 := d2.session
		var b2 := s2.piece("bolt_2")
		b2.clipped = true
		b2.back_clipped = true
		s2.rope.clipped.append("bolt_2")
		place_climber(s2, Vector2(3.0, 8.5))
		if d2.take_fall().popped.has("bolt_2"):
			straight += 1
	check(outs > 4 and outs < 30, "across the gate it unclips some of the time (%d/40)" % outs)
	check(straight < outs, "a straight fall unclips it less often (%d/40)" % straight)


func test_no_deck() -> void:
	var d := new_director()
	var s := d.session
	place_climber(s, Vector2(3, 3.0))
	var fall := d.take_fall()
	check(fall.lands_on == &"" and fall.settle_pos.y >= s.wall.start.y + FallsTuning.FLOOR_M - 0.01, "story route: no ground fall, the partner takes in")
	check(bool(s.note(&"falls").hard) and fall.partner_line != "", "a hard catch, and the partner says so: %s" % fall.partner_line)
	var d2 := new_director(7, 1, false)
	var s2 := d2.session
	place_climber(s2, Vector2(3, 3.0))
	var f2 := d2.take_fall()
	check(f2.lands_on == &"ground", "other routes can hit the ground")
	check(not d2.done and s2.phase == &"fall", "...and even then the climb goes on")


func test_ledge_and_swing() -> void:
	var d := new_director()
	var s := d.session
	var z := V2Zone.new()
	z.id = "ledge_a"
	z.kind = &"ledge"
	z.rect = Rect2(2.0, 4.0, 2.5, 0.4)
	s.wall.zones.append(z)
	var bolt := s.piece("bolt_1")
	bolt.clipped = true
	s.rope.clipped.append("bolt_1")
	place_climber(s, Vector2(3, 6.5))
	check(falls(d).danger_here() == &"ledge", "the partner can see a ledge in the fall line")
	var fall := d.take_fall()
	check(fall.lands_on == &"ledge" and fall.settle_pos.y > z.rect.end.y, "a fall onto a ledge stops on it")
	var d2 := new_director()
	var s2 := d2.session
	add_piece(s2, "side", Vector2(1.5, 5.0), 0.9)
	place_climber(s2, Vector2(4.5, 5.5))
	var f2 := d2.take_fall()
	check(f2.swing_m > 2.5 and absf(f2.settle_pos.x - 1.5) < 0.6, "a fall off to the side swings you under the piece (%.1f m)" % f2.swing_m)


func test_wear_and_cleaning() -> void:
	var d := new_director()
	var s := d.session
	var f := falls(d)
	var cam := add_piece(s, "cam", Vector2(3, 4.0), 0.9)
	var nut := add_piece(s, "nut", Vector2(3, 2.0), 0.7, &"nut", "nut_mid")
	add_piece(s, "junk", Vector2(3, 3.0), 0.12, &"cam", "cam_2")
	var over := add_piece(s, "over", Vector2(3, 1.5), 0.85, &"cam", "cam_075")
	over.tags.append("overcammed")
	place_climber(s, Vector2(3, 4.8))
	d.take_fall()
	check(cam.loaded == 1 and f.seen_quality(cam) < cam.quality, "a cam that held a fall walks a little")
	var cams := s.rack.count("cam_1") + s.rack.count("cam_2") + s.rack.count("cam_075") + s.rack.count("nut_mid")
	var report := f.clean_pitch()
	check(report.size() == 4 and report[0].piece_id == "over" and report[3].piece_id == "cam", "the partner cleans from the bottom up")
	check(s.rack.count("cam_1") + s.rack.count("cam_2") + s.rack.count("cam_075") + s.rack.count("nut_mid") == cams + 4, "every piece goes back on the rack")
	var grades := {}
	for r in report:
		grades[r.piece_id] = r.grade
	check(grades.cam == "held" and grades.junk == "prayer" and grades.over == "stuck", "grades: held a fall, a prayer, stuck (%s)" % [grades])
	check(int(report[0].minutes) > FallsTuning.CLEAN_MINUTES, "a stuck cam takes longer to clean")
	var lit := report.filter(func(r: Dictionary) -> bool: return r.highlight)
	check(lit.size() >= 2 and lit.size() <= 4 and report.filter(func(r: Dictionary) -> bool: return r.piece_id == "junk")[0].highlight, "full lines for the worst, the best and the one that held")
	for r in report:
		check(not str(r.line).contains("{") and str(r.line) != "", "grade line reads: %s" % r.line)
		check(not str(r.line).replace(str(r.name), "").contains("0.") and not str(r.line).contains("%"), "no numbers in the partner's verdict on %s" % r.name)
	var n2 := new_director()
	var s2 := n2.session
	var welded := add_piece(s2, "w", Vector2(3, 4.0), 0.75, &"nut", "nut_mid")
	place_climber(s2, Vector2(3, 5.0))
	n2.take_fall()
	check(welded.loaded == 1 and falls(n2).grade_of(welded) == &"stuck", "a nut that held a fall gets welded in")
	# Multi-pitch draw & sling return on clean_pitch(): fixed bolts/pins and extended placed pieces return draws/slings.
	var n3 := new_director()
	var s3 := n3.session
	var ext := add_piece(s3, "ext", Vector2(3, 4.0), 0.9)
	s3.rack.take("sling")
	ext.sling_m = 0.6
	var b1 := s3.piece("bolt_1")
	s3.rack.take("quickdraw")
	b1.clipped = true
	b1.sling_m = 0.12
	var b2 := s3.piece("bolt_2")
	s3.rack.take("sling")
	b2.clipped = true
	b2.sling_m = 0.6
	var anc := s3.wall.anchor()
	if anc:
		anc.clipped = true
	var draws_before := s3.rack.count("quickdraw")
	var slings_before := s3.rack.count("sling")
	var cleaned_before := s3.bus.count(&"piece_cleaned")
	falls(n3).clean_pitch()
	check(s3.rack.count("quickdraw") == draws_before + 1, "clean_pitch returns quickdraw hung on fixed bolt (excluding anchor)")
	check(s3.rack.count("sling") == slings_before + 2, "clean_pitch returns slings on fixed bolt and extended placed piece")
	check(s3.bus.count(&"piece_cleaned") == cleaned_before + 1, "piece_cleaned emits only for placed pieces")


func test_partner_warnings() -> void:
	var d := new_director()
	var s := d.session
	var f := falls(d)
	var bolt := s.piece("bolt_1")
	bolt.clipped = true
	bolt.back_clipped = true
	s.rope.clipped.append("bolt_1")
	place_climber(s, Vector2(3, 4.5))
	var m := move_of(s, "h1", 1.0, 0.0)
	m.risk = 0.0
	var said := s.bus.count(&"partner_said")
	f.falls_now(m)
	check(s.bus.count(&"partner_said") == said + 1 and str(s.bus.trace[-1][1][0]).to_lower().contains("clip"), "the partner calls out a back-clip")
	f.falls_now(m)
	check(s.bus.count(&"partner_said") == said + 1, "...once")
	bolt.back_clipped = false
	var bolt2 := s.piece("bolt_2")
	bolt2.clipped = true
	s.rope.clipped.append("bolt_2")
	place_climber(s, Vector2(3, 11.5))
	f.falls_now(m)
	check(str(s.bus.trace[-1][1][0]) in PartnerLines.LINES[&"runout"], "a runout gets a warning")
	var n := s.bus.count(&"partner_said")
	for i in 3:
		f.falls_now(m)
	check(s.bus.count(&"partner_said") == n, "the partner doesn't nag")
	var d2 := new_director()
	var s2 := d2.session
	place_climber(s2, Vector2(3, 3.0))
	check(falls(d2).danger_here() == &"deck", "with nothing clipped up high, the partner sees the deck")
	add_piece(s2, "junky", Vector2(3, 2.5), 0.05)
	var m2 := move_of(s2, "h1", 1.0, 0.0)
	m2.risk = 0.0
	falls(d2).falls_now(m2)
	falls(d2).falls_now(m2)
	var junk_lines := 0
	for e: Array in s2.bus.trace:
		if e[0] == &"partner_said" and str(e[1][0]) in PartnerLines.LINES[&"junk"]:
			junk_lines += 1
	check(junk_lines == 1, "junk gear gets one ambiguous \"you sure?\"")
	# Top-rope route: zero warnings and gentle catch.
	var tr_route := fixture_route(1)
	tr_route.top_rope = true
	var d_tr := ClimbDirector.new()
	d_tr.setup(tr_route, 7, V2Modifiers.new(), fixture_rack())
	d_tr.start()
	d_tr.handle_verb(&"commit", true)
	place_climber(d_tr.session, Vector2(3, 3.0))
	check(falls(d_tr).danger_here() == &"", "top-rope route gives zero deck/runout warnings")
	var tr_fall := d_tr.take_fall()
	check(tr_fall.drop_m == 0.0 and tr_fall.lands_on == &"", "top-rope fall is a gentle catch with 0 m drop")


func test_fall_phase() -> void:
	var d := new_director()
	var s := d.session
	place_climber(s, Vector2(3, 4.0))
	s.effort.pump = 0.7
	falls(d).note_cause("pump")
	var fall := d.take_fall()
	check(fall.partner_line.to_lower().contains("pump") or fall.partner_line.to_lower().contains("forearm"), "note_cause('pump') reports pumped-out cause: %s" % fall.partner_line)
	check(s.bus.names([&"fall_started", &"fall_caught", &"partner_said"]).slice(-3) == [&"fall_started", &"fall_caught", &"partner_said"], "a fall plays: started, caught, the partner speaks")
	var pump := s.effort.pump
	var mins := s.minutes
	check(d.handle_verb(&"rest", true) and s.effort.pump < pump and s.minutes > mins, "hang and shake out on the rope (costs minutes)")
	check(s.phase == &"fall", "...and you're still hanging")
	d.handle_verb(&"cancel", true)
	check(not d.done, "one Esc doesn't lower you off")
	var said_before := s.bus.count(&"partner_said")
	d.handle_verb(&"commit", true)
	check(s.phase == &"climb", "Space gets back on the rock")
	check(s.bus.count(&"partner_said") == said_before + 1 and str(s.bus.trace[-1][1][0]) in PartnerLines.LINES[&"back_on"], "returning from fall plays back_on partner line")
	var d2 := new_director()
	place_climber(d2.session, Vector2(3, 4.0))
	d2.take_fall()
	d2.handle_verb(&"cancel", true)
	d2.handle_verb(&"cancel", true)
	check(d2.done and not d2.session.result.success, "two Esc lower off")
	# BelayPhase: double Esc rappels off between pitches, and hint omits E: eat when no food.
	var d3 := new_director(7, 2)
	d3.go(&"belay")
	check(not d3.current.hint().contains("E: eat"), "belay hint omits E: eat when no food is available")
	d3.handle_verb(&"cancel", true)
	check(not d3.done and d3.current.hint().contains("rappel"), "one Esc in belay arms rappel")
	d3.handle_verb(&"cancel", true)
	check(d3.done and not d3.session.result.success, "two Esc in belay rappel off")


func test_fair_warning() -> void:
	# No fall comes out of nowhere: a slip you catch, or a ring that already
	# looked as bad as it was, always comes first.
	var unfair := 0
	var slips := 0
	var fell := 0
	for seed in 30:
		var d := new_director(seed)
		var f := falls(d)
		var n := d.session.note(&"falls")
		var m := move_of(d.session, "h1", 0.3, 0.6)
		var warned := false
		for i in 40:
			m.risk = [0.12, 0.2, 0.34, 0.5][(i + seed) % 4]
			if f.falls_now(m, false):
				fell += 1
				unfair += 0 if warned else 1
				warned = false
			elif str(n.slip) != "":
				slips += 1
				warned = true
	check(fell > 60 and unfair == 0, "every fall off a middling move had a slip first (%d falls, %d slips)" % [fell, slips])
	var d := new_director()
	var s := d.session
	var f := falls(d)
	var n := s.note(&"falls")
	var m := move_of(s, "h1", 0.3, 0.6)
	m.risk = 0.3
	n.meter = float(n.threshold)
	check(not f.falls_now(m, false) and f.on_edge() and str(n.slip) != "", "past the threshold with no warning yet: you slip and catch it")
	f._after_move(m)
	var told := s.bus.names([&"near_slip", &"partner_said"])
	check(told.slice(-2) == [&"near_slip", &"partner_said"] and str(s.bus.trace[-1][1][0]) in PartnerLines.LINES[&"slip"], "the slip is shown and the partner saw it")
	check(f.dread() >= 0.5, "...and it feels close (%.2f)" % f.dread())
	check(f.falls_now(m, false), "ignore it and the next risky move takes you off")
	check(not f.on_edge(), "a fall clears the edge")
	n.meter = float(n.threshold)
	f.falls_now(m, false)
	s.bus.send(&"rested", [&"shake"])
	s.bus.send(&"rested", [&"shake"])
	s.bus.send(&"rested", [&"shake"])
	check(not f.on_edge() and not f.falls_now(m, false), "shaking out buys the warning back")
	n.edge = false
	n.meter = float(n.threshold)
	m.risk = 0.7
	check(f.falls_now(m, false), "a move that looks terrible needs no other warning")


func test_reasons() -> void:
	for cause: String in FallReasons.WHY:
		var why := FallReasons.why(cause)
		check(str(why[0]).ends_with(".") and str(why[1]).ends_with(".") and FallReasons.WARNING.has(cause), "%s has a reason, advice and a warning" % cause)
	check(FallReasons.why("") != [] and FallReasons.warning("") != "", "no known cause still says something")
	var d := new_director()
	var s := d.session
	var f := falls(d)
	var m := move_of(s, "h1", 0.2, 0.2)
	m.risk = 0.05
	check(f.warning_word(m) == "", "a solid move carries no warning")
	m.risk = 0.4
	check(f.warning_word(m) != "", "a risky one says what may go: %s" % f.warning_word(m))
	var bad := add_piece(s, "bad", Vector2(3, 4.0), 0.05)
	bad.tags.append("tipped")
	place_climber(s, Vector2(3, 5.5))
	var fall := d.take_fall("feet")
	var last: Dictionary = s.note(&"falls").last_fall
	check(fall.cause == "feet" and fall.pop_shares.size() == fall.popped.size(), "the fall carries its cause and when each piece went")
	check(FallReasons.gear_lines(last)[0] == "#1 ripped: too small for the crack.", "the card says why a piece ripped: %s" % [FallReasons.gear_lines(last)])
	check(JSON.parse_string(JSON.stringify(last)) != null, "...all as plain data")


func test_clock() -> void:
	var fall := V2Fall.new()
	fall.drop_m = 6.0
	fall.popped = PackedStringArray(["a", "b"])
	fall.pop_shares = [0.3, 0.6]
	var at := FallClock.pop_times(fall)
	check(at.size() == 2 and at[0] > FallClock.peel(6.0) and at[0] < at[1] and at[1] < FallClock.catch_time(6.0), "pieces rip in order, off the rock and before the catch: %s" % [at])
	check(FallClock.catch_time(1.0) < FallClock.catch_time(8.0) and FallClock.catch_time(40.0) <= 1.7, "bigger falls last longer, up to a cap")
	var line := FallClock.curve([0.3, 0.6])
	var rising := true
	for i in line.size() - 1:
		rising = rising and line[i + 1] >= line[i]
	check(rising and line[0] == 0.0 and is_equal_approx(line[line.size() - 1], 1.0), "the drop only goes down, all the way")


func test_pull_up() -> void:
	var d := new_director()
	var s := d.session
	var f := falls(d)
	add_piece(s, "sweet", Vector2(3, 8.0), 0.95)
	place_climber(s, Vector2(3, 10.5))
	d.take_fall("feet")
	var low := s.pose.hip.y
	var pump := s.effort.pump
	var mins := s.minutes
	check(f.can_pull_up() == s.piece("sweet") and d.current.hint().contains("R: pull up to the #1"), "hanging below good gear, you can pull up to it: %s" % d.current.hint())
	check(d.handle_verb(&"rope", true) and s.pose.hip.y > low + 1.0 and s.pose.hip.y < 8.0, "up the rope, still under the piece (%.1f to %.1f)" % [low, s.pose.hip.y])
	check(s.phase == &"fall" and s.effort.pump > pump and s.minutes > mins, "...still hanging, for a little pump and time")
	check(f.can_pull_up() == null and not d.current.hint().contains("pull up"), "once there, there's nothing left to pull")
	check(s.bus.count(&"pulled_up") == 1, "the views hear about it")
	d.handle_verb(&"commit", true)
	check(s.phase == &"climb", "and you climb on from there")


func test_high_point() -> void:
	var d := new_director()
	var s := d.session
	var f := falls(d)
	add_piece(s, "sweet", Vector2(3, 4.0), 0.95)
	place_climber(s, Vector2(3, 5.5))
	d.take_fall("feet")
	var high: Dictionary = s.note(&"falls").high
	check(not high.is_empty(), "a fall leaves a high point")
	d.handle_verb(&"commit", true)
	place_climber(s, Vector2(3, 6.5))
	s.note(&"falls").slip = ""
	f._after_move(move_of(s, "h1", 1.0, 0.0))
	check(s.note(&"falls").high.is_empty() and str(s.bus.trace[-1][1][0]) in PartnerLines.LINES[&"past_it"], "climbing past it clears the mark and the partner cheers")


func test_snapshot() -> void:
	var d := new_director()
	var s := d.session
	add_piece(s, "c", Vector2(3, 4.0), 0.5)
	place_climber(s, Vector2(3, 5.5))
	var snap := s.snapshot()
	var text := JSON.stringify(snap)
	d.take_fall()
	check(JSON.stringify(s.snapshot()) != text, "a fall changes the snapshot")
	s.restore(snap)
	check(JSON.stringify(s.snapshot()) == text, "restore puts falls' notes back exactly")
	check(JSON.parse_string(JSON.stringify(s.note(&"falls"))) != null, "falls keeps plain data in its notes")


func test_determinism() -> void:
	var runs := []
	for i in 2:
		var d := new_director(42, 2)
		ClimbV2TestBot.new(d).run(3000)
		runs.append([d.session.minutes, d.session.bus.names(), JSON.stringify(d.session.result.to_dict())])
	check(runs[0] == runs[1], "the same seed falls the same way")


func test_overlay() -> void:
	var d := new_director()
	var s := d.session
	var o: FallsOverlay = s.sys.falls.make_overlay()
	add_child(o)
	await get_tree().process_frame
	add_piece(s, "bad", Vector2(3, 4.0), 0.05)
	place_climber(s, Vector2(3, 5.5))
	d.take_fall()
	check(not o.queue.is_empty() and o.partner_label() == "Partner", "the partner's line shows on the pill")
	check(o._tag_label.text.begins_with("Fell ") and o._gear.text.contains("#1 ripped"), "the fall card says how far and what ripped: %s / %s" % [o._tag_label.text, o._gear.text])
	var text := FallsOverlay.fall_text({"drop_m": 3.24, "popped": [], "lands_on": "", "caught_kind": "bolt"})
	check(text == "Fell 3.2 m  ·  caught by the bolt", "fall text reads plainly: %s" % text)
	d.handle_verb(&"commit", true)
	d.go(&"belay")
	await get_tree().process_frame
	check(o._card.visible and o._card_rows.get_child_count() >= 1, "the belay card lists what was cleaned")
	d.go(&"climb")
	check(not o._card.visible and o.queue.is_empty(), "leaving belay closes the card and clears stale belay dialogue")
	# Belay card caps rows at 14 and summarizes overflow cleanly.
	var big := []
	for i in 18:
		big.append({"name": "Cam #%d" % i, "grade": "bomber", "minutes": 1})
	s.note(&"falls").report = big
	o._fill_card()
	check(o._card_rows.get_child_count() == FallsOverlay.MAX_CARD_ROWS, "belay card caps rows at %d for >14 pieces" % FallsOverlay.MAX_CARD_ROWS)
	var last_row := o._card_rows.get_child(o._card_rows.get_child_count() - 1) as Label
	check(last_row != null and last_row.text == "+5 more pieces", "belay card summarizes overflow rows")
	o.queue_free()


func test_bot_climbs() -> void:
	var ok_runs := 0
	var falls_seen := 0
	for seed in [1, 2, 3, 4]:
		var d := new_director(seed, 2)
		var ok := ClimbV2TestBot.new(d).run(3000)
		if ok:
			ok_runs += 1
		falls_seen += d.session.result.falls
		if seed == 1:
			check(d.session.bus.count(&"piece_cleaned") == d.session.bus.count(&"piece_placed"), "the partner cleans every placed piece")
	check(ok_runs == 4, "the scripted climber tops out the fixture with real falls (%d/4, %d falls)" % [ok_runs, falls_seen])
