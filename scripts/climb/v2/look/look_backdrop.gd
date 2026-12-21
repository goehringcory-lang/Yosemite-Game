class_name LookBackdrop
extends Node2D
## What you see past the arete (thread 10): the sky for the hour, stars at
## night, a couple of clouds, and the route's real skyline and the valley
## floor far below (ClimbLandscape), whose layers sink at different speeds
## as you climb, so height feels like height. Fixed to the screen: the look
## gives it the inverse of the camera's transform each frame (top_level
## would draw it over the wall); the wall draws over it.
##
## The country is the vistas' own (VistaArt, by way of ClimbLandscape's "rich"
## profiles): towering cloud, forested ridges with haze at their feet, and a
## floor of thousands of crowns that opens out below you as you rise, with the
## pines you started among dropping out of sight. Painted on worker threads.
##
## The country is painted once, in midday light, and lit as it's drawn with the
## same light as the wall (LookLight): the ridges keep the sun longest, the
## valley floor loses it first, everything goes blue at night and grey under a
## storm. Only the sky is painted again as the hour and the weather move on, and
## the new one fades in over the old. Clouds drift across it with the wind, and
## mist lies between the ridges on damp mornings and in the rain.

const Light := preload("res://scripts/climb/v2/look/look_light.gd")
## The art is painted on the 480 x 270 menu grid and drawn doubled.
const GRID := 2.0
## Repaint the sky after the clock has moved this many hours.
const REPAINT_HOURS := 0.25
## ...or the cloud cover by this much.
const REPAINT_COVER := 0.12
## Seconds a new sky takes to fade in.
const FADE := 1.2
## Hours a day the sun is on each layer, far ridge to near pines: [from, to].
const LAYER_SUN := [[6.1, 19.5], [6.6, 19.2], [7.6, 18.3], [8.4, 17.6], [8.4, 17.6]]
const DRIFTING := 3
const MIST_W := 240
const MIST_H := 34
## The sky picture's size, and where its top sits above the screen's, so its
## horizon (VistaArt.HORIZON) stands behind the far ridge.
const SKY_H := 342
const SKY_TOP := -72

var screen_size := Vector2(960, 540)
## 0 at the foot of the route .. 1 fully exposed: how far the layers sink.
var height := 0.0
var hour := 12.0
## Everything left of this (screen pixels) is hidden behind the rock, so it
## isn't drawn (see LookLive._rock_covers).
var hidden_to := 0.0:
	set(value):
		if value == hidden_to:
			return
		hidden_to = value
		var item := get_canvas_item()
		RenderingServer.canvas_item_set_custom_rect(item, value > 0.0, Rect2(value, 0, screen_size.x - value, screen_size.y))
		RenderingServer.canvas_item_set_clip(item, value > 0.0)

var _profile := {}
var _seed := 0
var _sky: ImageTexture
var _layers: Array[Dictionary] = []
var _old_sky: ImageTexture
var _fade := 1.0
var _painted_hour := -99.0
var _painted_cover := -1.0
var _clouds: Array[Texture2D] = []
var _drift := 0.0
var _mist: ImageTexture
var _flash := 0.0
## The seed of the lightning bolt showing with the flash (-1 none).
var bolt := -1
var _task := -1
var _built := {}
var _season := VistaArt.SUMMER
var _boulder := false
var _time := 0.0
## What the sky is doing (LookWeather.at) and how hard the wind blows, 0..1.
var weather := LookWeather.CLEAR
var wind := 0.0


## Starts painting for [param route_id] at [param p_hour] in [param season]
## (GameClock.Season). [param boulder] stands you on the forest floor
## (LookWoods) instead of on a cliff above the Valley.
func setup(route_id: String, p_hour: float, season := VistaArt.SUMMER, boulder := false) -> void:
	_boulder = boulder
	_profile = ClimbProfiles.get_profile(route_id) if route_id != "" else {}
	_seed = hash(route_id)
	_season = season
	hour = p_hour
	# Something to look at until the real sky is ready.
	_sky = ImageTexture.create_from_image(_plain_sky(ClimbSky.palette(hour)))
	_mist = ImageTexture.create_from_image(_mist_picture())
	_paint(true)


