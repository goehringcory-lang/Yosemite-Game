extends Node
## Headless test of the climbing minigame: every route's pitches are authored,
## every route can be topped out by a careful climber with the gear the story
## has handed over by then, and each piece of gear does its job.
## Run: godot --headless --path . res://tests/climb_test.tscn
## Exit code is the number of failed checks. CLIMB_STATS=1 prints the table
## of success rates and times for tuning.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func route(id: String) -> RouteData:
	return load("res://data/routes/%s.tres" % id)


## The gear and food a player has when a route comes up in the story.
func kit_for(r: RouteData) -> Dictionary:
	var kit := {"climbing_shoes": 1, "chalk_bag": 1, "harness": 1, "quickdraw": 5, "rope": 1}
	for id: String in r.required_gear:
		kit[id] = maxi(int(kit.get(id, 0)), int(r.required_gear[id]))
	return kit


func food_for(r: RouteData) -> void:
	Inventory.items.clear()
	var energy := int(ClimbProfiles.get_profile(r.id).get("food", 0))
	if energy <= 0:
		return
	if r.nights > 0:
		Inventory.add("acorn_cake", ceili(energy / 45.0))
	else:
		Inventory.add("trail_mix", ceili(energy / 30.0))


func _ready() -> void:
	await get_tree().process_frame
	test_profiles_cover_routes()
	test_pitch_generation()
	test_every_route_is_climbable()
	test_gear_verbs()
	test_pump()
	test_safe_lines()
	test_crux()
	test_weather_and_snow()
	test_wall_weather()
	test_wall_forecast()
	test_nights()
	test_eating()
	test_nights_by_the_clock()
	test_late_starts()
	test_snow_rules()
	test_fixed_ropes()
	test_boulder()
	test_reach_grabs()
	test_techniques()
	await test_climb_ending_past_the_curfew()
	print("\nOK: %d failure(s)" % failures)
	get_tree().quit(failures)


func test_profiles_cover_routes() -> void:
	for r in Guidebook.routes():
		var profile := ClimbProfiles.get_profile(r.id)
		check(not profile.is_empty(), "%s has a climbing profile" % r.id)
		check(profile.get("pitches", []).size() == r.pitches.size(), "%s: one authored pitch per pitch (%d)" % [r.id, r.pitches.size()])
		check(not profile.get("view", []).is_empty() and not profile.get("facts", []).is_empty(), "%s has a view and facts" % r.id)
		check(ClimbProfiles.BELAYERS.has(profile.get("belayer", "")), "%s has a belayer" % r.id)


func test_pitch_generation() -> void:
	for r in Guidebook.routes():
		var bad := 0
		for seed in 12:
			var state := ClimbState.new(r, 4, seed, kit_for(r))
			for p in r.pitches.size():
				state.pitch = p
				state._start_pitch()
				# Every row must offer a hold within reach of some hold below.
				for row in range(1, state.top_row):
					if state.holds[row].is_empty():
						bad += 1
				var reach := {state.col: true}
				for row in range(1, state.top_row + 1):
					var next := {}
					for c: int in reach:
						for dx in [-1, 0, 1]:
							if state.holds[row].has(c + dx):
								next[c + dx] = true
					if next.is_empty():
						bad += 1
					reach = next
		check(bad == 0, "%s: every pitch has a line from the belay to the top" % r.id)


## CLIMB_STATS=1 sweeps how much food you carry (trail mix, 30 energy each) and
## prints the least that gets a careful climber up 90 % of the time.
func print_food_sweep() -> void:
	for r in Guidebook.routes():
		var line := "SWEEP %-24s" % r.id
		var first := -1
		for mixes in [0, 1, 2, 3, 4, 5, 6, 8, 10, 12]:
			var tops := 0
			var runs := 60
			for seed in runs:
				Inventory.items.clear()
				if mixes > 0:
					Inventory.add("trail_mix", mixes)
				var state := ClimbState.new(r, int(kit_for(r).get("cam", 0)), seed, kit_for(r))
				ClimbBot.new().play(state)
				tops += 1 if state.status == ClimbState.Status.TOPPED_OUT else 0
			line += "  %d:%3d%%" % [mixes, tops * 100 / runs]
			if first < 0 and tops * 100 / runs >= 90:
				first = mixes
		print(line + "   -> %d mix (%d energy)" % [first, first * 30])
	Inventory.items.clear()


func test_every_route_is_climbable() -> void:
	var stats := OS.get_environment("CLIMB_STATS") != ""
	if stats:
		print_food_sweep()
	var hard_careful := 0.0
	var hard_greedy := 0.0
	var hard_count := 0
	for r in Guidebook.routes():
		var tops := 0
		var falls := 0
		var minutes := 0
		var aided := 0
		var runs := 40
		for seed in runs:
			food_for(r)
			var state := ClimbState.new(r, int(kit_for(r).get("cam", 0)), seed, kit_for(r))
			ClimbBot.new().play(state)
			if state.status == ClimbState.Status.TOPPED_OUT:
				tops += 1
				falls += state.falls
				minutes += state.minutes
				aided += 1 if state.aid_moves > 0 else 0
		Inventory.items.clear()
		var rate := tops / float(runs)
		var greedy_rate := greedy_rate(r, runs)
		if stats:
			print("STATS %-24s %-12s tops %2d/%d  greedy %3d%%  falls/top %.1f  hours %.1f  aided %d" % [r.id, r.grade.substr(0, 12), tops, runs, roundi(greedy_rate * 100), falls / float(maxi(tops, 1)), minutes / 60.0 / maxi(tops, 1), aided])
		check(rate >= 0.85, "a careful climber with the recommended food tops out %s (%d of %d)" % [r.id, tops, runs])
		if r.pitches.max() <= ClimbState.EASY_GRADE:
			check(greedy_rate >= 0.85, "%s forgives a beginner who just takes the cheapest hold (%d%%)" % [r.id, roundi(greedy_rate * 100)])
		elif r.pitches.max() >= 4:
			hard_careful += rate
			hard_greedy += greedy_rate
			hard_count += 1
	# The hard routes reward reading the line: shaking out, protecting from
	# good holds, eating for the pitch ahead.
	hard_careful /= hard_count
	hard_greedy /= hard_count
	check(hard_careful - hard_greedy >= 0.15, "on the hard routes, planning tops out clearly more often than taking the cheapest hold (%d%% vs %d%%)" % [roundi(hard_careful * 100), roundi(hard_greedy * 100)])


