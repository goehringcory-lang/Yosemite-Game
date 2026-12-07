class_name SlacklineLife
extends RefCounted
## What moves around a slackline, by place, season and hour (SlacklineScenery
## gives the setting): birds crossing the sky (bats at dusk), pollen drifting
## in the sun, butterflies over meadows, dragonflies and ducks on the water,
## a mule deer grazing in a meadow, a marmot on the granite, hikers going by
## on the far trail, and a passer-by or two who stop to watch your own line.
## The deer and the watchers look up when the walker falls or lands a trick.

const SCREEN := Vector2(480, 270)
const GROUND_Y := 232.0
const HIKER_LOOKS: Array[Dictionary] = [
	{"id": "slack_hiker_a", "skin": "e0ac7e", "hair": "5a3a22", "hat": "c84a3a", "hat_kind": "cap", "top": "3a6a9a", "bottom": "6a5a48", "pack": "d9772a"},
	{"id": "slack_hiker_b", "skin": "a8704a", "hair": "1a1410", "hat": "", "top": "d8a63b", "bottom": "3a4a6a", "pack": "437f45"},
	{"id": "slack_hiker_c", "skin": "f0c8a0", "hair": "d8b060", "long": true, "hat": "e8e8e0", "hat_kind": "cap", "top": "6f5aa6", "bottom": "4a4a48"},
	{"id": "slack_hiker_d", "skin": "c8905e", "hair": "3a2418", "hat": "6a5a48", "hat_kind": "fedora", "top": "4a8a8a", "bottom": "7a6a52", "pack": "b3362b"},
]

var _rng := RandomNumberGenerator.new()
var _pal: Dictionary
var _night := 0.0
var _dusk := false
var _season := 1
var _snow := 0.0
var _life: Array = []
var _horizon := 200.0
var _water := Rect2()
var _travel := false
## The screen x of the line's two trees (watchers stand clear of them).
var trunks: Array[float] = []

var birds: Array[Dictionary] = []
var motes: Array[Dictionary] = []
var flutters: Array[Dictionary] = []
var ducks: Array[Dictionary] = []
var deer: Dictionary = {}
var marmot: Dictionary = {}
var hikers: Array[Dictionary] = []
var watchers: Array[Dictionary] = []
var _bird_wait := 2.0
var _hiker_wait := 4.0
var _watch_wait := 6.0
var _time := 0.0


## [param scene] is what SlacklineScenery.build returned; [param travel] true
## for your own line (Camp 4 has its own crowd).
func setup(prof: Dictionary, scene: Dictionary, pal: Dictionary, seed_value: int, travel: bool, season: int, snow: float) -> void:
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	_pal = pal
	_night = ClimbProps.night_amount(pal)
	var hour: float = pal.get("hour", 12.0)
	_dusk = hour > 19.0 and hour < 21.5
	_season = season
	_snow = snow
	_travel = travel
	_life = prof.terrain.get("life", [])
	_horizon = float(scene.get("horizon", 200))
	_water = scene.get("water", Rect2())
	var warm := season in [GameClock.Season.SPRING, GameClock.Season.SUMMER] and snow < 0.3
	if _night < 0.4:
		for i in 22:
			motes.append({"x": _rng.randf() * SCREEN.x, "y": _rng.randf_range(60, 228), "ph": _rng.randf() * TAU, "sp": _rng.randf_range(2.0, 6.0), "big": _rng.randf() < 0.2})
	if warm and _night < 0.3:
		if "butterfly" in _life:
			for i in 3:
				flutters.append(_flutter(false))
		if "dragonfly" in _life and _water.size.x > 0:
			for i in 2:
				flutters.append(_flutter(true))
	if "ducks" in _life and _water.size.x > 0 and snow < 0.5 and _night < 0.6:
		for i in _rng.randi_range(2, 3):
			ducks.append({"x": _rng.randf_range(_water.position.x + 40, _water.end.x - 40), "y": _water.position.y + _rng.randf_range(4, _water.size.y - 4), "dir": 1.0 if _rng.randf() < 0.5 else -1.0, "sp": _rng.randf_range(1.5, 3.5)})
	if "deer" in _life and _night < 0.6:
		deer = {"x": _rng.randf_range(80, 400), "y": _horizon + 10.0 + _rng.randf() * 10.0, "dir": 1.0 if _rng.randf() < 0.5 else -1.0, "graze": true, "t": 0.0, "look": 0.0}
	if "marmot" in _life and _night < 0.3 and snow < 0.5:
		marmot = {"x": _rng.randf_range(24, 70) if _rng.randf() < 0.5 else _rng.randf_range(410, 456), "y": GROUND_Y + 8.0, "up": 0.0, "wait": _rng.randf_range(2.0, 6.0)}
	_watch_wait = _rng.randf_range(3.0, 9.0)