## A strip of mist that joins up end to end: thick along its foot, torn into
## wisps on top, in three dithered steps.
static func _mist_picture() -> Image:
	var im := Image.create_empty(MIST_W, MIST_H, false, Image.FORMAT_RGBA8)
	for y in MIST_H:
		for x in MIST_W:
			var a := TAU * x / MIST_W
			var top := 13.0 + 5.0 * sin(a * 2.0 + 1.0) + 3.5 * sin(a * 5.0 + 0.4) + 2.0 * sin(a * 11.0)
			var body := clampf((y - top) / 9.0, 0.0, 1.0) * clampf((MIST_H - y) / 11.0, 0.0, 1.0)
			var n: float = (ClimbSky.BAYER[y & 3][x & 3] + 0.5) / 16.0
			var step := clampf(floorf(body * 4.0 + n) / 4.0, 0.0, 1.0)
			if step > 0.0:
				im.set_pixel(x, y, Color(1, 1, 1, step * 0.8))
	return im


## The palette of the sky at hour [param h] under [param air] (LookWeather): the
## hour's own, greyed as the cloud closes in, slate when it's a thunderstorm.
static func sky_palette(h: float, air: Dictionary, season := VistaArt.SUMMER) -> Dictionary:
	var pal := VistaArt.enrich(ClimbSky.palette(h), season)
	var lid := smoothstep(0.35, 0.95, float(air.cover))
	if lid <= 0.0:
		return pal
	var bright := (Light.at(h, 1.0).shade as Color).get_luminance()
	var storm := maxf(float(air.storm), float(air.rain) * 0.5) * (1.0 - float(air.snow))
	var dim := lerpf(1.12, 0.74, storm)
	var greys := {"top": Color(0.56, 0.61, 0.7), "mid": Color(0.7, 0.75, 0.82), "low": Color(0.88, 0.91, 0.94)}
	for key: String in greys:
		var g: Color = greys[key]
		var k := bright * dim * 1.35
		pal[key] = (pal[key] as Color).lerp(Color(g.r * k, g.g * k, g.b * k).clamp(), lid)
	pal["glow"] = float(pal.get("glow", 0.0)) * (1.0 - lid * 0.9)
	pal["sun"] = (pal.sun as Color).lerp(pal.low, lid)
	return pal


