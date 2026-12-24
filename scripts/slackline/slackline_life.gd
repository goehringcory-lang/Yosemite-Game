class_name SlacklineLife
extends RefCounted
## What moves around a slackline, by place, season and hour (SlacklineScenery
## gives the setting): birds crossing the sky (bats at dusk), pollen drifting
## in the sun, butterflies over meadows, dragonflies and mallards on the
## water, a mule deer grazing past the far tree, hikers going by on the far
## trail, and a passer-by or two who stop to watch your own line ([member
## watchers], which the screen draws where they stand). The deer and the
## watchers look up when the walker falls or lands a trick. The deer and the
## ducks are the park's own (MuleDeer, WildlifeSheet) and stand in metres, so
## they come nearer as you walk.

const SCREEN := Vector2(480, 270)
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
## How long your own line is, in metres (watchers stand beside it).
var meters := 20.0

var birds: Array[Dictionary] = []
var motes: Array[Dictionary] = []
var flutters: Array[Dictionary] = []
var ducks: Array[Dictionary] = []
## {"x", "along" (metres), "dir", "graze", "t", "look"}.
var deer: Dictionary = {}
var hikers: Array[Dictionary] = []
## People who've stopped to watch: {"look", "x" and "along" (metres), "to"
## (the x they're walking to), "cheer", "gasp"}.
var watchers: Array[Dictionary] = []
var _deer_pics: Array[SlackSprite] = []
var _duck_pics: Array[SlackSprite] = []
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
	var shore := float(SlacklineScenery.reach_of(prof.terrain, meters).shore)
	if "ducks" in _life and _water.size.x > 0 and snow < 0.5 and _night < 0.6:
		for i in _rng.randi_range(2, 3):
			ducks.append({"x": _rng.randf_range(-7.0, 7.0), "along": shore + _rng.randf_range(1.5, 6.0), "dir": 1.0 if _rng.randf() < 0.5 else -1.0, "sp": _rng.randf_range(0.15, 0.4), "ph": _rng.randf() * 9.0})
		var swim := WildlifeSheet.sheet().get_image()
		for f in [0, 1, 6]:
			_duck_pics.append(SlackSprite.make(MiniArt.lit(_cell(swim, Rect2i(WildlifeSheet.region("mallard", f))), _pal), 46.0, Vector2(24, 30)))
	if "deer" in _life and _night < 0.6:
		deer = {"x": (3.4 + _rng.randf() * 5.0) * (1.0 if _rng.randf() < 0.5 else -1.0), "along": meters + _rng.randf_range(3.5, 8.0), "dir": 1.0 if _rng.randf() < 0.5 else -1.0, "graze": true, "t": 0.0, "look": 0.0}
		var herd := MuleDeer.SHEET.get_image()
		var coat := 1 if season == GameClock.Season.WINTER else 0
		for f in MuleDeer.BOUND:
			_deer_pics.append(SlackSprite.make(MiniArt.lit(_cell(herd, Rect2i(Vector2i(MuleDeer.FRAME) * Vector2i(f, coat), Vector2i(MuleDeer.FRAME))), _pal), 27.0, Vector2(28, 49)))
	_watch_wait = _rng.randf_range(3.0, 9.0)


## One picture off a sheet, ready to be lit.
static func _cell(sheet: Image, r: Rect2i) -> Image:
	if sheet.is_compressed():
		sheet.decompress()
	var out := sheet.get_region(r)
	out.convert(Image.FORMAT_RGBA8)
	return out


func _flutter(dragon: bool) -> Dictionary:
	var y := _rng.randf_range(_water.position.y - 6, _water.end.y) if dragon else _rng.randf_range(166, 240)
	var cols := ["f5eee0", "d8a63b", "d9772a", "8ab0d8"]
	return {"x": _rng.randf() * SCREEN.x, "y": y, "y0": y, "ph": _rng.randf() * TAU, "dragon": dragon, "col": Color(cols[_rng.randi() % cols.size()]), "tx": _rng.randf() * SCREEN.x, "dart": 0.0}


