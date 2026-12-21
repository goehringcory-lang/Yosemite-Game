class_name ClimbFalls
extends FallSystem
## Falls and the partner (thread 7 of climbing v2). Falls are real but soft:
## the fall's length is honest (rope works out the geometry), a poor piece
## can pop (two at most on story routes), you swing, hit ledges, and on a
## story route you never hit the ground; you hang, shake out and get back on,
## paying pump and time. A fall never ends the climb.
##
## The partner belays, warns you during the lead (runouts, a back-clipped
## draw, the deck), says why you came off, and at the anchor follows, cleans
## every piece back onto the rack and grades it. Placement quality stays
## hidden: the partner's words and the next fall are how you learn it.
##
## Rules, in short (numbers in FallsTuning, shaped with Fable's advice):
##   - risk: a floor-gated sum of named causes (feet, strain, hold, pump,
##     wet, sequence, dyno). Solid moves never fail; pumped out always does.
##   - a hidden meter turns risk into falls without streaks of bad luck.
##   - a piece holds by its quality against the fall's severity (fall
##     factor, length, catch), with a narrow coin band; pops damp the next.
##   - back-clipped draws can let the rope out; cams that held walk, nuts
##     that held weld in.
##
## Scratch state lives in session.note(&"falls") as plain data (snapshots
## keep it): meter, threshold, cause, warned, seen, wear, welded,
## unclipped, last_fall, report, partner, since_line, pitch_falls, edge (you
## have slipped and not calmed down yet), slip (one to act out), why (the move
## that came off), high (the high point a fall left on this pitch).

const T := preload("res://scripts/climb/v2/falls/falls_tuning.gd")
## Hip height landed in a crouch on the pad, metres above the start.
const PAD_HIP_M := 0.5


func id() -> StringName:
	return &"falls"


## The aimed move's risk, for the look and the sounds only (never a rule).
var aim_risk := 0.0


func attach(p_session: ClimbSession) -> void:
	super(p_session)
	var bus := p_session.bus
	if bus == null or bus.rested.is_connected(_on_rested):
		return
	bus.rested.connect(_on_rested)
	bus.phase_changed.connect(_on_phase_changed)
	bus.piece_tugged.connect(_on_piece_tugged)
	bus.move_previewed.connect(func(m: V2Move) -> void: aim_risk = m.risk if m and m.valid else 0.0)
	bus.phase_changed.connect(func(_from: StringName, _to: StringName) -> void: aim_risk = 0.0)


## Shaking out calms you down (the belay all the way).
func _on_rested(kind: StringName) -> void:
	if session == null:
		return
	var n := _n()
	_calm(0.0 if kind == &"belay" else T.CALM_REST)
	n.slip = ""


func _calm(times: float) -> void:
	var n := _n()
	n.meter = float(n.get("meter", 0.0)) * times
	if float(n.meter) < float(n.get("threshold", 1.0)) * T.EDGE_CLEAR:
		n.edge = false


## The rope moved a piece you climbed past: said the first two times on a
## pitch (it's worth knowing, not worth nagging about). No random draw here:
## it would change which falls come after.
func _on_piece_tugged(piece_id: String) -> void:
	var said := int(_n().get("tug_said", 0))
	var p := session.piece(piece_id)
	if p == null or said >= 2:
		return
	_n()["tug_said"] = said + 1
	_say(PartnerLines.say(&"tugged", said, {"piece": piece_name(p)}))


func pitch_started() -> void:
	var n := _n()
	n.edge = false
	n.slip = ""
	n.why = {}
	n.high = {}
	n.meter = 0.0
	n.threshold = _draw_threshold()
	n.cause = ""
	n.warned = {}
	n.seen = []
	n.wear = {}
	n.welded = []
	n.unclipped = []
	n.last_fall = {}
	n.report = []
	n.since_line = 0
	n.pitch_falls = 0
	n.junk_said = false
	n.tug_said = 0
	if not n.has("partner"):
		n.partner_id = partner_id()
		n.partner = partner_name()
		n.said = {}


# ------------------------------------------------------------------- risk

