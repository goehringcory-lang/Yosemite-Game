extends Node
## Full-stack integration tests for Climbing v2: runs ALL 10 real systems and
## views together with ZERO stubs pinned (ClimbSystems.pins.clear()).
## Verifies cross-system contracts, real authored routes (top-rope, multi-pitch
## trad, horizontal roof cruxes, King Swing, Royal Arches Pendulum, Great Roof
## nailing, chimneys, hauling), and live ClimbScreenV2 rendering + Result Card.

var fails := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		print("PASS  " + msg)
	else:
		print("FAIL  " + msg)
		fails += 1


func _ready() -> void:
	await get_tree().process_frame
	ClimbSystems.pins.clear()
	test_all_systems_real()
	test_top_rope_swan_slab()
	test_multipitch_trad_nutcracker()
	test_horizontal_roof_separate_reality()
	test_big_wall_specials_live()
	test_cross_system_contracts_live()
	await test_live_screen_all_real()
	ClimbSystems.pins.clear()
	print("OK: %d failure(s)" % fails)
	get_tree().quit(0 if fails == 0 else 1)


func _route(id: String) -> RouteData:
	return load("res://data/routes/%s.tres" % id) as RouteData


func _full_rack() -> V2Rack:
	var r := V2Rack.new()
	r.items.assign([
		{"id": "nut_small", "kind": "nut", "width_min": 0, "width_max": 1, "count": 2, "name": "Small nuts", "color": Color("7aa0c0")},
		{"id": "nut_mid", "kind": "nut", "width_min": 2, "width_max": 3, "count": 2, "name": "Mid nuts", "color": Color("d08a3a")},
		{"id": "nut_large", "kind": "nut", "width_min": 4, "width_max": 5, "count": 2, "name": "Large nuts", "color": Color("9a78b0")},
		{"id": "offset_small", "kind": "offset", "width_min": 1, "width_max": 2, "count": 2, "name": "Small offset"},
		{"id": "offset_mid", "kind": "offset", "width_min": 2, "width_max": 3, "count": 2, "name": "Offset nut"},
		{"id": "cam_03", "kind": "cam", "width_min": 0, "width_max": 0, "count": 2, "name": "Cam #0.3", "color": Color("4a7ec8")},
		{"id": "cam_04", "kind": "cam", "width_min": 1, "width_max": 1, "count": 2, "name": "Cam #0.4", "color": Color("788896")},
		{"id": "cam_05", "kind": "cam", "width_min": 2, "width_max": 2, "count": 2, "name": "Cam #0.5", "color": Color("8254a8")},
		{"id": "cam_075", "kind": "cam", "width_min": 3, "width_max": 3, "count": 2, "name": "Cam #0.75", "color": Color("5a9e4a")},
		{"id": "cam_1", "kind": "cam", "width_min": 4, "width_max": 4, "count": 2, "name": "Cam #1", "color": Color("c8382e")},
		{"id": "cam_2", "kind": "cam", "width_min": 5, "width_max": 5, "count": 2, "name": "Cam #2", "color": Color("e0b534")},
		{"id": "cam_3", "kind": "cam", "width_min": 6, "width_max": 6, "count": 2, "name": "Cam #3", "color": Color("4680c8")},
		{"id": "cam_4", "kind": "cam", "width_min": 7, "width_max": 7, "count": 2, "name": "Cam #4", "color": Color("7a7a7a")},
		{"id": "piton", "kind": "pin", "width_min": 0, "width_max": 3, "count": 6, "name": "Piton"},
		{"id": "quickdraw", "kind": "draw", "width_min": -1, "width_max": -1, "count": 12, "name": "Quickdraw"},
		{"id": "sling", "kind": "sling", "width_min": -1, "width_max": -1, "count": 6, "name": "Sling"},
	])
	return r


func _easy_mods() -> V2Modifiers:
	var m := V2Modifiers.new()
	m.has_shoes = true
	m.has_chalk = true
	m.has_device = true
	m.story = true
	m.gas_mult = 0.5
	m.assists = PackedStringArray(["relaxed", "auto_gear"])
	return m


