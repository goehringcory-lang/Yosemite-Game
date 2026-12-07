class_name SlacklineLight
extends RefCounted
## The light on the slackline screen: where the sun (or moon) is for the
## game's hour, how much of it gets through today's cloud, and everything
## that follows from that, drawn over the painted scene each frame:
##
## - a glow round the sun and slanting shafts of light through the pines;
## - long shadows from the trees, the webbing and the walker on the dirt,
##   with warm dapples of sun moving through the canopy;
## - a warm rim on the sun side of the walker, and a tint of the hour on them;
## - the tall trees leaning into the wind, and the line swaying in it;
## - rain with splashes and wet ground, snow, or fireflies at dusk;
## - a colour grade (golden hour, blue hour, moonlight, overcast) and a
##   soft vignette; and after dark, a headlamp that really lights the line.
##
## The painted pictures (SlacklineArt) and the walker are other people's:
## this only adds light on top and reads their sizes. Everything is cheap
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
var _sil := {}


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

## A glow round the sun (or moon) and shafts of light slanting down through
## the trees: strongest when the sun is low, gone under cloud.
func sky(ci: CanvasItem, time: float) -> void:
	if night > 0.5:
		var m := moon * (1.0 - clouds * 0.7)
		for k in 5:
			ci.draw_circle(sun_at, 40.0 - k * 7.0, Color(0.72, 0.8, 1.0, 0.022 * m * (k + 1)))
		_shafts(ci, time, 0.12 * m, Color("b9c8f0"))
		return
	var s := strength
	if s <= 0.02:
		return
	for k in 6:
		ci.draw_circle(sun_at, 70.0 - k * 10.0, Color(light_col, 0.018 * s * (k + 1) * (1.0 + glow * 0.6)))
	var low := clampf(1.3 - sun_height * 1.1, 0.25, 1.0)
	_shafts(ci, time, 0.3 * s * low, light_col.lerp(glow_col, glow * 0.5))


func _shafts(ci: CanvasItem, time: float, alpha: float, col: Color) -> void:
	if alpha <= 0.004:
		return
	var slope := -clampf(0.35 + 0.5 * (1.0 - sun_height), 0.3, 0.9)
	for i in 7:
		var x0 := 40.0 + i * 74.0 + sin(i * 2.7) * 18.0 + sin(time * 0.35 + i * 1.9) * 6.0
		var w := 14.0 + (i * 7) % 15
		var a := alpha * (0.55 + 0.45 * sin(time * 0.5 + i * 2.3))
		var y0 := 110.0
		var drop := 124.0
		var top := PackedVector2Array([Vector2(x0, y0), Vector2(x0 + w, y0), Vector2(x0 + w + slope * drop, y0 + drop), Vector2(x0 + slope * drop - w * 0.4, y0 + drop)])
		var clear := Color(col, 0.0)
		ci.draw_polygon(top, PackedColorArray([clear, clear, Color(col, a), Color(col, a)]))


# ---------------------------------------------------------------- shadows