## Each cause of a possible fall and its share of the risk (pure):
## feet, strain, hold, pump, wet, sequence, dyno, and the rock's own (RockFeel):
## friction, loose, bridge.
func causes(move: V2Move) -> Dictionary:
	var t := {}
	if move == null or not move.valid or move.has_tag("rest"):
		return t
	var h := session.wall.hold(move.hold_id) if session.wall else null
	var size := h.size if h else 0.5
	var pump_after := clampf(session.effort.pump + (move.cost.pump if move.cost else 0.0), 0.0, 1.0)
	var k := T.PUMP_GAIN * smoothstep(T.PUMP_FROM, 1.0, pump_after)
	var feet := T.W_SECURITY * pow(1.0 - clampf(move.security, 0.0, 1.0), 2.0)
	var strain := T.W_STRAIN * pow(clampf(move.strain, 0.0, 1.0), 2.0)
	var hold := T.W_HOLD * pow(1.0 - clampf(size, 0.0, 1.0), 1.5)
	t[&"feet"] = feet * T.PUMP_FRESH
	t[&"strain"] = strain * T.PUMP_FRESH
	t[&"hold"] = hold * T.PUMP_FRESH
	t[&"pump"] = (feet + strain + hold) * k
	var sloppy := BodyTuning.SECURE_FROM - clampf(move.security, 0.0, 1.0)
	# On a crux's beta the hard holds are the puzzle's own (cruxes prices
	# them); only a sloppy stance off the beta, or outside a crux, slips.
	var on_beta := move.crux_id != "" and move.in_sequence
	if sloppy > 0.0 and not move.has_tag("reposition") and not on_beta:
		t[&"feet"] = float(t[&"feet"]) + T.SLOPPY * sloppy * (1.0 + k)
	# The real effort system (thread 4) says how reliable small holds are now.
	if session.sys.effort.has_method("hold_factor"):
		var hf := float(session.sys.effort.call("hold_factor"))
		t[&"pump"] = float(t[&"pump"]) + T.SMALL_HOLD_PUMP * (1.0 - hf) * (1.0 - clampf(size, 0.0, 1.0))
	# Wet rock: friction goes first. Smears and slopers skate, small edges
	# grease off; jugs, horns and jams barely care. So a wet day is harder
	# where the climbing leans on friction, not a slip on every move.
	# Not on snow or ice: an axe placement and crampon points don't care that
	# the day is damp (the glacier took a hundred falls on a rainy day).
	if h and not h.has_tag("axe"):
		var wet := session.mods.wet
		if not session.wall.zones_at(h.pos, &"wet").is_empty():
			wet = maxf(wet, T.WET_ZONE)
		if wet > 0.0:
			var slick: float = T.WET_KIND.get(h.kind, 0.6)
			var hands := T.WET * wet * slick * clampf(1.25 - size, 0.25, 1.25)
			var skate := T.WET_FEET * wet * pow(1.0 - clampf(move.security, 0.0, 1.0), 1.5)
			if hands + skate > 0.005:
				t[&"wet"] = hands + skate
	var dyno_risk := 0.0
	if move.has_tag("dyno") or move.has_tag("lunge"):
		dyno_risk = T.DYNO + T.DYNO_OVERSHOOT * clampf((move.reach - 0.8) / 0.2, 0.0, 1.0)
	# Runout fear (thread 4's effort): sewing-machine leg, the feet skate.
	# Grows past full fear too, so easy ground can't be run out for ever.
	if session.sys.effort.has_method("fear_at"):
		var f := float(session.sys.effort.call("fear_at", move.to))
		if f > 0.0:
			var tie := move.to.tie_in() if move.to else session.pose.tie_in()
			var past := ClimbFear.beyond(session, tie)
			var scale := maxf(session.mods.fear, T.FEAR_FLOOR_SCALE) if session.mods.fear > 0.0 else 0.0
			t[&"fear"] = minf(T.RISK_CAP, T.W_FEAR * f * f * (1.0 - T.FEAR_SECURITY * clampf(move.security, 0.0, 1.0)) + T.FEAR_PER_M * past * scale)
	t.merge(RockFeel.causes(session, move))
	if move.crux_risk > 0.0:
		if move.has_tag("crux:dyno") or (move.has_tag("dyno") and move.in_sequence):
			t[&"dyno"] = maxf(dyno_risk, move.crux_risk)
		else:
			t[&"sequence"] = move.crux_risk
			if dyno_risk > 0.0:
				t[&"dyno"] = dyno_risk
	else:
		if move.crux_id != "" and not move.in_sequence:
			t[&"sequence"] = T.OUT_OF_SEQUENCE
		if dyno_risk > 0.0:
			t[&"dyno"] = dyno_risk
	return t


## Records the fall cause when coming off outside a move (e.g. pumping out
## while clipping or placing gear).
func note_cause(c: String) -> void:
	_n()["cause"] = c


func _is_top_rope() -> bool:
	if session == null:
		return false
	if session.wall and bool(session.wall.info.get("top_rope", false)):
		return true
	return session.route != null and bool(session.route.get("top_rope"))


func risk(move: V2Move) -> void:
	move.risk = risk_of(move)


## The chance [param move] fails, 0..1 (pure).
func risk_of(move: V2Move) -> float:
	if move == null or not move.valid or move.has_tag("rest"):
		return 0.0
	if _boxed(move):
		return 1.0
	var total := 0.0
	for v: float in causes(move).values():
		total += v
	if session.mods.assisted("relaxed"):
		total *= T.RELAXED
	if total < T.DEAD_ZONE:
		return 0.0
	return minf(total, T.RISK_CAP)


## Runout fear at the end of [param move] (0 without thread 4's effort).
func _fear_of(move: V2Move) -> float:
	if move == null or not session.sys.effort.has_method("fear_at"):
		return 0.0
	return float(session.sys.effort.call("fear_at", move.to))


## Pumped out, or (with thread 4's effort) a move that leaves you boxed:
## effort shows the ghost red for these, and they always fail (pure).
func _boxed(move: V2Move) -> bool:
	if session.sys.effort.pumped_out():
		return true
	return session.sys.effort.has_method("will_fail") and bool(session.sys.effort.call("will_fail", move))


## The biggest cause of [param move]'s risk, or "" (pure).
func top_cause(move: V2Move) -> String:
	if move and move.valid and _boxed(move):
		return "fear" if _fear_of(move) >= T.FEAR_CAUSE else "pump"
	var best := ""
	var most := 0.0
	var t := causes(move)
	for c: StringName in t:
		if float(t[c]) > most:
			most = t[c]
			best = String(c)
	return best


