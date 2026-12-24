class_name SlacklineLight
extends RefCounted
## The light on the slackline screen: where the sun (or moon) is for the
## game's hour, how much of it gets through today's cloud, and everything
## that follows from that, drawn over the painted scene each frame:
##
## - a glow round the sun, haze along the foot of the far country, and shafts
##   of light slanting down through the pines;
## - which way shadows fall, how dark, and how strong the sun patches are
##   (SlackStage lays them on the ground);
## - a warm rim on the sun side of the walker, and a tint of the hour on them;
## - the wind;
## - rain with splashes, snow, or fireflies at dusk;
## - a colour grade (golden hour, blue hour, moonlight, overcast), and after
##   dark a headlamp that lights the ground ahead.
##
## This only adds light on top of what others paint. Everything is cheap
## rectangles, polygons and circles, so it runs every frame.

const SCREEN := Vector2(480, 270)
const SHADOW := Color(0.07, 0.07, 0.15)
## A test or a screenshot can force the weather: {"rain", "snow", "clouds"}.
static var override := {}

var pal: Dictionary = {}
var hour := 12.0
## 0 below the horizon .. 1 overhead.
var sun_height := 1.0
## Where the light comes from in the sky (matches the painted sun).
var sun_at := Vector2(380, 40)
## Which way a shadow falls along the ground (-1 left), per pixel of height.
var shadow_run := -0.5
var light_col := Color.WHITE
## How strong the direct light is (0 at night or under heavy cloud).
var strength := 1.0
var night := 0.0
var moon := 0.0
var clouds := 0.0
var rain := 0.0
var snow := 0.0
var glow := 0.0
var glow_col := Color("d9772a")
## A steady breeze 0..1, and a gust on top of it that eases in and out.
var breeze := 0.3
var gust := 0.0
var _gust_target := 0.0
var _t := 0.0


func _init(palette: Dictionary) -> void:
	pal = palette
	hour = float(pal.get("hour", 12.0))
	night = ClimbProps.night_amount(pal)
	glow = float(pal.get("glow", 0.0))
	glow_col = pal.get("glow_col", glow_col)
	var w := _weather()
	rain = float(w.rain)
	snow = float(w.snow)
	clouds = float(w.clouds)
	var day_t := clampf((hour - 5.5) / 15.0, 0.0, 1.0)
	sun_height = sin(day_t * PI)
	sun_at = Vector2(lerpf(440.0, 330.0, day_t), 150.0 - sin(day_t * PI) * 120.0)
	# a low sun throws long shadows, up to about three times a thing's height
	shadow_run = -clampf(0.3 + 1.7 * (1.0 - sun_height), 0.3, 3.0)
	if night > 0.5:
		moon = _moon_brightness()
		sun_at = Vector2(410, 46)
		shadow_run = -1.1
		light_col = Color("b9c8f0")
		strength = 0.42 * moon * (1.0 - clouds * 0.8)
	else:
		light_col = (pal.sun as Color).lerp(Color("fff1c8"), 0.35)
		strength = clampf(1.0 - clouds * 0.9 - rain * 0.3, 0.0, 1.0) * clampf(sun_height * 3.0 + 0.25, 0.0, 1.0) * (1.0 - night)
	breeze = clampf(0.22 + clouds * 0.12 + rain * 0.35 + snow * 0.15, 0.0, 1.0)


## Today's weather where the player is, or the forced one.
static func _weather() -> Dictionary:
	if not override.is_empty():
		return {"rain": float(override.get("rain", 0.0)), "snow": float(override.get("snow", 0.0)), "clouds": float(override.get("clouds", 0.0))}
	return {"rain": Weather.rain_now(), "snow": Weather.snow_now(), "clouds": Weather.clouds_now()}


## 0.3 (a thin crescent) to 1 (full): moonlight on the screen's night.
func _moon_brightness() -> float:
	var phase: float = GameClock.moon_phase()
	return lerpf(0.45, 1.0, 1.0 - absf(phase - 0.5) * 2.0)


## Moves the wind along: [param gusting] while the line is in a gust.
func update(delta: float, gusting: bool) -> void:
	_t += delta
	_gust_target = 1.0 if gusting else 0.0
	gust = move_toward(gust, _gust_target, delta * (3.0 if gusting else 1.2))


