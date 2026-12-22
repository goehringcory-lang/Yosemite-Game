class_name ClimbV2LeaderBot
extends "res://tests/climb_v2_integration_test.gd".LiveBot
## A bot that leads like a careful climber, for end-to-end runs on the kit and
## food the game really gives you (tools/climb/v2_sweep, climb_v2_routes_test).
## It moves like the full-stack LiveBot, and protects on a plan: it clips
## every bolt and pin, slings horns, and spaces the cams and nuts it carries
## up the pitch (closer when the rack is deep, further when it's thin), reading
## the crack for the size that sits best before it offers anything.

## Metres above the last piece (or the belay) before it wants the next one.
const SPACING_M := 3.0
## It won't stretch the rack further apart than this.
const MAX_SPACING_M := 5.5
## On the first pitch the first piece goes in by this height (the deck).
const FIRST_PIECE_M := 2.6

## Stances (hip, rounded) where nothing on the rack went in: don't ask again.
var _no_fit := {}
var _plan := {}
## Times each hold has been grabbed this pitch (to break out of loops).
var _visits := {}
var _visits_pitch := -1


func _init(d: ClimbDirector) -> void:
	super(d)
	# A fresh go after a fall: the holds that led up to it aren't off limits,
	# or a bot that fell ten times would avoid the right sequence for good.
	d.session.bus.fall_caught.connect(func(_f: V2Fall) -> void:
		_visits.clear()
		_prev_hold_ids.clear())


## Packs what the game makes you bring for [param route]: its required gear
## (cams come in the sizes the game hands out), shoes, chalk and a belay
## device, and the food its route card says to bring.
static func kit_up(route: RouteData, food_scale := 1.0) -> void:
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
	# A real meal for each night on the wall.
	Inventory.add("acorn_cake", route.nights)


## A dry, still day on [param route] with the game's own rack and partner
## loan. [param easy] turns the assists on.
static func day_for(route: RouteData, easy := false) -> V2Modifiers:
	var mods := V2Modifiers.from_world(route)
	mods.wet = 0.0
	mods.wind = 0.0
	mods.cold = 0.0
	mods.sun = 0.5
	if easy:
		mods.assists = PackedStringArray(["relaxed", "auto_gear"])
	return mods


## Eats at the belay (the one place a real meal goes down easily) and on the
## rope after a fall, then plays on as LiveBot does.
func step() -> void:
	var s := director.session
	if s.phase == &"belay" and s.effort.gas < s.effort.gas_cap - 0.15 and s.sys.effort.best_food() != "":
		steps += 1
		if director.handle_verb(&"eat", true):
			return
		steps -= 1
	super()


func _climb() -> void:
	var s := director.session
	if s.effort.gas < 0.45 and s.sys.effort.best_food() != "":
		if director.handle_verb(&"eat", true):
			return
	var rk := s.sys.body.rest_kind()
	if s.effort.pump > 0.5 and rk != &"":
		var gain: float = s.sys.effort.rest_gain(rk) if s.sys.effort.has_method("rest_gain") else 0.1
		if gain > 0.02 and director.handle_verb(&"rest", true):
			return
	if protect and not (s.sys.rope.has_method("is_top_rope") and s.sys.rope.is_top_rope()):
		if _protect():
			return
	_move(rk)


## Clips, slings or opens the rack if it's time for a piece. True if it did.
func _protect() -> bool:
	var s := director.session
	var shoulder := s.pose.hip + Vector2(0, ClimbV2.TORSO_M)
	for p: V2Piece in s.sys.rope.clippable():
		if p.pos.y <= shoulder.y + 0.8 and (p.kind != &"bolt" or s.rack.count("quickdraw") + s.rack.count("sling") > 0):
			if director.handle_verb(&"rope", true):
				return true
	if s.effort.pump > 0.85:
		return false
	var tie := s.pose.tie_in()
	var above := ClimbFear.above_gear(s, tie)
	var scared: bool = float(s.sys.effort.call("fear")) > 0.02 if s.sys.effort.has_method("fear") else false
	var first := s.pitch == 0 and s.rope.clipped.is_empty() and tie.y >= FIRST_PIECE_M
	if not (scared or first or above >= _spacing()):
		return false
	if director.can_sling() and director.handle_verb(&"rope", true):
		return true
	var gear := s.sys.gear as TradGear
	if gear == null or not gear.can_rack() or _no_fit.has(_stance()):
		return false
	if _best_spot().is_empty():
		_no_fit[_stance()] = true
		return false
	return director.handle_verb(&"rack", true)