## A place to stand on [param right] side, clear of the trees' trunks and of
## anyone already watching, or -1.
func _spot(right: bool) -> float:
	var options: Array[float] = []
	for x in range(24, 460, 8):
		if (x > 240) != right:
			continue
		var clear := trunks.all(func(t: float) -> bool: return absf(x - t) > 22.0)
		clear = clear and watchers.all(func(w: Dictionary) -> bool: return absf(x - float(w.to)) > 26.0)
		if clear:
			options.append(float(x))
	return options[_rng.randi() % options.size()] if not options.is_empty() else -1.0


func _flutter(dragon: bool) -> Dictionary:
	var y := _rng.randf_range(_water.position.y - 6, _water.end.y) if dragon else _rng.randf_range(150, 240)
	var cols := ["f5eee0", "d8a63b", "d9772a", "8ab0d8"]
	return {"x": _rng.randf() * SCREEN.x, "y": y, "y0": y, "ph": _rng.randf() * TAU, "dragon": dragon, "col": Color(cols[_rng.randi() % cols.size()]), "tx": _rng.randf() * SCREEN.x, "dart": 0.0}


## Everyone notices: "cheer" (a trick, a crossing) or "gasp" (a fall).
func react(kind: String) -> void:
	if not deer.is_empty():
		deer.look = 2.5 if kind == "gasp" else 1.2
	if not marmot.is_empty() and kind == "gasp":
		marmot.up = 2.0
	for w in watchers:
		w[kind] = 1.4


func update(delta: float) -> void:
	_time += delta
	_bird_wait -= delta
	if _bird_wait <= 0.0:
		_bird_wait = _rng.randf_range(4.0, 11.0)
		_spawn_birds()
	for b in birds:
		b.x += b.vx * delta
		b.y += sin(_time * b.bob + b.ph) * delta * (6.0 if b.bat else 2.0)
	birds.assign(birds.filter(func(b: Dictionary) -> bool: return b.x > -30 and b.x < SCREEN.x + 30))
	for m in motes:
		m.x = fposmod(m.x + m.sp * delta, SCREEN.x)
		m.y += sin(_time * 0.7 + m.ph) * delta * 3.0
	for f in flutters:
		if f.dragon:
			f.dart -= delta
			if f.dart <= 0.0:
				f.dart = _rng.randf_range(0.4, 1.6)
				f.tx = clampf(f.x + _rng.randf_range(-120, 120), 10, SCREEN.x - 10)
			f.x = move_toward(f.x, f.tx, delta * 140.0)
		else:
			f.x = fposmod(f.x + sin(_time * 0.6 + f.ph) * delta * 18.0 + delta * 6.0, SCREEN.x)
			f.y = f.y0 + sin(_time * 1.7 + f.ph) * 10.0
	for d in ducks:
		d.x += d.dir * d.sp * delta
		if d.x < _water.position.x + 10 or d.x > _water.end.x - 10:
			d.dir = -d.dir
	if not deer.is_empty():
		deer.t -= delta
		deer.look = maxf(0.0, deer.look - delta)
		if deer.t <= 0.0:
			deer.graze = _rng.randf() < 0.7
			deer.t = _rng.randf_range(2.0, 6.0)
			if _rng.randf() < 0.3:
				deer.dir = -deer.dir
		if not deer.graze and deer.look <= 0.0:
			deer.x = clampf(deer.x + deer.dir * delta * 5.0, 30, SCREEN.x - 30)
	if not marmot.is_empty():
		marmot.up = maxf(0.0, marmot.up - delta)
		marmot.wait -= delta
		if marmot.wait <= 0.0:
			marmot.wait = _rng.randf_range(3.0, 8.0)
			marmot.up = _rng.randf_range(1.0, 2.5)
	_update_people(delta)