## True when the sun is high and clear enough to throw crisp shadows.
func sunny() -> bool:
	return strength > 0.15 and night < 0.5


## 0..1 amount of wind right now (breeze plus any gust).
func wind() -> float:
	return clampf(breeze + gust * 0.8, 0.0, 1.4)


# ------------------------------------------------------------------- sky

## A glow round a low sun, behind everything.
func sky(ci: CanvasItem, _time: float) -> void:
	if night > 0.5 or strength <= 0.02:
		return
	for k in 6:
		ci.draw_circle(sun_at, 70.0 - k * 10.0, Color(light_col, 0.02 * strength * (k + 1) * glow))


## The air between the woods and you: a bank of haze lying along the foot of
## the far country, [param col] coloured, thickest where the ground gives out
## at row [param foot].
func haze(ci: CanvasItem, col: Color, foot: float) -> void:
	var thick := 0.34 + 0.2 * glow + 0.16 * clouds
	var tall := 74.0
	for i in 2:
		var top := foot - tall * (1.0 - i * 0.5)
		var low := top + tall * 0.5
		var a0 := thick * i * 0.36
		var a1 := thick * (i * 0.64 + 0.36)
		ci.draw_polygon(PackedVector2Array([Vector2(-4, top), Vector2(SCREEN.x + 4, top), Vector2(SCREEN.x + 4, low), Vector2(-4, low)]),
			PackedColorArray([Color(col, a0), Color(col, a0), Color(col, a1), Color(col, a1)]))


## Shafts of light slanting down through the crowns, to be added on top of the
## trees: strongest when the sun is low, gone under cloud, and only where there
## are [param trees] (0..1) to cut them.
func beams(ci: CanvasItem, time: float, trees: float) -> void:
	var col := light_col.lerp(glow_col, glow * 0.45)
	var a := 0.3 * strength * clampf(1.35 - sun_height * 0.8, 0.4, 1.0)
	if night > 0.5:
		col = Color("8fa6e8")
		a = 0.16 * moon * (1.0 - clouds * 0.7)
	a *= trees
	if a <= 0.01:
		return
	var slope := -clampf(0.4 + 0.5 * (1.0 - sun_height), 0.4, 0.9)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in 6:
		var x := 96.0 + i * 88.0 + sin(i * 2.7) * 22.0 + sin(time * 0.22 + i * 1.9) * 5.0
		var wide := 15.0 + float((i * 7) % 5) * 6.0
		var long := 168.0 + float((i * 5) % 4) * 22.0
		var here := a * (0.6 + 0.4 * sin(time * 0.45 + i * 2.3))
		var from := pts.size()
		# faint at the top and gone before it meets the ground, soft at both sides
		for row in 3:
			var t := [0.0, 0.42, 1.0][row] as float
			var mid := Vector2(x + slope * long * t, 8.0 + long * t)
			for s in 3:
				pts.append(mid + Vector2((s - 1) * wide * (0.6 + 0.7 * t), 0))
				cols.append(Color(col, here if row == 1 and s == 1 else (here * 0.4 if row == 0 and s == 1 else 0.0)))
		for row in 2:
			for s in 2:
				var c := from + row * 3 + s
				idx.append_array([c, c + 1, c + 4, c, c + 4, c + 3])
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cols)


# ----------------------------------------------------------------- walker

## A warm edge on the side facing the sun (the right, to match the sky), drawn
## under the walker's picture and a pixel out from it. [param sil] is their
## flat white shape (SlackFigure.silhouette), drawn into [param box].
func rim_under_sil(ci: CanvasItem, sil: Texture2D, box: Rect2) -> void:
	if sil == null:
		return
	var col := light_col
	var a := 0.0
	if night > 0.5:
		col = Color("b9c8f0")
		a = 0.45 * moon * (1.0 - clouds * 0.8)
	else:
		a = (0.28 + glow * 0.4) * clampf(strength * 1.3, 0.0, 1.0)
		col = light_col.lerp(glow_col.lightened(0.3), glow * 0.6)
	if a <= 0.03:
		return
	ci.draw_texture_rect(sil, Rect2(box.position + Vector2(0.5, 0), box.size), false, Color(col, a))
	ci.draw_texture_rect(sil, Rect2(box.position + Vector2(0.5, -0.5), box.size), false, Color(col, a * 0.5))