## The reach (ClimbReach on the screen): a careful climber whose grabs land
## like a fair player's (a fifth precise, a fifth sloppy) tops out as often
## as one who grabs everything "good"; all-sloppy grabs still get a careful
## climber up the beginner routes, and up most of the rest with spare food.
func test_reach_grabs() -> void:
	var stats := OS.get_environment("CLIMB_STATS") != ""
	var fair_total := 0.0
	var count := 0
	for r in Guidebook.routes():
		var runs := 20
		var fair := 0
		var sloppy := 0
		for seed in runs:
			food_for(r)
			var state := ClimbState.new(r, int(kit_for(r).get("cam", 0)), seed, kit_for(r))
			var bot := ClimbBot.new()
			bot.grabs = {"perfect": 0.2, "good": 0.6, "sloppy": 0.2}
			bot._grab_rng.seed = seed
			bot.play(state)
			fair += 1 if state.status == ClimbState.Status.TOPPED_OUT else 0
			food_for(r)
			Inventory.add("trail_mix", 2)
			var messy := ClimbState.new(r, int(kit_for(r).get("cam", 0)), seed, kit_for(r))
			var sloppy_bot := ClimbBot.new()
			sloppy_bot.grabs = {"sloppy": 1.0}
			sloppy_bot.play(messy)
			sloppy += 1 if messy.status == ClimbState.Status.TOPPED_OUT else 0
		Inventory.items.clear()
		if stats:
			print("REACH %-24s fair %3d%%  all sloppy (+2 mix) %3d%%" % [r.id, fair * 100 / runs, sloppy * 100 / runs])
		check(fair / float(runs) >= 0.8, "a fair reacher tops out %s (%d of %d)" % [r.id, fair, runs])
		if r.pitches.max() <= ClimbState.EASY_GRADE:
			check(sloppy / float(runs) >= 0.8, "%s forgives sloppy grabs (%d of %d)" % [r.id, sloppy, runs])
		fair_total += fair / float(runs)
		count += 1
	check(fair_total / count >= 0.9, "fair reaching tops out about as often as the plan says (%d%%)" % roundi(fair_total / count * 100))
	# The rules of one grab.
	var r: RouteData = load("res://data/routes/the_nose.tres")
	var s := ClimbState.new(r, 10, 3, kit_for(r))
	var dx := 0
	for d in [0, -1, 1]:
		if not s.hold_at(s.row + 1, s.col + d).is_empty() and s.move_cost(s.row + 1, s.col + d) > 1:
			dx = d
			break
	var cost := s.move_cost(s.row + 1, s.col + dx)
	var before := s.stamina
	var pump_before := s.pump
	var change := s.pump_change(s.hold_at(s.row + 1, s.col + dx))
	s.move(dx, "sloppy")
	check(s.stamina == before - cost - ClimbState.SLOPPY_COST or s.row == 0, "a sloppy grab costs a point more")
	check(s.pump == clampi(pump_before + change + ClimbState.SLOPPY_PUMP, 0, ClimbState.PUMP_MAX) or s.row == 0, "...and a point of pump")
	check(s.last_hand == ClimbState.hand_for(dx).replace("match", ""), "the hand that moved is remembered")
	if dx != 0:
		check(s.sequence_for(-dx) == "clean", "the other hand is clean")
		var others := [-1, 0, 1].filter(func(d: int) -> bool: return d != dx and not s.hold_at(s.row + 1, s.col + d).is_empty())
		check(s.sequence_for(dx) == ("bump" if not others.is_empty() else "match"), "the same hand again is a bump, unless the wall leaves no other way")
	check(s.sequence_for(0) == "match", "straight up is a match")
	check(ClimbState.hand_for(-1) == "left" and ClimbState.hand_for(1) == "right", "left reaches with the left hand")


## The hand techniques: cracks are jams on crack pitches, slab edges are
## slopers, and an art "shape" tag refines them.
func test_techniques() -> void:
	var seen := {}
	for r in Guidebook.routes():
		var s := ClimbState.new(r, 10, 1, kit_for(r))
		for row in s.holds:
			for c in s.holds[row]:
				seen[s.technique_at(row, c)] = true
	for t in ["jug", "edge", "crimp", "jam", "sloper", "step"]:
		check(seen.has(t), "some first pitch has %s holds" % t)
	var r: RouteData = Guidebook.routes()[0]
	var s := ClimbState.new(r, 10, 1, kit_for(r))
	var row := 1
	var col: int = s.holds[row].keys()[0]
	s.holds[row][col]["shape"] = "hand_jam"
	check(s.technique_at(row, col) == "jam", "a hand-jam shape is a jam")
	s.holds[row][col]["shape"] = "palm"
	check(s.technique_at(row, col) == "sloper", "a palm shape is a sloper")
	# The reach: a tap lands on a jug, not on a crimp; the sweet spot is precise.
	var jug := ClimbReach.new(1, "jug", "clean")
	jug.update(0.02)
	check(jug.release() == "good", "a tap grabs a jug")
	var crimp := ClimbReach.new(1, "crimp", "clean")
	crimp.update(0.02)
	check(crimp.release() == "cancel", "a tap on a crimp brings the hand back")
	var rushed := ClimbReach.new(1, "crimp", "clean")
	rushed.update(rushed.duration * 0.3)
	check(rushed.release() == "sloppy", "a rushed grab slaps onto a crimp")
	var tight := ClimbReach.new(1, "crimp", "bump", 6)
	check(tight.perfect * tight.duration >= ClimbReach.MIN_PERFECT_SECONDS - 0.001 and tight.good * tight.duration >= ClimbReach.MIN_GOOD_SECONDS - 0.001, "pump and a bump never squeeze a grab under a couple of frames")
	check(ClimbReach.new(1, "sloper", "clean").duration > ClimbReach.new(1, "crimp", "clean").duration, "a sloper is a slow press, a crimp snappy")
	var sweet := ClimbReach.new(1, "crimp", "clean")
	sweet.update(sweet.duration * sweet.center)
	check(sweet.release() == "perfect", "letting go as the ring closes is precise")
	var late := ClimbReach.new(-1, "edge", "clean")
	var auto := false
	for i in 200:
		if late.update(1.0 / 60.0):
			auto = true
			break
	check(auto and late.result == "sloppy", "hang on too long and the hand slaps on by itself")
	var clean := ClimbReach.new(1, "edge", "clean")
	var bump := ClimbReach.new(1, "edge", "bump")
	var pumped := ClimbReach.new(1, "edge", "clean", 6)
	check(clean.good > bump.good and clean.good > pumped.good, "a bump or pump narrows the grab")
	var gentle := ClimbReach.new(1, "edge", "clean", 0, 1.6, 0.55)
	check(gentle.good > clean.good and gentle.duration > clean.duration, "the Timing assist widens and slows the reach")


