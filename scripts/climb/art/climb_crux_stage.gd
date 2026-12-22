class_name ClimbCruxStage
extends RefCounted
## Plays the crux on the wall itself. The rules of each check stay where they
## are (the screen's timing, rhythm, mash and dyno; the ClimbChecks); this
## says where the climber's body goes while one runs, and paints the check on
## the rock around them instead of on a panel over it:
##
## - timing: your free hand feels along the rock for the hold (on a slab, your
##   foot for a dish to stand in). Grab when it's on it.
## - rhythm: jams up a crack, left and right, a print chalked where each goes.
## - mash: heave yourself up over the lip, a tap at a time.
## - dyno, throw: crouch, and the leap is drawn out ahead of you as it loads.
## - swing: the arc you're swinging, on the wall you're swinging across.
## - layback: how hard you're pulling, beside the arms doing the pulling.
## - clip: the bight of rope coming up to the gate. booty: the nut tool.
## - save: the arrows on the limbs that came off.
##
## A check with a green keeps it: a chalked band along the path with a bright
## middle. [method has] says which kinds play here; the others (placing gear,
## nailing, hauling, eating) still have their panels (ClimbCheckHud).

const UI := preload("res://scripts/climb/art/climb_ui.gd")
const KINDS := ["timing", "rhythm", "mash", "dyno", "throw", "swing", "layback", "clip", "booty", "save"]
const FRICTION := ["slab", "dike"]
const INK := Color(0.08, 0.07, 0.1)
const CHALK := Color("f5eee0")
const ROPE := Color("b3362b")
const ROPE_LIT := Color("d9772a")
const STEEL := Color("bdb8ae")
## The feeling hand's arc: as far as an arm reaches (ClimberHD's) round its
## own shoulder, while the body leans across under it. The foot's is round the
## hips.
const HAND_R := 16.5
const SHOULDER := Vector2(5.5, -6)
const HAND_IN := -0.9
const HAND_OUT := 1.15
const SWAY := 8.0
const FOOT_R := 21.0
const FOOT_SPAN := 0.95
## How far down a rhythm or a mash starts you, and a dyno's crouch, in px.
const SHUFFLE := 16.0
const CROUCH := 9.0
## The leap's path: how high it goes when fully loaded, in px.
const LEAP_UP := 78.0
## The swing's radius (ClimbMinigame.SWING_RADIUS).
const SWING_R := 60.0
## Where the nut tool levers from, out from the torso.
const BOOTY_PIVOT := Vector2(7, -21)


static func has(kind: String) -> bool:
	return kind in KINDS


## True when [param data] is a timing crux felt for with a foot.
static func by_foot(data: Dictionary) -> bool:
	return String(data.get("style", "")) in FRICTION


## Where a timing crux's hand or foot is, [param p] (0..1) along its sweep,
## out from the resting torso.
static func feel_at(data: Dictionary, p: float) -> Vector2:
	if by_foot(data):
		var b := lerpf(-FOOT_SPAN, FOOT_SPAN, p)
		return Vector2(lerpf(-SWAY, SWAY, p) + sin(b) * FOOT_R, 6.0 + cos(b) * FOOT_R * 0.85)
	var right := bool(data.get("right", true))
	var a := lerpf(HAND_IN, HAND_OUT, p) if right else lerpf(-HAND_OUT, -HAND_IN, p)
	return _sway(p) + Vector2(SHOULDER.x if right else -SHOULDER.x, SHOULDER.y) + Vector2(sin(a), -cos(a)) * HAND_R


## How far across you've leaned with a hand [param p] along its sweep, and up
## on your feet as it passes the top.
static func _sway(p: float) -> Vector2:
	return Vector2(lerpf(-SWAY, SWAY, p), -sin(p * PI) * 3.0)


## Where a leap loaded to [param p] (0..1) would put your hands, out from the
## resting torso, thrown [param columns] columns over. Its green sits on the
## hold, so the path passes through ([param hold]) at [param center].
static func leap_at(p: float, center: float, hold: Vector2) -> Vector2:
	var u := p / maxf(center, 0.05)
	var from := Vector2(0, -20)
	# Out along a bow that steepens: sideways early, then up.
	return Vector2(lerpf(from.x, hold.x, minf(u, 1.0) + maxf(u - 1.0, 0.0) * 0.5), lerpf(from.y, hold.y, u))


