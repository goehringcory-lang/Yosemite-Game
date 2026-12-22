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
## pines you started among dropping out of sight. Painted on worker threads
## when the climb starts and again when the light has moved on, so nothing
## hitches mid-climb.

## The art is painted on the 480 x 270 menu grid and drawn doubled.
const GRID := 2.0
## Repaint the sky after the clock has moved this many hours.
const REPAINT_HOURS := 0.25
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
var _painted_hour := -99.0
var _painted_band := -1
var _task := -1
var _built := {}
var _season := VistaArt.SUMMER
var _boulder := false
var _time := 0.0


static func _light_band(h: float) -> int:
	var t := fposmod(h, 24.0)
	if t < 5.5 or t >= 20.5:
		return 0
	if t < 7.5:
		return 1
	if t < 10.0:
		return 2
	if t < 16.0:
		return 3
	if t < 18.5:
		return 4
	return 5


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
	_paint(true)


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


func _paint(with_land: bool) -> void:
	if _task >= 0:
		return
	var pal := VistaArt.enrich(ClimbSky.palette(hour), _season)
	_painted_hour = hour
	if with_land:
		_painted_band = _light_band(hour)
	var profile := _profile.duplicate(true)
	profile["rich"] = true
	var seed_value := _seed
	var sun := sun_spot(hour)
	var woods := _boulder
	var built := {}
	_built = built
	_task = WorkerThreadPool.add_task(func() -> void:
		built["sky"] = ImageTexture.create_from_image(VistaArt.sky(pal, 480, SKY_H, sun, Vector2i(410, 46 - SKY_TOP), 0.25, seed_value, 0))
		if not with_land:
			return
		var painted: Array[Dictionary] = LookWoods.build(pal, seed_value) if woods else ClimbLandscape.build(profile, pal, seed_value, ClimbLandscape.SCREEN.x, true).layers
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
func frame(delta: float, p_hour: float, p_height: float) -> void:
	_time += delta
	hour = p_hour
	height = p_height
	var band := _light_band(hour)
	if band != _painted_band and _task < 0:
		_paint(true)
	elif absf(hour - _painted_hour) >= REPAINT_HOURS and _task < 0:
		_paint(false)
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		_take()
	queue_redraw()


## Waits for the painting task and puts its pictures up.
func _take() -> void:
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	if _built.has("sky"):
		_sky = _built.sky
	if _built.has("layers"):
		_layers = _built.layers


## Waits for the landscape (tests and still shots).
func finish_painting() -> void:
	if _task >= 0:
		_take()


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
	if _sky:
		canvas.draw_texture_rect(_sky, Rect2(0, SKY_TOP, 480, SKY_H), false)
	NightSky.draw(canvas, _time, ClimbSky.stars(ClimbSky.palette(hour)))
	for layer: Dictionary in _layers:
		if trees or not layer.get("foreground", false):
			canvas.draw_texture_rect(layer.tex, ClimbLandscape.layer_rect(layer, layer.size, at_height), false)