## Low cloud across the whole sky, thicker with [param lid] (0..1): long flat
## rafts of it, dark bellies and paler tops, thinning toward the horizon.
static func _lid(im: Image, pal: Dictionary, lid: float, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var top: Color = (pal.top as Color).darkened(0.16)
	var mid: Color = pal.mid
	var bottom := VistaArt.HORIZON - 34
	var rows := 9
	for i in rows:
		var t := i / float(rows - 1)
		var x := rng.randi_range(-120, 0)
		while x < im.get_width() + 80:
			var long := int(rng.randf_range(34.0, 78.0) * lerpf(1.35, 0.7, t))
			if rng.randf() < lid * 1.15 - 0.1:
				var y := int(lerpf(66.0, bottom, t)) + rng.randi_range(-9, 9)
				var body := top.lerp(mid, clampf(t * 0.8 + rng.randf_range(-0.2, 0.25), 0.0, 1.0))
				# Heaped rolls on one dark, ragged belly.
				for k in rng.randi_range(3, 6):
					var u := rng.randf_range(-0.8, 0.8)
					var fat := maxi(int(lerpf(22.0, 5.0, t) * rng.randf_range(0.5, 1.0) * (1.0 - absf(u) * 0.5)), 2)
					VistaArt._ell(im, x + int(u * long), y - fat / 3, int(fat * 2.1), fat, body.lightened(rng.randf_range(0.0, 0.07)), y + fat / 3)
				VistaArt._ell(im, x, y + 2, long, maxi(int(lerpf(6.0, 2.0, t)), 1), body.darkened(0.05))
			x += int(long * rng.randf_range(0.6, 1.1))


## A bare gradient at the sky picture's size.
static func _plain_sky(pal: Dictionary) -> Image:
	var im := Image.create_empty(1, SKY_H, false, Image.FORMAT_RGBA8)
	for y in SKY_H:
		im.set_pixel(0, y, (pal.top as Color).lerp(pal.low, clampf((y + SKY_TOP) / 200.0, 0.0, 1.0)))
	return im


## Where the sun stands in the sky picture at hour [param h]: behind the wall
## in the morning, when the light on the rock comes from the left, and out past
## the arete by late afternoon, when it comes from the right (LookLive.sun_at).
static func sun_spot(h: float) -> Vector2i:
	var t := clampf((fposmod(h, 24.0) - 5.5) / 15.0, 0.0, 1.0)
	return Vector2i(int(lerpf(150, 466, t)), int(156 - sin(t * PI) * 118) - SKY_TOP)


## Where the moon stands: it comes up past the arete at dusk, is highest at
## one in the morning, and goes down before the sun rises.
static func moon_spot(h: float) -> Vector2i:
	var t := clampf((fposmod(h + 5.0, 24.0) - 0.5) / 11.0, 0.0, 1.0)
	return Vector2i(int(lerpf(462, 436, t)), int(176 - sin(t * PI) * 76))


func _paint(with_land: bool) -> void:
	if _task >= 0:
		return
	var season := _season
	var air := weather
	var pal := sky_palette(hour, air, season)
	_painted_hour = hour
	_painted_cover = float(air.cover)
	var profile := _profile.duplicate(true)
	profile["rich"] = true
	var seed_value := _seed
	var sun := sun_spot(hour)
	var woods := _boulder
	var built := {}
	_built = built
	_task = WorkerThreadPool.add_task(func() -> void:
		var cover := float(air.cover)
		var lid := smoothstep(0.4, 0.95, cover)
		# Under a lid of cloud there's no sun, moon or star to see.
		if lid > 0.6:
			sun = Vector2i(-2000, sun.y)
			pal["night"] = false
		var sky := VistaArt.sky(pal, 480, SKY_H, sun, moon_spot(hour), clampf(cover, 0.1, 1.0), seed_value, 0)
		if lid > 0.0:
			_lid(sky, pal, lid, seed_value + 5)
		built["sky"] = sky
		var clouds: Array = []
		for i in DRIFTING:
			clouds.append(VistaArt.cloud(pal, seed_value + 40 + i))
		built["clouds"] = clouds
		if not with_land:
			return
		var noon := VistaArt.enrich(ClimbSky.palette(12.0), season)
		var painted: Array[Dictionary] = LookWoods.build(noon, seed_value) if woods else ClimbLandscape.build(profile, noon, seed_value, ClimbLandscape.SCREEN.x, true).layers
		var layers: Array[Dictionary] = []
		for layer: Dictionary in painted:
			var entry := layer.duplicate()
			var im: Image = layer.image
			entry["size"] = Vector2(im.get_size())
			# Twice as fine, its steps smoothed: nearer the wall's own grain.
			entry["tex"] = ImageTexture.create_from_image(ClimbHiRes.scale2x(im, {}, false))
			entry.erase("image")
			layers.append(entry)
		built["layers"] = layers)


## Each frame from the look.
func frame(delta: float, p_hour: float, p_height: float, p_flash := 0.0) -> void:
	_time += delta
	_drift += delta * (0.5 + 3.5 * wind)
	# Hours are flying by (a night on the wall): fade as fast as they go.
	var rush := clampf(absf(fposmod(p_hour - hour + 12.0, 24.0) - 12.0) / maxf(delta, 0.001) / 0.2, 1.0, 3.0)
	_fade = minf(_fade + delta / FADE * rush, 1.0)
	_flash = p_flash
	hour = p_hour
	height = p_height
	if _task < 0 and _fade >= 1.0 and (absf(hour - _painted_hour) >= REPAINT_HOURS or absf(float(weather.cover) - _painted_cover) >= REPAINT_COVER):
		_paint(false)
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		_take()
	queue_redraw()


## Waits for the painting task and puts its pictures up.
func _take() -> void:
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	if _built.has("sky"):
		# The first real sky just appears; later ones fade in over the last.
		_old_sky = _sky if not _layers.is_empty() else null
		_fade = 0.0 if _old_sky else 1.0
		_sky = ImageTexture.create_from_image(_built.sky)
	if _built.has("clouds"):
		_clouds.clear()
		for im: Image in _built.clouds:
			_clouds.append(ImageTexture.create_from_image(im))
	if _built.has("layers"):
		_layers = _built.layers


## Waits for the landscape (tests and still shots).
func finish_painting() -> void:
	if _task >= 0:
		_take()
	if absf(hour - _painted_hour) >= REPAINT_HOURS or absf(float(weather.cover) - _painted_cover) >= REPAINT_COVER:
		_paint(false)
		_take()
	_fade = 1.0


## Draws the current painted sky, stars and mountain layers into [param rect]
## on [param canvas] (used by the route card postcard and the summit vista).
func draw_into(canvas: CanvasItem, rect: Rect2, at_height := 0.0) -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		_take()
	canvas.draw_set_transform(rect.position, 0.0, Vector2(rect.size.x / 480.0, rect.size.y / 270.0))
	_draw_view(canvas, at_height, false)
	canvas.draw_set_transform(Vector2.ZERO)


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _draw() -> void:
	var sx := screen_size.x / 480.0 if screen_size.x > 0.0 else GRID
	var sy := screen_size.y / 270.0 if screen_size.y > 0.0 else GRID
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, sy))
	_draw_view(self, height, true)
	draw_set_transform(Vector2.ZERO)