## Rolls once at commit. Risky moves fill a hidden meter; you come off when
## it passes a threshold drawn after each fall, so a 20% move can't fail
## three times running and can't be passed fifteen times free. Solid moves
## calm the meter. You always get a warning first: a slip you catch (see
## FallsTuning.EDGE_FROM), or a move whose ring already said it was bad. When
## you stay on, the partner may say something.
func falls_now(move: V2Move, say := true) -> bool:
	var n := _n()
	var fell := false
	n.slip = ""
	if move.risk >= 1.0:
		fell = true
	elif move.risk <= 0.0:
		_calm(T.CALM)
	else:
		n.meter = float(n.meter) + move.risk
		fell = float(n.meter) >= float(n.threshold)
		if not bool(n.get("edge", false)):
			# Fair warning: the first time it gets close you slip and catch
			# yourself, unless the move already looked as bad as it was.
			if fell and move.risk < T.SURE_RISK:
				fell = false
				n.meter = float(n.threshold) - 0.01
			if not fell and float(n.meter) >= float(n.threshold) * T.EDGE_FROM:
				n.edge = true
				n.slip = top_cause(move)
				if n.slip == "":
					n.slip = "hold"
	if fell:
		n.why = {"hold_id": move.hold_id, "hand": String(move.hand), "risk": snappedf(move.risk, 0.01), "warned": bool(n.get("edge", false))}
		n.edge = false
		n.meter = 0.0
		n.threshold = _draw_threshold()
		n.cause = top_cause(move)
		n.fell_from = move.hold_id
		return true
	if say:
		_after_move(move)
	return false


func after_move(move: V2Move) -> void:
	_after_move(move)


func _draw_threshold() -> float:
	return session.rng_for(id()).randf_range(T.THRESHOLD_MIN, T.THRESHOLD_MAX)


# ------------------------------------------------------------ the pieces

## The quality the partner (and the next fall) see: the placement's quality
## plus what falls did to it (a cam that walked, a nut welded in). Pure.
func seen_quality(p: V2Piece) -> float:
	if p == null:
		return 0.0
	return clampf(p.quality + float((_n().get("wear", {}) as Dictionary).get(p.id, 0.0)), 0.0, 1.0)


## How hard a fall from [param from_pos] loads [param piece_id] if it
## catches, 0..1 (pure): fall factor, length, and sideways pull.
func severity(from_pos: Vector2, piece_id: String) -> float:
	var p := session.piece(piece_id)
	var drop := session.sys.rope.drop_to(from_pos, piece_id)
	var rope_out := maxf(1.0, from_pos.y - session.wall.start.y + session.rope.slack_m)
	var ff := minf(2.0, drop / rope_out)
	var sev := T.SEVERITY_BASE + T.SEVERITY_FF * ff + T.SEVERITY_DROP * drop
	sev *= T.SOFT_CATCH if session.mods.has_device else T.HARD_CATCH
	if p and absf(from_pos.x - p.pos.x) > T.SIDEWAYS_FROM_M:
		sev *= T.SIDEWAYS
	return clampf(sev, 0.0, 1.0)


## The chance a piece of [param quality] holds a fall of [param sev] (pure).
static func hold_chance(quality: float, sev: float) -> float:
	if quality >= T.BOMBER:
		return 1.0
	var margin := quality - sev
	if margin > T.BAND:
		return 1.0
	if margin < -T.BAND:
		return 0.0
	return clampf(0.5 + margin * 0.5 / T.BAND, 0.0, 1.0)


## The chance [param piece_id] holds a fall from [param from_pos] (pure;
## bolts and anchors always hold). For bots and tests.
func holds(piece_id: String, from_pos: Vector2, damp := 1.0) -> float:
	var p := session.piece(piece_id)
	if p == null or p.popped:
		return 0.0
	if p.kind == &"bolt" or p.kind == &"anchor":
		return 1.0
	return hold_chance(seen_quality(p), severity(from_pos, piece_id) * damp)


# ------------------------------------------------------------- the fall

func resolve(fall: V2Fall) -> V2Fall:
	var n := _n()
	var rng := session.rng_for(id())
	var max_pops := T.MAX_POPS_STORY if session.mods.story else T.MAX_POPS
	var unclipped: Array = []
	var has_real_rope := session.sys.rope != null and session.sys.rope.has_method("rolled_out")
	if has_real_rope:
		# Real ClimbRope already removed rolled-out back-clipped pieces from fall.chain.
		for piece_id in session.rope.clipped:
			var p := session.piece(piece_id)
			if p and not p.popped and p.kind != &"anchor" and not piece_id in fall.chain:
				if not fall.popped.has(piece_id):
					fall.popped.append(piece_id)
				if not unclipped.has(piece_id):
					unclipped.append(piece_id)
	var damp := 1.0
	var caught := ""
	for piece_id in fall.chain:
		var p := session.piece(piece_id)
		if p == null or p.popped:
			continue
		if fall.popped.size() < max_pops:
			if p.back_clipped and not has_real_rope:
				var across := absf(fall.from_pos.x - p.pos.x) > T.ACROSS_DX
				if rng.randf() < (T.BACK_CLIP_ACROSS if across else T.BACK_CLIP_STRAIGHT):
					fall.popped.append(piece_id)
					unclipped.append(piece_id)
					continue
			var chance := holds(piece_id, fall.from_pos, damp)
			if chance <= 0.0 or (chance < 1.0 and rng.randf() >= chance):
				p.popped = true
				fall.popped.append(piece_id)
				_slides_down(p)
				damp *= T.ZIPPER_DAMP
				continue
		caught = piece_id
		p.loaded += 1
		_wear(p)
		break
	fall.caught_by = caught
	n.unclipped = unclipped
	_land(fall)
	var why: Dictionary = n.get("why", {})
	fall.cause = str(n.get("cause", ""))
	fall.hold_id = str(why.get("hold_id", ""))
	fall.hand = StringName(str(why.get("hand", "")))
	fall.pop_shares = _pop_shares(fall)
	var gear: Array = []
	for piece_id in fall.popped:
		var gone := session.piece(piece_id)
		gear.append({"name": piece_name(gone), "unclipped": unclipped.has(piece_id),
			"why": FallReasons.why_ripped(gone, seen_quality(gone))})
	_mark_high(fall)
	fall.cost = session.sys.effort.price_action(&"fall", {"drop_m": fall.drop_m,
		"lands_on": String(fall.lands_on), "popped": fall.popped.size(), "hard": bool(n.get("hard", false))})
	fall.partner_line = _fall_line(fall)
	n.pitch_falls = int(n.get("pitch_falls", 0)) + 1
	n.since_line = 0
	n.last_fall = {"drop_m": snappedf(fall.drop_m, 0.1), "popped": Array(fall.popped), "unclipped": unclipped.duplicate(),
		"caught_by": caught, "caught_kind": String(session.piece(caught).kind) if session.piece(caught) else "belay",
		"lands_on": String(fall.lands_on), "swing_m": snappedf(fall.swing_m, 0.1), "cause": n.cause, "from_hold": str(n.get("fell_from", "")),
		"hard": bool(n.get("hard", false)), "gear": gear, "caught_name": piece_name(session.piece(caught)),
		"warned": bool(why.get("warned", false))}
	n.cause = ""
	n.why = {}
	return fall