## How often a climber who only reads the rings (the cheapest hold, gear
## whenever it fits, no shaking out) tops out with the recommended food.
func greedy_rate(r: RouteData, runs: int) -> float:
	var tops := 0
	for seed in runs:
		food_for(r)
		var state := ClimbState.new(r, int(kit_for(r).get("cam", 0)), seed, kit_for(r))
		var bot := ClimbBot.new()
		bot.greedy = true
		bot.play(state)
		tops += 1 if state.status == ClimbState.Status.TOPPED_OUT else 0
	Inventory.items.clear()
	return tops / float(runs)


func test_gear_verbs() -> void:
	var nose := route("the_nose")
	var kit := kit_for(nose)
	var state := ClimbState.new(nose, 10, 3, kit)
	# Fixed lines on the first pitch: ascenders jug them, and you can't fall.
	var jugged := false
	for dx in [-1, 0, 1]:
		if state.can_jug(dx):
			jugged = state.jug(dx)
			break
	check(jugged and state.jug_moves == 1 and state.minutes >= ClimbState.MINUTES_PER_JUG, "ascenders jug a fixed rope")
	var bare := ClimbState.new(nose, 10, 3, {"quickdraw": 5})
	var any_jug := false
	for dx in [-1, 0, 1]:
		any_jug = any_jug or bare.can_jug(dx)
	check(not any_jug, "without ascenders there's no jugging")
	# Aid: only on hard moves of a wall pitch, with a cam to stand on.
	var roof := ClimbState.new(nose, 10, 5, kit)
	roof.pitch = 6
	roof._start_pitch()
	check(roof.spec.style == "roof" and roof.spec.get("hard_aid", false), "the Great Roof allows aid")
	var aid_dx := 99
	for r in range(1, roof.top_row):
		roof.stamina = 100
		for dx in [-1, 0, 1]:
			if roof.can_aid(dx):
				aid_dx = dx
				break
		if aid_dx != 99:
			break
		var dir := 0
		for d in [0, -1, 1]:
			if not roof.hold_at(roof.row + 1, roof.col + d).is_empty():
				dir = d
				break
		roof.move(dir)
	if aid_dx != 99:
		var cams := roof.cams_left
		check(roof.aid_step(aid_dx) and roof.aid_moves == 1 and roof.cams_left == cams - 1, "aiders pull through a hard move for a cam")
		check(roof.style_rating() == "Aided" and not roof.is_free(), "an aided climb isn't free")
	else:
		check(false, "found a hard move to aid on the Great Roof")
	# A belay device softens catches.
	var apron := route("glacier_point_apron")
	var soft := ClimbState.new(apron, 2, 7, {"belay_device": 1})
	var hard := ClimbState.new(apron, 2, 7, {})
	for s in [soft, hard]:
		s.stamina = 1
		for d in [0, -1, 1]:
			if s.move(d):
				break
	check(soft.stamina == hard.stamina + ClimbState.DEVICE_CATCH, "a belay device makes a softer catch (%d vs %d)" % [soft.stamina, hard.stamina])
	# Old pitons take quickdraws on a cam route.
	var spire := ClimbState.new(route("higher_cathedral_spire"), 6, 2, kit_for(route("higher_cathedral_spire")))
	check(not spire.bolts.is_empty() and spire.bolt_kinds.values().has("pin"), "the Spire has the 1934 pitons to clip")
	var clipped := false
	for i in 12:
		if spire.can_clip():
			clipped = spire.clip_bolt()
			break
		spire.stamina = 100
		spire.move(_up(spire))
	check(clipped and spire.protection.back().hw == "pin" and spire.quickdraws_left == int(kit_for(route("higher_cathedral_spire")).quickdraw) - 1, "a quickdraw clips an old piton")
	# Chimneys reward alternating sides.
	var steck := ClimbState.new(route("steck_salathe"), 6, 4, kit_for(route("steck_salathe")))
	steck.pitch = 1
	steck._start_pitch()
	check(steck.style() == "chimney" and steck.allowed_cols() == [1, 2, 3], "Chockstone Chimney is narrow")
	steck.col = 2
	steck.last_dx = 1
	var left := steck.move_cost(1, 1)
	var right := steck.move_cost(1, 3)
	var base_l := int(steck.hold_at(1, 1).cost)
	var base_r := int(steck.hold_at(1, 3).cost)
	check(left <= maxi(base_l - 1 - 1, 1) + 0 and right >= base_r - 1, "alternating sides in a chimney is cheaper than repeating (%d vs %d)" % [left, right])


## A pitch of hand-made holds on Astroman's second pitch (grade 4): row 1 a
## crimp in a crack, row 2 a jug in a crack, row 3 a crimp.
func _pump_wall() -> ClimbState:
	var s := ClimbState.new(route("astroman"), 4, 1, kit_for(route("astroman")))
	s.pitch = 1
	s._start_pitch()
	s.spec.erase("cruxes")
	for r in range(1, s.top_row):
		s.holds[r] = {2: {"cost": 6, "crack": false, "grip": "edge"}}
	s.holds[1] = {2: {"cost": 7, "crack": true, "grip": "crimp", "hard": true}}
	s.holds[2] = {2: {"cost": 4, "crack": true, "grip": "jug"}}
	s.holds[3] = {2: {"cost": 7, "crack": false, "grip": "crimp", "hard": true}}
	s.bolts = {}
	s.col = 2
	return s


func test_pump() -> void:
	var s := _pump_wall()
	s.move(0)
	check(s.pump == ClimbState.PUMP_CRIMP, "a crimp pumps your forearms (%d)" % s.pump)
	var crimp_cam := s.stamina
	check(s.place_cam() and crimp_cam - s.stamina == ClimbState.PROTECT_COST.crimp, "a cam placed off a crimp is strenuous (-%d)" % (crimp_cam - s.stamina))
	check(not s.can_shake(), "you can't shake out on a crimp")
	var pumped_cost := s.move_cost(2, 2)
	check(pumped_cost == int(s.hold_at(2, 2).cost) - ClimbState.SHOE_BONUS + s.pump, "pump adds to every move (%d)" % pumped_cost)
	s.move(0)
	var jug_cam := s.stamina
	check(s.place_cam() and jug_cam - s.stamina == ClimbState.PROTECT_COST.jug, "a cam placed from a jug is cheap (-%d)" % (jug_cam - s.stamina))
	s.pump = 5
	var narrow := s.crux_window()
	var minutes := s.minutes
	check(s.can_shake() and s.shake_out() and s.pump == 5 - ClimbState.SHAKE_PUMP and s.minutes == minutes + ClimbState.MINUTES_TO_SHAKE, "shaking out on a jug drains the pump, and takes a few minutes")
	check(s.crux_window() > narrow, "a pumped climber gets a narrower crux window (%.2f vs %.2f)" % [narrow, s.crux_window()])
	s.pump = 3
	check(not s.can_shake() and not s.shake_out(), "...once a hold")
	s.move(0)
	s.stamina = 1
	s.move(0)
	check(s.falls == 1 and s.pump == 0, "a fall clears the pump: you hang on the rope")
	var easy := ClimbState.new(route("firefall_slab"), 0, 1, kit_for(route("firefall_slab")))
	check(easy.pump_change({"grip": "edge"}) == 0 and s.pump_change({"grip": "edge"}) == ClimbState.PUMP_EDGE, "edges only pump you on the harder pitches")
	var belay := _pump_wall()
	belay.pump = 4
	belay._finish_pitch()
	check(belay.pump == 0, "a belay ledge clears the pump")


