class_name Weather
extends Node2D
## What falls through the air outdoors: snow in winter, apple-blossom petals
## and the odd spring shower, drifting cottonwood fluff and warm light motes
## in the summer afternoon sun, tumbling leaves and
## an autumn rain now and then.
##
## Each day's weather comes from the date (see [method today]), so it's the
## same after a reload and other systems (DayNight, CloudShadows) can ask for
## it. Flakes are simulated by hand, a few dozen points, and drawn as whole
## pixels in world space. They wrap round the camera's view, so walking moves
## you through the snow instead of dragging it along. Hidden indoors.

## How many of each, at full strength.
const COUNTS := {"snow": 480, "rain": 300, "petal": 30, "leaf": 30, "fluff": 12, "firefly": 12, "mote": 24}
## Most flakes on screen at once, whatever the weather. Keeps the draw cost
## flat and the view clear enough to see the player.
const MAX_FLAKES := 520
## Extra room round the view, so flakes don't pop in at the edges.
const MARGIN := 24.0

## Kind of each flake (an index into KINDS) and its state.
const KINDS := ["snow", "rain", "petal", "leaf", "fluff", "firefly", "mote"]
## The falling things, a character a pixel (see PixelStamp).
const FLAKE_NEAR: PackedStringArray = [
	"  .++.  ",
	" .+##+. ",
	".+#WW#+.",
	"+#WWWW#+",
	"+#WWW##+",
	".+##=#+.",
	" .+==+. ",
	"  .++.  ",
]
const FLAKE_STAR: PackedStringArray = [
	"  #  ",
	" +W+ ",
	"#WWW#",
	" +W+ ",
	"  =  ",
]
const FLAKE_ROUND: PackedStringArray = [
	" +#+ ",
	"+WW#+",
	"#WW#=",
	"+##=+",
	" +=+ ",
]
const FLAKE_SHADE: PackedStringArray = [
	" ## ",
	"####",
	" ## ",
]
const FLAKE_FAR: PackedStringArray = [
	" + ",
	"+W+",
	" . ",
]
const PETAL_FLAT: PackedStringArray = [
	" WW  ",
	"WW##=",
	" ##= ",
	"  =  ",
]
const PETAL_TILT: PackedStringArray = [
	"  W#",
	" W#=",
	"##= ",
	"=   ",
]
const PETAL_EDGE: PackedStringArray = [
	"W##==",
	" +++ ",
]
const LEAVES: Array[PackedStringArray] = [
	["  ##W  ", " #W=## ", "##=##=+", "=#==+  ", "=      "],
	[" #W  ", "##=# ", "#=##=", " =#= ", "   = "],
	[" W ", "#=#", "#=#", "#=+", " = ", " = "],
]
const FLUFF: PackedStringArray = [
	" + ",
	"+W+",
	" + ",
]
const SPLASH_HIT: PackedStringArray = [
	" W ",
	"+W+",
]
const SPLASH_RING: PackedStringArray = [
	"  .++++.  ",
	"#        #",
	"  .++++.  ",
]
const SPLASH_WIDE: PackedStringArray = [
	"   .++..++.   ",
	" +          + ",
	"+            +",
	"   .++..++.   ",
]
const FIREFLY_HALO: PackedStringArray = [
	"  .  ",
	" .+. ",
	".+ +.",
	" .+. ",
	"  .  ",
]

