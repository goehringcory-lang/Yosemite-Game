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
	Gear.start_new_game()
	Inventory.start_new_game()
	for key: String in route.required_gear:
		Gear.add(key, int(route.required_gear[key]))
	for extra: String in ["climbing_shoes", "chalk_bag", "belay_device"]:
		if Gear.count(extra) == 0:
			Gear.add(extra, 1)
	Gear.pack_all()
	var want := int(ClimbProfiles.recommended_food(route) * food_scale)
	var carried := 0
	while carried < want:
		var food := "trail_mix" if carried % 2 == 0 else "hazelnut"
		Inventory.add(food, 1)
		carried += maxi(1, FoodDB.energy(food))
	var mods := V2Modifiers.from_world(route)
	# A dry, still day unless asked: SWEEP_WET / SWEEP_WIND / SWEEP_COLD 0..1.
	mods.wet = float(OS.get_environment("SWEEP_WET"))
	mods.wind = float(OS.get_environment("SWEEP_WIND"))
	mods.cold = float(OS.get_environment("SWEEP_COLD"))
	mods.sun = 0.5
	if easy:
		mods.assists = PackedStringArray(["relaxed", "auto_gear"])
	var director := ClimbDirector.new()
	director.setup(route, seed, mods, V2Rack.from_gear())
	var falls := []
	if OS.get_environment("SWEEP_TRACE") == "1":
		director.session.bus.fall_caught.connect(func(f: V2Fall) -> void: falls.append("p%d y%.0f drop %.1f %s" % [director.session.pitch + 1, director.session.pose.hip.y, f.drop_m, f.cause if "cause" in f else ""]))
	director.start()
	var bot := Bot.LiveBot.new(director)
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
				print("   %4d phase %s -> %s  min %d" % [bot.steps, a, b, s.minutes]))
	var ok := bot.run(int(OS.get_environment("SWEEP_STEPS")) if OS.get_environment("SWEEP_STEPS") != "" else 2500)
	var r := s.result
	var where := "p%d/%d y%.0f/%.0f" % [s.pitch + 1, director.pitch_count() if not director.done else r.pitches_done, s.pose.hip.y if s.pose else 0.0, s.wall.top.y if s.wall else 0.0]
	var out := "%s%s  steps %d  moves %d  falls %d  aid %d  %dh%02d  pump %.2f gas %.2f  ate %d left %d  placed %d clips %d" % [
		"TOP " if ok else "FAIL", where, bot.steps, r.moves, r.falls, r.aid_moves, s.minutes / 60, s.minutes % 60,
		s.effort.pump, s.effort.gas, r.food_eaten.size(), FoodDB.carried_energy(), r.placements.size(), r.clips]
	if not ok:
		out += "  phase %s%s" % [s.phase, "" if director.done else " (ran out of steps)"]
	for f: String in falls:
		out += "\n        fall " + f
	return out