## Where down the drop each piece let go: when the rope came tight on it.
func _pop_shares(fall: V2Fall) -> Array:
	var out: Array = []
	for piece_id in fall.popped:
		var tight := session.sys.rope.drop_to(fall.from_pos, piece_id)
		out.append(clampf(tight / maxf(fall.drop_m, 0.1), 0.12, 0.92))
	out.sort()
	for i in range(1, out.size()):
		out[i] = minf(0.95, maxf(out[i], float(out[i - 1]) + 0.1))
	return out


## Remembers the highest place you came off this pitch: the one to beat.
func _mark_high(fall: V2Fall) -> void:
	var n := _n()
	var old: Dictionary = n.get("high", {})
	var hold := session.wall.hold(fall.hold_id) if fall.hold_id != "" else null
	var at := hold.pos if hold else fall.from_pos + Vector2(0, ClimbV2.TORSO_M)
	if old.is_empty() or fall.from_pos.y >= float(old.tie_y):
		n.high = {"x": snappedf(at.x, 0.01), "y": snappedf(at.y, 0.01), "tie_y": snappedf(fall.from_pos.y, 0.01)}


## True while you've slipped and not calmed down: the next risky move can
## take you off.
func on_edge() -> bool:
	return bool(_n().get("edge", false))


## The word beside a risky move's ring: what is about to go ("" if it's fine).
func warning_word(move: V2Move) -> String:
	if move == null or not move.valid or move.risk < T.SHOW_RISK:
		return ""
	return FallReasons.warning(top_cause(move))


## How near the edge it feels, 0..1, for the heartbeat and the dark at the
## edges of the view: runout fear, a slip just caught, a dangerous move aimed.
func dread() -> float:
	if session == null or not session.phase in [&"climb", &"clip", &"place"]:
		return 0.0
	var f := float(session.sys.effort.call("fear")) if session.sys.effort.has_method("fear") else 0.0
	if on_edge():
		f = maxf(f, 0.55)
	return clampf(maxf(f, smoothstep(T.SHOW_BIG_RISK, 1.0, aim_risk) * 0.8), 0.0, 1.0)


## The piece you could pull back up the rope to from here, or null: the one
## that held, well above you, with nothing under your feet.
func can_pull_up() -> V2Piece:
	var f: Dictionary = _n().get("last_fall", {})
	if session.phase != &"fall" or _is_top_rope() or str(f.get("lands_on", "")) != "":
		return null
	var p := session.piece(str(f.get("caught_by", "")))
	if p == null or p.popped or not p.clipped:
		return null
	return p if pull_up_to(p).y - session.pose.hip.y >= T.PULL_FROM_M else null


## Where the hips hang, pulled up to [param p].
func pull_up_to(p: V2Piece) -> Vector2:
	return p.pos - Vector2(0, p.sling_m + T.PULL_UNDER_M)


func pull_up_cost(metres: float) -> V2Cost:
	return session.sys.effort.price_action(&"special", {
		"pump": minf(float(T.PULL_PUMP[2]), float(T.PULL_PUMP[0]) + float(T.PULL_PUMP[1]) * metres),
		"gas": float(T.PULL_GAS[0]) + float(T.PULL_GAS[1]) * metres,
		"minutes": 1 + int(metres / T.PULL_M_PER_MINUTE)})


## Off a boulder problem: nothing catches you but the pad and your spotter.
func land_on_pad(from: Vector2) -> V2Fall:
	var n := _n()
	var fall := V2Fall.new()
	fall.from_pos = from
	var feet := session.wall.start.y + PAD_HIP_M
	fall.drop_m = maxf(0.0, from.y - feet)
	fall.lands_on = &"pad"
	fall.settle_pos = Vector2(from.x, feet)
	var high := from.y - session.wall.start.y >= ClimbDirector.PAD_HIGH_M
	fall.cost = session.sys.effort.price_action(&"fall", {"drop_m": fall.drop_m, "lands_on": "pad", "popped": 0, "hard": false})
	fall.cost.minutes += ClimbState.MINUTES_BETWEEN_TRIES
	var key: StringName = &"pad_high" if high else &"pad"
	if session.result.falls + 1 >= ClimbDirector.BOULDER_TRIES:
		key = &"pad_done"
	var rng := session.rng_for(id())
	fall.partner_line = PartnerLines.pick(key, rng)
	var cause: String = n.get("cause", "")
	if cause != "" and key != &"pad_done":
		var why := PartnerLines.pick(StringName("cause_" + cause), rng)
		if why != "":
			fall.partner_line += " " + why
	var off: Dictionary = n.get("why", {})
	fall.cause = cause
	fall.hold_id = str(off.get("hold_id", ""))
	fall.hand = StringName(str(off.get("hand", "")))
	n.pitch_falls = int(n.get("pitch_falls", 0)) + 1
	n.since_line = 0
	n.unclipped = []
	n.last_fall = {"drop_m": snappedf(fall.drop_m, 0.1), "popped": [], "unclipped": [], "caught_by": "",
		"caught_kind": "pad", "lands_on": "pad", "swing_m": 0.0, "cause": cause, "hard": false, "high": high,
		"gear": [], "warned": bool(off.get("warned", false))}
	n.cause = ""
	n.why = {}
	return fall


