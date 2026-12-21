extends Node
## Plays every roped route on the new climbing (v2) with a bot, on the kit and
## food the game would let you start with, and prints how each went. Used to
## find routes that can't be finished and to balance food and pump.
##
##   godot --headless --path . res://tools/climb/v2_sweep.tscn
##   SWEEP_ROUTES=nutcracker,the_nose SWEEP_SEEDS=3 SWEEP_FOOD=1.0 ...
##
## The day is dry and still unless SWEEP_WET / SWEEP_WIND / SWEEP_COLD say.
## SWEEP_FOOD scales the food carried against the route card's "bring about".
## SWEEP_EASY=1 plays with the assists on. SWEEP_TRACE=1 prints each fall.
## SWEEP_BOT picks who climbs, to check the climb doesn't play itself:
##   leader (default) reads holds and hips like a careful climber;
##   lazy eats, rests and clips like the leader but never aims: it just
##     presses Space on whatever is aimed (swapping hands if nothing goes);
##   greedy aims the highest hold that goes at neutral hips, ignoring how
##     good it is;
##   mash presses only Space, whatever the phase.

const Bot := preload("res://tests/climb_v2_integration_test.gd")


func _ready() -> void:
	await get_tree().process_frame
	ClimbSystems.pins.clear()
	var only := OS.get_environment("SWEEP_ROUTES").split(",", false)
	var seeds := maxi(1, int(OS.get_environment("SWEEP_SEEDS"))) if OS.get_environment("SWEEP_SEEDS") != "" else 2
	var food_scale := float(OS.get_environment("SWEEP_FOOD")) if OS.get_environment("SWEEP_FOOD") != "" else 1.0
	var easy := OS.get_environment("SWEEP_EASY") == "1"
	var ids: Array[String] = []
	for file in DirAccess.get_files_at("res://data/routes"):
		if file.ends_with(".tres"):
			ids.append(file.get_basename())
	ids.sort()
	var tops := 0
	var runs := 0
	for id in ids:
		if not only.is_empty() and not id in only:
			continue
		var route := load("res://data/routes/%s.tres" % id) as RouteData
		if route == null or route.boulder:
			continue
		for seed in seeds:
			runs += 1
			var line := _run(route, seed + 1, food_scale, easy)
			if line.begins_with("TOP"):
				tops += 1
			print("%s  %-24s seed %d  %s" % [line.substr(0, 4), id, seed + 1, line.substr(4)])
	print("SWEEP: %d of %d runs topped out" % [tops, runs])
	get_tree().quit()


func _run(route: RouteData, seed: int, food_scale: float, easy: bool) -> String:
	ClimbV2LeaderBot.kit_up(route, food_scale)
	var mods := ClimbV2LeaderBot.day_for(route, easy)
	# A dry, still day unless asked: SWEEP_WET / SWEEP_WIND / SWEEP_COLD 0..1.
	mods.wet = float(OS.get_environment("SWEEP_WET"))
	mods.wind = float(OS.get_environment("SWEEP_WIND"))
	mods.cold = float(OS.get_environment("SWEEP_COLD"))
	var director := ClimbDirector.new()
	director.setup(route, seed, mods)
	var falls := []
	if OS.get_environment("SWEEP_TRACE") == "1":
		director.session.bus.fall_caught.connect(func(f: V2Fall) -> void: falls.append("p%d y%.0f drop %.1f %s" % [director.session.pitch + 1, director.session.pose.hip.y, f.drop_m, f.cause if "cause" in f else ""]))
	director.start()
	var bot
	match OS.get_environment("SWEEP_BOT"):
		"mash":
			bot = MashBot.new(director)
		"lazy":
			bot = LazyBot.new(director)
		"greedy":
			bot = GreedyBot.new(director)
		"reader":
			bot = ReaderBot.new(director)
		_:
			bot = ClimbV2LeaderBot.new(director)
	var s := director.session
	var verbose := int(OS.get_environment("SWEEP_VERBOSE")) if OS.get_environment("SWEEP_VERBOSE") != "" else 0
	if verbose > 0:
		s.bus.move_committed.connect(func(m: V2Move) -> void:
			var h := s.wall.hold(m.hold_id)
			if bot.steps <= verbose:
				print("   %4d move %s %s size %.2f y %.1f tags %s strain %.2f sec %.2f risk %.2f pump+%.3f gas-%.3f seq %s -> pump %.2f gas %.2f fear %.2f" % [
					bot.steps, m.hand, h.kind if h else &"?", h.size if h else 0.0, m.hip.y, m.tags, m.strain, m.security, m.risk,
					m.cost.pump, m.cost.gas, m.in_sequence, s.effort.pump, s.effort.gas, float(s.sys.effort.call("fear")) if s.sys.effort.has_method("fear") else 0.0]))
		s.bus.fall_caught.connect(func(f: V2Fall) -> void:
			if bot.steps <= verbose:
				print("   %4d FALL drop %.1f caught_by %s popped %s cause %s gas %.2f" % [bot.steps, f.drop_m, f.caught_by, f.popped, s.note(&"falls").get("cause", ""), s.effort.gas]))
		s.bus.phase_changed.connect(func(a: StringName, b: StringName) -> void:
			if bot.steps <= verbose and b != &"climb":
				print("   %4d phase %s -> %s  min %d  gas %.2f of %.2f  food %d" % [bot.steps, a, b, s.minutes, s.effort.gas, s.effort.gas_cap, FoodDB.carried_energy()]))
	var ok: bool = bot.run(int(OS.get_environment("SWEEP_STEPS")) if OS.get_environment("SWEEP_STEPS") != "" else 2500)
	var r := s.result
	var where := "p%d/%d y%.0f/%.0f" % [s.pitch + 1, director.pitch_count() if not director.done else r.pitches_done, s.pose.hip.y if s.pose else 0.0, s.wall.top.y if s.wall else 0.0]
	var out := "%s%s  steps %d  moves %d  falls %d  aid %d  %dh%02d  pump %.2f gas %.2f  ate %d left %d  placed %d clips %d" % [
		"TOP " if ok else "FAIL", where, bot.steps, r.moves, r.falls, r.aid_moves, s.minutes / 60, s.minutes % 60,
		s.effort.pump, s.effort.gas, r.food_eaten.size(), FoodDB.carried_energy(), r.placements.size(), r.clips]
	if not ok:
		out += "  %s%s" % [r.reason if director.done else s.phase, "" if director.done else " (ran out of steps)"]
	for f: String in falls:
		out += "\n        fall " + f
	return out


