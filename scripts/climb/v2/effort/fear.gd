class_name ClimbFear
extends RefCounted
## Runout fear (climbing v2): how scared the leader is of the fall they're
## climbing above. A pure function of the rope and the wall, so the ghost of
## a move can show it before you commit, like everything else in effort.
##
## Fear counts the metres you've climbed past a chance to protect yourself
## without taking it: from the first protection opportunity above the piece
## that would catch you (a bolt, a pin, a crack the rack fits, a slingable
## horn: WallCheck.protection_heights) that you've climbed past. Where the
## route gives you nothing to place (between Snake Dike's bolts, a blank
## slab), there's nothing skipped and nothing to fear: the route's design
## never punishes you, only skipping gear does (Fable's rule). Slack out adds
## half its length. Pitch 0 doesn't count chances under 2.5 m.
##
## Calm for the first couple of metres past a chance (more on easy ground),
## then fear ramps to full over a span that's longer on routes with long
## runouts (the pitch plan's "runout"). A piece the climber has been told is
## poor (the partner's "you sure?", a cam that walked holding a fall) is
## trusted half. No fear at all where a fall is nothing to fear: top-rope,
## the boulder (pads), the Lyell Glacier's snow (the rope is for crevasses),
## a fixed-rope span, hanging on the rope, the belay.
##
## Effort turns fear into pump (overgripping and a per-move fear tax, priced
## on the move's end pose so the ghost shows it; shake-outs off a hold work
## less; clipping or placing lets out a breath and gives some back), falls
## turns it into a cause (sewing-machine leg: feet skate), and the signs show
## it on the climber (EffortSigns: fear, leg_shake). Placing and clipping
## never cost more for being scared: the cure stays affordable. The Runout
## fear setting (Settings.runout_fear -> V2Modifiers.fear) scales it.

const T = preload("res://scripts/climb/v2/effort/effort_tuning.gd")


## The fear (0..1) at the current pose.
static func now(session: ClimbSession) -> float:
	if session == null or session.pose == null:
		return 0.0
	if session.pose.tags.has("hang"):
		return 0.0
	var tie := session.pose.tie_in()
	var f := at(session, tie)
	# Past a chance with the deck or a ledge in the fall line: scared already.
	if f < T.FEAR_DECK and skipped(session, tie) > 0.0 and session.sys.falls and session.sys.falls.has_method("geo_danger"):
		var d: StringName = session.sys.falls.call("geo_danger")
		if d == &"deck" or d == &"ledge":
			f = maxf(f, T.FEAR_DECK * session.mods.fear)
	return f


## The fear (0..1) with the tie-in at [param tie_in] (a ghost's end pose).
## Pure (it caches the pitch's protection heights in the effort note).
static func at(session: ClimbSession, tie_in: Vector2) -> float:
	if off_here(session, tie_in):
		return 0.0
	var scale := session.mods.fear if session.mods else 1.0
	if scale <= 0.0:
		return 0.0
	var raw := clampf((skipped(session, tie_in) - comfort(session)) / span(session), 0.0, 1.0)
	# Eases in (a little past the comfort line is a flutter, not terror).
	raw = raw * raw * (3.0 - 2.0 * raw)
	return clampf(raw * scale, 0.0, 1.0)


## Metres past full fear (for the falls cause that keeps growing out
## there, so easy ground can't be climbed unprotected for ever). Pure.
static func beyond(session: ClimbSession, tie_in: Vector2) -> float:
	if off_here(session, tie_in) or (session.mods and session.mods.fear <= 0.0):
		return 0.0
	return maxf(0.0, skipped(session, tie_in) - comfort(session) - span(session))


## True where a fall is nothing to fear or nothing could protect it.
static func off_here(session: ClimbSession, tie_in: Vector2) -> bool:
	if session == null or session.wall == null or session.sys == null or session.sys.rope == null:
		return true
	if session.phase == &"belay" or session.phase == &"result" or session.phase == &"read":
		return true
	# The stand-in rope (tests pinning stubs) tracks no clips: no fear.
	if not session.sys.rope.has_method("fall_preview"):
		return true
	var info := session.wall.info
	if bool(info.get("top_rope", false)) or bool(info.get("boulder", false)) or bool(info.get("unprotected", false)):
		return true
	if session.route != null and (bool(session.route.get("top_rope")) or bool(session.route.get("boulder"))):
		return true
	var fixed: Variant = info.get("fixed_rope", null)
	if fixed is Array and (fixed as Array).size() >= 2:
		if tie_in.y >= float(fixed[0]) and tie_in.y <= float(fixed[1]):
			return true
	return false


## Metres climbed past the first unused chance to protect, above the
## carabiner that would catch a fall from [param tie_in], plus half the
## slack out. 0 if you haven't passed one. Pure.
static func skipped(session: ClimbSession, tie_in: Vector2) -> float:
	var catch_y := catch_height(session, tie_in)
	var low := catch_y + T.FEAR_PASSED_GAP
	if session.pitch == 0:
		low = maxf(low, T.FEAR_GROUND_FREE)
	var first := INF
	for y: float in pro_heights(session):
		if y >= low and y <= tie_in.y:
			first = y
			break
	if first == INF:
		return 0.0
	return maxf(0.0, tie_in.y - maxf(first, catch_y)) + 0.5 * maxf(0.0, session.rope.slack_m)