## True if the last fall off a boulder was from high up.
func fell_high() -> bool:
	return bool((_n().get("last_fall", {}) as Dictionary).get("high", false))


## A cam that held walks a little; a nut that held gets welded in.
func _wear(p: V2Piece) -> void:
	if p.fixed:
		return
	var n := _n()
	var wear: Dictionary = n.wear
	if p.kind == &"cam":
		wear[p.id] = float(wear.get(p.id, 0.0)) - T.CAM_WALK
	elif p.kind == &"nut":
		wear[p.id] = float(wear.get(p.id, 0.0)) + T.NUT_WELD
		if not (n.welded as Array).has(p.id):
			(n.welded as Array).append(p.id)


## Where the fall ends: the drop, the swing toward the piece, a ledge in the
## way, and the ground (story routes: the partner takes in; never a deck).
func _land(fall: V2Fall) -> void:
	var n := _n()
	n.hard = false
	if _is_top_rope():
		var anchor := session.wall.anchor() if session.wall else null
		var pivot_x := anchor.pos.x if anchor else (session.wall.top.x if session.wall else fall.from_pos.x)
		fall.drop_m = 0.0
		fall.swing_m = absf(fall.from_pos.x - pivot_x) * 0.25
		var tx := lerpf(fall.from_pos.x, pivot_x, 0.25)
		var ty := maxf(session.wall.start.y + T.FLOOR_M, fall.from_pos.y - 0.25)
		fall.lands_on = &""
		fall.settle_pos = Vector2(tx, ty)
		return
	var catcher := session.piece(fall.caught_by)
	var pivot_x := catcher.pos.x if catcher else session.wall.start.x
	fall.drop_m = session.sys.rope.drop_to(fall.from_pos, fall.caught_by)
	fall.swing_m = absf(fall.from_pos.x - pivot_x)
	var x := pivot_x + (fall.from_pos.x - pivot_x) * T.SWING_LEFT
	# Real ClimbRope.drop_to() already includes rope stretch; only add stretch for stub rope.
	var has_real_rope := session.sys.rope != null and session.sys.rope.has_method("rolled_out")
	var stretch := 0.0 if has_real_rope else fall.drop_m * T.STRETCH
	var y := fall.from_pos.y - fall.drop_m - stretch * 0.5
	# A ledge in the fall line stops you on it.
	var ledge_top := -INF
	for z in session.wall.zones:
		if z.kind != &"ledge":
			continue
		var top := _ledge_top(z)
		if fall.from_pos.x >= z.rect.position.x and fall.from_pos.x <= z.rect.end.x and top < fall.from_pos.y - 0.3 and top > y and top > ledge_top:
			ledge_top = top
	if ledge_top > -INF:
		fall.lands_on = &"ledge"
		fall.drop_m = fall.from_pos.y - ledge_top - T.LEDGE_STOP_M
		x = fall.from_pos.x
		y = ledge_top + ClimbV2.LEG_M
	var floor_y := session.wall.start.y + T.FLOOR_M
	if y < floor_y:
		if session.pitch > 0:
			# Below the belay you hang off the anchor; the ledge stops you.
			y = floor_y
		elif session.mods.story:
			# The partner runs back and takes in (up to TAKE_IN_M; story
			# routes keep the first piece low so that's enough) and stops
			# you a hand off the ground with a hard catch. Never a deck.
			n.hard = true
			y = floor_y
		else:
			fall.lands_on = &"ground"
			y = session.wall.start.y + ClimbV2.LEG_M + 0.05
			x = fall.from_pos.x
		fall.drop_m = maxf(0.0, fall.from_pos.y - y)
	fall.settle_pos = Vector2(x, y)


static func _ledge_top(z: V2Zone) -> float:
	if z.rect.size.y <= 0.4:
		return z.rect.end.y
	return z.rect.position.y + (0.3 if z.id == "belay_ledge" else 0.2)


func _fall_line(fall: V2Fall) -> String:
	var n := _n()
	var key: StringName = &"caught"
	var unclipped: Array = n.unclipped
	var pops := fall.popped.size() - unclipped.size()
	if fall.lands_on == &"ground":
		key = &"ground"
	elif fall.lands_on == &"ledge":
		key = &"ledge_hit"
	elif pops >= 2:
		key = &"zipper"
	elif pops == 1:
		key = &"popped"
	elif bool(n.get("hard", false)):
		key = &"short_rope"
	elif not unclipped.is_empty():
		key = &"unclipped"
	elif fall.caught_by == "":
		key = &"caught_belay"
	elif fall.drop_m >= T.BIG_FALL_M:
		key = &"caught_big"
	elif fall.swing_m >= 2.0:
		key = &"swing"
	var popped_name := ""
	for piece_id in fall.popped:
		if not unclipped.has(piece_id):
			popped_name = piece_name(session.piece(piece_id))
			break
	var line := line_for(key, {"piece": popped_name, "m": "%.0f" % fall.drop_m})
	var cause: String = n.get("cause", "")
	if cause != "":
		var why := line_for(StringName("cause_" + cause))
		if why != "":
			line += " " + why
	return line