## What the light puts on the dirt: dappled sun through the canopy, the
## trees' long shadows, the line's and the walker's.
## [param trees] are the two trunks' x positions and half widths, [param
## anchors] the line's two ends, [param walker] where the walker's feet are
## (or Vector2.ZERO if nobody is on the line), [param ground] the dirt's top.
func ground(ci: CanvasItem, time: float, ground_y: float, trees: Array, anchors: Array[Vector2], walker: Vector2, stand: float) -> void:
	var s := strength
	var wet := clampf(rain * 1.4, 0.0, 1.0)
	if wet > 0.02:
		ci.draw_rect(Rect2(0, ground_y, SCREEN.x, SCREEN.y - ground_y), Color(0.05, 0.07, 0.13, 0.22 * wet))
		# a sheen where the sky shows in the wet
		for i in 9:
			var x := fposmod(i * 61.0 + sin(i) * 20.0, SCREEN.x)
			var y := ground_y + 8.0 + fposmod(i * 17.0, 24.0)
			ci.draw_rect(Rect2(x, y, 14 + (i % 3) * 8, 1), Color(pal.low, 0.28 * wet))
	if snow > 0.05 or _snowy_season():
		_snow_cover(ci, ground_y)
	if s < 0.04:
		return
	var sh := Color(SHADOW, clampf(0.62 * s + 0.08, 0.0, 0.62))
	if night > 0.5:
		sh = Color(0.02, 0.03, 0.1, 0.55 * s / 0.42)
	# trees: shadows lie along the dirt, fading out
	for t: Dictionary in trees:
		_tree_shadow(ci, float(t.x), float(t.half), ground_y, sh, float(t.get("height", 200.0)))
	# the webbing's shadow: a thin line pulled along the dirt
	var h_line := ground_y - anchors[0].y
	var off := shadow_run * h_line
	var y_shadow := ground_y + 9.0
	var sag := 0.0
	if walker != Vector2.ZERO:
		sag = clampf((walker.y - anchors[0].y) * 0.4, 0.0, 12.0)
	var pts := PackedVector2Array()
	for i in 25:
		var u := float(i) / 24.0
		var x: float = lerpf(anchors[0].x, anchors[1].x, u) + off
		pts.append(Vector2(x, y_shadow + sin(u * PI) * (1.0 + sag * 0.3)))
	ci.draw_polyline(pts, Color(sh, sh.a * 0.7), 1.0)
	_dapples(ci, time, ground_y)
	# the walker: a long figure laid along the ground, away from the sun
	if walker != Vector2.ZERO:
		_walker_shadow(ci, walker, ground_y, sh, stand)


func _tree_shadow(ci: CanvasItem, x: float, half: float, ground_y: float, sh: Color, height: float) -> void:
	var run := shadow_run
	var length := clampf(absf(run) * height * 0.55, 30.0, 360.0)
	var y0 := ground_y + 6.0
	var y1 := ground_y + 14.0
	var clear := Color(sh, 0.0)
	var dir := signf(run)
	var far := x + dir * length
	var quad := PackedVector2Array([Vector2(x - half, y0), Vector2(x + half, y0), Vector2(far + half, y1 + 3.0), Vector2(far - half, y1 - 4.0)])
	ci.draw_polygon(quad, PackedColorArray([sh, sh, clear, clear]))


func _walker_shadow(ci: CanvasItem, feet: Vector2, ground_y: float, sh: Color, stand: float) -> void:
	var height := ground_y - feet.y
	var base := Vector2(feet.x + shadow_run * height, ground_y + 8.0)
	var run := shadow_run * 38.0 * stand
	var drift := 3.0
	var head := base + Vector2(run, drift)
	for pass_i in 2:
		var grow := 1.6 - pass_i * 1.6
		var col := Color(sh, sh.a * (0.5 if pass_i == 0 else 1.0))
		var dir := head - base
		var side := Vector2(0, 1)
		# legs, splayed a little
		ci.draw_line(base + Vector2(0, -1.5), base + dir * 0.4 + Vector2(0, -1.5), col, 2.2 + grow)
		ci.draw_line(base + Vector2(0, 1.5), base + dir * 0.4 + Vector2(0, 1.5), col, 2.2 + grow)
		# torso and head
		ci.draw_line(base + dir * 0.38, base + dir * 0.8, col, 5.0 + grow)
		ci.draw_circle(base + dir * 0.93, 3.2 + grow * 0.5, col)
		# arms out for balance, across the body
		var mid := base + dir * 0.7
		ci.draw_line(mid + side * -5.0, mid + side * 5.0 + Vector2(dir.x * 0.1, 0), Color(col, col.a * 0.85), 1.8 + grow * 0.5)