## Metres the tie-in at [param tie_in] is above the carabiner that would
## catch a fall (the honest geometry, for the signs and the partner). Pure.
static func above_gear(session: ClimbSession, tie_in: Vector2) -> float:
	return maxf(0.0, tie_in.y - catch_height(session, tie_in))


## Where the carabiner that would catch a fall from [param tie_in] hangs,
## as the climber sees it: the highest clipped piece, not one they know is
## back-clipped (a piece the climber has been told is poor counts halfway
## down to the next).
static func catch_height(session: ClimbSession, tie_in: Vector2) -> float:
	var chain := _held(session, tie_in)
	for i in chain.size():
		var p := chain[i]
		var y := p.pos.y - p.sling_m
		if doubted(session, p):
			var below := chain[i + 1].pos.y - chain[i + 1].sling_m if i + 1 < chain.size() else _belay_y(session)
			y = lerpf(below, y, T.FEAR_DOUBT_TRUST)
		return y
	return _belay_y(session)


## The clipped pieces the climber trusts to hold, highest catch first.
static func _held(session: ClimbSession, tie_in: Vector2) -> Array[V2Piece]:
	var rope := session.sys.rope
	var out: Array[V2Piece] = []
	if rope.has_method("chain"):
		for p: V2Piece in rope.chain():
			if not p.popped and not p.back_clipped:
				out.append(p)
	else:
		for piece_id: String in (rope.fall_geometry(tie_in) as V2Fall).chain:
			var p := session.piece(piece_id)
			if p:
				out.append(p)
	out.sort_custom(func(a: V2Piece, b: V2Piece) -> bool: return a.pos.y - a.sling_m > b.pos.y - b.sling_m)
	return out


static func _belay_y(session: ClimbSession) -> float:
	var rope := session.sys.rope
	return rope.belay().y if rope.has_method("belay") else session.wall.start.y


## True for a piece the game has told the climber is poor: the partner's
## "you sure?" or a cam that walked holding a fall (falls' notes). Hidden
## quality never shows here, so fear is no quality meter.
static func doubted(session: ClimbSession, p: V2Piece) -> bool:
	if p.fixed:
		return false
	var n := session.note(&"falls")
	if (n.get("wear", {}) as Dictionary).get(p.id, 0.0) < 0.0:
		return true
	if bool(n.get("junk_said", false)) and (n.get("seen", []) as Array).has(p.id) and session.sys.falls and session.sys.falls.has_method("seen_quality"):
		return float(session.sys.falls.call("seen_quality", p)) < T.FEAR_JUNK
	return false


## The heights (sorted) of the chances to protect that you could still take
## with what's on the harness: a bolt or pin while there's a draw or sling to
## clip it with, a crack a cam or nut you still carry fits, a horn while
## there's a sling for it. A chance nothing on the rack protects isn't one
## you skipped, so it's nothing to fear (and a leader out of gear climbs on
## to the anchor: the long fall is its own price). The wall's chances are
## worked out once per pitch and kept in the effort note; the answer is kept
## until the rack changes.
static func pro_heights(session: ClimbSession) -> Array:
	var n := session.note(&"effort")
	var key := "%s:%d" % [session.route_id, session.pitch]
	if n.get("pro_key", "") != key or not n.has("pro_all"):
		n["pro_all"] = WallCheck.protection_chances(session.wall)
		n["pro_key"] = key
		n.erase("pro_rack")
	var rack := session.rack
	var sig := ""
	if rack:
		for it in rack.items:
			sig += "%s:%d," % [it.get("id", ""), int(it.get("count", 0))]
	if n.get("pro_rack", "") != sig or not n.has("pro_ys"):
		var draws := rack.count("quickdraw") if rack else 0
		var slings := rack.count("sling") if rack else 0
		var ys: Array = []
		for c: Dictionary in n["pro_all"]:
			var usable := false
			match str(c.kind):
				"bolt", "pin":
					usable = draws + slings > 0
				"horn":
					usable = slings > 0
				"crack":
					usable = TradGear.rack_fits(rack, float(c.width))
			if usable:
				ys.append(float(c.y))
		n["pro_ys"] = ys
		n["pro_rack"] = sig
	return n["pro_ys"]


## The pitch's expected spacing of protection, metres (its plan's runout).
static func expected_gap(session: ClimbSession) -> float:
	return float(session.wall.info.get("runout", T.FEAR_GAP))


## How far past a skipped chance you climb calmly, metres (more on easy ground).
static func comfort(session: ClimbSession) -> float:
	var diff := float(session.wall.info.get("diff", 3.0))
	return T.FEAR_COMFORT + T.FEAR_COMFORT_EASY * maxf(0.0, 3.0 - diff)


## How many metres past comfort it takes to be terrified.
static func span(session: ClimbSession) -> float:
	return T.FEAR_SPAN + T.FEAR_SPAN_PER_GAP * expected_gap(session)


## The pump fear adds to a move that would cost [param pump] with
## [param hands] of the weight on the hands, at fear [param f]: the
## overgrip multiplier and the fear tax (weight on the feet pays less).
## Pure.
static func move_pump(pump: float, hands: float, f: float) -> float:
	if f <= 0.0:
		return pump
	var grip := maxf(0.0, pump) * (1.0 + T.FEAR_GRIP * f)
	var tax := T.FEAR_TAX * f * f * (T.FEAR_TAX_FEET + (1.0 - T.FEAR_TAX_FEET) * clampf(hands, 0.0, 1.0))
	return minf(T.FEAR_MOVE_CAP, grip + tax)