## Everyone notices: "cheer" (a trick, a crossing) or "gasp" (a fall).
func react(kind: String) -> void:
	if not deer.is_empty():
		deer.look = 2.5 if kind == "gasp" else 1.2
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
		if absf(d.x) > 9.0:
			d.dir = -signf(d.x)
	if not deer.is_empty():
		deer.t -= delta
		deer.look = maxf(0.0, deer.look - delta)
		if deer.t <= 0.0:
			deer.graze = _rng.randf() < 0.7
			deer.t = _rng.randf_range(2.0, 6.0)
			if _rng.randf() < 0.3:
				deer.dir = -deer.dir
		if not deer.graze and deer.look <= 0.0:
			deer.x += deer.dir * delta * 0.5
			if absf(deer.x) > 9.0 or absf(deer.x) < 2.0:
				deer.dir = signf(deer.x) * (1.0 if absf(deer.x) < 2.0 else -1.0)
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
		var side := -1.0 if watchers.is_empty() and _rng.randf() < 0.5 or not watchers.is_empty() and float(watchers[0].to) > 0.0 else 1.0
		watchers.append({"look": HIKER_LOOKS[_rng.randi() % HIKER_LOOKS.size()], "x": side * 11.0, "to": side * _rng.randf_range(2.6, 3.4),
			"along": meters * _rng.randf_range(0.6, 0.95), "cheer": 0.0, "gasp": 0.0})
	for w in watchers:
		w.x = move_toward(w.x, w.to, delta * 1.3)
		w.cheer = maxf(0.0, w.cheer - delta)
		w.gasp = maxf(0.0, w.gasp - delta)


# ---------------------------------------------------------------- drawing

func _shade(far: float) -> Color:
	var dark := Color(0.12, 0.1, 0.16)
	return dark.lerp((_pal.low as Color).lerp(_pal.mid, 0.45), far)


## Birds and bats in the sky and the hikers on the far trail, slid with the
## woods by [param slide] pixels, and the ducks out on the water.
func draw_back(ci: CanvasItem, slide: float, view: SlackView) -> void:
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
		var z := view.z_of(d.along)
		var dip := fposmod(_time * 0.35 + float(d.ph), 6.0)
		var bob := sin(_time * 1.6 + float(d.ph)) * 0.02
		_duck_pics[1 if dip < 1.0 else (2 if dip < 1.4 else 0)].draw(ci, view.at(d.x, view.ground() - 0.04 + bob, z), view.scale_at(z), d.dir < 0.0)
	if not _water.size.x <= 0.0 and _night < 0.7:
		# sun glints on the water
		for i in 14:
			var gx := _water.position.x + fposmod(i * 37.0 + sin(i * 3.1) * 50.0, _water.size.x)
			var gy := _water.position.y + 2.0 + fposmod(i * 7.3, maxf(_water.size.y - 4.0, 1.0))
			var a := clampf(sin(_time * 2.3 + i * 1.7) * 1.4 - 0.4, 0.0, 1.0)
			if a > 0.0:
				ci.draw_rect(Rect2(Vector2(gx + slide * 0.5, gy).round(), Vector2(2 + i % 2, 1)), Color(lit, a * 0.8))


## The deer, where it stands in the clearing.
func draw_deer(ci: CanvasItem, view: SlackView) -> void:
	if deer.is_empty() or _deer_pics.is_empty():
		return
	var z := view.z_of(deer.along)
	var at := view.at(deer.x, view.ground(), z)
	var frame := int(_time * 8.0) % MuleDeer.WALK_FRAMES
	if deer.look > 0.0:
		frame = MuleDeer.LOOK + int(_time * 1.5) % 3
	elif deer.graze:
		frame = MuleDeer.GRAZE + (int(_time * 1.2) % 5) / 2
	var units := view.scale_at(z)
	SlackStage.oval(ci, at, units * 0.6, units * 0.1, Color(SlacklineLight.SHADOW, 0.4))
	_deer_pics[frame].draw(ci, at, units, deer.dir < 0.0)


## Things in the air near you: butterflies, dragonflies and pollen in the
## light, slid with the foreground by [param slide] pixels.
func draw_front(ci: CanvasItem, slide: float) -> void:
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