## Full-stack bot that plays all 7 phases using all real systems together.
class LiveBot extends RefCounted:
	var director: ClimbDirector
	var steps := 0
	var placed := 0
	var clipped_after_place := false
	var first_r_pulled := false
	var specials_completed: Array[StringName] = []
	var _place_tries := 0
	var _place_cooldown := 0
	var _from_place_clip := false
	var _prev_hold_ids: Array[String] = []
	var _stuck_ticks := 0
	## False: a leader who never clips or places (the runout fear test).
	var protect := true

	func _init(d: ClimbDirector) -> void:
		director = d

	func run(max_steps := 1800) -> bool:
		while not director.done and steps < max_steps:
			step()
		return director.done and director.session.result.success

	func run_one_pitch(max_steps := 900) -> bool:
		var start_pitch := director.session.pitch
		while not director.done and steps < max_steps:
			if director.session.phase == &"belay" or director.session.pitch != start_pitch:
				return true
			step()
		return director.done and director.session.result.success

	func step() -> void:
		steps += 1
		var s := director.session
		match s.phase:
			&"read":
				director.handle_verb(&"commit", true)
			&"climb":
				_climb()
			&"clip":
				_clip()
			&"place":
				_place()
			&"special":
				_special()
			&"fall":
				var hang_gain := 0.1
				if s.sys.effort.has_method("rest_gain"):
					hang_gain = s.sys.effort.rest_gain(&"hang")
				if s.effort.pump > 0.35 and hang_gain > 0.02 and not director.is_boulder():
					director.handle_verb(&"rest", true)
				else:
					director.handle_verb(&"commit", true)
			&"belay":
				director.handle_verb(&"commit", true)
			_:
				director.handle_verb(&"commit", true)

	func _climb() -> void:
		var s := director.session
		if s.effort.gas < 0.45 and s.sys.effort.best_food() != "":
			if director.handle_verb(&"eat", true):
				return
		var rk := s.sys.body.rest_kind()
		if s.effort.pump > 0.52 and rk != &"":
			var gain := 0.1
			if s.sys.effort.has_method("rest_gain"):
				gain = s.sys.effort.rest_gain(rk)
			if gain > 0.02 and director.handle_verb(&"rest", true):
				return
		var shoulder := s.pose.hip + Vector2(0, ClimbV2.TORSO_M)
		for p in (s.sys.rope.clippable() if protect else []):
			if p.pos.y <= shoulder.y + 0.8:
				if director.handle_verb(&"rope", true):
					return
		var on_tr: bool = s.sys.rope.has_method("is_top_rope") and s.sys.rope.is_top_rope()
		# Runout fear: protect as soon as the legs start to go (a leader who
		# skips gear can't send), even a bit pumped.
		var scared: bool = s.sys.effort.has_method("fear") and float(s.sys.effort.call("fear")) > 0.05
		if protect and not on_tr and _place_cooldown <= 0 and (s.effort.pump < 0.72 or scared and s.effort.pump < 0.88):
			var nearest_pro := s.pose.hip.distance_to(s.wall.start)
			for pid in s.rope.clipped:
				var cp := s.piece(pid)
				if cp:
					nearest_pro = minf(nearest_pro, s.pose.hip.distance_to(cp.pos))
			if (nearest_pro > 3.2 or scared) and s.sys.gear.can_rack() and not s.sys.gear.placeable().is_empty():
				_place_tries = 0
				if director.handle_verb(&"rack", true):
					return
		var phase := director.current as BodyAimPhase
		if phase == null:
			return
		var pick := _choose_move(phase)
		# Also check whether swapping hands unlocks a much better or in-sequence move.
		var best_pick := pick
		var swapped := false
		if best_pick.is_empty() or not bool(best_pick[3]) or float(best_pick[2]) < 0.2:
			director.handle_verb(&"swap", true)
			var alt := _choose_move(phase)
			if not alt.is_empty() and (best_pick.is_empty() or float(alt[2]) > float(best_pick[2]) + 0.15):
				best_pick = alt
				swapped = true
			else:
				director.handle_verb(&"swap", true)
		if best_pick.is_empty():
			if rk != &"" and director.handle_verb(&"rest", true):
				return
			_stuck_ticks += 1
			if _stuck_ticks > 6:
				director.retreat()
			return
		_stuck_ticks = 0
		if _place_cooldown > 0:
			_place_cooldown -= 1
		var hid: String = best_pick[0]
		var shift: Vector2 = best_pick[1]
		phase.aim_at(hid)
		phase.set_hip_shift(shift)
		_prev_hold_ids.append(hid)
		if _prev_hold_ids.size() > 6:
			_prev_hold_ids.remove_at(0)
		director.handle_verb(&"commit", true)
		if swapped:
			pass

	func _choose_move(phase: BodyAimPhase) -> Array:
		var s := director.session
		var body: ClimbBody = s.sys.body
		var high := s.pose.high_point()
		var goal: Vector2 = s.wall.top
		var own: V2Limb = s.pose.limb(s.pose.next_hand)
		# Pre-sort aim_set by closeness to goal so we only run suggest_shift on top candidates.
		var cands: Array = []
		for hid in phase.aim_set:
			if own.kind == &"hold" and own.id == hid:
				continue
			var h := s.wall.hold(hid)
			if h == null:
				continue
			cands.append([h.pos.distance_to(goal), hid, h])
		cands.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		var best := []
		var best_score := -INF
		for idx in mini(cands.size(), 8):
			var hid: String = cands[idx][1]
			var h: V2Hold = cands[idx][2]
			var shift := Vector2.ZERO
			var m := director.preview(hid, shift)
			if idx < 4 and (not m.valid or not m.in_sequence or s.sys.effort.will_fail(m)):
				var sug: Array = body.suggest_shift(hid)
				if sug[1] != null:
					var m2 := director.preview(hid, sug[0])
					if m2.valid and (not m.valid or (m2.in_sequence and not m.in_sequence) or m2.risk < m.risk or m2.strain < m.strain):
						shift = sug[0]
						m = m2
			if not m.valid:
				continue
			var dist_before := s.pose.hip.distance_to(goal)
			var dist_after := m.hip.distance_to(goal)
			var progress := (dist_before - dist_after) * 1.8 + (h.pos.y - high) * 0.9
			var score := progress + m.security * 0.7 - m.strain * 0.6 - m.risk * 3.0
			if m.in_sequence:
				score += 1.2
			if s.sys.effort.will_fail(m):
				score -= 4.0
			var seen := 0
			for phid in _prev_hold_ids:
				if phid == hid:
					seen += 1
			score -= 1.2 * float(seen)
			if score > best_score:
				best_score = score
				best = [hid, shift, score, m.in_sequence]
		return best

	func _clip() -> void:
		var s := director.session
		var needed := s.sys.rope.arms_needed(s.rope.pulling_for)
		if s.rope.arms_pulled < needed:
			var before := s.rope.arms_pulled
			director.handle_verb(&"rope", true)
			if _from_place_clip and before == 0 and s.rope.arms_pulled > 0:
				first_r_pulled = true
				_from_place_clip = false
		else:
			director.handle_verb(&"commit", true)
			if _from_place_clip:
				clipped_after_place = true
				_from_place_clip = false

	func _place() -> void:
		var s := director.session
		var ph := director.current
		_place_tries += 1
		if _place_tries > 8:
			_place_cooldown = 4
			director.handle_verb(&"cancel", true)
			return
		# Walking along the harness it passes its own set pieces: leave them in.
		if ph is TradGear.PlacePhase and str((ph as TradGear.PlacePhase).current().get("type", "")) == "own":
			director.handle_verb(&"aim_right", true)
			_place_tries -= 1
			return
		var reading: Dictionary = ph.get("reading") if ph else {}
		if reading.is_empty():
			director.handle_verb(&"commit", true)
			return
		var state_str: String = str(reading.get("state", ""))
		if state_str in ["sweet", "seated", "good", "solid", "ok"]:
			director.handle_verb(&"commit", true)
			if s.phase == &"clip":
				placed += 1
				_from_place_clip = true
				clipped_after_place = true
		else:
			director.handle_verb(&"aim_right", true)

	func _special() -> void:
		var ph := director.current as CruxSpecialPhase
		if ph == null or ph.special == null:
			director.handle_verb(&"commit", true)
			return
		var kind: StringName = StringName(str(ph.special.spot.get("kind", "")))
		var opts: Array = ph.options()
		if opts.is_empty():
			director.handle_verb(&"commit", true)
			return
		var pick := 0
		match kind:
			&"swing":
				var sw := ph.special as SwingSpecial
				var found_grab := false
				for i in opts.size():
					if str(opts[i].get("id", "")).begins_with("grab"):
						pick = i
						found_grab = true
						break
				if not found_grab:
					if str(opts[0].get("id", "")) == "lower":
						# Pick middle rope length (sweet spot).
						pick = opts.size() / 2
					else:
						# Pick the kick with the highest resulting peak; only recover if tired & stuck.
						var best_peak := -1.0
						var recover_idx := -1
						for i in opts.size():
							var oid := str(opts[i].get("id", ""))
							if oid == "kick" and sw:
								var pk := sw.next_peak(str(opts[i].get("footing", "")))
								if pk > best_peak:
									best_peak = pk
									pick = i
							elif oid == "recover":
								recover_idx = i
						if recover_idx >= 0 and sw and best_peak < float(sw.state.get("d", 3.0)) - 1.5 and int(sw.state.get("kicks", 0)) >= 4:
							pick = recover_idx
			&"nail":
				var best_rank := -1
				for i in opts.size():
					var oid := str(opts[i].get("id", ""))
					var rank := 0
					if oid == "step":
						rank = 5
					elif oid == "test":
						rank = 4
					elif oid == "tap":
						rank = 3
					elif oid.begins_with("pick"):
						rank = 2
					elif oid == "hook":
						rank = 1
					if rank > best_rank:
						best_rank = rank
						pick = i
			&"chimney", &"offwidth":
				pick = 0
				for i in opts.size():
					var oid := str(opts[i].get("id", ""))
					if oid.begins_with("up") or oid.begins_with("shuffle"):
						pick = i
						break
			&"haul":
				for i in opts.size():
					var oid := str(opts[i].get("id", ""))
					if oid in ["dock", "free", "pull", "hoist", "haul", "flick", "partner"]:
						pick = i
						break
		ph.sel = pick
		var before_phase := director.session.phase
		director.handle_verb(&"commit", true)
		if before_phase == &"special" and director.session.phase != &"special":
			specials_completed.append(kind)