## Every pitch has a line that never runs out far enough for a fall to end the
## climb (the guaranteed line has a crack or a fixed piece at least every few
## moves).
func test_safe_lines() -> void:
	var bad := []
	for r in Guidebook.routes():
		if r.top_rope or r.boulder:
			continue
		for seed in 10:
			var state := ClimbState.new(r, int(kit_for(r).get("cam", 0)), seed, kit_for(r))
			for p in r.pitches.size():
				state.pitch = p
				state._start_pitch()
				if state.is_snow():
					continue
				var bot := ClimbBot.new()
				if float(bot._best(state, 0, state.col, 0, 0, bot._cams(state)).cost) >= 1.0e5:
					bad.append("%s p%d s%d" % [r.id, p + 1, seed])
	check(bad.is_empty(), "every pitch has a line you can protect all the way (%s)" % ", ".join(bad))


func _up(s: ClimbState) -> int:
	for d in [0, -1, 1]:
		if not s.hold_at(s.row + 1, s.col + d).is_empty():
			return d
	return 0


func test_crux() -> void:
	var r := route("firefall_slab")
	var state := ClimbState.new(r, 0, 5, kit_for(r))
	state.pitch = 1
	state._start_pitch()
	check(state.crux_row() == 8, "Firefall Slab's bulge is the crux of pitch two")
	state.interactive = true
	var guard := 0
	while state.pending.is_empty() and state.status == ClimbState.Status.CLIMBING and guard < 20:
		guard += 1
		state.stamina = 100
		if state.can_clip():
			state.clip_bolt()
		state.move(_up(state))
	check(not state.pending.is_empty() and state.pending.kind == "timing", "stepping onto the crux asks for a skill check")
	check(not state.move(0) and not state.chalk_up() and not state.protect(), "nothing else works until the crux resolves")
	var before := state.stamina
	state.resolve_crux("perfect")
	check(state.stamina > before and state.perfect_cruxes == 1, "a perfect crux gives stamina back")
	var slip := ClimbState.new(r, 0, 5, kit_for(r))
	slip.pitch = 1
	slip._start_pitch()
	slip.interactive = true
	guard = 0
	while slip.pending.is_empty() and guard < 20:
		guard += 1
		slip.stamina = 100
		if slip.can_clip():
			slip.clip_bolt()
		slip.move(_up(slip))
	var s0 := slip.stamina
	slip.resolve_crux("slip")
	check(slip.slipped_cruxes == 1 and (slip.stamina < s0 or slip.falls == 1), "a slip costs stamina")
	check(slip.falls == 1 and slip.pending.is_empty(), "miss the green with nothing to eat and you come off")
	# With food in the pack a miss leaves you pumped: eat, then try again.
	Inventory.items.clear()
	Inventory.add("dried_apples", 2)
	var pumped := ClimbState.new(r, 0, 5, kit_for(r))
	pumped.pitch = 1
	pumped._start_pitch()
	pumped.interactive = true
	guard = 0
	while pumped.pending.is_empty() and guard < 20:
		guard += 1
		pumped.stamina = 100
		if pumped.can_clip():
			pumped.clip_bolt()
		pumped.move(_up(pumped))
	var window0 := pumped.crux_window()
	var speed0 := pumped.crux_speed()
	var row0 := pumped.row
	pumped.resolve_crux("slip")
	check(pumped.is_pumped() and pumped.falls == 0 and pumped.row == row0 and pumped.stamina < 100, "miss the green with food and you're pumped on the move")
	pumped.resolve_crux("perfect")
	check(pumped.is_pumped() and not pumped.move(0), "...and you can't try again or climb on until you eat")
	check(pumped.can_eat() and pumped.eat(pumped.next_food()), "...so you eat where you hang")
	check(Inventory.count("dried_apples") == 1 and not pumped.is_pumped() and not pumped.pending.is_empty(), "eating spends the food and puts you back on the crux")
	check(pumped.crux_window() > window0 and pumped.crux_speed() < speed0, "the next try is a little kinder (%.2f wide at %.2f, from %.2f at %.2f)" % [pumped.crux_window(), pumped.crux_speed(), window0, speed0])
	pumped.resolve_crux("good")
	check(pumped.pending.is_empty() and pumped.status == ClimbState.Status.CLIMBING, "hit the green and you climb on")
	Inventory.items.clear()
	test_crux_progression()
	var easy := ClimbState.new(route("swan_slab"), 0, 1, {})
	var tough := ClimbState.new(route("the_nose"), 10, 1, kit_for(route("the_nose")))
	check(easy.crux_window() > tough.crux_window(), "a top rope is the most forgiving crux (%.2f vs %.2f)" % [easy.crux_window(), tough.crux_window()])
	var shod := ClimbState.new(r, 0, 1, {"climbing_shoes": 1})
	var barefoot := ClimbState.new(r, 0, 1, {})
	check(shod.crux_window() > barefoot.crux_window(), "climbing shoes widen the crux window")
	# Astroman's Harding Slot: a chicken wing dyno up the flare, then the slot.
	var slot := ClimbProfiles.pitch_spec(route("astroman"), 5)
	check(slot.cruxes == [3, 6] and ClimbProfiles.crux_at(slot, 3).kind == "dyno" and ClimbProfiles.crux_at(slot, 6).kind == "rhythm",
		"Astroman's Harding Slot has a chicken wing dyno below the slot (%s)" % str(slot.cruxes))