func _spawn_birds() -> void:
	var bat := _dusk or _night > 0.5
	if _night > 0.8 and _rng.randf() < 0.6:
		return
	var dir := 1.0 if _rng.randf() < 0.5 else -1.0
	var n := 1 if _rng.randf() < 0.6 else _rng.randi_range(2, 4)
	var y := _rng.randf_range(30, _horizon - 40)
	var soar := not bat and _rng.randf() < 0.2
	for i in n:
		birds.append({"x": (-20.0 if dir > 0 else SCREEN.x + 20.0) - dir * i * 12.0, "y": y + i * _rng.randf_range(-6, 6),
			"vx": dir * (_rng.randf_range(14, 22) if soar else _rng.randf_range(40, 70)), "ph": _rng.randf() * TAU,
			"bob": _rng.randf_range(2.0, 4.0), "bat": bat, "soar": soar, "far": _rng.randf() * 0.6})


func _update_people(delta: float) -> void:
	if not _travel or _night > 0.6:
		return
	_hiker_wait -= delta
	if _hiker_wait <= 0.0 and hikers.size() < 2:
		_hiker_wait = _rng.randf_range(10.0, 24.0)
		var dir := 1.0 if _rng.randf() < 0.5 else -1.0
		hikers.append({"x": -8.0 if dir > 0 else SCREEN.x + 8.0, "dir": dir, "y": _horizon + 3.0 + _rng.randf() * 4.0,
			"top": HIKER_LOOKS[_rng.randi() % HIKER_LOOKS.size()].top, "sp": _rng.randf_range(5.0, 8.0)})
	for h in hikers:
		h.x += h.dir * h.sp * delta
	hikers.assign(hikers.filter(func(h: Dictionary) -> bool: return h.x > -12 and h.x < SCREEN.x + 12))
	_watch_wait -= delta
	if _watch_wait <= 0.0 and watchers.size() < 2:
		_watch_wait = _rng.randf_range(14.0, 30.0)
		var right := _rng.randf() < 0.5
		var look: Dictionary = HIKER_LOOKS[_rng.randi() % HIKER_LOOKS.size()]
		var to := _spot(right)
		if to < 0.0:
			return
		watchers.append({"look": look, "x": SCREEN.x + 20.0 if right else -20.0, "to": to,
			"y": GROUND_Y + _rng.randf_range(22, 30), "cheer": 0.0, "gasp": 0.0})
	for w in watchers:
		w.x = move_toward(w.x, w.to, delta * 18.0)
		w.cheer = maxf(0.0, w.cheer - delta)
		w.gasp = maxf(0.0, w.gasp - delta)


# ---------------------------------------------------------------- drawing

func _shade(far: float) -> Color:
	var dark := Color(0.12, 0.1, 0.16)
	return dark.lerp((_pal.low as Color).lerp(_pal.mid, 0.45), far)