## How far the check moves the body from where it hangs, in px.
static func body(data: Dictionary, time: float) -> Vector2:
	match String(data.get("kind", "")):
		"timing":
			var p := float(data.pos)
			return _sway(p) if not by_foot(data) else Vector2(lerpf(-SWAY, SWAY, p), 1.0)
		"rhythm", "mash":
			var left := 1.0 - float(data.done) / maxf(float(data.need), 1.0)
			var bob := maxf(0.0, 1.0 - float(data.get("since", 9.0)) / 0.12) * 2.0
			return Vector2(0, SHUFFLE * left * float(data.get("in", 1.0)) - bob)
		"dyno":
			var c := float(data.charge) if data.holding else 0.0
			return Vector2(0, CROUCH * c + (sin(time * 50.0) * 0.5 if c > 0.6 else 0.0))
		"throw":
			var c := float((data.check as ThrowCheck).charge)
			return Vector2(0, CROUCH * minf(c * 1.4, 1.0) + (sin(time * 50.0) * 0.5 if c > 0.6 else 0.0))
		"layback":
			var l := data.check as LaybackCheck
			return Vector2(-2.0 - 5.0 * l.tension, SHUFFLE * (1.0 - l.steps / float(LaybackCheck.NEED)) * float(data.get("in", 1.0)))
		"save":
			var s := data.check as SaveCheck
			var loose := 1.0 - s.done / float(s.prompts.size())
			return Vector2(sin(time * 5.5) * 5.0 * loose + (sin(time * 60.0) * 2.0 if s.fumbled < 0.2 else 0.0), 5.0 * loose)
	return Vector2.ZERO


## The climber's pose for the check, on top of [param a] (their stance), or
## an empty dictionary to keep the stance as it is. [param shift] is the
## [method body] offset, so what holds the rock stays on it.
static func pose(data: Dictionary, a: Dictionary, shift: Vector2, time: float) -> Dictionary:
	var out := a.duplicate()
	match String(data.get("kind", "")):
		"timing":
			var at := feel_at(data, float(data.pos)) - shift
			for k in ["hr", "hl", "fr", "fl"]:
				out[k] = (a.get(k, Vector2.ZERO) as Vector2) - shift
			if by_foot(data):
				var foot := "fr" if float(data.pos) >= 0.5 else "fl"
				out["fr"] = Vector2(6, 21) - shift
				out["fl"] = Vector2(-6, 21) - shift
				out[foot] = at
				out["ftr" if foot == "fr" else "ftl"] = "smear"
			else:
				# The hand that isn't feeling stays locked on the hold.
				var hand := "hr" if bool(data.get("right", true)) else "hl"
				var other := "hl" if hand == "hr" else "hr"
				out[other] = Vector2(-6 if other == "hl" else 6, -17) - shift
				out[hand] = at
				out["gr" if hand == "hr" else "gl"] = ""
			out["lean"] = roundf(lerpf(-2.0, 2.0, float(data.pos)))
			return out
		"rhythm":
			# One hand up in its jam, then the other over it.
			var left_up := not bool(data.left_next)
			out["hl"] = Vector2(-4, -22 if left_up else -11)
			out["hr"] = Vector2(4, -11 if left_up else -22)
			out["fl"] = Vector2(-4, 22 if left_up else 14)
			out["fr"] = Vector2(4, 14 if left_up else 22)
			out["lean"] = -1 if left_up else 1
			out["gl"] = "hand_jam"
			out["gr"] = "hand_jam"
			return out
		"mash":
			# From hanging off the lip to pressing down on it.
			var up := float(data.done) / maxf(float(data.need), 1.0)
			out["hr"] = Vector2(9, lerpf(-19.0, -2.0, up))
			out["hl"] = Vector2(-9, lerpf(-19.0, -2.0, up))
			out["fr"] = Vector2(8, lerpf(21.0, 8.0, up * up))
			out["fl"] = Vector2(-5, 23)
			out["gl"] = "palm"
			out["gr"] = "palm"
			return out
		"throw":
			return crouch(minf((data.check as ThrowCheck).charge * 1.4, 1.0), shift)
		"layback":
			var l := data.check as LaybackCheck
			out["lean"] = float(a.get("lean", 0)) - roundf(1.5 * l.tension)
			return out
		"save":
			return hanging(data.check as SaveCheck, shift, time)
		"clip":
			# Reaching across to the draw with the rope in hand.
			var c := data.check as ClipCheck
			out["hr"] = clip_at(c.pos, data.get("gate", Vector2(12, -20)))
			out["gr"] = ""
			return out
		"booty":
			# One hand levering the tool, the other hanging on.
			var b := data.check as BootyCheck
			out["hr"] = BOOTY_PIVOT + Vector2(signf(b.pos - 0.5) * absf(b.pos - 0.5) * -6.0, 1)
			out["hl"] = Vector2(-7, -19)
			out["gr"] = ""
			return out
	return {}