## Patches of sun through the canopy moving over the dirt, in 4 px cells.
func _dapples(ci: CanvasItem, time: float, ground_y: float) -> void:
	var s := strength
	if s < 0.08 or night > 0.5:
		return
	var warm := Color(light_col.lerp(glow_col, glow * 0.4), 0.34 * s)
	var core := Color(light_col.lightened(0.3), 0.4 * s)
	var sway := time * (0.25 + wind() * 0.5)
	for cy in range(int(ground_y) + 4, int(SCREEN.y), 4):
		for cx in range(0, int(SCREEN.x), 4):
			var v := _dapple_at(float(cx), float(cy), sway)
			if v > 0.6:
				ci.draw_rect(Rect2(cx, cy, 4, 4), warm)
				if v > 0.8:
					ci.draw_rect(Rect2(cx + 1, cy + 1, 2, 2), core)


func _dapple_at(x: float, y: float, sway: float) -> float:
	var a := sin(x * 0.11 + sway + sin(y * 0.2) * 1.3)
	var b := sin(x * 0.047 - sway * 0.7 + y * 0.31)
	var c := sin((x + y * 1.6) * 0.083 + sway * 0.4)
	return 0.5 + (a * b + c * 0.35) * 0.36


# ----------------------------------------------------------------- walker

## A warm edge on the side facing the sun (the right, to match the sky),
## drawn under the walker's picture and a pixel out from it.
func rim_under(ci: CanvasItem, tex: Texture2D, at: Vector2) -> void:
	if tex == null:
		return
	var col := light_col
	var a := 0.0
	if night > 0.5:
		col = Color("b9c8f0")
		a = 0.45 * moon * (1.0 - clouds * 0.8)
	else:
		a = (0.55 + glow * 0.3) * clampf(strength * 1.3, 0.0, 1.0)
		col = light_col.lerp(glow_col.lightened(0.3), glow * 0.6)
	if a <= 0.03:
		return
	var s := _silhouette(tex)
	ci.draw_texture(s, at + Vector2(1, 0), Color(col, a))
	ci.draw_texture(s, at + Vector2(1, -1), Color(col, a * 0.5))


## [method rim_under] for a picture whose flat white shape [param sil] is
## already made (the slackliner's SlackFigure bakes one), drawn into [param box].
func rim_under_sil(ci: CanvasItem, sil: Texture2D, box: Rect2) -> void:
	if sil == null:
		return
	var col := light_col
	var a := 0.0
	if night > 0.5:
		col = Color("b9c8f0")
		a = 0.45 * moon * (1.0 - clouds * 0.8)
	else:
		a = (0.55 + glow * 0.3) * clampf(strength * 1.3, 0.0, 1.0)
		col = light_col.lerp(glow_col.lightened(0.3), glow * 0.6)
	if a <= 0.03:
		return
	ci.draw_texture_rect(sil, Rect2(box.position + Vector2(1, 0), box.size), false, Color(col, a))
	ci.draw_texture_rect(sil, Rect2(box.position + Vector2(1, -1), box.size), false, Color(col, a * 0.5))


## [method tint_over] for a ready-made white shape drawn into [param box].
func tint_over_sil(ci: CanvasItem, sil: Texture2D, box: Rect2, time: float, world_x: float) -> void:
	if sil == null:
		return
	if sunny():
		var d := _dapple_at(world_x + 40.0, 90.0, time * (0.4 + wind() * 0.5))
		var a := 0.1 * strength * (0.4 + clampf((d - 0.35) * 2.2, 0.0, 1.0))
		ci.draw_texture_rect(sil, box, false, Color(light_col.lerp(glow_col, glow * 0.5), a))
	var shade := clampf(1.0 - strength, 0.0, 1.0) * (0.18 if night < 0.5 else 0.0)
	if shade > 0.01:
		ci.draw_texture_rect(sil, box, false, Color(0.28, 0.32, 0.5, shade * (0.4 + clouds * 0.4)))
	if night > 0.5:
		ci.draw_texture_rect(sil, box, false, Color(0.2, 0.26, 0.5, 0.2 * night))