## The hour's light laid over the walker: warm at golden hour, blue by
## moonlight, with patches of sun sliding over them as they walk ([param
## walked] metres).
func tint_over_sil(ci: CanvasItem, sil: Texture2D, box: Rect2, time: float, walked: float) -> void:
	if sil == null:
		return
	if sunny():
		var patch := 0.5 + 0.5 * sin(walked * 1.9 + sin(time * 0.4) * 0.6)
		var a := 0.1 * strength * (0.4 + patch)
		ci.draw_texture_rect(sil, box, false, Color(light_col.lerp(glow_col, glow * 0.5), a))
	var shade := clampf(1.0 - strength, 0.0, 1.0) * (0.18 if night < 0.5 else 0.0)
	if shade > 0.01:
		ci.draw_texture_rect(sil, box, false, Color(0.28, 0.32, 0.5, shade * (0.4 + clouds * 0.4)))
	if night > 0.5:
		ci.draw_texture_rect(sil, box, false, Color(0.2, 0.26, 0.5, 0.2 * night))


# ------------------------------------------------------------- the weather

## Rain, snow, fireflies and drifting motes in front of everything.
func weather(ci: CanvasItem, time: float, ground_y: float) -> void:
	if rain > 0.03:
		_rain(ci, time, ground_y)
	if snow > 0.03:
		_snow(ci, time)
	if rain < 0.05 and snow < 0.05:
		if night > 0.15 and night < 1.01:
			_fireflies(ci, time, ground_y)
		elif sunny():
			_motes(ci, time)


func _rain(ci: CanvasItem, time: float, ground_y: float) -> void:
	var n := int(40.0 + 160.0 * rain)
	var slant := 0.22 + wind() * 0.25
	var col := Color(0.78, 0.86, 1.0, 0.5)
	for i in n:
		var seed_x := float(i) * 37.73
		var speed := 330.0 + float(i % 5) * 40.0
		var fall := fposmod(time * speed + float(i) * 51.3, SCREEN.y + 30.0)
		var y := fall - 15.0
		var x := fposmod(seed_x + sin(float(i)) * 40.0 - y * slant, SCREEN.x + 20.0) - 10.0
		var len := 6.0 + float(i % 3) * 3.0
		ci.draw_line(Vector2(x, y), Vector2(x - slant * len, y + len), col if i % 3 else Color(col, 0.3), 1.0)
	# splashes where they land on the dirt
	for i in int(20.0 * rain) + 4:
		var life := fposmod(time * 3.0 + float(i) * 0.37, 1.0)
		var x := fposmod(float(i) * 83.1 + floorf(time * 3.0 + float(i) * 0.37) * 31.0, SCREEN.x)
		var y := ground_y + 6.0 + fposmod(float(i) * 29.0, 28.0)
		var r := 1.0 + life * 3.0
		ci.draw_rect(Rect2(x - r, y, r * 2.0, 1), Color(0.85, 0.9, 1.0, 0.5 * (1.0 - life)))


func _snow(ci: CanvasItem, time: float) -> void:
	var n := int(30.0 + 150.0 * snow)
	for i in n:
		var depth := 0.4 + float(i % 4) * 0.2
		var speed := (22.0 + float(i % 7) * 4.0) * depth
		var y := fposmod(time * speed + float(i) * 19.7, SCREEN.y + 10.0) - 5.0
		var x := fposmod(float(i) * 41.3 + sin(time * (0.6 + depth) + float(i)) * 12.0 + time * wind() * 18.0, SCREEN.x)
		var size := 1.0 if depth < 0.8 else 2.0
		ci.draw_rect(Rect2(x, y, size, size), Color(0.96, 0.98, 1.0, 0.55 + depth * 0.4))


## Fireflies blinking over the dirt at dusk and at night.
func _fireflies(ci: CanvasItem, time: float, ground_y: float) -> void:
	for i in 12:
		var f := float(i)
		var x := fposmod(f * 83.0 + sin(time * 0.4 + f) * 26.0, SCREEN.x)
		var y := ground_y - 20.0 + sin(time * 0.6 + f * 1.7) * 16.0 + fposmod(f * 31.0, 40.0)
		var blink := clampf(sin(time * 1.9 + f * 2.3) * 2.0, 0.0, 1.0)
		if blink <= 0.0:
			continue
		ci.draw_circle(Vector2(x, y), 3.0, Color(0.85, 1.0, 0.45, 0.12 * blink * night))
		ci.draw_rect(Rect2(x, y, 1, 1), Color(0.95, 1.0, 0.6, 0.9 * blink * night))


