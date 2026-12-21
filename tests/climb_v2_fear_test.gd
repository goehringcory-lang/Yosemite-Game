extends Node
## Headless test of runout fear (climbing v2, scripts/climb/v2/effort/fear.gd)
## with every real system (no stubs):
##   - a leader who never clips or places gets scared (legs shake, the
##     partner calls for gear) and can't finish a trad pitch; one who
##     protects does;
##   - a scared move costs more pump than the same move calm, the ghost's
##     legs shake, shake-outs off a hold work less, fear's pump never sticks
##     as deep pump, and a clip lets out a breath;
##   - Snake Dike's long runouts between bolts aren't scary, skipping a bolt is;
##   - no fear on top-rope, the boulder or the glacier;
##   - the Runout fear setting: Full, Light (half), Off.
## Run: godot --headless --path . res://tests/climb_v2_fear_test.tscn

const Integ := preload("res://tests/climb_v2_integration_test.gd")
const T = preload("res://scripts/climb/v2/effort/effort_tuning.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	ClimbSystems.pins.clear()
	var saved_setting := Settings.runout_fear
	Settings.runout_fear = Settings.RunoutFear.FULL
	test_runout_trad()
	test_snake_dike()
	test_no_fear_routes()
	test_deep_and_exhale()
	test_setting()
	Settings.runout_fear = saved_setting
	ClimbSystems.pins.clear()
	print("\nOK: %d failure(s)" % failures)
	get_tree().quit(failures)


func _route(id: String) -> RouteData:
	return load("res://data/routes/%s.tres" % id) as RouteData


func _mods(fear := 1.0) -> V2Modifiers:
	var m := V2Modifiers.new()
	m.story = true
	# The bot picks cam sizes by the assist (the test is about fear, not sizing).
	m.assists = PackedStringArray(["auto_gear"])
	m.fear = fear
	return m


func _director(route_id: String, pitch: int, seed := 7, fear := 1.0) -> ClimbDirector:
	var d := ClimbDirector.new()
	var helper := Integ.new()
	d.setup(_route(route_id), seed, _mods(fear), helper._full_rack())
	helper.free()
	d.session.bus.send(&"climb_started", [route_id])
	d._begin_pitch(pitch)
	return d


## Runs [param bot] for up to [param steps] on its pitch; returns
## {done, max_fear, max_shake, scared_calls, falls, fear_falls}.
func _run(d: ClimbDirector, bot: RefCounted, steps: int, sample: Callable = Callable()) -> Dictionary:
	var out := {"done": false, "max_fear": 0.0, "max_shake": 0.0, "scared_calls": 0, "falls": 0}
	var who := str(ClimbProfiles.belayer_look(d.session.route).id)
	var lines := PartnerLines.options(&"scared", who)
	var fear_lines := PartnerLines.options(&"cause_fear", who)
	out["fear_falls"] = 0
	d.session.bus.partner_said.connect(func(line: String) -> void:
		if line in lines:
			out.scared_calls += 1
		for l: String in fear_lines:
			if line.ends_with(l):
				out.fear_falls += 1)
	var start := d.session.pitch
	for i in steps:
		if d.done or d.session.phase == &"belay" or d.session.pitch != start:
			out.done = not d.done or d.session.result.success
			break
		bot.step()
		# Lowered off (out of gas with nothing to eat): the systems are closed.
		if d.done:
			break
		var f := float(d.session.sys.effort.fear())
		out.max_fear = maxf(out.max_fear, f)
		var signs: Dictionary = d.session.sys.effort.signs()
		out.max_shake = maxf(out.max_shake, float(signs.get("leg_shake", 0.0)))
		if sample.is_valid():
			sample.call(d)
	out.falls = d.session.result.falls
	return out


func test_runout_trad() -> void:
	# Nutcracker's finger crack (pitch 2): gear all the way.
	var d := _director("nutcracker", 1)
	var bot = Integ.LiveBot.new(d)
	bot.protect = false
	var checked := {"price": false}
	var r := _run(d, bot, 500, func(dd: ClimbDirector) -> void:
		if checked.price or dd.session.phase != &"climb":
			return
		var eff: EffortV2 = dd.session.sys.effort
		if eff.fear() < 0.6:
			return
		var phase := dd.current as BodyAimPhase
		if phase == null or phase.aim_set.is_empty():
			return
		for hid: String in phase.aim_set:
			var scared := dd.preview(hid)
			if not scared.valid or scared.cost.pump <= 0.0:
				continue
			var gs := eff.ghost_signs(scared)
			var rest_scared := eff.rest_gain(&"jug")
			dd.session.mods.fear = 0.0
			var calm := dd.preview(hid)
			var rest_calm := eff.rest_gain(&"jug")
			dd.session.mods.fear = 1.0
			checked.price = true
			check(scared.cost.pump > calm.cost.pump * 1.5, "a scared move costs far more pump than the same move calm (%.3f vs %.3f)" % [scared.cost.pump, calm.cost.pump])
			check(scared.cost.fear > 0.0 and calm.cost.fear == 0.0, "the cost says how much of it is fear")
			check(float(gs.get("leg_shake", 0.0)) > 0.3, "the ghost's legs shake before you commit (%.2f)" % float(gs.get("leg_shake", 0.0)))
			check(rest_calm <= 0.0 or rest_scared < rest_calm, "a shake-out on a jug wins back less when scared (%.3f vs %.3f)" % [rest_scared, rest_calm])
			check(scared.risk > calm.risk, "sewing-machine leg makes a fall likelier (%.2f vs %.2f)" % [scared.risk, calm.risk])
			return)
	check(r.max_fear >= 0.9, "never placing gear, fear reaches full (%.2f)" % r.max_fear)
	check(r.max_shake >= 0.8, "the legs shake (sewing-machine leg %.2f)" % r.max_shake)
	check(r.scared_calls >= 1, "the partner calls for gear (%d)" % r.scared_calls)
	check(not r.done, "a leader who never protects can't finish the pitch (%d falls in 500 steps)" % r.falls)
	check(r.falls >= 3, "they keep falling off (%d)" % r.falls)
	check(checked.price, "found a scared move to price")
	if not d.done:
		d.retreat()
	# The same pitch, protected.
	var d2 := _director("nutcracker", 1)
	var bot2 = Integ.LiveBot.new(d2)
	var breaths := {"n": 0, "before": 0.0}
	d2.session.bus.move_committed.connect(func(_m: V2Move) -> void:
		breaths.before = float(d2.session.note(&"effort").get("fear", 0.0)))
	d2.session.bus.clipped.connect(func(_id: String, _b: bool) -> void:
		if float(breaths.before) > 0.05 and float(d2.session.note(&"effort").get("fear", 0.0)) < float(breaths.before):
			breaths.n += 1)
	var r2 := _run(d2, bot2, 900)
	check(r2.done, "a leader who protects finishes the same pitch (%d falls, max fear %.2f)" % [r2.falls, r2.max_fear])
	check(r2.max_fear < r.max_fear, "and is less scared on the way")
	if not d2.done:
		d2.retreat()


func test_snake_dike() -> void:
	# The Long Runout: bolts at 5 and 13 m. Clipping both, the blank slab
	# between them is the route, not a skipped chance.
	var d := _director("snake_dike", 3)
	# (A back-clipped draw the rope would roll out of doesn't count as
	# protection, so only clean clips are measured.)
	var clean := {"max": 0.0}
	var r := _run(d, Integ.LiveBot.new(d), 600, func(dd: ClimbDirector) -> void:
		for piece_id in dd.session.rope.clipped:
			var p := dd.session.piece(piece_id)
			if p and p.back_clipped:
				return
		clean.max = maxf(clean.max, float(dd.session.sys.effort.fear())))
	check(r.done, "Snake Dike's long runout goes when you clip the bolts (%d falls)" % r.falls)
	check(clean.max < 0.35, "and the blank slab between bolts isn't terrifying (%.2f)" % clean.max)
	if not d.done:
		d.retreat()
	var d2 := _director("snake_dike", 3)
	var bot = Integ.LiveBot.new(d2)
	bot.protect = false
	var r2 := _run(d2, bot, 400)
	check(r2.max_fear >= 0.6, "skipping a bolt there is (%.2f)" % r2.max_fear)
	if not d2.done:
		d2.retreat()


func test_no_fear_routes() -> void:
	for spec: Array in [["swan_slab", 0, "top-rope"], ["midnight_lightning", 0, "the boulder"], ["lyell_glacier", 2, "the glacier"]]:
		var d := _director(spec[0], spec[1])
		var bot = Integ.LiveBot.new(d)
		bot.protect = false
		var r := _run(d, bot, 250)
		check(r.max_fear == 0.0, "no fear on %s (%.2f)" % [spec[2], r.max_fear])
		if not d.done:
			d.retreat()


func test_deep_and_exhale() -> void:
	var d := _director("nutcracker", 1)
	d.go(&"climb")
	var eff: EffortV2 = d.session.sys.effort
	d.session.effort.pump = 0.7
	var c := V2Cost.make(0.2, 0.0, 0)
	c.fear = 0.15
	eff.apply(c)
	check(is_equal_approx(eff.deep(), T.DEEP_SHARE * 0.05), "fear's pump never sticks as deep pump (deep %.3f)" % eff.deep())
	var before := d.session.effort.pump
	d.session.bus.send(&"clipped", ["x", false])
	var back := before - d.session.effort.pump
	check(back > 0.0 and back <= T.FEAR_EXHALE_MAX + 0.0001, "a clip lets out a breath: some of fear's pump back (%.3f)" % back)
	d.retreat()


func test_setting() -> void:
	# Light is exactly half of Full at the same spot; Off is none.
	var d := _director("nutcracker", 1)
	var bot = Integ.LiveBot.new(d)
	bot.protect = false
	var seen := {"ok": false}
	_run(d, bot, 300, func(dd: ClimbDirector) -> void:
		if seen.ok or dd.session.phase != &"climb":
			return
		var full := float(dd.session.sys.effort.fear())
		if full < 0.5 or full >= 1.0:
			return
		dd.session.mods.fear = 0.5
		var light := float(dd.session.sys.effort.fear())
		dd.session.mods.fear = 0.0
		var off := float(dd.session.sys.effort.fear())
		dd.session.mods.fear = 1.0
		seen.ok = true
		check(absf(light - 0.5 * full) < 0.01, "Light halves the fear (%.2f of %.2f)" % [light, full])
		check(off == 0.0, "Off turns it off"))
	check(seen.ok, "found a scared spot to compare the settings")
	if not d.done:
		d.retreat()
	for choice: int in [Settings.RunoutFear.FULL, Settings.RunoutFear.LIGHT, Settings.RunoutFear.OFF]:
		Settings.runout_fear = choice as Settings.RunoutFear
		var m := V2Modifiers.from_world(_route("nutcracker"))
		check(is_equal_approx(m.fear, float(Settings.RUNOUT_FEAR_SCALE[choice])), "Runout fear %s reaches the climb (%.1f)" % [Settings.RUNOUT_FEAR_NAMES[choice], m.fear])
		check(is_equal_approx(V2Modifiers.from_dict(m.to_dict()).fear, m.fear), "and survives a snapshot")
	Settings.runout_fear = Settings.RunoutFear.FULL