# -------------------------------------------------------- the lead, talking

## After a move you stuck: safety calls first (a back-clip, the deck, a
## ledge, a runout), then one "you sure?" for junk gear, then the crux, then
## the odd bit of flavour. At most one line every CHATTER_GAP moves, except
## safety, which is said once per top piece.
func _after_move(move: V2Move) -> void:
	var n := _n()
	n.since_line = int(n.get("since_line", 0)) + 1
	var warned: Dictionary = n.warned
	var rng := session.rng_for(id())
	var top := session.rope.top_piece()
	var slip := str(n.get("slip", ""))
	if slip != "":
		n.slip = ""
		session.bus.send(&"near_slip", [slip, move.hand])
		_say(line_for(&"slip"))
		return
	var high: Dictionary = n.get("high", {})
	if not high.is_empty() and session.pose.tie_in().y > float(high.tie_y) + 0.15:
		n.high = {}
		_say(line_for(&"past_it"))
		return
	for piece_id in session.rope.clipped:
		var p := session.piece(piece_id)
		if p and p.back_clipped and not warned.has("bc:" + piece_id):
			warned["bc:" + piece_id] = true
			_say(line_for(&"back_clip"))
			return
	var danger := danger_here()
	if danger != &"" and not warned.has("%s:%s" % [danger, top]):
		warned["%s:%s" % [danger, top]] = true
		_say(line_for(danger))
		return
	var seen: Array = n.seen
	for piece_id: String in session.pieces:
		if seen.has(piece_id):
			continue
		seen.append(piece_id)
		if not bool(n.junk_said) and seen_quality(session.pieces[piece_id]) < T.JUNK:
			n.junk_said = true
			_say(line_for(&"junk"))
			return
	if int(n.since_line) < T.CHATTER_GAP:
		return
	if move.crux_id != "" and not warned.has("crux:" + move.crux_id):
		warned["crux:" + move.crux_id] = true
		_say(line_for(&"crux"))
		return
	if int(n.since_line) >= T.CHATTER_GAP * 2 and rng.randf() < T.FLAVOUR:
		_say(line_for(&"flavour"))


## What a fall from right here would do, if the top piece held (pure):
## &"deck", &"ledge", &"scared" (runout fear: legs going), &"runout" or &"".
func danger_here() -> StringName:
	var d := geo_danger()
	if d == &"deck" or d == &"ledge":
		return d
	if session.sys.effort.has_method("fear") and float(session.sys.effort.call("fear")) >= T.SCARED_CALL:
		return &"scared"
	return d


## danger_here without the fear (ClimbFear reads it): &"deck", &"ledge",
## &"runout" or &"". Pure.
func geo_danger() -> StringName:
	if _is_top_rope() or (session.route != null and session.route.boulder):
		return &""
	# Nothing to place and nothing expected (the Lyell Glacier: the rope is
	# for crevasses): the partner doesn't nag for gear that can't exist.
	if session.wall and bool(session.wall.info.get("unprotected", false)):
		return &""
	var from := session.pose.tie_in()
	var geo := session.sys.rope.fall_geometry(from)
	var low := from.y - geo.length_m
	for z in session.wall.zones:
		if z.kind == &"ledge" and from.x >= z.rect.position.x and from.x <= z.rect.end.x:
			var top := _ledge_top(z)
			if top < from.y - 0.3 and top > low:
				return &"ledge"
	if session.pitch == 0 and from.y > 2.5 and low < session.wall.start.y + T.FLOOR_M:
		return &"deck"
	if geo.length_m >= T.RUNOUT_M:
		return &"runout"
	return &""


func _say(line: String) -> void:
	if line == "":
		return
	_n().since_line = 0
	session.bus.send(&"partner_said", [line])


# ------------------------------------------------------------ the belay

## A piece that ripped slides down the rope to your knot: it goes back on the
## harness now, to place again, not at the next belay.
func _slides_down(p: V2Piece) -> void:
	if session.rack == null or p.tags.has("back_on_rack") or p.kind == &"pin":
		return
	if p.gear_id != "":
		session.rack.give_back(p.gear_id)
	if p.sling_m >= 0.55 and p.gear_id != "sling":
		session.rack.give_back("sling")
	p.tags.append("back_on_rack")