## Harder climbs have more crux points and a faster meter, but the green can
## always be caught.
func test_crux_progression() -> void:
	var counts := {}
	for r in Guidebook.routes():
		counts[r.id] = ClimbProfiles.crux_count(r)
		var state := ClimbState.new(r, 4, 3, kit_for(r))
		var bare := ClimbState.new(r, 4, 3, {})
		var slowest := 99.0
		for p in r.pitches.size():
			state.pitch = p
			state._start_pitch()
			bare.pitch = p
			bare._start_pitch()
			var rows := state.crux_rows()
			# Fixed ropes and stances can leave room for fewer than the grade asks.
			var want: int = ClimbProfiles.CRUXES_BY_DIFF[r.pitches[p] - 1]
			check(rows.size() >= mini(want, 1) and rows.size() <= maxi(want, 1), "%s pitch %d has crux points for its grade (%d of %d)" % [r.id, p + 1, rows.size(), want])
			for i in rows.size():
				var row: int = rows[i]
				check(row > 0 and row < state.top_row and not (row in state.spec.get("rest", [])), "%s pitch %d: the crux at row %d is on the wall, off the stances" % [r.id, p + 1, row])
				check(i == 0 or row - int(rows[i - 1]) >= ClimbProfiles.CRUX_GAP, "%s pitch %d: crux points have a move between them" % [r.id, p + 1])
				check(state.holds[row].values().all(func(h): return h.get("crux", false)), "%s pitch %d: row %d is a crux whichever hold you take" % [r.id, p + 1, row])
			for s: ClimbState in [state, bare]:
				slowest = minf(slowest, s.crux_window() / s.crux_speed())
		check(slowest >= ClimbState.CRUX_MIN_GREEN_SECONDS - 0.001, "%s: the marker is never too fast to stop in the green (%.0f ms at worst)" % [r.id, slowest * 1000.0])
	# The crux points a grade adds take turns with their names, so a pitch
	# with three of them doesn't read "Thin jams" three times.
	var named_apart := true
	for r in Guidebook.routes():
		for p in r.pitches.size():
			var spec := ClimbProfiles.pitch_spec(r, p)
			var seen := {}
			for row: int in spec.cruxes:
				var crux := ClimbProfiles.crux_at(spec, row)
				if crux.kind == "layback" or spec.has("crux_points"):
					continue
				named_apart = named_apart and not seen.has(crux.name) and crux.name != "The crux"
				seen[crux.name] = true
	check(named_apart, "no pitch repeats a crux name")
	check(counts.swan_slab == 1 and counts.firefall_slab == 1, "the first climbs have a single crux")
	check(counts.glacier_point_apron < counts.higher_cathedral_spire and counts.higher_cathedral_spire < counts.steck_salathe \
		and counts.steck_salathe < counts.astroman and counts.astroman < counts.the_nose, "crux points grow with the grade (Apron %d, Spire %d, Steck-Salathe %d, Astroman %d, the Nose %d)" % [counts.glacier_point_apron, counts.higher_cathedral_spire, counts.steck_salathe, counts.astroman, counts.the_nose])
	var kit := {"climbing_shoes": 1}
	var speeds: Array[float] = []
	for id in ["swan_slab", "firefall_slab", "higher_cathedral_spire", "astroman", "the_nose"]:
		var state := ClimbState.new(route(id), 4, 1, kit)
		state.pitch = route(id).pitches.find(route(id).pitches.max())
		state._start_pitch()
		speeds.append(state.crux_speed())
	var faster := true
	for i in range(1, speeds.size()):
		faster = faster and speeds[i] > speeds[i - 1]
	check(faster, "the meter is faster on each harder climb (%s)" % ", ".join(speeds.map(func(v): return "%.2f" % v)))
	check(ClimbProfiles.recommended_food(route("the_nose")) > int(ClimbProfiles.get_profile("the_nose").food), "the route card asks for spare food for the cruxes")


func test_weather_and_snow() -> void:
	var lyell := route("lyell_glacier")
	var morning := ClimbState.new(lyell, 0, 2, kit_for(lyell))
	morning.start_minutes = 6 * 60
	var afternoon := ClimbState.new(lyell, 0, 2, kit_for(lyell))
	afternoon.start_minutes = 15 * 60
	check(afternoon.move_cost(1, afternoon.holds[1].keys()[0]) > morning.move_cost(1, morning.holds[1].keys()[0]), "afternoon slush and storms cost more than a dawn start")
	check(afternoon.is_stormy() and not morning.is_stormy(), "thunderstorms build over the high country after two")
	var valley := ClimbState.new(route("nutcracker"), 4, 1, kit_for(route("nutcracker")))
	valley.start_minutes = 15 * 60
	check(not valley.is_stormy(), "the valley doesn't storm")
	morning.stamina = 1
	morning.move(_up(morning))
	check(morning.status == ClimbState.Status.CLIMBING and morning.falls == 1 and "self-arrest" in morning.message, "an ice axe stops a slide on the glacier")


## Wall weather (WallWeather): wet rock, wind, heat and the lightning that
## sends you down in the high country.
func test_wall_weather() -> void:
	var slab := route("firefall_slab")
	var dry := ClimbState.new(slab, 0, 3, kit_for(slab))
	var wet := ClimbState.new(slab, 0, 3, kit_for(slab))
	wet.conditions = WallWeather.CALM.duplicate()
	wet.conditions.dry_hour = 11.0
	check(wet.is_wet() and not dry.is_wet(), "rock wet from yesterday's rain is wet at 8 AM")
	var c: int = dry.holds[1].keys()[0]
	check(wet.move_cost(1, c) == dry.move_cost(1, c) + ClimbState.WET_FRICTION, "wet slab costs more (%d against %d)" % [wet.move_cost(1, c), dry.move_cost(1, c)])
	check(is_equal_approx(dry.crux_window() - wet.crux_window(), ClimbState.WET_WINDOW), "wet rock narrows the crux meter's green")
	wet.start_minutes = 12 * 60
	check(not wet.is_wet() and wet.move_cost(1, c) == dry.move_cost(1, c), "...and it's dry once the sun has been on it")
	var rain := ClimbState.new(route("nutcracker"), 4, 1, kit_for(route("nutcracker")))
	rain.conditions = WallWeather.CALM.duplicate()
	rain.conditions.rain = 0.8
	rain.conditions.dry_hour = 24.0
	rain.start_minutes = 15 * 60
	check(rain.is_stormy() and rain.is_wet() and not rain.is_alpine_storm(), "a rainy day rains on the valley's walls")
	# Wind blows on the upper pitches of a long route, not on a short one.
	var nose := route("the_nose")
	var windy := ClimbState.new(nose, 10, 1, kit_for(nose))
	windy.conditions = WallWeather.CALM.duplicate()
	windy.conditions.wind = true
	check(not windy.is_windy(), "no wind at the foot of the Nose")
	windy.pitch = ClimbState.WIND_FROM_PITCH
	windy._start_pitch()
	var calm := ClimbState.new(nose, 10, 1, kit_for(nose))
	calm.pitch = ClimbState.WIND_FROM_PITCH
	calm._start_pitch()
	check(windy.is_windy() and is_equal_approx(calm.crux_window() - windy.crux_window(), ClimbState.WIND_WINDOW), "wind up high narrows the green")
	var swan := ClimbState.new(route("swan_slab"), 0, 1, kit_for(route("swan_slab")))
	swan.conditions = windy.conditions.duplicate()
	check(not swan.is_windy(), "a one-pitch climb is out of the wind")
	# Heat: the midday sun on a sunny face, in summer.
	var hot := ClimbState.new(nose, 10, 1, kit_for(nose))
	hot.conditions = WallWeather.CALM.duplicate()
	hot.conditions.hot = true
	hot.start_minutes = 13 * 60
	var cool := ClimbState.new(nose, 10, 1, kit_for(nose))
	cool.start_minutes = 13 * 60
	var hc: int = hot.holds[1].keys()[0]
	check(hot.is_hot() and hot.move_cost(1, hc) == cool.move_cost(1, hc) + ClimbState.HEAT_PENALTY, "El Cap in the summer sun at 1 PM costs more each move")
	hot.start_minutes = 9 * 60
	check(not hot.is_hot(), "...but not in the cool of the morning")
	var shady := ClimbState.new(route("steck_salathe"), 4, 1, kit_for(route("steck_salathe")))
	shady.conditions = hot.conditions.duplicate()
	shady.start_minutes = 13 * 60
	check(not shady.is_hot(), "Sentinel's north face never sees the sun")
	# The high-country storm: a warning, then the lightning sends you down.
	var peak := route("cathedral_peak")
	var calm_peak := ClimbState.new(peak, 4, 1, kit_for(peak))
	calm_peak.start_minutes = 16 * 60
	calm_peak.move(_up(calm_peak))
	check(calm_peak.status == ClimbState.Status.CLIMBING, "in calm conditions the lightning never sends you down")
	var stormy := ClimbState.new(peak, 4, 1, kit_for(peak))
	stormy.conditions = WallWeather.CALM.duplicate()
	stormy.conditions.storm_hour = 14.0
	stormy.conditions.lightning = true
	stormy.start_minutes = 14 * 60 + 10
	stormy.take_events()
	stormy.move(_up(stormy))
	var types := stormy.take_events().map(func(e): return e.type)
	check(stormy.status == ClimbState.Status.CLIMBING and "storm" in types and "Thunder" in stormy.message, "thunder warns you when the storm builds (%s)" % stormy.message)
	stormy.minutes += 60
	stormy.move(_up(stormy))
	types = stormy.take_events().map(func(e): return e.type)
	check(stormy.status == ClimbState.Status.RETREATED and "lightning" in types, "an hour later the lightning sends you down")
	check(not stormy.is_wet() or stormy.is_stormy(), "the storm wets the rock")


