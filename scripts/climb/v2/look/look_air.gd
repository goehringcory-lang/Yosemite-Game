class_name LookAir
extends Node2D
## What's in the air between you and the wall on the v2 climbing screen: rain
## and the little rings it makes on the holds, snow, and whatever a windy day
## carries past (needles and grit off the ledges by day, spindrift in snow).
## In front of the climber, under the HUD, and fixed to the screen: the look
## gives it the inverse of the camera's transform each frame.
##
## Nothing is kept between frames. Every drop's path is worked out from its
## number and the time, and it slides by as the view climbs, nearer drops
## faster. Drops are short ticks a few pixels long, never streaks across the
## screen. At night they show in the headlamp and hardly anywhere else.

const DROPS := 150
const FLAKES := 190
const BITS := 16
const SPLASHES := 26

var screen_size := Vector2(960, 540)
var weather := LookWeather.CLEAR
var wind := 0.0
## Where the view is (pixels of wall), so the air slides past as you climb.
var view := Vector2.ZERO
## The light in the air, and the headlamp on screen with its radius and how
## dark it is outside it.
var light := Color.WHITE
var lamp := Vector2.ZERO
var lamp_radius := 180.0
var night := 0.0
## Spots on screen rain lands on: the holds in view.
var landing := PackedVector2Array()
var still := false

var _time := 0.0
var _thin := 1.0
var _points := PackedVector2Array()
var _colors := PackedColorArray()


func _ready() -> void:
	# Low graphics: half as many.
	_thin = 0.5 if Settings.low() else 1.0


func frame(delta: float) -> void:
	_time += delta
	visible = float(weather.rain) > 0.01 or float(weather.snow) > 0.01 or (wind > 0.2 and not still)
	if visible:
		queue_redraw()


## 0..1, the same for the same [param i] and [param k].
static func roll(i: int, k: int) -> float:
	return fposmod(sin(i * 127.1 + k * 311.7) * 43758.5453, 1.0)


## How the wind blows now, -1..1 of full: it leans left and comes in gusts.
func gust() -> float:
	if still:
		return -0.25 * wind
	return -wind * (0.45 + 0.35 * sin(_time * 0.7) * sin(_time * 0.31 + 1.0) + 0.2 * sin(_time * 1.9))


func _draw() -> void:
	_points.clear()
	_colors.clear()
	var rain := float(weather.rain)
	var snow := float(weather.snow)
	var blow := gust()
	if rain > 0.01:
		_rain(rain, blow)
	if snow > 0.01:
		_snow(snow, blow)
	if wind > 0.2 and not still:
		_bits(snow, blow)
	if not _points.is_empty():
		draw_multiline_colors(_points, _colors, 1.0)


## One tick from [param a] to [param b], as bright as the light where it is.
func _tick(a: Vector2, b: Vector2, col: Color) -> void:
	if night > 0.0:
		var pool := clampf(1.0 - a.distance_to(lamp) / lamp_radius, 0.0, 1.0)
		col.a *= lerpf(1.0, 0.22 + pool * 1.3, night)
		col = col.lerp(Color(1.0, 0.96, 0.88, col.a), pool * night)
	_points.append(a)
	_points.append(b)
	_colors.append(col)


func _rain(amount: float, blow: float) -> void:
	var n := int(DROPS * amount * _thin)
	var span := screen_size + Vector2(120, 60)
	for i in n:
		var near := 0.45 + 0.55 * roll(i, 1)
		var fall := Vector2(blow * 260.0, 620.0) * near
		var from := Vector2(roll(i, 2) * span.x, roll(i, 3) * span.y)
		var p := from + fall * _time + view * near * 0.6
		p = Vector2(fposmod(p.x, span.x) - 60.0, fposmod(p.y, span.y) - 30.0)
		var long := 5.0 + 6.0 * near
		_tick(p, p + fall.normalized() * long, Color(light.lightened(0.35), 0.26 + 0.32 * near))
	# Rings and flecks where it lands on a hold.
	for i in mini(int(SPLASHES * amount * _thin), landing.size() * 2):
		var rate := 1.6 + roll(i, 5) * 1.4
		var beat := _time * rate + roll(i, 6)
		var k := fposmod(beat, 1.0)
		if k > 0.4:
			continue
		var spot := landing[int(roll(i + int(floorf(beat)) * 13, 7) * landing.size()) % landing.size()]
		var at := (spot + Vector2((roll(i, int(floorf(beat)) + 9) - 0.5) * 16.0, -3.0)).round()
		var out := 1.0 + k * 9.0
		var up := 5.0 * sin(k / 0.4 * PI)
		var col := Color(light.lightened(0.5), 0.6 * (1.0 - k / 0.4))
		_tick(at + Vector2(-out, -up), at + Vector2(-out - 1.0, -up), col)
		_tick(at + Vector2(out, -up * 0.8), at + Vector2(out + 1.0, -up * 0.8), col)


func _snow(amount: float, blow: float) -> void:
	var n := int(FLAKES * amount * _thin)
	var span := screen_size + Vector2(80, 40)
	for i in n:
		var near := 0.35 + 0.65 * roll(i, 11)
		var sway := sin(_time * (0.6 + roll(i, 12)) + i) * 14.0 * near
		var p := Vector2(roll(i, 13) * span.x + sway, roll(i, 14) * span.y)
		p += Vector2(blow * 240.0 - 8.0, 46.0 + 40.0 * absf(blow)) * near * _time + view * near * 0.6
		p = Vector2(fposmod(p.x, span.x) - 40.0, fposmod(p.y, span.y) - 20.0).round()
		var col := Color(light.lightened(0.6), 0.5 + 0.45 * near)
		var size := 1 if near < 0.6 else (2 if near < 0.9 else 3)
		for row in size:
			_tick(p + Vector2(0, row + 0.5), p + Vector2(size, row + 0.5), col)


## Grit, needles and leaves on the wind; in the snow, spindrift: low trails of
## it smoking across the face in the gusts.
func _bits(snow: float, blow: float) -> void:
	var span := screen_size + Vector2(160, 0)
	for i in int(BITS * wind * _thin):
		var near := 0.5 + 0.5 * roll(i, 21)
		var x := fposmod(roll(i, 22) * span.x - _time * (150.0 + 260.0 * wind) * near + view.x * near, span.x) - 80.0
		var y := fposmod(roll(i, 23) * span.y + sin(_time * 1.7 + i * 2.0) * 26.0 + _time * 24.0 + view.y * near, span.y)
		var spin := _time * (5.0 + 5.0 * roll(i, 24)) + i
		var col: Color = [Color("7a5a34"), Color("9a7a3e"), Color("5a6a3a")][i % 3]
		col = Color(col.r * light.r, col.g * light.g, col.b * light.b, clampf(absf(blow) * 1.8, 0.0, 0.9))
		var at := Vector2(x, y).round()
		if snow > 0.0:
			for k in 5:
				var tail := at + Vector2(k * 7.0, sin(k * 0.9 + spin * 0.3) * 3.0).round()
				_tick(tail, tail + Vector2(5, 0), Color(light.lightened(0.6), col.a * 0.5 * (1.0 - k / 5.0)))
		else:
			_tick(at, at + Vector2(cos(spin), sin(spin)) * 4.0, col)