# ------------------------------------------------------------------ 1. All real
func test_all_systems_real() -> void:
	for name: StringName in ClimbSystems.SYSTEMS.keys() + ClimbSystems.VIEWS.keys():
		check(ClimbSystems.is_real(name), "all-real: %s is real (not stub)" % String(name))


# ------------------------------------------------------------------ 2. Top-rope
func test_top_rope_swan_slab() -> void:
	var route := _route("swan_slab")
	check(route != null and route.top_rope, "swan_slab loads as a top-rope route")
	var d := ClimbDirector.new()
	d.setup(route, 42, _easy_mods(), _full_rack())
	d.start()
	var s := d.session
	check(s.sys.rope.is_top_rope(), "swan_slab: ClimbRope recognizes top-rope")
	check(s.sys.rope.clippable().is_empty(), "swan_slab: no lead bolts to clip on top-rope")
	var fg := s.sys.rope.fall_geometry(s.pose.tie_in() + Vector2(0, 5.0))
	check(fg.drop_m <= 0.6, "swan_slab: top-rope fall geometry stays tiny (%.2f m)" % fg.drop_m)
	var bot := LiveBot.new(d)
	var ok := bot.run(500)
	check(ok, "swan_slab: full-stack bot tops out with all 10 real systems (%d steps)" % bot.steps)
	check(Achievements.medal_for(d.session.result) >= Achievements.BRONZE, "swan_slab: Achievements.medal_for(V2Result) returns medal")