## The sky and every layer on the 480 x 270 grid, seen from [param at_height].
## [param trees] adds the pines at the foot of the wall.
func _draw_view(canvas: CanvasItem, at_height: float, trees: bool) -> void:
	var sky_at := Rect2(0, SKY_TOP, 480, SKY_H)
	var glare := Color(1, 1, 1).lerp(Color(1.7, 1.75, 1.9), _flash)
	if _old_sky and _fade < 1.0:
		canvas.draw_texture_rect(_old_sky, sky_at, false, glare)
	if _sky:
		canvas.draw_texture_rect(_sky, sky_at, false, Color(glare, _fade))
	var cover := float(weather.cover)
	NightSky.draw(canvas, _time, ClimbSky.stars(ClimbSky.palette(hour)) * (1.0 - smoothstep(0.3, 0.8, cover)))
	for i in _clouds.size():
		var there := smoothstep(0.1 + i * 0.12, 0.2 + i * 0.12, cover) * (1.0 - smoothstep(0.75, 0.95, cover))
		if there > 0.0:
			var tex := _clouds[i]
			var span := 480.0 + tex.get_width() * 2.0
			var x := fposmod(150.0 + i * 210.0 - _drift * (1.0 + i * 0.35), span) - tex.get_width()
			canvas.draw_texture_rect(tex, Rect2(Vector2(roundf(x * 2.0) / 2.0, 52 + i * 27 + height * 5.0), tex.get_size()), false, Color(glare, there * _fade if _old_sky == null else there))
	if _flash > 0.25 and bolt >= 0:
		_draw_bolt(canvas)
	var now := Light.at(hour, cover)
	var mist := float(weather.mist)
	var murk := maxf(float(weather.rain), float(weather.snow))
	for i in _layers.size():
		var layer := _layers[i]
		if not trees and layer.get("foreground", false):
			continue
		var at := ClimbLandscape.layer_rect(layer, layer.size, at_height)
		# The woods round a boulder stand as near as the valley's own trees.
		var near := i + (2 if _boulder else 0)
		canvas.draw_texture_rect(layer.tex, at, false, _layer_light(near, now, murk))
		for door: Vector2 in layer.get("doors", []):
			_draw_lantern(canvas, at.position + door * at.size / (layer.size as Vector2))
		if mist > 0.02 and i < _layers.size() - 1:
			_draw_mist(canvas, near, at_height * float(layer.sink), mist, now)