## The day's conditions come from the date and the route's place, and the
## route card's forecast says what they'll do.
func test_wall_forecast() -> void:
	var a := WallWeather.on_day("the_nose", 1, GameClock.Season.SPRING, 5)
	check(a == WallWeather.on_day("the_nose", 1, GameClock.Season.SPRING, 5), "a day's wall weather is the same every time")
	var rain_day := -1
	for d in range(1, GameClock.DAYS_PER_SEASON):
		if Weather.on_day(1, GameClock.Season.SPRING, d).rain > 0.0 and Weather.on_day(1, GameClock.Season.SPRING, d + 1).rain <= 0.0:
			rain_day = d
			break
	check(rain_day > 0, "spring has a rainy day followed by a dry one")
	if rain_day > 0:
		var soaked := WallWeather.on_day("the_nose", 1, GameClock.Season.SPRING, rain_day)
		var after := WallWeather.on_day("the_nose", 1, GameClock.Season.SPRING, rain_day + 1)
		var shade := WallWeather.on_day("steck_salathe", 1, GameClock.Season.SPRING, rain_day + 1)
		check(soaked.dry_hour >= 24.0 and soaked.rain > 0.0, "it rains on the wall on a rainy day")
		check(after.dry_hour >= WallWeather.DRY_EARLIEST and after.dry_hour < shade.dry_hour, "the next morning the sunny face dries first (%.1f, the shady one %.1f)" % [after.dry_hour, shade.dry_hour])
		check(WallWeather.forecast(route("the_nose"), after)[0][0].begins_with("Wet rock until"), "the forecast says when it dries")
	var storms := 0
	var valley_storms := 0
	for d in range(1, GameClock.DAYS_PER_SEASON + 1):
		if WallWeather.on_day("cathedral_peak", 1, GameClock.Season.SUMMER, d).storm_hour >= 0.0:
			storms += 1
		if WallWeather.on_day("the_nose", 1, GameClock.Season.SUMMER, d).storm_hour >= 0.0:
			valley_storms += 1
	check(storms >= 14 and storms < GameClock.DAYS_PER_SEASON and valley_storms == 0, "most summer afternoons storm in the high country, never in the Valley (%d of %d)" % [storms, GameClock.DAYS_PER_SEASON])
	var peak := WallWeather.CALM.duplicate()
	peak.storm_hour = 14.0
	peak.lightning = true
	var lines := WallWeather.forecast(route("cathedral_peak"), peak).map(func(l): return l[0])
	check("Storms after 2 PM" in lines and "Lightning by 3 PM: go down" in lines, "the high-country forecast names the storm and the lightning (%s)" % ", ".join(lines))
	check(WallWeather.forecast(route("swan_slab"), WallWeather.CALM)[0][0] == "Dry rock, light winds", "a calm day in the Valley says so")
	check(WallWeather.guidebook_lines().size() == 2, "the guidebook has today's conditions")


func test_nights() -> void:
	var nose := route("the_nose")
	var kit := kit_for(nose)
	Inventory.items.clear()
	Inventory.add("acorn_cake", 4)
	var state := _nose_at(kit, 2)
	state.stamina = 60
	state.move(_up(state))
	check(state.nights_spent == 1 and state.stamina == ClimbState.MAX_STAMINA, "El Cap Tower: a night on the ledge")
	var night_event := false
	for e in state.take_events():
		night_event = night_event or (e.type == "bivy" and e.place == "ledge")
	check(night_event, "the night is reported to the screen")
	Inventory.items.clear()
	state = _nose_at(kit, 2)
	state.move(_up(state))
	check(state.status == ClimbState.Status.RETREATED, "no meal, no night on the wall")
	Inventory.items.clear()


## A Nose climb standing one move below the top of pitch [param index] (0-based).
func _nose_at(kit: Dictionary, index: int) -> ClimbState:
	var state := ClimbState.new(route("the_nose"), 10, 1, kit)
	state.pitch = index
	state._start_pitch()
	state.row = state.top_row - 1
	return state