## The hour's light laid over the walker: warm at golden hour, blue by
## moonlight, with sun dapples sliding over them as they walk.
func tint_over(ci: CanvasItem, tex: Texture2D, at: Vector2, time: float, world_x: float) -> void:
	if tex == null:
		return
	var s := _silhouette(tex)
	if sunny():
		var d := _dapple_at(world_x + 40.0, 90.0, time * (0.4 + wind() * 0.5))
		var a := 0.1 * strength * (0.4 + clampf((d - 0.35) * 2.2, 0.0, 1.0))
		ci.draw_texture(s, at, Color(light_col.lerp(glow_col, glow * 0.5), a))
	var shade := clampf(1.0 - strength, 0.0, 1.0) * (0.18 if night < 0.5 else 0.0)
	if shade > 0.01:
		ci.draw_texture(s, at, Color(0.28, 0.32, 0.5, shade * (0.4 + clouds * 0.4)))
	if night > 0.3:
		ci.draw_texture(s, at, Color(0.2, 0.26, 0.5, 0.2 * night))


## A solid copy of a picture's shape, made once and kept.
func _silhouette(tex: Texture2D) -> Texture2D:
	var key := tex.get_instance_id()
	if _sil.has(key) and _sil[key].src == tex:
		return _sil[key].sil
	var src := tex.get_image()
	if src == null:
		return tex
	src.convert(Image.FORMAT_RGBA8)
	var white := Image.create_empty(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
	white.fill(Color.WHITE)
	var im := Image.create_empty(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
	im.blit_rect_mask(white, src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i.ZERO)
	var t := ImageTexture.create_from_image(im)
	t.set_size_override(Vector2i(tex.get_size()))
	if _sil.size() > 80:
		_sil.clear()
	# the source is kept so a freed picture's id can't be mistaken for it
	_sil[key] = {"src": tex, "sil": t}
	return t


# ------------------------------------------------------------------ wind

## Draws a tree with its crown leaning in the wind: the trunk's foot stays
## put and each strip higher up moves further, so the boughs sway.
func sway_tree(ci: CanvasItem, tex: Texture2D, pos: Vector2, time: float, tall: float) -> void:
	var w := wind()
	var h := tex.get_height()
	var amp := w * tall
	if amp < 0.15:
		ci.draw_texture(tex, pos)
		return
	var step := 6
	var lean := amp * (0.55 + 0.45 * sin(time * 0.9 + pos.x * 0.02)) + sin(time * (1.8 + w) + pos.x) * amp * 0.25
	for y in range(0, h, step):
		var u := 1.0 - float(y) / float(h)
		var off := roundf(lean * u * u)
		var sh := mini(step, h - y)
		ci.draw_texture_rect_region(tex, Rect2(pos.x + off, pos.y + y, tex.get_width(), sh), Rect2(0, y, tex.get_width(), sh))


## How far the wind pushes a crown [param tall] px tall at its top (px),
## for painters that bend a tree themselves (SlacklineRig.draw_tree).
func tree_sway(time: float, x: float, tall: float) -> float:
	var w := wind()
	var amp := w * tall
	if amp < 0.15:
		return 0.0
	return amp * (0.55 + 0.45 * sin(time * 0.9 + x * 0.02)) + sin(time * (1.8 + w) + x) * amp * 0.25


## How far the wind lifts and drops the webbing at [param u] along the line.
func line_wind(u: float, time: float) -> float:
	var w := wind()
	return sin(u * PI) * (sin(time * 1.7 + u * 5.0) * 0.5 + sin(time * 3.1 - u * 9.0) * 0.25) * w * 1.6


# ------------------------------------------------------------- the weather

## Rain, snow, fireflies and drifting motes in front of everything.
func weather(ci: CanvasItem, time: float, ground_y: float) -> void:
	if rain > 0.03:
		_rain(ci, time, ground_y)
	if snow > 0.03:
		_snow(ci, time)
	if rain < 0.05 and snow < 0.05:
		if night > 0.15 and night < 1.01 and not _snowy_season():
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


## Frost on the dirt: dithered white, thick in a snowstorm and in winter.
func _snow_cover(ci: CanvasItem, ground_y: float) -> void:
	var amount := clampf(maxf(snow, 0.35 if _snowy_season() else 0.0), 0.0, 1.0)
	for cy in range(int(ground_y) + 2, int(SCREEN.y), 4):
		for cx in range(0, int(SCREEN.x), 4):
			var v := _dapple_at(float(cx) * 1.7, float(cy) * 2.3, 3.0)
			if v < 0.25 + amount * 0.7:
				ci.draw_rect(Rect2(cx, cy, 4, 4), Color(0.94, 0.97, 1.0, 0.7))


func _snowy_season() -> bool:
	return false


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
## side at dawn and dusk, blue at night, grey and cool under cloud and rain,
## and a soft dark vignette round the edges.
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
	_vignette(ci, 0.2 + night * 0.12 + rain * 0.08)


func _vignette(ci: CanvasItem, a: float) -> void:
	var W := SCREEN.x
	var H := SCREEN.y
	var d := Color(0.03, 0.02, 0.04, a * 0.8)
	var c := Color(d, 0.0)
	var inset := 46.0
	ci.draw_polygon(PackedVector2Array([Vector2(0, H), Vector2(W, H), Vector2(W - inset, H - inset), Vector2(inset, H - inset)]), PackedColorArray([d, d, c, c]))
	ci.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(0, H), Vector2(inset, H - inset), Vector2(inset, inset)]), PackedColorArray([d, d, c, c]))
	ci.draw_polygon(PackedVector2Array([Vector2(W, 0), Vector2(W, H), Vector2(W - inset, H - inset), Vector2(W - inset, inset)]), PackedColorArray([d, d, c, c]))