## The light on layer [param i] (0 the far ridge): the sun leaves the valley
## floor first and the high ridges last, and falling rain or snow pales the
## far ones into the sky.
func _layer_light(i: int, now: Dictionary, murk: float) -> Color:
	var span: Array = LAYER_SUN[mini(i, LAYER_SUN.size() - 1)]
	var h := fposmod(hour, 24.0)
	var lit := smoothstep(float(span[0]) - 0.5, float(span[0]) + 0.5, h) * (1.0 - smoothstep(float(span[1]) - 0.5, float(span[1]) + 0.5, h))
	var c := (now.shade as Color).lerp(now.sun, lit * float(now.direct))
	c = c.lerp(Color(1.3, 1.35, 1.5), _flash * 0.5)
	c.a = 1.0 - murk * [0.62, 0.45, 0.34, 0.2, 0.0][mini(i, 4)]
	return c


## A lantern left on inside a tent whose door stands at [param foot].
func _draw_lantern(canvas: CanvasItem, foot: Vector2) -> void:
	var h := fposmod(hour, 24.0)
	var on := maxf(smoothstep(18.8, 19.8, h), 1.0 - smoothstep(5.0, 6.0, h))
	if on <= 0.0:
		return
	for k in 6:
		canvas.draw_rect(Rect2(foot.x - (k + 1) / 2, foot.y - 6 + k, k + 1, 1), Color(0.95, 0.81, 0.42, on))
	canvas.draw_rect(Rect2(foot.x - 9, foot.y - 8, 19, 8), Color(1.0, 0.62, 0.25, 0.16 * on))
	canvas.draw_rect(Rect2(foot.x - 7, foot.y, 15, 3), Color(1.0, 0.7, 0.35, 0.22 * on))


## A stroke of lightning beyond the far ridge, forked once.
func _draw_bolt(canvas: CanvasItem) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = bolt
	var at := Vector2(rng.randf_range(400.0, 465.0), 20.0)
	var fork := rng.randi_range(4, 7)
	var side := Vector2.ZERO
	var col := Color(0.93, 0.94, 1.0, clampf(_flash * 1.6, 0.0, 0.95))
	for i in 13:
		var next := at + Vector2(rng.randf_range(-7.0, 7.0), rng.randf_range(6.0, 11.0))
		canvas.draw_line(at.round(), next.round(), col, 1.5)
		if i == fork:
			side = at
		if side != Vector2.ZERO and i < fork + 5:
			var out := side + Vector2(rng.randf_range(2.0, 7.0), rng.randf_range(4.0, 8.0))
			canvas.draw_line(side.round(), out.round(), Color(col, col.a * 0.6), 1.0)
			side = out
		at = next


## Mist lying at the foot of layer [param i], sliding slowly along.
func _draw_mist(canvas: CanvasItem, i: int, sunk: float, amount: float, now: Dictionary) -> void:
	if _mist == null:
		return
	var y: float = [118.0, 128.0, 142.0, 176.0][mini(i, 3)] + sunk
	var col := (now.shade as Color).lerp(now.sun, float(now.direct) * 0.5).lerp(Color.WHITE, 0.25)
	col.a = amount * [0.75, 0.8, 0.7, 0.35][mini(i, 3)]
	var scale := 1.0 + i * 0.35
	var w := MIST_W * scale
	var x := -fposmod(_drift * (0.6 + i * 0.5) + i * 71.0, w)
	while x < 480.0:
		canvas.draw_texture_rect(_mist, Rect2(x, y, w, MIST_H * scale), false, col)
		x += w