var _pos := PackedVector2Array()
var _kind := PackedInt32Array()
## Per flake: fall speed scale (depth: nearer is bigger and faster), sway phase.
var _depth := PackedFloat32Array()
var _phase := PackedFloat32Array()
var _color := PackedColorArray()
## How far each one has faded in (0 to 1). A kind that comes or goes with
## the light during the day (fireflies at dusk, motes in the afternoon sun)
## fades over FADE seconds instead of every flake jumping at once.
var _fade := PackedFloat32Array()
## Kinds (KINDS indices) on their way out, fading to nothing.
var _leaving := {}
## The day part of the last key: a new day starts the air afresh.
var _day_key := -1
const FADE := 2.5
var _gale := -1.0
## Tree crowns: world rects (a 256 px grid of them) that rain and snow barely
## get through. Rebuilt when the region changes.
var _crowns := {}
var _crowns_for := 0
var _slant := 1.5
var _time := 0.0
var _key := -1
var _view := Rect2()
var _tint: CanvasModulate
## How much of the rain and snow made for the day is falling now (0..1),
## eased toward Weather.rain_now()/snow_now() so a storm thins out as it
## clears and thickens as it comes in: a flake shows while its own share
## (its phase) is under this.
var _rain_share := -1.0
var _snow_share := -1.0
var _fireflies: Node2D
var _has_fireflies := false
var _had_fireflies := false

static var _today_date := -1
static var _today_key := "":
	set(v):
		_today_key = v
		if v == "":
			_today_date = -1
static var _today := {}
## Today's storm hours (see storm_shape): when it comes in and clears (-1
## not today), and the broken cloud it leaves.
static var _shape_date := -1
static var _arrive := -1.0
static var _clear := -1.0
static var _fair_clouds := 0.4
## Storms at full strength all day (for tests that force the weather).
static var shape_off := false
## today() up high or down the canyon: worked out from _today at _local_ft.
static var _local := {}
static var _local_ft := -1
static var _local_base := {}


## Today's weather where you are, from the date: {snow, rain, clouds} each
## 0..1. Snow and rain are how hard it's coming down; clouds is how much of
## the sky is covered (overcast when it rains or snows). The park shares one
## storm a day (on_day, the Valley floor's weather); up high and down the
## canyon it falls as Climate.localize says (snow on Tuolumne when the Valley
## gets rain). On the Valley floor this is the park's own dictionary.
## The high country's summer afternoon shower is apart: see [method shower].
static func today() -> Dictionary:
	var base := park_today()
	var ft := Climate.elevation()
	if ft >= Climate.RAIN_BELOW_FT and ft < Climate.MOUNTAIN_FT:
		return base
	if ft != _local_ft or not is_same(base, _local_base):
		_local_ft = ft
		_local_base = base
		_local = Climate.localize(base, GameClock.season, GameClock.day, ft)
	return _local


## The park's weather today, the Valley floor's (see [method on_day]).
static func park_today() -> Dictionary:
	var date := (GameClock.year * 4 + GameClock.season) * 64 + GameClock.day
	if date == _today_date:
		return _today
	_today_date = date
	_today = on_day(GameClock.year, GameClock.season, GameClock.day)
	return _today


## Today's weather in [param region_id] (whose hub is [param hub_id]),
## wherever you are: for things that happen in a place of their own (the
## people out walking there, the cables on Half Dome).
static func at(region_id: String, hub_id := "") -> Dictionary:
	var ft := Climate.elevation(region_id, hub_id)
	return Climate.localize(park_today(), GameClock.season, GameClock.day, ft)


## How hard the high country's summer afternoon storm is raining where you
## are now (0 to 1; see Climate.shower). Rain from it adds to today().rain.
static func shower() -> float:
	return Climate.shower()


## How hard it's raining where you are now: the day's rain, as far as
## its storm has come in or cleared ([method storm_shape]), and any passing
## shower.
static func rain_now() -> float:
	return maxf(float(today().rain) * storm_shape(), shower())


## How hard it's snowing where you are now (see [method rain_now]).
static func snow_now() -> float:
	return float(today().snow) * storm_shape()