# --------------------------------------------------------------- headlamp

## After dark, a headlamp: a beam that fans out and fades along the line, a
## pool of light on the webbing and the dirt, and a bright dot. The beam
## points the way the walker faces ([param facing] is 1 or -1).
func headlamp(ci: CanvasItem, head: Vector2, line_y: float, facing: float, time: float) -> void:
	if night < 0.3:
		return
	var n := night
	var warm := Color(1.0, 0.96, 0.75)
	var reach := 58.0
	var ahead := Vector2(head.x + facing * reach, line_y + 5.0)
	var wob := sin(time * 7.0) * 0.4
	var top := Vector2(ahead.x + facing * 6.0, ahead.y - 26.0 + wob)
	var low := Vector2(ahead.x + facing * 10.0, ahead.y + 26.0 + wob)
	var beam := PackedVector2Array([head, top, low])
	ci.draw_polygon(beam, PackedColorArray([Color(warm, 0.28 * n), Color(warm, 0.0), Color(warm, 0.0)]))
	# the nearer, brighter core of it
	var core := PackedVector2Array([head, Vector2(ahead.x, ahead.y - 10.0), Vector2(ahead.x + facing * 4.0, ahead.y + 12.0)])
	ci.draw_polygon(core, PackedColorArray([Color(warm, 0.3 * n), Color(warm, 0.02), Color(warm, 0.02)]))
	_pool(ci, ahead + Vector2(facing * 4.0, 1.0), 26.0, 7.0, Color(warm, 0.34 * n))
	_pool(ci, ahead + Vector2(facing * 4.0, 1.0), 12.0, 3.5, Color(warm, 0.4 * n))
	# the line itself catches the light
	var seg := PackedVector2Array([ahead + Vector2(-20, 0), ahead + Vector2(26, 0)])
	ci.draw_polyline(seg, Color("fff4c0", 0.35 * n), 1.0)
	ci.draw_circle(head + Vector2(0, 0), 5.0, Color(warm, 0.14 * n))
	ci.draw_rect(Rect2(head + Vector2(-1, -1), Vector2(3, 2)), Color("fff4c0"))


## A soft oval of light: bright in the middle, gone at the edge.
func _pool(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array([c])
	var cols := PackedColorArray([col])
	for i in 17:
		var a := float(i) / 16.0 * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		cols.append(Color(col, 0.0))
	ci.draw_polygon(pts, cols)