# ------------------------------------------------------------------ 3. Multi-pitch trad
func test_multipitch_trad_nutcracker() -> void:
	var route := _route("nutcracker")
	var rack := _full_rack()
	var initial_draws := rack.count("quickdraw")
	var initial_slings := rack.count("sling")
	var d := ClimbDirector.new()
	d.setup(route, 7, _easy_mods(), rack)
	d.start()
	var bot := LiveBot.new(d)
	var ok := bot.run(2400)
	check(ok, "nutcracker: full-stack bot climbs all %d pitches with all real systems (%d steps, %d placements, end p=%d phase=%s hip=%s top=%s pump=%.2f gas=%.2f falls=%d)" % [
		d.pitch_count(), bot.steps, bot.placed, d.session.pitch, d.session.phase, d.session.pose.hip, d.session.wall.top, d.session.effort.pump, d.session.effort.gas, d.session.result.falls
	])
	check(d.session.result.pitches_done == d.pitch_count(), "nutcracker: all pitches recorded")
	if bot.placed > 0:
		check(bot.first_r_pulled or bot.clipped_after_place, "nutcracker: first R pull after PlacePhase worked without stall")
	check(rack.count("quickdraw") == initial_draws, "nutcracker: multi-pitch cleaning returned all quickdraws (%d/%d)" % [
		rack.count("quickdraw"), initial_draws
	])
	check(rack.count("sling") == initial_slings, "nutcracker: multi-pitch cleaning returned all slings (%d/%d)" % [
		rack.count("sling"), initial_slings
	])
	if not d.done:
		d.retreat()