## Dust and pollen turning slowly in the sunbeams.
func _motes(ci: CanvasItem, time: float) -> void:
	for i in 16:
		var f := float(i)
		var x := fposmod(f * 59.0 + sin(time * 0.3 + f) * 14.0 + time * (3.0 + wind() * 14.0), SCREEN.x)
		var y := 20.0 + fposmod(f * 37.0 + time * 2.0, 190.0)
		var tw := 0.4 + 0.6 * sin(time * 1.3 + f * 1.9) * sin(time * 1.3 + f * 1.9)
		ci.draw_rect(Rect2(x, y, 1, 1), Color(light_col.lightened(0.3), 0.55 * strength * tw))


# ------------------------------------------------------------------ grade

## The colour of the hour over the whole scene: a golden wash from the sun's
## side at dawn and dusk, blue at night, grey and cool under cloud and rain.
func grade(ci: CanvasItem) -> void:
	var W := SCREEN.x
	var H := SCREEN.y
	if glow > 0.02 and night < 0.9 and strength > 0.05:
		var a := 0.17 * glow * (1.0 - clouds * 0.6)
		var gc := Color("ff9a48")
		# warmer toward the sun's side and toward the ground
		ci.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, H), Vector2(0, H)]),
			PackedColorArray([Color(gc, a * 0.2), Color(gc, a * 0.8), Color(gc, a * 1.1), Color(gc, a * 0.5)]))
	if night > 0.05:
		var m := 0.5 + moon * 0.5
		var deep := Color(0.03, 0.05, 0.16, 0.16 * night)
		var lit := Color(0.2, 0.28, 0.55, 0.06 * night * m)
		# darker at the bottom; the moon's corner stays lighter
		ci.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, H), Vector2(0, H)]),
			PackedColorArray([deep, lit, deep, Color(deep, deep.a * 1.4)]))
	# the blue hour: cool shade creeping in just after sunset, before dark
	var blue := clampf(1.0 - absf(hour - 19.9) / 1.1, 0.0, 1.0) * (1.0 - night * 0.6)
	if blue > 0.02:
		ci.draw_rect(Rect2(0, 0, W, H), Color(0.2, 0.22, 0.5, 0.1 * blue))
	var grey := clampf(clouds * 0.24 + rain * 0.14 + snow * 0.1, 0.0, 0.42)
	if grey > 0.01:
		ci.draw_rect(Rect2(0, 0, W, H), Color(0.46, 0.52, 0.62, grey))


# --------------------------------------------------------------- headlamp

## After dark, a headlamp: a pool of light on the ground at [param pool], [param
## wide] across, and on whatever the walker is looking at.
func headlamp(ci: CanvasItem, pool: Vector2, wide: float, time: float) -> void:
	if night < 0.3:
		return
	var warm := Color(1.0, 0.96, 0.75)
	var at := pool + Vector2(sin(time * 7.0) * 0.4, 0.0)
	_pool(ci, at, wide, wide * 0.3, Color(warm, 0.3 * night))
	_pool(ci, at, wide * 0.5, wide * 0.15, Color(warm, 0.3 * night))


## The lamp itself, when the walker is turned to face you.
func lamp(ci: CanvasItem, at: Vector2) -> void:
	if night < 0.3:
		return
	ci.draw_circle(at, 12.0, Color(1.0, 0.96, 0.75, 0.12 * night))
	ci.draw_circle(at, 6.0, Color(1.0, 0.96, 0.75, 0.2 * night))
	ci.draw_rect(Rect2(at - Vector2(1.5, 1.0), Vector2(3, 2)), Color("fff4c0"))


## A soft oval of light: bright in the middle, gone at the edge.
func _pool(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array([c])
	var cols := PackedColorArray([col])
	for i in 17:
		var a := float(i) / 16.0 * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		cols.append(Color(col, 0.0))
	ci.draw_polygon(pts, cols)