## Birds and bats in the sky, the far hikers, the deer and the ducks: things
## standing back in the view, slid with the woods by [param slide] pixels.
func draw_back(ci: CanvasItem, slide: float) -> void:
	for b in birds:
		var c := _shade(b.far)
		var p := Vector2(b.x, b.y).round()
		if b.soar:
			ci.draw_rect(Rect2(p + Vector2(-4, 0), Vector2(9, 1)), c)
			ci.draw_rect(Rect2(p + Vector2(-1, 1), Vector2(3, 1)), c)
			continue
		var up := int(_time * (14.0 if b.bat else 9.0) + b.ph) % 2 == 0
		var wy := -1 if up else 1
		ci.draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 1)), c)
		ci.draw_rect(Rect2(p + Vector2(-2, wy), Vector2(1, 1)), c)
		ci.draw_rect(Rect2(p + Vector2(2, wy), Vector2(1, 1)), c)
		if b.bat:
			ci.draw_rect(Rect2(p + Vector2(-3, wy * 2), Vector2(1, 1)), c)
			ci.draw_rect(Rect2(p + Vector2(3, wy * 2), Vector2(1, 1)), c)
	var lit := ClimbProps._lit(Color.WHITE, _pal)
	for h in hikers:
		var p2 := Vector2(h.x + slide * 0.5, h.y).round()
		var step := int(_time * 4.0) % 2
		ci.draw_rect(Rect2(p2 + Vector2(-1, -6), Vector2(2, 2)), ClimbProps._lit(Color("c8905e"), _pal))
		ci.draw_rect(Rect2(p2 + Vector2(-1, -4), Vector2(2, 3)), ClimbProps._lit(Color(h.top), _pal))
		ci.draw_rect(Rect2(p2 + Vector2(-h.dir * 2 - (1 if h.dir < 0 else 0), -4), Vector2(1, 3)), ClimbProps._lit(Color("6b4829"), _pal))
		ci.draw_rect(Rect2(p2 + Vector2(-1 + step, -1), Vector2(1, 1)), ClimbProps._lit(Color("3a3a48"), _pal))
		ci.draw_rect(Rect2(p2 + Vector2(1 - step - 1, -1), Vector2(1, 1)), ClimbProps._lit(Color("3a3a48"), _pal))
	for d in ducks:
		var p3 := Vector2(d.x + slide * 0.5, d.y).round()
		ci.draw_rect(Rect2(p3 + Vector2(-5, 1), Vector2(10, 1)), Color(lit, 0.25))
		ci.draw_rect(Rect2(p3 + Vector2(-3, -2), Vector2(6, 3)), ClimbProps._lit(Color("7a5a3a"), _pal))
		ci.draw_rect(Rect2(p3 + Vector2(2 if d.dir > 0 else -4, -4), Vector2(2, 2)), ClimbProps._lit(Color("2e6a3a"), _pal))
	if not _water.size.x <= 0.0 and _night < 0.7:
		# sun glints on the water
		for i in 14:
			var gx := _water.position.x + fposmod(i * 37.0 + sin(i * 3.1) * 50.0, _water.size.x)
			var gy := _water.position.y + 2.0 + fposmod(i * 7.3, maxf(_water.size.y - 4.0, 1.0))
			var a := clampf(sin(_time * 2.3 + i * 1.7) * 1.4 - 0.4, 0.0, 1.0)
			if a > 0.0:
				ci.draw_rect(Rect2(Vector2(gx + slide * 0.5, gy).round(), Vector2(2 + i % 2, 1)), Color(lit, a * 0.8))
	if not deer.is_empty():
		_draw_deer(ci, Vector2(deer.x + slide * 0.8, deer.y).round())


func _draw_deer(ci: CanvasItem, p: Vector2) -> void:
	var body := ClimbProps._lit(Color("8a6a48"), _pal)
	var dark := ClimbProps._lit(Color("5a4430"), _pal)
	var belly := ClimbProps._lit(Color("c8b090"), _pal)
	var f: float = deer.dir
	var head_up: bool = deer.look > 0.0 or not deer.graze
	var walk := int(_time * 4.0) % 2 if not deer.graze and deer.look <= 0.0 else 0
	# legs
	for lx in [-4, -2, 3, 5]:
		ci.draw_rect(Rect2(p + Vector2(lx * f - (1 if f < 0 else 0), -4 + (walk if lx < 0 else 1 - walk)), Vector2(1, 4 - (walk if lx < 0 else 1 - walk))), dark)
	ci.draw_rect(Rect2(p + Vector2(-5, -8), Vector2(11, 4)), body)
	ci.draw_rect(Rect2(p + Vector2(-5, -5), Vector2(11, 1)), belly)
	ci.draw_rect(Rect2(p + Vector2(-6 * f - (0 if f > 0 else 1) + (0 if f > 0 else 1), -8), Vector2(1, 2)), Color("f5eee0"))
	if head_up:
		ci.draw_rect(Rect2(p + Vector2(5 * f - (1 if f < 0 else 0), -12), Vector2(2, 5)), body)
		ci.draw_rect(Rect2(p + Vector2(6 * f - (2 if f < 0 else 0), -13), Vector2(3, 2)), body)
		ci.draw_rect(Rect2(p + Vector2(5 * f - (1 if f < 0 else 0), -15), Vector2(1, 2)), dark)
		ci.draw_rect(Rect2(p + Vector2(7 * f - (1 if f < 0 else 0), -15), Vector2(1, 2)), dark)
	else:
		ci.draw_rect(Rect2(p + Vector2(5 * f - (1 if f < 0 else 0), -7), Vector2(2, 4)), body)
		ci.draw_rect(Rect2(p + Vector2(6 * f - (2 if f < 0 else 0), -4), Vector2(3, 2)), dark)