## How much of the sky is covered now: a storm day's cloud builds ahead of
## the rain or snow and breaks up after it clears ([method storm_shape]);
## on other days it's the day's own.
static func clouds_now() -> float:
	var w := today()
	if float(w.rain) <= 0.0 and float(w.snow) <= 0.0:
		return float(w.clouds)
	_shape_for_today()
	var h := Weather.clock_hour()
	var cover := 1.0
	if _arrive >= 0.0:
		cover *= smoothstep(_arrive - 2.5, _arrive + 0.5, h)
	if _clear >= 0.0:
		cover *= 1.0 - smoothstep(_clear + 0.5, _clear + 3.5, h)
	return lerpf(_fair_clouds, 1.0, cover)


## The hour by the clock for storms and snow (6 to 26): smooth while time
## runs, the clock's own minute while it is paused (so the same paused hour
## always looks the same, whatever part of a tick had gone by).
static func clock_hour() -> float:
	if GameClock.paused:
		return GameClock.minutes / 60.0
	return GameClock.smooth_minutes() / 60.0


## How much of today's storm is falling now, 0..1 (1 on a day that isn't
## stormy, or while it is). Storms don't start and stop with the day: one
## that follows a dry day moves in in the early morning (sometimes before
## you wake), and one that is gone by tomorrow clears through the late
## afternoon, so the evening after rain is clean and bright. Worked out from
## the date (the park's weather on the days either side), so nothing is
## saved. [member shape_off] keeps every storm at full strength (tests that
## force a day's weather).
static func storm_shape(hour := -1.0) -> float:
	if shape_off:
		return 1.0
	var w := park_today()
	if float(w.rain) <= 0.0 and float(w.snow) <= 0.0:
		return 1.0
	_shape_for_today()
	if hour < 0.0:
		hour = Weather.clock_hour()
	var shape := 1.0
	if _arrive >= 0.0:
		shape *= smoothstep(_arrive, _arrive + 1.5, hour)
	if _clear >= 0.0:
		shape *= 1.0 - smoothstep(_clear, _clear + 2.0, hour)
	return shape


## The hour today's storm comes in (it is all in 1.5 hours later), or -1
## when it was already here at dawn or today is dry.
static func storm_arrives() -> float:
	var w := park_today()
	if shape_off or (float(w.rain) <= 0.0 and float(w.snow) <= 0.0):
		return -1.0
	_shape_for_today()
	return _arrive


## Works out today's storm hours for [method storm_shape]: -1 where the
## storm doesn't come in (it was already here) or clear (it stays).
static func _shape_for_today() -> void:
	var date := (GameClock.year * 4 + GameClock.season) * 64 + GameClock.day
	if date == _shape_date:
		return
	_shape_date = date
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("storm_shape:%d" % date)
	var y := Seasons.yesterday()
	var t := _tomorrow()
	var before := on_day(y.x, y.y, y.z) if y.x >= 1 else {"rain": 0.0, "snow": 0.0}
	var after := on_day(t.x, t.y, t.z)
	_arrive = rng.randf_range(4.5, 9.5) if float(before.rain) <= 0.0 and float(before.snow) <= 0.0 else -1.0
	_clear = rng.randf_range(14.5, 18.5) if float(after.rain) <= 0.0 and float(after.snow) <= 0.0 else -1.0
	_fair_clouds = rng.randf_range(0.3, 0.55)


static func _tomorrow() -> Vector3i:
	if GameClock.day < GameClock.DAYS_PER_SEASON:
		return Vector3i(GameClock.year, GameClock.season, GameClock.day + 1)
	if GameClock.season < GameClock.Season.WINTER:
		return Vector3i(GameClock.year, GameClock.season + 1, 1)
	return Vector3i(GameClock.year + 1, GameClock.Season.SPRING, 1)