## Presses only Space, whatever the phase (SWEEP_BOT=mash).
class MashBot extends RefCounted:
	var director: ClimbDirector
	var steps := 0

	func _init(d: ClimbDirector) -> void:
		director = d

	func run(max_steps := 1800) -> bool:
		while not director.done and steps < max_steps:
			steps += 1
			director.handle_verb(&"commit", true)
		return director.done and director.session.result.success


## Looks after pump, gas and gear like the leader, but never picks a hold:
## Space on whatever is aimed, a hand swap when that doesn't go.
class LazyBot extends ClimbV2LeaderBot:
	func _init(d: ClimbDirector) -> void:
		super(d)

	func _move(rk: StringName) -> void:
		var phase := director.current as BodyAimPhase
		if phase == null:
			return
		if phase.move == null or not phase.move.valid:
			director.handle_verb(&"swap", true)
		if phase.move == null or not phase.move.valid:
			_stuck_ticks += 1
			if rk != &"" and director.can_rest() and director.handle_verb(&"rest", true):
				return
			if _stuck_ticks > 6:
				director.retreat()
			return
		_stuck_ticks = 0
		director.handle_verb(&"commit", true)


## Aims the highest hold that goes at neutral hips, whatever it costs.
class GreedyBot extends ClimbV2LeaderBot:
	func _init(d: ClimbDirector) -> void:
		super(d)

	func _move(rk: StringName) -> void:
		var phase := director.current as BodyAimPhase
		if phase == null:
			return
		for attempt in 2:
			var s := director.session
			var own: V2Limb = s.pose.limb(s.pose.next_hand)
			var best := ""
			var best_y := -INF
			for hid in phase.aim_set:
				if own.kind == &"hold" and own.id == hid:
					continue
				if director.preview(hid, Vector2.ZERO).valid and s.wall.hold(hid).pos.y > best_y:
					best_y = s.wall.hold(hid).pos.y
					best = hid
			if best != "":
				_stuck_ticks = 0
				phase.set_hip_shift(Vector2.ZERO)
				phase.aim_at(best)
				director.handle_verb(&"commit", true)
				return
			director.handle_verb(&"swap", true)
		_stuck_ticks += 1
		if rk != &"" and director.can_rest() and director.handle_verb(&"rest", true):
			return
		if _stuck_ticks > 6:
			director.retreat()


## Reads the wall as a careful player can: tries every hip position on every
## hold in reach and takes the one whose ghost looks best (SWEEP_BOT=reader).
class ReaderBot extends ClimbV2LeaderBot:
	func _init(d: ClimbDirector) -> void:
		super(d)

	func _choose_move(phase: BodyAimPhase) -> Array:
		var s := director.session
		var high := s.pose.high_point()
		var goal: Vector2 = s.wall.top
		var own: V2Limb = s.pose.limb(s.pose.next_hand)
		var best := []
		var best_score := -INF
		for hid in phase.aim_set:
			if own.kind == &"hold" and own.id == hid:
				continue
			var h := s.wall.hold(hid)
			if h == null:
				continue
			for ix in range(-2, 3):
				for iy in range(-3, 3):
					var shift := Vector2(ix, iy) * BodyTuning.HIP_STEP
					var m := director.preview(hid, shift)
					if not m.valid:
						continue
					var progress := (s.pose.hip.distance_to(goal) - m.hip.distance_to(goal)) * 2.4 + (h.pos.y - high) * 0.4
					var score := progress + m.security * 0.7 - m.strain * 0.6 - m.risk * 3.0 - maxf(0.0, m.risk - 0.15) * 12.0
					if m.in_sequence:
						score += 1.2
					score -= 0.4 * float(_misses(m)) + 0.02 * float(absi(ix) + absi(iy))
					if s.sys.effort.will_fail(m):
						score -= 4.0
					var seen := 0
					for phid in _prev_hold_ids:
						if phid == hid:
							seen += 1
					score -= 1.2 * float(seen) + 1.5 * float(_visits.get(hid, 0))
					if score > best_score:
						best_score = score
						best = [hid, shift, score, m.in_sequence]
		return best