## The food rules: no eating at full stamina, the night meals are kept, small
## food goes first, and the route card counts meals as well as energy.
func test_eating() -> void:
	var nose := route("the_nose")
	var kit := kit_for(nose)
	Inventory.items.clear()
	Inventory.add("acorn_cake", 4)
	var state := ClimbState.new(nose, 10, 1, kit)
	check(not state.eat("acorn_cake") and "not hungry" in state.message and Inventory.count("acorn_cake") == 4, "you can't eat at full stamina")
	check(not state.can_eat(), "no 'E: eat' at full stamina")
	state.stamina = 20
	var eaten := 0
	for i in 6:
		if state.can_eat() and state.eat(state.next_food()):
			eaten += 1
		state.stamina = 20
	check(eaten == 2 and Inventory.count("acorn_cake") == 2 and state.meals_in_pack() == nose.nights, "eating at every belay leaves a meal for each of the two nights (%d eaten)" % eaten)
	check(not state.eat("acorn_cake") and "Save this" in state.message, "the last meals are saved for the nights")
	# Play on from El Cap Tower: the night is still there.
	state = _nose_at(kit, 2)
	state.stamina = 60
	state.move(_up(state))
	check(state.nights_spent == 1 and Inventory.count("acorn_cake") == 1, "a climber who ate at the belays still gets the first night")
	# Small food first, and what's a meal.
	Inventory.items.clear()
	Inventory.add("trail_mix", 1)
	Inventory.add("dried_apples", 2)
	var lunch := ClimbState.new(route("nutcracker"), 4, 1, kit_for(route("nutcracker")))
	lunch.stamina = 40
	check(lunch.next_food() == "dried_apples" and lunch.meals_in_pack() == 1, "dried apples go first, trail mix is a real meal")
	# The route card: energy alone isn't enough for a night on the wall.
	Inventory.items.clear()
	Inventory.add("dried_apples", 20)
	var wall := ClimbState.new(nose, 10, 1, kit)
	var advice := int(ClimbProfiles.get_profile("the_nose").get("food", 0))
	check(FoodDB.carried_energy() >= advice and wall.meals_in_pack() == 0 and not wall.food_ready(advice), "20 dried apples have the energy but no night meals")
	Inventory.items.clear()
	Inventory.add("acorn_cake", ceili(advice / 45.0))
	check(wall.food_ready(advice) and wall.meals_in_pack() >= nose.nights, "acorn cakes for the energy and the nights turn the card green")
	Inventory.items.clear()
	# The smallest real meal goes for the night.
	Inventory.add("acorn_cake", 1)
	Inventory.add("trail_mix", 1)
	state = _nose_at(kit, 2)
	state.move(_up(state))
	check(state.nights_spent == 1 and Inventory.count("trail_mix") == 0 and Inventory.count("acorn_cake") == 1, "the night eats the smallest real meal")
	Inventory.items.clear()


## A night lasts until 6:30 the next morning; the calendar moves on; the nights
## fall where the profile says.
func test_nights_by_the_clock() -> void:
	var nose := route("the_nose")
	var kit := kit_for(nose)
	Inventory.items.clear()
	Inventory.add("acorn_cake", 8)
	for start_hour in [9.0, 14.0, 19.5, 25.0]:
		var state := _nose_at(kit, 2)
		state.start_minutes = int(start_hour * 60)
		state.move(_up(state))
		var wake := state.start_minutes + state.minutes
		check(wake % (24 * 60) == ClimbState.WAKE_MINUTES, "a night starting at %.1f h ends at 6:30 (%d)" % [start_hour, wake % (24 * 60)])
		check(wake / (24 * 60) == state.start_minutes / (24 * 60) + (0 if start_hour >= 24.0 else 1), "...on the next morning")
	# Nights land on the pitches the profile marks: El Cap Tower and the Great Roof.
	var camp := _nose_at(kit, 5)
	camp.move(_up(camp))
	check(camp.nights_spent == 0, "Camp IV is a rest, not a night")
	var roof := _nose_at(kit, 6)
	roof.move(_up(roof))
	var places: Array[String] = []
	for e in roof.take_events():
		if e.type == "bivy":
			places.append(e.place)
	check(roof.nights_spent == 1 and places == ["hanging"], "the Great Roof is the hanging camp")
	# The whole Nose by the bot: two nights, ending on the third morning or afternoon.
	food_for(nose)
	var full := ClimbState.new(nose, 10, 2, kit)
	full.start_minutes = 6 * 60
	ClimbBot.new().play(full)
	places.clear()
	for e in full.take_events():
		if e.type == "bivy":
			places.append(e.place)
	var end := full.start_minutes + full.minutes - full.nights_spent * 24 * 60
	check(full.status == ClimbState.Status.TOPPED_OUT and places == ["ledge", "hanging"], "the Nose has its nights at El Cap Tower and the Great Roof")
	check(end >= ClimbState.WAKE_MINUTES and end < 18 * 60, "a 6 AM start tops out the Nose on the third day, in the morning or afternoon (%d:%02d)" % [end / 60, end % 60])
	# The calendar: each night is a new day, not a pass-out, and food keeps spoiling.
	var saved := GameClock.save_data()
	GameClock.day = 3
	GameClock.minutes = 6 * 60
	Inventory.items.clear()
	Inventory.add("miners_lettuce", 1)
	Inventory.add("acorn_cake", 1)
	var passed_out := GameClock.advance_through_nights(full.minutes, full.nights_spent)
	check(not passed_out and GameClock.day == 5 and GameClock.minutes == end, "the Nose ends two days later, at %d:%02d, without passing out" % [end / 60, end % 60])
	check(Inventory.count("miners_lettuce") == 0 and Inventory.count("acorn_cake") == 1, "the days on the wall spoil fresh food but not cakes")
	GameClock.minutes = 6 * 60
	check(GameClock.advance_through_nights(20 * 60, 0), "a day climb that runs past 2 AM passes you out")
	GameClock.load_data(saved)
	Inventory.items.clear()


## Climbs that would still be going at 2 AM aren't started.
func test_late_starts() -> void:
	var apron := route("glacier_point_apron")
	check(ClimbState.starts_too_late(apron, 23 * 60 + 30), "a 11:30 PM start on the Apron is refused (about %d min)" % ClimbState.estimate_minutes(apron))
	check(not ClimbState.starts_too_late(apron, 8 * 60), "...but the morning is fine")
	check(not ClimbState.starts_too_late(route("the_nose"), 23 * 60), "a climb with nights on the wall isn't held to the curfew")
	for r in Guidebook.routes():
		if r.nights > 0:
			continue
		var slowest := 0
		for seed in 12:
			food_for(r)
			var state := ClimbState.new(r, int(kit_for(r).get("cam", 0)), seed, kit_for(r))
			ClimbBot.new().play(state)
			slowest = maxi(slowest, state.minutes)
		check(ClimbState.estimate_minutes(r) >= slowest and ClimbState.estimate_minutes(r) < slowest * 2, "%s: the estimate (%d min) covers the slowest climb (%d) without much slack" % [r.id, ClimbState.estimate_minutes(r), slowest])
	Inventory.items.clear()