## The weather on any date, worked out the way [method today] does (the
## climbing screen asks about yesterday: rock stays wet after rain, and
## Seasons reads back through the winter to see how much snow has built up).
static func on_day(year: int, season: int, day: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("weather:%d:%d:%d" % [year, season, day])
	var roll := rng.randf()
	var strength := rng.randf_range(0.45, 1.0)
	var clouds := rng.randf_range(0.15, 0.6)
	var snow := 0.0
	var rain := 0.0
	match season:
		GameClock.Season.SPRING:
			if roll < 0.18:
				rain = strength
		GameClock.Season.SUMMER:
			clouds *= 0.6
		GameClock.Season.FALL:
			if roll < 0.15:
				rain = strength
		GameClock.Season.WINTER:
			if roll < 0.6:
				snow = strength
	if snow > 0.0 or rain > 0.0:
		clouds = 1.0
	return {"snow": snow, "rain": rain, "clouds": clouds}


func _ready() -> void:
	z_index = 20
	z_as_relative = false
	# Fireflies glow: additive and drawn bright, so the night tint can't
	# smother them.
	_fireflies = Node2D.new()
	_fireflies.name = "Fireflies"
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fireflies.material = add
	_fireflies.modulate = Color(1.9, 1.9, 1.9)
	_fireflies.draw.connect(_draw_fireflies)
	add_child(_fireflies)
	var world := get_parent()
	if world and world.has_signal("seam_crossed"):
		world.seam_crossed.connect(shift)


## Moves every flake by [param by], with the world over a seam, so the snow
## falls on where it was instead of the whole sky jumping at once.
func shift(by: Vector2) -> void:
	for i in _pos.size():
		_pos[i] += by
	_view.position += by
	_crowns_for = 0


func _process(delta: float) -> void:
	var outdoors := _outdoors()
	visible = outdoors
	if not outdoors:
		return
	_view = _camera_view()
	var dark_flag := 1 if _darkness() > 0.35 else 0
	var motes_flag := 1 if _motes_on() else 0
	# the place (up high it snows when it rains below) and any passing storm
	var shower_flag := roundi(shower() * 4.0)
	# and whether the day's storm is in (petals and fluff come back after)
	var storm_flag := 1 if storm_shape() >= 0.5 else 0
	var key := hash([(GameClock.year * 4 + GameClock.season) * 64 + GameClock.day, dark_flag, motes_flag,
		Climate.elevation(), shower_flag, storm_flag])
	if key != _key:
		_key = key
		_populate(dark_flag, motes_flag)
	_time += delta
	_fade_kinds(delta)
	_ease_shares(delta)
	# The game's own wind (Settings > Wind, stronger in storms), eased so a
	# change of day doesn't snap the flakes sideways; calm air = straight fall.
	var gale := Wind.strength_now()
	_gale = gale if _gale < 0.0 else move_toward(_gale, gale, delta * 0.5)
	var wind := _gale * (8.0 + 10.0 * sin(_time * 0.13) + 4.0 * sin(_time * 0.41 + 1.0))
	var crest := wind
	var area := _view.grow(MARGIN)
	var ax := area.position.x
	var ay := area.position.y
	var aw := area.size.x
	var ah := area.size.y
	for i in _pos.size():
		var p := _pos[i]
		var d := _depth[i]
		var ph := _phase[i]
		var vx := 0.0
		var vy := 0.0
		# gusts sweep through the air as bands, the same ones that bend the
		# grass and trees (Wind.gust_at)
		wind = crest + (_gale * 16.0 * Wind.gust_at(p) if _gale > 0.0 else 0.0)
		match _kind[i]:
			0: # snow: slow, swaying
				vx = wind * 0.6 + sin(_time * 1.3 + ph) * 10.0
				vy = 18.0 + 18.0 * d
			1: # rain: fast slanted streaks
				vx = wind * 3.0 + 30.0 * _gale
				vy = 340.0 + 160.0 * d
			2: # petals: flutter on the breeze
				vx = wind * 1.4 + sin(_time * 2.1 + ph) * 18.0
				vy = 12.0 + 10.0 * d + cos(_time * 2.1 + ph) * 6.0
			3: # leaves: swing side to side as they fall
				vx = wind * 1.2 + sin(_time * 1.6 + ph) * 28.0
				vy = 16.0 + 16.0 * d
			4: # fluff: hangs in the air
				vx = wind * 0.8 + sin(_time * 0.7 + ph) * 6.0
				vy = sin(_time * 0.9 + ph * 2.0) * 6.0 - 1.2
			5: # fireflies: slow wandering loops
				vx = cos(_time * 0.6 + ph) * 12.0
				vy = sin(_time * 0.8 + ph * 1.7) * 8.0
			6: # light motes: barely moving, drifting up through the sun
				vx = wind * 0.3 + cos(_time * 0.4 + ph) * 8.0
				vy = sin(_time * 0.5 + ph * 1.3) * 6.0 - 2.4
		# Wrap round the view, in world space.
		_pos[i] = Vector2(ax + fposmod(p.x + vx * delta - ax, aw), ay + fposmod(p.y + vy * delta - ay, ah))
	# streaks lean the way the rain is blown (about 1 px per 4 px of fall at
	# the mean wind, 3 in a gale)
	_slant = clampf((crest * 3.0 + 30.0 * _gale + 20.0) / 420.0 * 4.0, 0.4, 3.0)
	queue_redraw()
	if _has_fireflies:
		_had_fireflies = true
		_fireflies.queue_redraw()
	elif _had_fireflies:
		_had_fireflies = false
		_fireflies.queue_redraw()


## Rebuilds the flakes for the day (and for dusk, when the fireflies come out).
func _populate(dark_flag: int, motes_flag: int) -> void:
	var w := today()
	var counts := {}
	match GameClock.season:
		GameClock.Season.SPRING:
			counts["petal"] = 1.0
			if motes_flag == 1:
				counts["mote"] = 0.65
		GameClock.Season.SUMMER:
			# No fireflies after dark: Yosemite has none that flash (its
			# glowworms glow on the ground; see SmallLife).
			if dark_flag != 1:
				counts["fluff"] = 1.0
				if motes_flag == 1:
					counts["mote"] = 1.0
		GameClock.Season.FALL:
			counts["leaf"] = 1.0
			if motes_flag == 1:
				counts["mote"] = 0.75
	if w.snow > 0.0:
		counts["snow"] = w.snow
	var storm_in := storm_shape() >= 0.5
	if w.snow > 0.0 and storm_in:
		counts.erase("petal")
		counts.erase("fluff")
	var rain := maxf(float(w.rain), shower())
	if rain > 0.0:
		counts["rain"] = rain
		if storm_in or shower() > 0.0:
			counts.erase("petal")
	var day_key := (GameClock.year * 4 + GameClock.season) * 64 + GameClock.day
	# Later in the same day (the light changed): keep what still belongs in
	# the air, fade out what doesn't and fade in what's new.
	var same_day := day_key == _day_key and not _pos.is_empty()
	_day_key = day_key
	var have := {}
	if same_day:
		for i in _pos.size():
			var kind_name: String = KINDS[_kind[i]]
			if counts.has(kind_name):
				_leaving.erase(_kind[i])
				have[kind_name] = true
			else:
				_leaving[_kind[i]] = true
	else:
		_pos.clear()
		_kind.clear()
		_depth.clear()
		_phase.clear()
		_color.clear()
		_fade.clear()
		_leaving.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%d:%d:%d" % [GameClock.year, GameClock.season, GameClock.day, dark_flag, motes_flag])
	var area := _view.grow(MARGIN)
	for kind_name: String in counts:
		# wanted again: none of its flakes should fade out (even if it had
		# all gone already)
		var kind_idx := KINDS.find(kind_name)
		_leaving.erase(kind_idx)
		if have.has(kind_name):
			continue
		# Low graphics: half as many, for slower computers
		var share := 0.5 if Settings.low() else 1.0
		var n := mini(int(COUNTS[kind_name] * float(counts[kind_name]) * share), MAX_FLAKES - _pos.size())
		for i in n:
			_pos.append(area.position + Vector2(rng.randf() * area.size.x, rng.randf() * area.size.y))
			_kind.append(kind_idx)
			_depth.append(rng.randf())
			_phase.append(rng.randf() * TAU)
			_color.append(_color_for(kind_name, rng))
			_fade.append(0.0 if same_day else 1.0)
	_recheck_fireflies()


## Eases how much of the day's rain and snow is falling toward now's.
func _ease_shares(delta: float) -> void:
	var w := today()
	var most_rain := maxf(float(w.rain), shower())
	var rain := rain_now() / most_rain if most_rain > 0.0 else 0.0
	var snow := storm_shape()
	_rain_share = rain if _rain_share < 0.0 else move_toward(_rain_share, rain, delta * 0.2)
	_snow_share = snow if _snow_share < 0.0 else move_toward(_snow_share, snow, delta * 0.2)


func _recheck_fireflies() -> void:
	_has_fireflies = false
	for i in _kind.size():
		if _kind[i] == 5:
			_has_fireflies = true
			return


## Fades each flake towards in (or out, for a kind that's leaving), and lets
## go of those that have faded out.
func _fade_kinds(delta: float) -> void:
	var step := delta / FADE
	var removed := false
	var i := _pos.size() - 1
	while i >= 0:
		if _leaving.has(_kind[i]):
			_fade[i] -= step
			if _fade[i] <= 0.0:
				_pos.remove_at(i)
				_kind.remove_at(i)
				_depth.remove_at(i)
				_phase.remove_at(i)
				_color.remove_at(i)
				_fade.remove_at(i)
				removed = true
		elif _fade[i] < 1.0:
			_fade[i] = minf(_fade[i] + step, 1.0)
		i -= 1
	if removed:
		_recheck_fireflies()


func _color_for(kind_name: String, rng: RandomNumberGenerator) -> Color:
	match kind_name:
		"snow":
			return Color(1.0, 1.0, 1.0, rng.randf_range(0.85, 1.0))
		"rain":
			return Color(0.82, 0.9, 1.0, rng.randf_range(0.5, 0.85))
		"petal":
			return [Color(0.99, 0.86, 0.9), Color(1.0, 0.95, 0.96), Color(0.96, 0.74, 0.82)][rng.randi() % 3]
		"leaf":
			return [Color(0.93, 0.66, 0.2), Color(0.85, 0.42, 0.16), Color(0.72, 0.28, 0.14), Color(0.95, 0.8, 0.3)][rng.randi() % 4]
		"fluff":
			return Color(1.0, 0.98, 0.9, 0.85)
		"mote":
			return Color(1.0, 0.9, 0.55, rng.randf_range(0.55, 0.9))
	return Color(1.0, 0.95, 0.5)


func _draw() -> void:
	if _kind.has(0) or _kind.has(1):
		_check_crowns()
	for i in _pos.size():
		var p := _pos[i].floor()
		var c := _color[i]
		c.a *= _fade[i]
		var d := _depth[i]
		if _kind[i] <= 1:
			# under a tree's crown only the odd drip gets through
			if _sheltered(p):
				c.a *= 0.12
			# only the storm's share that is falling now
			var share := _snow_share if _kind[i] == 0 else _rain_share
			c.a *= clampf((share * 1.1 - _phase[i] / TAU) * 12.0, 0.0, 1.0)
			if c.a <= 0.0:
				continue
		match _kind[i]:
			0:
				if d > 0.95:
					# The nearest flakes: big and soft, drawn faintly so they
					# read as out of focus, on a faint blue-grey shadow so they
					# show against snow.
					PixelStamp.draw(self, FLAKE_SHADE, p + Vector2(1, 3), Color(0.5, 0.6, 0.78, c.a * 0.3))
					PixelStamp.draw(self, FLAKE_NEAR, p, Color(c, c.a * 0.85))
				elif d > 0.6:
					PixelStamp.draw(self, FLAKE_SHADE, p + Vector2(1, 2), Color(0.5, 0.6, 0.78, c.a * 0.3))
					# two shapes, so a flurry isn't one stamp over and over
					PixelStamp.draw(self, FLAKE_STAR if _phase[i] < PI else FLAKE_ROUND, p, c)
				else:
					# far flakes: small and a little dimmer, for depth
					PixelStamp.draw(self, FLAKE_FAR, p, Color(c, c.a * 0.85))
			1:
				# A slanted streak, longer and brighter the nearer the drop,
				# one pixel wide, with a bright head and a tail fading up the
				# slant. The slant follows the wind's push (see _process).
				var length := 3 + int(d * 6.0)
				var slant := _slant * (0.6 if d < 0.5 else 1.0)
				for k in length:
					var tail := 1.0 - float(k) / float(length + 1)
					var col := Color(c, minf(1.0, c.a * tail * 1.3))
					if k == 0:
						col = Color(0.95, 0.98, 1.0, minf(1.0, c.a * 1.5))
					var top := p + Vector2(-roundf(slant * k), -4.0 * k)
					draw_rect(Rect2(top, Vector2(1, 4)), col)
					if k == 0 and d > 0.75:
						draw_rect(Rect2(top + Vector2(1, 2), Vector2(1, 2)), Color(col, col.a * 0.5))
			2:
				# Petals turn over: sunlit edge + blush shadow, then edge-on.
				var turn := fmod(_time * 2.0 + _phase[i], TAU)
				var petal: PackedStringArray = PETAL_FLAT if turn < PI * 0.8 else (PETAL_TILT if turn < PI * 1.4 else PETAL_EDGE)
				PixelStamp.draw(self, petal, p, Color(c.r * PixelStamp.LIFT, c.g * PixelStamp.LIFT, c.b * PixelStamp.LIFT, c.a))
			3:
				# Leaves tumble through three shapes, with a darker vein.
				var leaf: PackedStringArray = LEAVES[int(fposmod(_time * 3.0 + _phase[i] * 2.0, 3.0))]
				PixelStamp.draw(self, leaf, p, Color(c.r * PixelStamp.LIFT, c.g * PixelStamp.LIFT, c.b * PixelStamp.LIFT, c.a))
			4:
				var twinkle := 0.6 + 0.4 * sin(_time * 3.0 + _phase[i] * 5.0)
				PixelStamp.draw(self, FLUFF, p, Color(c, c.a * twinkle))
			6:
				# A fleck of sunlight: a pixel that catches the light now and then.
				var shine := clampf(0.5 + 0.5 * sin(_time * 1.1 + _phase[i] * 4.0), 0.0, 1.0)
				draw_rect(Rect2(p, Vector2.ONE), Color(c, c.a * shine))
				if shine > 0.85:
					PixelStamp.draw(self, FLUFF, p + Vector2(0.5, 0.5), Color(c, c.a * (shine - 0.6)))

	_draw_splashes()


## Rain bursting on the ground: small rings that open and fade, at spots fixed
## in the world (so they stay put as you walk), a new spot each cycle.
func _draw_splashes() -> void:
	if _rain_share <= 0.02:
		return
	var area := _view.grow(MARGIN)
	var n := int(70.0 * _rain_share)
	if Settings.low():
		n /= 2
	for j in n:
		var t := _time * 2.6 + float(j) * 0.37
		var cycle := floorf(t)
		var life := t - cycle
		if life > 0.55:
			continue
		var fx := fposmod(sin(float(j) * 12.9898 + cycle * 78.233) * 43758.5453, 1.0)
		var fy := fposmod(sin(float(j) * 39.346 + cycle * 11.135) * 24634.6345, 1.0)
		var wx := floorf(fx * 2048.0)
		var wy := floorf(fy * 2048.0)
		var p := Vector2(area.position.x + fposmod(wx - area.position.x, area.size.x),
				area.position.y + fposmod(wy - area.position.y, area.size.y)).floor()
		var a := (1.0 - life / 0.55) * 0.75 * minf(1.0, _rain_share * 1.5)
		var col := Color(0.9, 0.95, 1.0, a)
		var ring: PackedStringArray = SPLASH_HIT if life < 0.18 else (SPLASH_RING if life < 0.36 else SPLASH_WIDE)
		PixelStamp.draw(self, ring, p, col)


func _draw_fireflies() -> void:
	for i in _pos.size():
		if _kind[i] != 5:
			continue
		# Each one blinks on its own slow beat.
		var blink := clampf(sin(_time * 1.7 + _phase[i] * 3.0) * 1.6 - 0.2, 0.0, 1.0) * _fade[i]
		if blink <= 0.0:
			continue
		var p := _pos[i].floor()
		PixelStamp.draw(_fireflies, FIREFLY_HALO, p + Vector2(0.5, 0.5), Color(0.68, 0.82, 0.16, blink * 0.5))
		_fireflies.draw_rect(Rect2(p, Vector2.ONE), Color(0.95, 1.0, 0.52, blink))


## Finds the crowns of the area you're in, once, the first time it rains or
## snows there: going through all that's in it is a few ms, and most days are dry.
func _check_crowns() -> void:
	var world := get_parent()
	var region = world.get("region") if world else null
	var id: int = region.get_instance_id() if region else 0
	if id == _crowns_for:
		return
	_crowns_for = id
	_crowns.clear()
	if region == null:
		return
	for node in region.find_children("*", "Sprite2D", true, false):
		var sprite := node as Sprite2D
		if sprite.texture == null or not Wind.has_canopy(sprite.texture.resource_path):
			continue
		var r := sprite.get_rect()
		# the leafy top, not the trunk
		var crown := Rect2(r.position + Vector2(r.size.x * 0.2, 0.0), Vector2(r.size.x * 0.6, r.size.y * 0.55))
		var at := Rect2(sprite.global_position + crown.position * sprite.global_scale, crown.size * sprite.global_scale)
		for gx in range(floori(at.position.x / 256.0), floori(at.end.x / 256.0) + 1):
			for gy in range(floori(at.position.y / 256.0), floori(at.end.y / 256.0) + 1):
				var cell := Vector2i(gx, gy)
				if not _crowns.has(cell):
					_crowns[cell] = []
				_crowns[cell].append(at)


func _sheltered(p: Vector2) -> bool:
	if _crowns.is_empty():
		return false
	var cell := Vector2i(floori(p.x / 256.0), floori(p.y / 256.0))
	if not _crowns.has(cell):
		return false
	for r: Rect2 in _crowns[cell]:
		if r.has_point(p):
			return true
	return false


func _camera_view() -> Rect2:
	var size := get_viewport_rect().size
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return Rect2(Vector2.ZERO, size)
	size /= camera.zoom
	return Rect2(camera.get_screen_center_position() - size / 2.0, size)


func _outdoors() -> bool:
	var world := get_parent()
	if world and "region" in world and world.region:
		return not world.region.indoors
	return true


## True on fair sunlit hours (spring, summer and fall), when warm light motes
## drift through the Valley air.
func _motes_on() -> bool:
	# (the evening after a storm has cleared counts: the air sparkles)
	return GameClock.season != GameClock.Season.WINTER and _darkness() <= 0.35 \
			and rain_now() <= 0.0 and snow_now() <= 0.01 and clouds_now() < 0.7 \
			and GameClock.hour >= 8 and GameClock.hour < 19


## 0 in daylight, 1 at full night, from the world's day and night tint.
func _darkness() -> float:
	if _tint == null:
		_tint = get_parent().get_node_or_null("DayNight") as CanvasModulate
		if _tint == null:
			return 0.0
	var lum := (_tint.color.r + _tint.color.g + _tint.color.b) / 3.0
	return clampf((0.9 - lum) / 0.45, 0.0, 1.0)