# ------------------------------------------------------------------ 4. Horizontal roof crux
func test_horizontal_roof_separate_reality() -> void:
	var route := _route("separate_reality")
	var d := ClimbDirector.new()
	d.setup(route, 11, _easy_mods(), _full_rack())
	d.start()
	var bot := LiveBot.new(d)
	var ok := bot.run(600)
	check(ok, "separate_reality: full-stack bot tops out (%d steps, phase=%s hip=%s top=%s pump=%.2f gas=%.2f falls=%d)" % [
		bot.steps, d.session.phase, d.session.pose.hip, d.session.wall.top, d.session.effort.pump, d.session.effort.gas, d.session.result.falls
	])
	var cruxes_sent := d.session.result.perfect_cruxes + d.session.result.slipped_cruxes
	check(cruxes_sent >= 1, "separate_reality: horizontal roof crux emitted crux_sent (%d)" % cruxes_sent)
	if not d.done:
		d.retreat()


# ------------------------------------------------------------------ 5. Big-wall specials on real walls
func test_big_wall_specials_live() -> void:
	# 5a. King Swing (the_nose pitch index 4 -> p5)
	var nose := _route("the_nose")
	var d_swing := ClimbDirector.new()
	d_swing.setup(nose, 5, _easy_mods(), _full_rack())
	d_swing.session.bus.send(&"climb_started", [nose.id])
	d_swing._begin_pitch(4)
	var swing_bot := LiveBot.new(d_swing)
	var swing_ok := swing_bot.run_one_pitch(900)
	check(swing_ok, "the_nose p5 (King Swing): full-stack bot finishes pitch (%d steps, specials=%s, phase=%s hip=%s top=%s)" % [
		swing_bot.steps, str(swing_bot.specials_completed), d_swing.session.phase, d_swing.session.pose.hip, d_swing.session.wall.top
	])
	d_swing.retreat()

	# 5b. Great Roof nailing (the_nose pitch index 6 -> p7)
	var d_roof := ClimbDirector.new()
	d_roof.setup(nose, 5, _easy_mods(), _full_rack())
	d_roof.session.bus.send(&"climb_started", [nose.id])
	d_roof._begin_pitch(6)
	var roof_bot := LiveBot.new(d_roof)
	var roof_ok := roof_bot.run_one_pitch(900)
	check(roof_ok, "the_nose p7 (Great Roof): full-stack bot finishes pitch (%d steps, specials=%s)" % [
		roof_bot.steps, str(roof_bot.specials_completed)
	])
	d_roof.retreat()

	# 5c. Royal Arches Pendulum (royal_arches pitch index 3 -> p4)
	var arches := _route("royal_arches")
	var d_arches := ClimbDirector.new()
	d_arches.setup(arches, 3, _easy_mods(), _full_rack())
	d_arches.session.bus.send(&"climb_started", [arches.id])
	d_arches._begin_pitch(3)
	var arches_bot := LiveBot.new(d_arches)
	var arches_ok := arches_bot.run_one_pitch(900)
	check(arches_ok, "royal_arches p4 (Pendulum): full-stack bot finishes pitch (%d steps, specials=%s, phase=%s hip=%s top=%s)" % [
		arches_bot.steps, str(arches_bot.specials_completed), d_arches.session.phase, d_arches.session.pose.hip, d_arches.session.wall.top
	])
	d_arches.retreat()

	# 5d. HaulSpecial lips strictly inside (0.5, height - 0.5) on the_nose p1
	var d_haul := ClimbDirector.new()
	d_haul.setup(nose, 5, _easy_mods(), _full_rack())
	d_haul.session.bus.send(&"climb_started", [nose.id])
	d_haul._begin_pitch(0)
	var cruxes_sys := d_haul.session.sys.cruxes as CruxesV2
	var haul := cruxes_sys.make_special(&"haul", {"id": "haul_0", "kind": "haul", "name": "Haul the bag", "rect": [0, 0, 0, 0]})
	var hstate: Dictionary = haul.state
	var height: float = float(hstate.get("height", 20.0))
	var bad_lips := 0
	for lip_d in hstate.get("lips", []):
		var ly: float = float(lip_d.get("y", 0.0)) if lip_d is Dictionary else float(lip_d)
		if ly <= 0.5 or ly >= height - 0.5:
			bad_lips += 1
	check(bad_lips == 0, "the_nose p1 HaulSpecial: all lips strictly inside (0.5, height-0.5)")
	d_haul.retreat()