func test_snow_rules() -> void:
	var lyell := route("lyell_glacier")
	var kit := kit_for(lyell)
	var slush := ClimbState.new(lyell, 0, 2, kit)
	slush.start_minutes = 13 * 60
	var storm := ClimbState.new(lyell, 0, 2, kit)
	storm.start_minutes = 15 * 60
	var dawn := ClimbState.new(lyell, 0, 2, kit)
	dawn.start_minutes = 6 * 60
	var c: int = dawn.holds[1].keys()[0]
	check(not slush.is_stormy() and storm.is_stormy(), "storms start after STORM_HOUR (2:30 PM), slush after noon")
	check(slush.move_cost(1, c) == dawn.move_cost(1, c) + 1 and storm.move_cost(1, c) == dawn.move_cost(1, c) + 1, "slush and storm don't stack (%d, %d, %d)" % [dawn.move_cost(1, c), slush.move_cost(1, c), storm.move_cost(1, c)])
	var minutes_before := dawn.minutes
	check(not dawn.can_chalk() and not dawn.chalk_up() and dawn.minutes == minutes_before and not dawn.chalked_this_pitch, "chalk does nothing on snow, so it isn't offered")
	var rock := ClimbState.new(route("nutcracker"), 4, 1, kit_for(route("nutcracker")))
	check(not rock.can_chalk(), "no chalking on a ledge")
	rock.move(_up(rock))
	check(rock.can_chalk() and rock.chalk_up(), "chalk works on rock")
	var firefall := ClimbState.new(route("firefall_slab"), 0, 1, kit_for(route("firefall_slab")))
	check(not rock.route_has_fixed_pieces() and firefall.route_has_fixed_pieces(), "only routes with bolts or pitons show the quickdraw slot")


## Midnight Lightning: no rope, the real holds every time, a miss means the
## pad, and a session is a handful of tries.
func test_boulder() -> void:
	var r := route("midnight_lightning")
	var kit := kit_for(r)
	var a := ClimbState.new(r, 4, 1, kit)
	var b := ClimbState.new(r, 4, 99, kit)
	check(str(a.holds) == str(b.holds), "a boulder problem's holds are the same every time")
	check(a.cams_per_pitch == 0 and a.quickdraws_per_pitch == 0 and not a.protect(), "no rope and no gear on a boulder")
	check(a.can_chalk(), "you can chalk up on the pad before a try")
	check(a.crux_rows() == [3, 5, 7] and ClimbProfiles.crux_at(a.spec, 7).kind == "mash", "the bolt hold, the swing and the mantel are the cruxes")
	# Climb to the first crux and miss it: you land on the pad.
	a.interactive = true
	var guard := 0
	while a.pending.is_empty() and guard < 10:
		guard += 1
		a.move(_up(a))
	a.resolve_crux("slip")
	check(a.row == 0 and a.falls == 1 and a.status == ClimbState.Status.CLIMBING and a.tries_left() == ClimbState.BOULDER_TRIES - 1, "miss a crux and you drop onto the pad, one try down")
	check(a.stamina < ClimbState.MAX_STAMINA, "...a little more tired for the next try")
	for i in ClimbState.BOULDER_TRIES - 1:
		guard = 0
		while a.pending.is_empty() and a.status == ClimbState.Status.CLIMBING and guard < 10:
			guard += 1
			a.move(_up(a))
		a.resolve_crux("slip")
	check(a.status == ClimbState.Status.RETREATED and a.falls == ClimbState.BOULDER_TRIES, "after %d tries the session is over" % ClimbState.BOULDER_TRIES)
	# Reading the line matters: the careful climber shakes out on the ledge
	# before the swing; the greedy one runs out of arms on the mantel.
	food_for(r)
	var careful := ClimbState.new(r, 0, 2, kit)
	ClimbBot.new().play(careful)
	check(careful.status == ClimbState.Status.TOPPED_OUT and careful.style_rating() == "Flash", "a careful climber flashes it with good timing (%d stamina to spare)" % careful.stamina)
	check(careful.stamina <= 15, "...but only just: it's a hard problem (%d to spare)" % careful.stamina)
	food_for(r)
	var greedy := ClimbState.new(r, 0, 2, kit)
	var bot := ClimbBot.new()
	bot.greedy = true
	bot.play(greedy)
	check(greedy.status != ClimbState.Status.TOPPED_OUT, "grabbing the cheapest hold and never shaking out doesn't get up it")
	Inventory.items.clear()


func test_fixed_ropes() -> void:
	var nose := route("the_nose")
	for stamina in [1, 2, 3]:
		var state := ClimbState.new(nose, 10, 3, kit_for(nose))
		state.stamina = stamina
		var jugged := false
		for dx in [-1, 0, 1]:
			if state.can_jug(dx):
				jugged = state.jug(dx)
				break
		check(jugged and state.status == ClimbState.Status.CLIMBING and state.falls == 0 and state.stamina >= 1, "jugging a fixed rope at %d stamina doesn't fall (%d left)" % [stamina, state.stamina])


## The probe: a climb that ends past 2 AM sends the player home mid-way through
## ClimbStart.climb(). The travel to the top must not call on the detached node.
func test_climb_ending_past_the_curfew() -> void:
	SaveManager.save_path = "user://climb_test_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	world._enter_region("curry_village", "apron_trailhead")
	await get_tree().process_frame
	var start: ClimbStart = world.find_child("GlacierPointApron", true, false)
	check(start != null and start.route.destination_hub != "", "the Apron's start is in Curry Village and leads somewhere")
	QuestLog.record_climb(start.route.id) # no tick report to wait on
	Gear.owned = kit_for(start.route)
	var day := GameClock.day
	GameClock.paused = false
	GameClock.minutes = 23 * 60 + 30
	var done := [false]
	ClimbV2.force = false
	var run := func():
		await start.climb(world.player)
		done[0] = true
	run.call()
	await get_tree().process_frame
	var screen: ClimbMinigame = null
	for child in get_tree().root.get_children():
		if child is ClimbMinigame:
			screen = child
	check(screen != null and GameClock.paused, "the climbing screen is up and the clock waits")
	if screen == null:
		ClimbV2.force = null
		world.queue_free()
		return
	screen.state.status = ClimbState.Status.TOPPED_OUT
	screen.finished.emit(true, 300)
	screen.queue_free()
	for i in 6:
		await get_tree().process_frame
	ClimbV2.force = null
	check(done[0], "the climb finishes without an error when it ends past the curfew")
	# The player is passed out and sent home to a new day.
	var waited := 0.0
	while world.region.region_id != Cabin.ROOM_REGION and waited < 6.0:
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
	check(world.region.region_id == Cabin.ROOM_REGION and GameClock.day == day + 1, "a climb that runs past 2 AM ends with the player passed out, waking in the cabin")
	world.queue_free()
	await get_tree().process_frame
	SaveManager.delete_save()
	Inventory.items.clear()