## The partner follows the pitch from the bottom, cleans every placed piece
## back onto the rack and grades it by what they found. Each row:
## {piece_id, gear_id, name, kind, grade, line, minutes, highlight}.
func clean_pitch() -> Array[Dictionary]:
	var rng := session.rng_for(id())
	var placed: Array[V2Piece] = []
	for p: V2Piece in session.pieces.values():
		placed.append(p)
	placed.sort_custom(func(a: V2Piece, b: V2Piece) -> bool: return a.pos.y < b.pos.y if a.pos.y != b.pos.y else a.id < b.id)
	var out: Array[Dictionary] = []
	for p in placed:
		var grade := grade_of(p)
		var group: StringName = p.kind if p.kind == &"cam" or p.kind == &"nut" else &"other"
		var minutes := T.CLEAN_MINUTES
		if grade == &"stuck":
			minutes += T.STUCK_MINUTES if p.tags.has("overcammed") else T.WELDED_MINUTES
		if not p.tags.has("back_on_rack"):
			if p.gear_id != "":
				session.rack.give_back(p.gear_id)
			if p.sling_m >= 0.55:
				session.rack.give_back("sling")
		var name := piece_name(p)
		var line := PartnerLines.grade_line(grade, group, rng, {"piece": name}, str(_n().get("partner_id", "")))
		# Trad gear (thread 6) can word the verdict from what it knows about
		# the placement; what the fall did (popped, held, welded) stays ours.
		if not grade in [&"popped", &"held", &"stuck"] and session.sys.gear.has_method("grade_for"):
			var g: Variant = session.sys.gear.call("grade_for", p)
			if g is Dictionary and str(g.get("line", "")) != "":
				line = PartnerVoices.in_voice(str(g.line), str(_n().get("partner_id", "")))
		session.bus.send(&"piece_cleaned", [p.id, String(grade)])
		out.append({"piece_id": p.id, "gear_id": p.gear_id, "name": name, "kind": String(group),
			"grade": String(grade), "line": line,
			"minutes": minutes, "highlight": false, "quality": seen_quality(p)})
	# Also return quickdraws/slings hung on fixed bolts/pins (anchors consume none).
	if session.wall:
		for fp in session.wall.fixed:
			if fp.clipped and fp.kind != &"anchor":
				session.rack.give_back("sling" if fp.sling_m >= 0.55 else "quickdraw")
	_mark_highlights(out)
	_n().report = out.duplicate(true)
	return out


## The partner's word for [param p] (pure): bomber, good, walked, tipped,
## marginal, prayer, stuck, popped or held.
func grade_of(p: V2Piece) -> StringName:
	if p.popped:
		return &"popped"
	var q := seen_quality(p)
	if p.tags.has("overcammed") or (_n().get("welded", []) as Array).has(p.id):
		return &"stuck"
	if p.loaded > 0 and q >= T.GOOD:
		return &"held"
	if q >= T.BOMBER:
		return &"bomber"
	if p.tags.has("tipped"):
		return &"tipped"
	if q < T.GOOD and (p.tags.has("shallow") or p.tags.has("stretched")):
		return &"marginal"
	if q >= T.GOOD and not p.tags.has("walked"):
		return &"good"
	if q >= T.WALKED:
		return &"walked"
	if q >= T.MARGINAL:
		return &"marginal"
	return &"prayer"


## Full lines for the worst and best piece and anything that took a fall;
## the rest get their grade word only (grading twelve pieces is a slog).
static func _mark_highlights(rows: Array[Dictionary]) -> void:
	if rows.is_empty():
		return
	var worst := 0
	var best := 0
	for i in rows.size():
		if float(rows[i].quality) < float(rows[worst].quality) or rows[i].grade == "popped":
			worst = i
		if float(rows[i].quality) > float(rows[best].quality):
			best = i
	var picked := 0
	for i in rows.size():
		if rows[i].grade in ["popped", "held"] and picked < 2:
			rows[i].highlight = true
			picked += 1
	rows[worst].highlight = true
	rows[best].highlight = true


## The name for a piece as it reads inside a sentence ("Cam #1", "old pin",
## "bolt", "slung horn"): the partner says "The old pin ripped", not "The Pin".
func piece_name(p: V2Piece) -> String:
	if p == null:
		return ""
	if p.kind == &"sling":
		return "slung horn"
	if p.gear_id != "":
		var it := session.rack.item(p.gear_id)
		if not it.is_empty():
			return str(it.get("name", p.gear_id))
		return p.gear_id
	return "old pin" if p.kind == &"pin" else String(p.kind)


## Who's on belay, by their id in ClimbProfiles.BELAYERS: the route's own
## partner, the person the route card names. "" for a route without one.
func partner_id() -> String:
	return str(ClimbProfiles.belayer_look(session.route).id) if session.route else ""


## Their name, or "" (the overlay then says "Partner").
func partner_name() -> String:
	return str(ClimbProfiles.belayer_look(session.route).name) if session.route else ""


## The partner's line for [param key] in their own words, from the falls
## stream (one draw).
func line_for(key: StringName, fill := {}) -> String:
	var n := _n()
	return PartnerLines.pick(key, session.rng_for(id()), fill, str(n.get("partner_id", "")), n.get("said", {}))


## Called up as you leave the ground: they have the rope. From a stream of
## its own, so it never moves the falls.
func _on_phase_changed(from: StringName, to: StringName) -> void:
	if from != &"read" or to != &"climb" or session.pitch > 0 or (session.route != null and session.route.boulder) or bool(_n().get("greeted", false)):
		return
	_n().greeted = true
	session.bus.send(&"partner_said", [PartnerLines.pick(&"start", session.rng_for(&"partner"), {}, str(_n().get("partner_id", "")))])


func _n() -> Dictionary:
	return session.note(id())


func phases() -> Dictionary:
	return {&"fall": FallPhase.new(), &"belay": BelayPhase.new()}


func make_overlay() -> Node:
	var o := FallsOverlay.new()
	o.bind(session)
	return o