## How far apart to space what's left: the rest of the pitch shared between
## the cams, nuts and slings still on the harness.
func _spacing() -> float:
	var s := director.session
	var left := s.rack.count("sling")
	for it in s.rack.items:
		if str(it.kind) in ["cam", "nut", "offset"]:
			left += int(it.count)
	var to_go := maxf(0.0, s.wall.top.y - s.pose.hip.y)
	return clampf(to_go / float(left + 1), SPACING_M, MAX_SPACING_M)


func _stance() -> Vector2i:
	var hip := director.session.pose.hip
	return Vector2i(roundi(hip.x * 4.0), roundi(hip.y * 4.0))


## The best placement in reach: {crack, at, item, q}, or {} if nothing on the
## rack sits well anywhere here. It reads every crack in reach every 10 cm, as
## a climber eyes the crack before unclipping a cam, and among pieces that sit
## well it spends the one the rest of the pitch needs least.
func _best_spot() -> Dictionary:
	var s := director.session
	var gear := s.sys.gear as TradGear
	var best := {}
	var best_score := -INF
	var need := _needed_above()
	for crack: V2Crack in gear.placeable():
		var t := 0.0
		var length := crack.length()
		while t <= length:
			var at := WallCheck._crack_point(crack, t)
			t += 0.1
			if not gear.in_reach(at):
				continue
			for it in s.rack.items:
				if int(it.count) <= 0 or not str(it.kind) in ["cam", "nut", "offset"]:
					continue
				var q := gear.quality_of(gear.offer(str(it.id), crack.id, at))
				if q <= 0.45:
					continue
				var score := minf(q, 0.75) - 0.3 * float(need.get(str(it.id), 0.0)) + 0.05 * q
				if score > best_score:
					best_score = score
					best = {"crack": crack.id, "at": at, "item": str(it.id), "q": q}
	return best


## For each piece on the harness, the share of the crack placements still
## above that it would fit (0..1): what to save for later.
func _needed_above() -> Dictionary:
	var s := director.session
	var out := {}
	var widths: Array[float] = []
	for c: Dictionary in WallCheck.protection_chances(s.wall):
		if str(c.kind) == "crack" and float(c.y) > s.pose.hip.y + 2.0:
			widths.append(float(c.width))
	if widths.is_empty():
		return out
	for it in s.rack.items:
		if int(it.count) <= 0 or not str(it.kind) in ["cam", "nut", "offset"]:
			continue
		var one := V2Rack.new()
		var d: Dictionary = it.duplicate()
		d.count = 1
		one.items.append(d)
		var n := 0
		for w in widths:
			if TradGear.rack_fits(one, w):
				n += 1
		out[str(it.id)] = float(n) / float(widths.size()) / float(int(it.count))
	return out


func _clip() -> void:
	_extend()
	super()


## Before the first pull: a long sling (Up) where the rope would drag a cam
## or nut about, while there's one on the harness.
func _extend() -> void:
	var s := director.session
	var rope := s.sys.rope as ClimbRope
	var p := s.piece(s.rope.pulling_for)
	if rope == null or p == null or p.fixed or p.kind == &"sling" or s.rope.arms_pulled > 0 or bool(rope.hang().get("long", false)):
		return
	if TradGear.rope_moves(float(rope.run_through(p, ClimbRope.T.OWN_SLING_M).bend)):
		director.handle_verb(&"aim_up", true)