## Coiled to spring: hands on the holds above, hips down, knees up.
static func crouch(load: float, shift: Vector2) -> Dictionary:
	return {"hr": Vector2(6, -19) - shift, "hl": Vector2(-6, -19) - shift,
		"fr": Vector2(7, 19).lerp(Vector2(8, 13), load), "fl": Vector2(-7, 20).lerp(Vector2(-8, 14), load), "lean": 0}


## In the air: both arms out for the hold, legs trailing.
static func leap(t: float, side: int) -> Dictionary:
	var kick := sin(t * PI)
	return {"hr": Vector2(6 + side * 3, -23), "hl": Vector2(-5 + side * 3, -22),
		"fr": Vector2(6 - side * 4, 21 + kick * 3.0), "fl": Vector2(-6 - side * 4, 20 + kick * 4.0),
		"lean": side * 2, "gr": "", "gl": "", "ftr": "step", "ftl": "step"}


## The catch: both hands on, feet cut loose and swinging back in.
static func catch_swing(t: float, side: int) -> Dictionary:
	var swing := sin(t * PI * 1.5) * (1.0 - t)
	return {"hr": Vector2(5, -21), "hl": Vector2(-5, -20), "fr": Vector2(6 + side * swing * 9.0, 21 - swing * 3.0),
		"fl": Vector2(-6 + side * swing * 9.0, 22 - swing * 2.0), "lean": roundf(side * swing * 2.0), "ftr": "step", "ftl": "step"}


## On by one hand, the limbs that are off flailing.
static func hanging(s: SaveCheck, shift: Vector2, time: float) -> Dictionary:
	var f := sin(time * 13.0)
	return {
		"hr": Vector2(5, -21) - shift,
		"hl": Vector2(-6, -20) - shift if s.is_on("up") else Vector2(-14, -4 + f * 3.0),
		"fl": Vector2(-7, 20) - shift if s.is_on("left") else Vector2(-11 + f * 2.0, 21),
		"fr": Vector2(7, 19) - shift if s.is_on("right") else Vector2(3 + f * 3.0, 24),
		"lean": roundf(-2.0 + s.done), "gl": "jug" if s.is_on("up") else "",
	}


## Tucked in against the rock, head down: stones and gusts go over you.
static func tuck() -> Dictionary:
	return {"hr": Vector2(6, -13), "hl": Vector2(-6, -13), "fr": Vector2(6, 15), "fl": Vector2(-6, 15), "lean": 0, "tilt": 1}


# ---------------------------------------------------------------- drawing