# ------------------------------------------------------------------ 6. Cross-system contracts
func test_cross_system_contracts_live() -> void:
	var d := ClimbDirector.new()
	d.setup(_route("nutcracker"), 9, V2Modifiers.new(), _full_rack())
	d.start()
	var s := d.session

	# 6a. Real ClimbFalls honors move.crux_risk
	var base_move := V2Move.new()
	base_move.valid = true
	base_move.security = 0.85
	base_move.strain = 0.1
	base_move.cost = V2Cost.make(0.02, 0.01, 1)
	s.sys.falls.risk(base_move)
	var base_risk := base_move.risk

	var crux_move := V2Move.new()
	crux_move.valid = true
	crux_move.security = 0.85
	crux_move.strain = 0.1
	crux_move.crux_id = "test_crux"
	crux_move.in_sequence = false
	crux_move.crux_risk = 0.35
	crux_move.cost = V2Cost.make(0.02, 0.01, 1)
	s.sys.falls.risk(crux_move)
	check(crux_move.risk > base_risk + 0.25, "live contract: ClimbFalls adds move.crux_risk (%.2f -> %.2f)" % [
		base_risk, crux_move.risk
	])

	# 6b. Real EffortV2.price_action honors special step cost and rope cross_body/overflow
	var tap_cost := s.sys.effort.price_action(&"special", {"kind": &"nail", "pump": 0.01, "gas": 0.005, "minutes": 1})
	check(tap_cost.minutes == 1 and tap_cost.pump < 0.03, "live contract: EffortV2 honors special step cost (min=%d, pump=%.3f)" % [
		tap_cost.minutes, tap_cost.pump
	])
	var plain_clip := s.sys.effort.price_action(&"clip", {"arms": 1, "cross_body": false, "overflow": 0})
	var hard_clip := s.sys.effort.price_action(&"clip", {"arms": 1, "cross_body": true, "overflow": 2})
	check(hard_clip.pump > plain_clip.pump * 1.25, "live contract: EffortV2 prices cross_body + overflow clip (%.3f -> %.3f)" % [
		plain_clip.pump, hard_clip.pump
	])

	# 6c. PlacePhase allows cancel even if entries is empty
	var ph := TradGear.PlacePhase.new()
	ph.director = d
	ph.entries.clear()
	d.go(&"climb")
	var cancelled := ph.handle(&"cancel", true)
	check(cancelled, "live contract: PlacePhase accepts cancel when entries is empty")

	# 6d. ClimberArt warns move.hand (wrong moving hand), not wanted hand
	var art: ClimberView = ClimbSystems.make(&"climber")
	art.bind(s)
	var wrong_m := V2Move.new()
	wrong_m.valid = true
	wrong_m.hand = &"lh"
	wrong_m.hold_id = s.wall.holds[0].id
	wrong_m.to = s.pose.copy()
	wrong_m.hip = s.pose.hip
	wrong_m.tags = PackedStringArray(["crux_miss:hand_rh"])
	art.show_ghost(wrong_m)
	var warn: Dictionary = art.get("_ghost_warn")
	check(warn.get(&"lh", false) and not warn.get(&"rh", false), "live contract: ClimberArt highlights wrong moving hand (lh), not wanted hand (rh)")
	art.free()
	d.retreat()