func _place() -> void:
	var s := director.session
	var ph := director.current
	var gear := s.sys.gear as TradGear
	_place_tries += 1
	if _place_tries == 1:
		_plan = _best_spot()
	# Sliding along a long seam and through the rack takes a lot of presses.
	if _plan.is_empty() or _place_tries > 40:
		_no_fit[_stance()] = true
		director.handle_verb(&"cancel", true)
		return
	# The crack, then the spot, then the piece, then offer it and set it.
	if str(ph.get("crack_id")) != str(_plan.crack):
		director.handle_verb(&"swap", true)
		return
	var at: Vector2 = ph.get("at")
	var want: Vector2 = _plan.at
	if absf(at.y - want.y) > TradGear.SLIDE_M * 0.6:
		director.handle_verb(&"aim_up" if want.y > at.y else &"aim_down", true)
		if (ph.get("at") as Vector2) == at:
			_plan.at = at
		return
	if ph.has_method("current_item") and str(ph.call("current_item")) != str(_plan.item):
		director.handle_verb(&"aim_right", true)
		return
	director.handle_verb(&"commit", true)
	if s.phase == &"clip":
		placed += 1
		_from_place_clip = true
		clipped_after_place = true
	elif s.phase == &"place":
		var reading: Dictionary = ph.get("reading")
		if not reading.is_empty() and not reading.get("fits", false):
			# It didn't go (the bot misread it): read the spot again.
			_plan = _best_spot()


## One move up, as LiveBot picks it.
func _move(rk: StringName) -> void:
	var phase := director.current as BodyAimPhase
	if phase == null:
		return
	var pick := _choose_move(phase)
	if pick.is_empty() or not bool(pick[3]) or float(pick[2]) < 0.2:
		director.handle_verb(&"swap", true)
		var alt := _choose_move(phase)
		if not alt.is_empty() and (pick.is_empty() or float(alt[2]) > float(pick[2]) + 0.15):
			pick = alt
		else:
			director.handle_verb(&"swap", true)
	if pick.is_empty():
		if rk != &"" and director.can_rest() and director.handle_verb(&"rest", true):
			return
		_stuck_ticks += 1
		if _stuck_ticks > 6:
			director.retreat()
		return
	_stuck_ticks = 0
	_place_tries = 0
	var hid: String = pick[0]
	if _visits_pitch != s_pitch():
		_visits.clear()
		_visits_pitch = s_pitch()
	_visits[hid] = int(_visits.get(hid, 0)) + 1
	phase.aim_at(hid)
	phase.set_hip_shift(pick[1])
	_prev_hold_ids.append(hid)
	if _prev_hold_ids.size() > 6:
		_prev_hold_ids.remove_at(0)
	director.handle_verb(&"commit", true)


## Like LiveBot's pick, but a leader's: it tries a hip shift on anything that
## looks chancy, and it would far rather make two small sure moves than one
## lunge.
func _choose_move(phase: BodyAimPhase) -> Array:
	var s := director.session
	var body: ClimbBody = s.sys.body
	var high := s.pose.high_point()
	var goal: Vector2 = s.wall.top
	var own: V2Limb = s.pose.limb(s.pose.next_hand)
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
	for idx in mini(cands.size(), 10):
		var hid: String = cands[idx][1]
		var h: V2Hold = cands[idx][2]
		var shift := Vector2.ZERO
		var m := director.preview(hid, shift)
		if idx < 6 and (not m.valid or not m.in_sequence or m.risk > 0.12 or s.sys.effort.will_fail(m)):
			var sug: Array = body.suggest_shift(hid)
			if sug[1] != null:
				var m2 := director.preview(hid, sug[0])
				if m2.valid and (not m.valid or (m2.in_sequence and not m.in_sequence) or m2.risk < m.risk or m2.strain < m.strain):
					shift = sug[0]
					m = m2
		if not m.valid:
			continue
		var progress := (s.pose.hip.distance_to(goal) - m.hip.distance_to(goal)) * 2.4 + (h.pos.y - high) * 0.4
		var score := progress + m.security * 0.7 - m.strain * 0.6 - m.risk * 3.0 - maxf(0.0, m.risk - 0.15) * 12.0
		if m.in_sequence:
			score += 1.2
		score -= 0.4 * float(_misses(m))
		if s.sys.effort.will_fail(m):
			score -= 4.0
		var seen := 0
		for phid in _prev_hold_ids:
			if phid == hid:
				seen += 1
		# Going back and forth between the same holds gets old fast: sooner
		# or later the chancy move on is the better one.
		score -= 1.2 * float(seen) + 1.5 * float(_visits.get(hid, 0))
		if score > best_score:
			best_score = score
			best = [hid, shift, score, m.in_sequence]
	return best


## How many things the crux's beta asked for that this move gets wrong.
func _misses(m: V2Move) -> int:
	var n := 0
	for t in m.tags:
		if str(t).begins_with("crux_miss"):
			n += 1
	return n


func s_pitch() -> int:
	return director.session.pitch