## Paints the check on the wall round the climber. [param rest] is the torso
## where it hangs between moves, [param torso] where the check has it now.
static func draw(ci: CanvasItem, data: Dictionary, name: String, rest: Vector2, torso: Vector2, time: float) -> void:
	match String(data.get("kind", "")):
		"timing":
			_feel(ci, data, rest)
		"rhythm":
			_prints(ci, data, rest, time)
		"mash":
			_heave(ci, data, rest, time)
		"dyno":
			var at := func(p: float) -> Vector2: return rest + leap_at(p, float(data.center), Vector2(4, -46))
			_leap(ci, at, float(data.center), float(data.window), float(data.charge))
		"throw":
			var t := data.check as ThrowCheck
			var hold: Vector2 = data.hold
			var at := func(p: float) -> Vector2: return rest + leap_at(p, t.center, hold)
			_leap(ci, at, t.center, t.window, t.charge)
		"swing":
			_swing(ci, data.check, rest)
		"layback":
			_layback(ci, data.check, rest, torso)
		"clip":
			_clip(ci, data.check, torso, data.get("gate", Vector2(12, -20)))
		"booty":
			_booty(ci, data.check, rest)
		"save":
			_save(ci, data.check, torso, time)
	# What it's called, over your head; the save has no time for that.
	if String(data.get("kind", "")) == "save":
		var s := data.check as SaveCheck
		var jolt := roundf(sin(time * 60.0) * 2.0) if s.fumbled < 0.25 else 0.0
		UI.outlined(ci, Vector2(rest.x + jolt, rest.y - 50), "HANG ON!", CHALK, 16, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		_time(ci, Vector2(rest.x, rest.y - 46), s.time_left / s.time_total, 44.0)
		return
	var top := rest + Vector2(0, -58)
	if String(data.kind) in ["dyno", "throw"]:
		top = rest + Vector2(0, 40)
	elif String(data.kind) == "booty":
		top = rest + Vector2(0, 46)
	top.x = clampf(top.x, 70.0, 400.0)
	top.y = maxf(top.y, 58.0)
	if name != "":
		UI.tag(ci, top, name, UI.GOLD, 10, HORIZONTAL_ALIGNMENT_CENTER)
	var left := time_share(data)
	if left >= 0.0:
		_time(ci, top + Vector2(0, 5), left, 36.0)


## The share of the check's time left, or -1 when it isn't timed.
static func time_share(data: Dictionary) -> float:
	var kind := String(data.get("kind", ""))
	if data.has("check"):
		var c := data.check as ClimbCheck
		return c.time_left / c.time_total if c.time_total > 0.0 else -1.0
	if kind == "dyno" and data.holding:
		return -1.0
	if float(data.get("time_total", 0.0)) > 0.0:
		return float(data.time_left) / float(data.time_total)
	return -1.0


## The keys for the check, for the hint tray along the bottom.
static func hint(ci: CanvasItem, data: Dictionary) -> String:
	var space := UI.button(ci, "Space", "X")
	match String(data.get("kind", "")):
		"timing":
			return "[%s] %s" % [space, "Stand up when your foot's in the dish" if by_foot(data) else "Grab when your hand's on the hold"]
		"rhythm":
			if Settings.hold_taps:
				return "Hold [%s] to jam up the crack" % UI.button(ci, "Left/Right", "Stick")
			return "[%s] then [%s]: hand over hand" % [UI.button(ci, "Left", "Stick left"), UI.button(ci, "Right", "Stick right")]
		"mash":
			return ("Hold [%s] to heave" if Settings.hold_taps else "[%s] Heave! Tap it fast") % UI.button(ci, "Up", "Stick up")
		"dyno":
			return "Let go to leap" if data.holding else "Hold [%s] to load up" % space
		"throw":
			return "Let go to leap" if Settings.climb_moves == Settings.ClimbMoves.REACH else "Tap again to leap"
		"swing":
			return "[%s] Run with the swing    [%s] Grab" % [UI.button(ci, "Left/Right", "Stick"), space]
		"layback":
			return ("Hold [%s] to pull, hold [%s] to step" if Settings.hold_taps else "Hold [%s] to pull    [%s] Step up") % [space, UI.button(ci, "Up", "Stick up")]
		"clip":
			return "[%s] Clip as the rope meets the gate" % space
		"booty":
			return "[%s] Knock it as the tool swings through" % space
		"save":
			return "Get your feet and hand back on!"
	return ""


## A thin time line, centred.
static func _time(ci: CanvasItem, at: Vector2, left: float, width: float) -> void:
	var r := Rect2((at - Vector2(width * 0.5, 0)).round(), Vector2(width, 2))
	ci.draw_rect(r.grow(1), Color(INK, 0.85))
	ci.draw_rect(Rect2(r.position, Vector2(roundf(width * clampf(left, 0.0, 1.0)), 2)), UI.GOLD if left > 0.3 else UI.WARN)


## The band on the rock where the check comes good: dots of chalk along
## [param at] (a path, 0..1), with the green's edges and its bright middle.
static func _band(ci: CanvasItem, at: Callable, center: float, window: float, perfect := true) -> void:
	var half := window * 0.5
	_ribbon(ci, at, center - half, center + half, Color(INK, 0.75), 7.0)
	_ribbon(ci, at, center - half, center + half, UI.GOOD_DARK, 5.0)
	if perfect:
		var p := half * ClimbCheck.PERFECT_SHARE
		_ribbon(ci, at, center - p, center + p, UI.GOOD.lightened(0.25), 5.0)
	for e in [center - half, center + half]:
		_post(ci, at, clampf(e, 0.0, 1.0), 9.0, CHALK)


static func _ribbon(ci: CanvasItem, at: Callable, from: float, to: float, color: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in 9:
		pts.append(at.call(clampf(lerpf(from, to, i / 8.0), 0.0, 1.0)))
	ci.draw_polyline(pts, color, width)


## A short bar across the path at [param p].
static func _post(ci: CanvasItem, at: Callable, p: float, length: float, color: Color) -> void:
	var here: Vector2 = at.call(p)
	var along: Vector2 = at.call(minf(p + 0.02, 1.02)) - at.call(p - 0.02)
	var across := Vector2(-along.y, along.x).normalized() * length * 0.5
	ci.draw_line(here - across, here + across, Color(INK, 0.8), 2.0)
	ci.draw_line(here - across, here + across, color, 1.0)


## A faint dotted run of the whole path.
static func _dots(ci: CanvasItem, at: Callable, n: int, color: Color, from := 0.0, to := 1.0) -> void:
	for i in n + 1:
		var p: Vector2 = at.call(lerpf(from, to, i / float(n)))
		ci.draw_rect(Rect2((p - Vector2(1, 1)).round(), Vector2(2, 2)), Color(INK, color.a * 0.7))
		ci.draw_rect(Rect2((p - Vector2(1, 1)).round(), Vector2(1, 1)), color)


## A little hold on the rock: lit on top, dark under.
static func _nub(ci: CanvasItem, at: Vector2) -> void:
	var p := at.round()
	ci.draw_rect(Rect2(p + Vector2(-5, -2), Vector2(10, 5)), Color(INK, 0.8))
	ci.draw_rect(Rect2(p + Vector2(-4, -1), Vector2(8, 3)), Color("b8b0a0"))
	ci.draw_rect(Rect2(p + Vector2(-4, -1), Vector2(8, 1)), CHALK)


static func _feel(ci: CanvasItem, data: Dictionary, rest: Vector2) -> void:
	var at := func(p: float) -> Vector2: return rest + feel_at(data, p)
	_dots(ci, at, 14, Color(CHALK, 0.55))
	_band(ci, at, float(data.center), float(data.window))
	_nub(ci, at.call(float(data.center)))
	# The hand (or shoe) itself is the marker; a ring keeps it easy to follow.
	var here: Vector2 = at.call(float(data.pos))
	var on := absf(float(data.pos) - float(data.center)) <= float(data.window) * 0.5
	ci.draw_arc(here, 6.0, 0, TAU, 20, Color(INK, 0.85), 3.0)
	ci.draw_arc(here, 6.0, 0, TAU, 20, UI.GOOD if on else CHALK, 1.5)


## Chalked prints up the crack: gone over ones faint, the next one bright.
static func _prints(ci: CanvasItem, data: Dictionary, rest: Vector2, time: float) -> void:
	var left_next: bool = data.left_next
	var done: int = data.done
	for i in range(maxi(done - 1, 0), mini(done + 4, int(data.need))):
		var left := left_next if (i - done) % 2 == 0 else not left_next
		var ahead := i - done
		var p := rest + Vector2(-13 if left else 13, -24.0 - ahead * 10.0)
		var a := 0.3 if ahead != 0 else 1.0
		if ahead == 0:
			var r := 7.0 + sin(time * 14.0) * 1.0
			ci.draw_arc(p, r, 0, TAU, 20, Color(INK, 0.85), 3.0)
			ci.draw_arc(p, r, 0, TAU, 20, UI.GOOD, 1.5)
		_print(ci, p, left, a)
	_arrow(ci, rest + Vector2(-34 if left_next else 34, -24), "left" if left_next else "right", 1.0)


## A hand print, thumb in.
static func _print(ci: CanvasItem, at: Vector2, left: bool, alpha: float) -> void:
	var p := at.round()
	var c := Color(CHALK, alpha)
	ci.draw_rect(Rect2(p + Vector2(-2, 0), Vector2(4, 3)), c)
	for i in 4:
		ci.draw_rect(Rect2(p + Vector2(-2 + i, -3 if i in [1, 2] else -2), Vector2(0.5, 3)), c)
	ci.draw_rect(Rect2(p + Vector2(2 if left else -3, 0), Vector2(1, 1.5)), c)


## The lip you're heaving over, a notch of light for each pull.
static func _heave(ci: CanvasItem, data: Dictionary, rest: Vector2, time: float) -> void:
	var need: int = data.need
	var done: int = data.done
	for i in need:
		var p := (rest + Vector2(24, 22.0 - i * 44.0 / need)).round()
		ci.draw_rect(Rect2(p + Vector2(-1, -1), Vector2(8, 4)), Color(INK, 0.85))
		ci.draw_rect(Rect2(p, Vector2(6, 2)), UI.GOOD if i < done else Color(CHALK, 0.35))
	var hop := 2.0 if fmod(time, 0.2) < 0.1 else 0.0
	_arrow(ci, rest + Vector2(0, -36 - hop), "up", 1.0)


## The leap ahead of you: how far this much spring would carry your hands.
static func _leap(ci: CanvasItem, at: Callable, center: float, window: float, charge: float) -> void:
	_dots(ci, at, 12, Color(CHALK, 0.45))
	_band(ci, at, center, window)
	_nub(ci, at.call(center))
	if charge > 0.01:
		_ribbon(ci, at, 0.0, charge, Color(INK, 0.7), 4.0)
		_ribbon(ci, at, 0.0, charge, UI.GOLD, 2.0)
	var tip: Vector2 = at.call(charge)
	var on := absf(charge - center) <= window * 0.5
	ci.draw_arc(tip, 5.0, 0, TAU, 18, Color(INK, 0.85), 3.0)
	ci.draw_arc(tip, 5.0, 0, TAU, 18, UI.GOOD if on else CHALK, 1.5)


static func _swing(ci: CanvasItem, s: SwingCheck, rest: Vector2) -> void:
	var at := func(p: float) -> Vector2:
		var a := lerpf(-SwingCheck.SLAM, SwingCheck.SLAM, p)
		return rest + Vector2(sin(a), -(1.0 - cos(a))) * SWING_R
	var share := 1.0 / (SwingCheck.SLAM * 2.0)
	_dots(ci, at, 26, Color(CHALK, 0.5))
	_band(ci, at, (SwingCheck.TARGET + SwingCheck.SLAM) * share, s.window * share)
	# The corners you mustn't swing into, and how far this swing will carry you.
	for p in [0.0, 1.0]:
		var c: Vector2 = at.call(p)
		ci.draw_rect(Rect2(c + Vector2(-2, -8), Vector2(4, 16)), Color(INK, 0.8))
		ci.draw_rect(Rect2(c + Vector2(-1, -7), Vector2(2, 14)), UI.WARN)
	_post(ci, at, (minf(s.amplitude(), SwingCheck.SLAM) + SwingCheck.SLAM) * share, 12.0, UI.GOLD)


static func _layback(ci: CanvasItem, l: LaybackCheck, rest: Vector2, torso: Vector2) -> void:
	# A bow beside your arms: how hard they're pulling, bottom to top.
	var at := func(p: float) -> Vector2: return torso + Vector2(-27.0 - sin(p * PI) * 7.0, 14.0 - p * 44.0)
	_ribbon(ci, at, 0.0, 1.0, Color(INK, 0.75), 6.0)
	_ribbon(ci, at, 0.0, 1.0, Color("5e4a38"), 4.0)
	_band(ci, at, (l.band_from() + l.band_to()) * 0.5, l.window, false)
	_ribbon(ci, at, 0.0, l.tension, UI.WARN if l.tension > l.band_to() else UI.GOLD, 2.0)
	_post(ci, at, l.tension, 11.0, CHALK)
	# Footsteps up the wall beside the flake.
	for i in LaybackCheck.NEED:
		var p := (rest + Vector2(30 + 3 * (i % 2), 26.0 - i * 8.0)).round()
		ci.draw_rect(Rect2(p + Vector2(-1, -1), Vector2(5, 7)), Color(INK, 0.8))
		ci.draw_rect(Rect2(p, Vector2(3, 5)), UI.GOOD if i < l.steps else Color(CHALK, 0.4))
	if l.strain > 0.05:
		_time(ci, torso + Vector2(0, 32), 1.0 - l.strain, 30.0)
	if l.in_band():
		_arrow(ci, rest + Vector2(46, 4), "up", 1.0)


## Where the bight of rope is, [param p] (0..1) of the way through the clip:
## up from your knot, into the gate and on past it. From the torso, as is
## [param gate].
static func clip_at(p: float, gate: Vector2) -> Vector2:
	var from := Vector2(2, 6)
	var u := p / ClipCheck.CENTER
	if u > 1.0:
		return gate + (gate - from).normalized() * (u - 1.0) * 18.0
	return from.lerp(gate, u) + Vector2(sin(u * PI) * 9.0, 0)


static func _clip(ci: CanvasItem, c: ClipCheck, torso: Vector2, gate: Vector2) -> void:
	var at := func(p: float) -> Vector2: return torso + clip_at(p, gate)
	_dots(ci, at, 10, Color(CHALK, 0.5))
	_band(ci, at, ClipCheck.CENTER, c.window)
	_ribbon(ci, at, 0.0, c.pos, INK, 3.5)
	_ribbon(ci, at, 0.0, c.pos, ROPE, 2.0)
	var here: Vector2 = at.call(c.pos)
	ci.draw_arc(here, 3.5, 0, TAU, 14, INK, 3.5)
	ci.draw_arc(here, 3.5, 0, TAU, 14, ROPE_LIT, 2.0)


## The nut tool levering at the stuck piece.
static func _booty(ci: CanvasItem, c: BootyCheck, rest: Vector2) -> void:
	var pivot := rest + BOOTY_PIVOT
	var at := func(p: float) -> Vector2:
		var a := lerpf(-1.2, 1.2, p)
		return pivot + Vector2(sin(a), -cos(a)) * 26.0
	_dots(ci, at, 14, Color(CHALK, 0.5))
	_band(ci, at, c.center, c.window, false)
	var tip: Vector2 = at.call(c.pos)
	ci.draw_line(pivot, tip, INK, 4.0)
	ci.draw_line(pivot, tip, STEEL, 2.0)
	for i in BootyCheck.NEED:
		var p := (rest + Vector2(24, 8 - i * 7)).round()
		ci.draw_rect(Rect2(p + Vector2(-1, -1), Vector2(8, 5)), Color(INK, 0.85))
		ci.draw_rect(Rect2(p, Vector2(6, 3)), UI.GOOD if i < c.knocks else Color(CHALK, 0.35))


## The arrows on what came off, the next one bright.
static func _save(ci: CanvasItem, s: SaveCheck, torso: Vector2, time: float) -> void:
	var spots := {"left": Vector2(-27, 22), "right": Vector2(27, 22), "up": Vector2(-27, -22)}
	for m: String in s.prompts:
		var at: Vector2 = torso + spots[m]
		if s.is_on(m):
			ci.draw_rect(Rect2((at - Vector2(2, 2)).round(), Vector2(4, 4)), UI.GOOD)
			continue
		var now := m == s.next()
		_arrow(ci, at, m, 1.0 + (0.25 + 0.15 * sin(time * 16.0) if now else 0.0), now)


## A chunky pixel arrow on a dark cap, pointing "left", "right" or "up".
static func _arrow(ci: CanvasItem, at: Vector2, way: String, scale := 1.0, bright := true) -> void:
	var half := roundf(8.0 * scale)
	var p := at.round()
	ci.draw_rect(Rect2(p - Vector2(half, half) + Vector2(0, 2), Vector2(half, half) * 2.0), Color(INK, 0.9))
	ci.draw_rect(Rect2(p - Vector2(half, half), Vector2(half, half) * 2.0), CHALK if bright else Color("8a7f70"))
	ci.draw_rect(Rect2(p - Vector2(half - 1, half - 1), Vector2(half - 1, half - 1) * 2.0), Color("e8dcc0") if bright else Color("6e6458"))
	var dir: Vector2 = {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP}[way]
	var side := Vector2(-dir.y, dir.x)
	for i in 5:
		# A stepped triangle: one row of pixels wider each step back.
		var c := p + dir * (4 - i)
		var w := float(i)
		var a := c - side * w
		var b := c + side * w
		var r := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), Vector2(absf(b.x - a.x) + 1, absf(b.y - a.y) + 1))
		ci.draw_rect(Rect2(r.position - Vector2(0.5, 0.5), r.size), Color("3a2a1e") if bright else Color("4a4038"))