## Things near you: the marmot, the watchers, butterflies, dragonflies and
## pollen in the light, slid with the foreground by [param slide] pixels.
func draw_front(ci: CanvasItem, slide: float) -> void:
	if not marmot.is_empty():
		var p := Vector2(marmot.x + slide * 0.6, marmot.y).round()
		var fur := ClimbProps._lit(Color("8a5a30"), _pal)
		var lite := ClimbProps._lit(Color("c8925a"), _pal)
		if marmot.up > 0.0:
			ci.draw_rect(Rect2(p + Vector2(-2, -10), Vector2(5, 9)), fur)
			ci.draw_rect(Rect2(p + Vector2(-1, -8), Vector2(3, 6)), lite)
			ci.draw_rect(Rect2(p + Vector2(-2, -13), Vector2(5, 3)), fur)
			ci.draw_rect(Rect2(p + Vector2(-1, -12), Vector2(1, 1)), Color("15141c"))
		else:
			ci.draw_rect(Rect2(p + Vector2(-5, -4), Vector2(10, 4)), fur)
			ci.draw_rect(Rect2(p + Vector2(-4, -3), Vector2(7, 1)), lite)
			ci.draw_rect(Rect2(p + Vector2(4, -6), Vector2(3, 3)), fur)
	for w in watchers:
		var mode := "look_up"
		var frame := 0
		if w.cheer > 0.0:
			mode = "cheer"
			frame = int(_time * 6.0) % 2
		var tex := ClimbSprites.belayer(w.look, mode, frame)
		var at := Vector2(w.x, w.y)
		ci.draw_rect(Rect2(at + Vector2(-10, -1), Vector2(20, 2)), Color(0.082, 0.078, 0.11, 0.25))
		ci.draw_texture(tex, (at - Vector2(tex.get_width() / 2.0, tex.get_height() - 4)).round())
	for f in flutters:
		var p2 := Vector2(f.x + slide * 0.3, f.y).round()
		var open := int(_time * (30.0 if f.dragon else 10.0) + f.ph) % 2 == 0
		if f.dragon:
			ci.draw_rect(Rect2(p2 + Vector2(-3, 0), Vector2(6, 1)), ClimbProps._lit(Color("3a8ab0"), _pal))
			ci.draw_rect(Rect2(p2 + Vector2(-1, -1 if open else 1), Vector2(3, 1)), Color(1, 1, 1, 0.5))
		else:
			var c: Color = ClimbProps._lit(f.col, _pal)
			ci.draw_rect(Rect2(p2, Vector2(1, 2)), Color("2a1b14"))
			if open:
				ci.draw_rect(Rect2(p2 + Vector2(-2, -1), Vector2(2, 2)), c)
				ci.draw_rect(Rect2(p2 + Vector2(1, -1), Vector2(2, 2)), c)
			else:
				ci.draw_rect(Rect2(p2 + Vector2(-1, -1), Vector2(1, 2)), c)
				ci.draw_rect(Rect2(p2 + Vector2(1, -1), Vector2(1, 2)), c)
	var warm := Color("fff2c0")
	for m in motes:
		var a := 0.25 + 0.3 * (0.5 + 0.5 * sin(_time * 1.3 + m.ph))
		ci.draw_rect(Rect2(Vector2(m.x + slide * 0.2, m.y).round(), Vector2(2 if m.big else 1, 1)), Color(warm, a * (1.0 - _night)))
