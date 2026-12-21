extends Node
## How differently do the routes climb? Leads every roped route on v2 with the
## leader bot and prints, per route, what its moves were made of: the holds
## pulled on, how much the arms carried, how far the reaches were, pump per
## move, the gear that went in and the rock's own rules met (RockFeel). Then
## it prints the two most alike routes. Used to find routes that play alike.
##
##   godot --headless --path . res://tools/climb/v2_fingerprint.tscn
##   FP_ROUTES=snake_dike,nutcracker FP_PITCHES=1 (a line per pitch too)

const KINDS := [&"jug", &"horn", &"edge", &"crimp", &"sloper", &"pinch", &"pocket", &"sidepull", &"gaston", &"undercling", &"jam"]

var _rows := {}


func _ready() -> void:
	await get_tree().process_frame
	ClimbSystems.pins.clear()
	var only := OS.get_environment("FP_ROUTES").split(",", false)
	for file in DirAccess.get_files_at("res://data/routes"):
		if not file.ends_with(".tres"):
			continue
		var route := load("res://data/routes/" + file) as RouteData
		if route.boulder or (not only.is_empty() and not route.id in only):
			continue
		_run(route)
	_closest()
	get_tree().quit()


func _run(route: RouteData) -> void:
	ClimbV2LeaderBot.kit_up(route)
	var director := ClimbDirector.new()
	director.setup(route, 1, ClimbV2LeaderBot.day_for(route))
	var s := director.session
	var by_pitch: Array = []
	s.bus.pitch_started.connect(func(_i: int) -> void: by_pitch.append(_blank()))
	s.bus.move_committed.connect(func(m: V2Move) -> void:
		if not by_pitch.is_empty():
			_count(by_pitch.back(), m, s))
	s.bus.piece_placed.connect(func(id: String) -> void:
		var p := s.piece(id)
		if p:
			by_pitch.back()[String(p.kind)] = float(by_pitch.back().get(String(p.kind), 0.0)) + 1.0)
	s.bus.special_started.connect(func(k: StringName) -> void: by_pitch.back()["sp_" + k] = 1.0)
	director.start()
	ClimbV2LeaderBot.new(director).run(1500)
	var all := _blank()
	for row: Dictionary in by_pitch:
		for key: String in row:
			all[key] = float(all.get(key, 0.0)) + float(row[key])
	if OS.get_environment("FP_PITCHES") == "1":
		for i in by_pitch.size():
			print("  %-24s p%d %s" % [route.id, i + 1, _words(by_pitch[i])])
	print("%-24s %s%s" % [route.id, _words(all), "" if s.result.success else "  (didn't top out)"])
	_rows[route.id] = _vector(all)


func _blank() -> Dictionary:
	return {"n": 0.0, "arms": 0.0, "reach": 0.0, "pump": 0.0, "side": 0.0}


func _count(row: Dictionary, m: V2Move, s: ClimbSession) -> void:
	var h := s.wall.hold(m.hold_id)
	if h == null or m.has_tag("reposition"):
		return
	row.n += 1.0
	row[String(h.kind)] = float(row.get(String(h.kind), 0.0)) + 1.0
	row.arms += s.sys.effort.call("hand_load", m) if s.sys.effort.has_method("hand_load") else 0.5
	row.reach += m.reach
	row.pump += maxf(0.0, m.cost.pump)
	row.side += absf(m.to.hip.x - m.from.hip.x)
	for t in m.tags:
		if t.begins_with("rock:") or t in ["layback", "smear", "stem", "mantle", "highstep", "hand_jam", "finger_jam", "fist_jam", "offwidth"]:
			row[t] = float(row.get(t, 0.0)) + 1.0


func _words(row: Dictionary) -> String:
	var n := maxf(1.0, row.n)
	var out := "moves %3d arms %.2f reach %.2f pump/move %.3f sideways %4.1fm |" % [int(row.n), row.arms / n, row.reach / n, row.pump / n, row.side]
	for key: String in row:
		if not key in ["n", "arms", "reach", "pump", "side"]:
			var each := StringName(key) in KINDS or not key in ["cam", "nut", "offset", "sling"] and not key.begins_with("sp_")
			out += " %s %d%s" % [key, int(100.0 * row[key] / n) if each else int(row[key]), "%" if each else ""]
	return out


func _vector(row: Dictionary) -> Dictionary:
	var n := maxf(1.0, row.n)
	var out := {}
	for key: String in row:
		match key:
			"n":
				pass
			"pump":
				out[key] = 8.0 * row.pump / n
			"arms", "reach", "side":
				out[key] = row[key] / n
			_:
				out[key] = minf(1.0, row[key] / n)
	return out


func _closest() -> void:
	var ids := _rows.keys()
	var pairs: Array = []
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var keys := {}
			keys.merge(_rows[ids[i]])
			keys.merge(_rows[ids[j]])
			var d := 0.0
			for k: String in keys:
				d += pow(float(_rows[ids[i]].get(k, 0.0)) - float(_rows[ids[j]].get(k, 0.0)), 2.0)
			pairs.append([sqrt(d), ids[i], ids[j]])
	pairs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for p: Array in pairs.slice(0, 8):
		print("ALIKE %.2f  %s / %s" % p)