## After a fall you hang on the rope: commit gets back on the rock, rest
## hangs and shakes out (as often as you like; it costs minutes), and cancel
## twice lowers you off (the climb ends, nothing lost).
class FallPhase extends ClimbPhase:
	var fall: V2Fall
	var shakes := 0
	var _lower_armed := false

	func enter(p_director: ClimbDirector, args := {}) -> void:
		director = p_director
		name = &"fall"
		fall = args.get("fall")
		shakes = 0
		_lower_armed = false
		var s := director.session
		var bus := s.bus
		bus.send(&"fall_started", [fall])
		var unclipped: Array = s.note(&"falls").get("unclipped", [])
		for piece_id in fall.popped:
			if not unclipped.has(piece_id):
				bus.send(&"piece_popped", [piece_id])
		bus.send(&"fall_caught", [fall])
		if fall.partner_line != "":
			bus.send(&"partner_said", [fall.partner_line])

	func handle(verb: StringName, pressed: bool) -> bool:
		if not pressed:
			return false
		if verb != &"cancel":
			_lower_armed = false
		match verb:
			&"commit":
				var s := director.session
				if director.is_boulder():
					if director.tries_left() <= 0:
						director.end(&"tries")
						return true
					var up := PartnerLines.pick(&"pad_again", s.rng_for(&"falls"))
					director.new_try()
					s.bus.send(&"partner_said", [up])
					return true
				var line := (s.sys.falls as ClimbFalls).line_for(&"back_on")
				director.go(&"climb")
				if line != "":
					s.bus.send(&"partner_said", [line])
				return true
			&"rope":
				return _pull_up()
			&"rest":
				if director.is_boulder():
					return false
				if director.can_rest(&"hang") and director.rest(&"hang"):
					shakes += 1
					return true
				return false
			&"eat":
				return director.eat()
			&"cancel":
				if _lower_armed:
					director.retreat()
				else:
					_lower_armed = true
				return true
		return false

	## Hand over hand up the rope to the piece that held, so the moves you
	## have already done needn't be done again. You still hang there.
	func _pull_up() -> bool:
		var s := director.session
		var falls := s.sys.falls as ClimbFalls
		var p := falls.can_pull_up() if falls else null
		if p == null:
			return false
		var to := falls.pull_up_to(p)
		var cost := falls.pull_up_cost(to.y - s.pose.hip.y)
		director.hang_at(to)
		director._back_to_rock()
		director.spend(cost)
		s.bus.send(&"pulled_up", [p.id])
		return true

	func hint() -> String:
		if director and director.is_boulder():
			return _pad_hint()
		if _lower_armed:
			return "Esc again to lower off · Space: back on the rock"
		# Only offer what would do something: a shake-out that wins nothing
		# back, or eating with nothing to eat, reads as a broken key.
		var s := director.session if director else null
		var parts := PackedStringArray(["Space: back on"])
		var falls := s.sys.falls as ClimbFalls if s else null
		var held := falls.can_pull_up() if falls else null
		if held:
			parts.append("R: pull up to the %s" % falls.piece_name(held).trim_prefix("Cam "))
		if s and director.can_rest(&"hang"):
			parts.append("V: shake out")
		var food := s.sys.effort.best_food() if s and s.sys.effort else ""
		if food != "":
			parts.append("E: eat")
		elif s and s.effort.gas <= 0.001:
			# Out of gas with nothing to eat, the arms won't come back: say so,
			# so endless falls don't look like the only way on.
			return "Out of gas, nothing to eat · Esc: lower off · Space: back on"
		parts.append("Esc: lower off")
		return " · ".join(parts)

	func _pad_hint() -> String:
		var left := director.tries_left()
		if _lower_armed:
			return "Esc again to walk away · " + ("Space: try again" if left > 0 else "Space: call it a day")
		if left <= 0:
			return "Out of tries · Space: call it a day"
		var parts := PackedStringArray(["Space: try again (%d %s left)" % [left, "try" if left == 1 else "tries"]])
		if director.session.sys.effort.best_food() != "":
			parts.append("E: eat")
		parts.append("Esc: walk away")
		return " · ".join(parts)


## At the anchor: the partner follows and cleans, you rest and drink, and they
## tell you about the best and worst piece. Commit climbs on (or tops out);
## double Esc rappels off.
class BelayPhase extends ClimbPhase:
	var report: Array[Dictionary] = []
	var _retreat_armed := false

	func enter(p_director: ClimbDirector, _args := {}) -> void:
		director = p_director
		name = &"belay"
		_retreat_armed = false
		var s := director.session
		report = s.sys.falls.clean_pitch()
		var minutes := 0
		for r in report:
			minutes += int(r.minutes)
		if minutes > 0:
			director.spend(V2Cost.make(0.0, 0.0, minutes))
		director.rest(&"belay")
		var n := s.note(&"falls")
		var key := &"belay_fell" if int(n.get("pitch_falls", 0)) > 0 else &"belay_clean"
		if s.pitch + 1 >= director.pitch_count():
			key = &"top"
		s.bus.send(&"partner_said", [(s.sys.falls as ClimbFalls).line_for(key)])
		for r in report:
			if r.highlight:
				s.bus.send(&"partner_said", [r.line])

	func handle(verb: StringName, pressed: bool) -> bool:
		if not pressed:
			return false
		if verb != &"cancel":
			_retreat_armed = false
		match verb:
			&"commit":
				director.next_pitch()
				return true
			&"cancel":
				# At the last anchor the route is done: there's nothing to
				# rappel off from, so Esc can't turn the send into a failure.
				if director.session.pitch + 1 >= director.pitch_count():
					return true
				if _retreat_armed:
					director.retreat()
				else:
					_retreat_armed = true
				return true
		return false

	func hint() -> String:
		var s := director.session if director else null
		if s == null:
			return ""
		var last := s.pitch + 1 >= director.pitch_count()
		var next_act := "top out" if last else "next pitch"
		if _retreat_armed:
			return "Esc again to rappel off · Space: " + next_act
		var food := s.sys.effort.best_food() if s.sys.effort else ""
		var eat_part := " · E: eat" if food != "" else ""
		var esc_part := "" if last else " · Esc: rappel"
		return "At the anchor · Space: %s%s%s" % [next_act, eat_part, esc_part]