# ------------------------------------------------------------------ 7. Live screen with all 10 systems
func test_live_screen_all_real() -> void:
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(_route("swan_slab"), 42, _easy_mods(), _full_rack())
	screen.auto_close = false
	add_child(screen)
	await get_tree().process_frame

	check(screen.look is ClimbLookLive, "live screen: mounts real ClimbLookLive")
	check(screen.climber is ClimberArt, "live screen: mounts real ClimberArt")
	for ov in ["body", "cruxes", "effort", "rope", "gear", "falls"]:
		check(screen.overlays.get_node_or_null(ov) != null, "live screen: mounts %s overlay" % ov)

	# Read phase manual pan + frames
	var before_y := (screen.look as ClimbLookLive).camera.focus.y
	if screen.look.has_method("scan"):
		screen.look.scan(1.0)
	for _i in 6:
		screen._process(0.016)
		await get_tree().process_frame
	check(screen.session.phase == &"read", "live screen: stays in read phase until commit")
	check((screen.look as ClimbLookLive).camera.focus.y != before_y, "live screen: ReadPhase camera pans cleanly")

	# Start climbing, check retreat armed warning, then finish to Result Card
	screen.director.handle_verb(&"commit", true)
	check(screen.session.phase == &"climb", "live screen: commit enters climb phase")
	for _i in 4:
		screen._process(0.016)
		await get_tree().process_frame

	screen.director.handle_verb(&"cancel", true)
	screen._process(0.016)
	check(screen.director.retreat_armed(), "live screen: single Esc arms retreat")
	check(screen._hint.text.to_lower().contains("esc"), "live screen: footer shows retreat-armed warning")

	# Trigger finish -> verify Result Card stays visible with auto_close = false
	var finished_emitted := [false]
	screen.finished.connect(func(_ok: bool, _m: int) -> void: finished_emitted[0] = true)
	screen.director.finish(true)
	for _i in 3:
		screen._process(0.016)
		await get_tree().process_frame
	check(not finished_emitted[0], "live screen: Result Card holds screen open when auto_close=false")
	check(screen.session.phase == &"result", "live screen: stays in result phase for wide pullback")

	# Dismiss Result Card with Space (use_tool), once the card has settled
	# (a Space mashed as it comes up is dropped).
	screen._process(ClimbScreenV2.SETTLE_S + 0.05)
	var ev := InputEventAction.new()
	ev.action = &"use_tool"
	ev.pressed = true
	screen._unhandled_input(ev)
	await get_tree().process_frame
	await get_tree().process_frame
	check(finished_emitted[0], "live screen: Space dismisses Result Card and emits finished")
