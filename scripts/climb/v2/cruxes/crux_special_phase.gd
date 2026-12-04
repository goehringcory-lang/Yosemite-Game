class_name CruxSpecialPhase
extends ClimbPhase
## The "special" phase (thread 8): runs one CruxSpecial (King Swing, nailing,
## chimney, offwidth, hauling). The arrows step through its choices, the
## ghost (overlay) and the hint show what the chosen one would do, commit
## does it. Rest, eat and a double cancel (retreat) work here too. Every
## change goes through the director's intents (spend, rest, eat, hang_at,
## count_aid, go) or the crux system's own notes.

var special: CruxSpecial
var sel := 0
var belay := false
var _retreat_armed := false
var _say := ""


func enter(p_director: ClimbDirector, args := {}) -> void:
	director = p_director
	name = &"special"
	belay = bool(args.get("belay", false))
	_retreat_armed = false
	var sys := _sys()
	var kind: StringName = StringName(str(args.get("kind", "")))
	var n: Dictionary = director.session.notes.get(&"cruxes", {})
	var saved: Dictionary = n.get("special", {})
	var spot: Dictionary
	if not saved.is_empty() and StringName(str(saved.kind)) == kind:
		spot = saved.spot
		special = sys.make_special(kind, spot, saved.state)
		sel = int(saved.get("sel", 0))
		_say = str(saved.get("say", ""))
	else:
		var at: Vector2 = V2Data.vec(n.get("last_hold", V2Data.arr(director.session.pose.hip)))
		spot = sys.special_spot_at(at) if kind != &"haul" else {"id": "haul_%d" % director.session.pitch, "kind": "haul", "name": "Haul the bag", "rect": [0, 0, 0, 0]}
		if spot.is_empty():
			spot = {"id": "special_%s" % kind, "kind": String(kind), "name": String(kind).capitalize(), "rect": V2Data.rect_arr(Rect2(at - Vector2(1, 1), Vector2(2, 3)))}
		special = sys.make_special(kind, spot)
		sel = special.default_sel() if special else 0
		_say = ""
	if special == null:
		# Nothing knows this kind: carry on climbing.
		director.go(&"belay" if belay else &"climb")
		return
	if saved.is_empty() or StringName(str(saved.kind)) != kind:
		if kind != &"haul":
			director.session.bus.send(&"crux_entered", [str(spot.id)])
		director.session.bus.send(&"special_started", [kind])
	_save()


func _sys() -> CruxesV2:
	return director.session.sys.cruxes as CruxesV2


func options() -> Array:
	return special.options() if special else []


func chosen() -> Dictionary:
	var opts := options()
	if opts.is_empty():
		return {}
	sel = clampi(sel, 0, opts.size() - 1)
	return opts[sel]


func handle(verb: StringName, pressed: bool) -> bool:
	if special == null or not pressed:
		return false
	if verb != &"cancel":
		_retreat_armed = false
	match verb:
		&"aim_left", &"aim_up":
			_cycle(-1)
			return true
		&"aim_right", &"aim_down":
			_cycle(1)
			return true
		&"commit":
			do_option(chosen())
			return true
		&"rest":
			if special and special.kind in [&"chimney", &"offwidth"]:
				if str(special.state.get("stage", "")) != "shuffle" or float(special.state.get("last_q", 0.0)) < 0.5:
					return false
			var kind := &"belay" if belay else (&"hang" if special.kind in [&"swing", &"nail"] else &"stance")
			return director.can_rest(kind) and director.rest(kind)
		&"eat":
			return director.eat()
		&"cancel":
			if _retreat_armed:
				director.retreat()
			else:
				_retreat_armed = true
			return true
	return false


func _cycle(d: int) -> void:
	var n := options().size()
	if n == 0:
		return
	sel = posmod(sel + d, n)
	_save()


## Does [param option] (one of options()). Tests and bots call this too.
func do_option(option: Dictionary) -> void:
	if option.is_empty() or special == null:
		return
	var s := director.session
	var fx := special.apply(option)
	var c: Array = fx.get("cost", [])
	if not c.is_empty():
		director.spend(_price(c))
	if fx.has("rest"):
		director.rest(fx.rest)
	if fx.has("hang"):
		director.hang_at(fx.hang, fx.get("tags", PackedStringArray()))
		if bool(fx.get("clear_hang", false)):
			var idx := s.pose.tags.find("hang")
			if idx >= 0:
				s.pose.tags.remove_at(idx)
	if int(fx.get("aid", 0)) > 0:
		director.count_aid(int(fx.aid))
	s.bus.send(&"special_step", [special.kind, fx.get("step", {})])
	_say = str(fx.get("say", ""))
	sel = special.default_sel()
	if bool(fx.get("done", false)):
		var ok := bool(fx.get("ok", true))
		var kind := special.kind
		_sys().finish_special(special, ok)
		var n := s.note(&"cruxes")
		n["said"] = _say
		special = null
		s.bus.send(&"special_finished", [kind, ok])
		director.go(&"belay" if belay else &"climb")
		return
	_save()


## Prices a special's own cost through effort when a real effort system is
## in (it may weigh pump and gas its own way), else with the modifiers.
func _price(c: Array) -> V2Cost:
	var s := director.session
	var effort := s.sys.effort
	var script := effort.get_script() as Script
	if script and not script.resource_path.contains("/stubs/"):
		var priced := effort.price_action(&"special", {"kind": special.kind, "pump": c[0], "gas": c[1], "minutes": c[2]})
		if priced and (priced.pump != 0.0 or priced.gas != 0.0 or priced.minutes != 0):
			return priced
	return V2Cost.make(float(c[0]) * s.mods.pump_mult, float(c[1]) * s.mods.gas_mult, int(c[2]))


func _save() -> void:
	if special:
		_sys().save_special(special, sel, _say)


func hint() -> String:
	if _retreat_armed:
		return "Press Esc again to retreat"
	if special == null:
		return ""
	var o := chosen()
	var n := options().size()
	var controls := "Arrows: pick · Space: do · V: rest · E: eat" if n > 1 else "Space: do · V: rest · E: eat"
	var label := str(o.get("label", ""))
	var line := "%s — %s" % [label, controls] if label != "" else controls
	if line.length() > 82:
		var max_l := maxi(10, 82 - controls.length() - 4)
		line = "%s… — %s" % [label.left(max_l), controls]
	return line


## The last thing you felt or heard (for the overlay's caption).
func said() -> String:
	return _say
