class_name WaterSurface
extends Node2D
## Brings the painted rivers, creeks and lakes to life
## (assets/shaders/water_surface.gdshader): the banks, trees, rocks and people
## beside the water are mirrored in it and ripple, open water takes the colour
## of the sky (gold at sunset, deep blue at dusk) and on a clear night it holds
## the stars. One rectangle the size of the view, like CloudShadows, drawn
## just under the cloud shadows so they still slide across the water. The
## region's painted ground says where the water is. Off indoors.
##
## Reading the screen costs a copy of the whole picture, and the shader's
## work is per pixel, so only the parts of the view near painted water are
## drawn (data/park/water_cells.json, made by tools/perf/water_cells.py), and
## nothing at all when no water is in view.

const SHADER := preload("res://assets/shaders/water_surface.gdshader")
const CELLS_PATH := "res://data/park/water_cells.json"

## Ground texture path -> Array of Rect2 (texture pixels) holding water;
## a ground missing from the table is drawn over the whole view.
static var _cells: Dictionary = {}
static var _cells_loaded := false

var _mat: ShaderMaterial
var _view := Rect2()
var _ground: Sprite2D
var _region: Node
var _tint: CanvasModulate
## The current ground's water rectangles (null: not known, draw everywhere).
var _water: Variant = null
## The parts of the view drawn this frame, in world pixels.
var _draw_rects: Array[Rect2] = []
## Copies just the part of the screen the water reads (its rects and the
## banks above them) for the shader, not the whole screen.
var _copy: BackBufferCopy
## How far above the water the shader reads the screen, in world pixels: a
## reflection reaches 30 art pixels below the bank and mirrors as far above
## it, plus the ripples' sway.
const READ_ABOVE := 128.0
const READ_AROUND := 8.0

var _last_hq := -1
var _last_ground_origin := Vector2.INF
var _last_view_origin := Vector2.INF
var _last_view_size := Vector2.INF
var _last_tint := Color(-1, -1, -1, -1)
var _last_hour := -1.0
var _last_weather_id := -1
var _last_season_tint := Color(-1, -1, -1, -1)
var _last_season_amount := -1.0
var _last_season_desat := -1.0
var _last_snow := -1.0
var _last_river_runs := -1


func _ready() -> void:
	# after the camera and LandmarkFraming (10) have placed the view this
	# frame, so reflections read where the screen is now, not a frame behind
	process_priority = 20
	z_index = 14
	z_as_relative = false
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	material = _mat
	visible = false
	_copy = BackBufferCopy.new()
	_copy.copy_mode = BackBufferCopy.COPY_MODE_RECT
	_copy.show_behind_parent = true
	add_child(_copy)


func _process(_delta: float) -> void:
	var hq := LitSprites.active()
	var hq_int := 1 if hq else 0
	if hq_int != _last_hq:
		_last_hq = hq_int
		_mat.set_shader_parameter("high_quality", hq)
	var world := get_parent()
	var region: Node = world.region if world and "region" in world else null
	if region != _region:
		_region = region
		_ground = _find_ground(region)
		_water = null
		_view = Rect2()
		_last_ground_origin = Vector2.INF
		_last_season_amount = -1.0
		_last_river_runs = -1
		if _ground:
			_mat.set_shader_parameter("ground_tex", _ground.texture)
			_mat.set_shader_parameter("ground_size", _ground.texture.get_size())
			_water = water_rects(_ground.texture.resource_path)
	if _ground == null or (region as Region).indoors:
		visible = false
		return
	var xf := get_viewport().get_canvas_transform()
	var scale_k := xf.get_scale()
	var size := get_viewport_rect().size / scale_k
	var origin := -xf.origin / scale_k
	var view := Rect2(origin.floor() - Vector2(4, 4), size.ceil() + Vector2(8, 8))
	if view != _view:
		_view = view
		_draw_rects = _rects_in_view(view)
		_copy.rect = _copy_rect(_draw_rects, view)
		queue_redraw()
	# no water in view: skip the screen copy, palette lookup, and uniform uploads
	visible = not _draw_rects.is_empty()
	if not visible:
		return
	var g_pos := _ground.global_position
	if g_pos != _last_ground_origin:
		_last_ground_origin = g_pos
		_mat.set_shader_parameter("ground_origin", g_pos)
	if origin != _last_view_origin:
		_last_view_origin = origin
		_mat.set_shader_parameter("view_origin", origin)
	if size != _last_view_size:
		_last_view_size = size
		_mat.set_shader_parameter("view_size", size)
	# the season's grade on the ground, so the shader knows bare ground when
	# it sees it (only what stands on the ground is mirrored)
	var grade := _ground.material as ShaderMaterial
	var season_tint: Variant = grade.get_shader_parameter("tint") if grade else null
	var season_amount: Variant = grade.get_shader_parameter("tint_amount") if grade else null
	var season_desat: Variant = grade.get_shader_parameter("desaturate") if grade else null
	var snow: Variant = grade.get_shader_parameter("snow") if grade else null
	var tint_c: Color = season_tint if season_tint is Color else Color.WHITE
	var s_amt := float(season_amount) if season_amount != null else 0.0
	var s_desat := float(season_desat) if season_desat != null else 0.0
	var s_snow := float(snow) if snow != null else 0.0
	if tint_c != _last_season_tint:
		_last_season_tint = tint_c
		_mat.set_shader_parameter("season_tint", Vector3(tint_c.r, tint_c.g, tint_c.b))
	if s_amt != _last_season_amount:
		_last_season_amount = s_amt
		_mat.set_shader_parameter("season_amount", s_amt)
	if s_desat != _last_season_desat:
		_last_season_desat = s_desat
		_mat.set_shader_parameter("season_desaturate", s_desat)
	if s_snow != _last_snow:
		_last_snow = s_snow
		_mat.set_shader_parameter("snow", s_snow)
	var flow: Variant = grade.get_shader_parameter("flow") if grade else null
	var runs := 1 if (flow is Vector2 and flow != Vector2.ZERO) else 0
	if runs != _last_river_runs:
		_last_river_runs = runs
		_mat.set_shader_parameter("river_runs", runs == 1)
	var tint := _tint_color()
	if tint != _last_tint:
		_last_tint = tint
		_mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	# smooth minutes: the clock ticks every ten, which stepped the sky colour
	# and stars in the water at dusk
	var hour := GameClock.smooth_minutes() / 60.0
	var weather := Weather.today()
	var w_key := hash(weather)
	if absf(hour - _last_hour) > 0.0002 or w_key != _last_weather_id:
		_last_hour = hour
		_last_weather_id = w_key
		var pal := ClimbSky.palette(hour)
		var overcast := clampf(maxf(weather.clouds - 0.4, 0.0) / 0.6 + weather.rain + weather.snow, 0.0, 1.0)
		var sky_col: Color = (pal.mid as Color).lerp(pal.low, 0.35)
		sky_col = sky_col.lerp(Color(0.62, 0.66, 0.7), overcast * 0.7)
		_mat.set_shader_parameter("sky", Vector3(sky_col.r, sky_col.g, sky_col.b))
		# The sky shows most in the water at either end of the day.
		_mat.set_shader_parameter("sky_amount", 0.12 + 0.22 * float(pal.glow))
		_mat.set_shader_parameter("clear", 1.0 - overcast)
		_mat.set_shader_parameter("daylight", Sun.daylight(hour))
		var sun: Color = pal.sun
		_mat.set_shader_parameter("sun", Vector3(sun.r, sun.g, sun.b))
		_mat.set_shader_parameter("glow", float(pal.glow))
		var night := clampf(1.0 - absf(fposmod(hour + 12.0, 24.0) - 12.0) / 7.0, 0.0, 1.0)
		_mat.set_shader_parameter("stars", clampf(night * 1.6 - 0.3, 0.0, 1.0) * (1.0 - overcast))


func _draw() -> void:
	for rect in _draw_rects:
		draw_rect(rect, Color.WHITE)


## The parts of [param view] (world pixels) to draw: where the ground has
## water, or all of it if that isn't known.
## The part of [param view] the shader reads for [param rects].
static func _copy_rect(rects: Array[Rect2], view: Rect2) -> Rect2:
	if rects.is_empty():
		return Rect2()
	var box := rects[0]
	for rect in rects:
		box = box.merge(rect)
	box = box.grow_individual(READ_AROUND, READ_ABOVE, READ_AROUND, READ_AROUND)
	return box.intersection(view)


func _rects_in_view(view: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _water == null:
		out.append(view)
		return out
	var at := _ground.global_position
	for cell: Rect2 in _water:
		var rect := Rect2(cell.position + at, cell.size).intersection(view)
		if rect.has_area():
			out.append(rect)
	return out


## Where the ground at [param path] has water, as rectangles in its pixels,
## or null if the table doesn't know that ground.
static func water_rects(path: String) -> Variant:
	if not _cells_loaded:
		_cells_loaded = true
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CELLS_PATH))
		if data is Dictionary and data.get("grounds") is Dictionary:
			for key: String in data.grounds:
				var rects: Array[Rect2] = []
				for r: Array in data.grounds[key]:
					rects.append(Rect2(r[0], r[1], r[2], r[3]))
				_cells[key] = rects
	return _cells.get(path, null)


## The region's painted ground, or null if it has none.
static func _find_ground(region: Node) -> Sprite2D:
	if region == null or not region is Region:
		return null
	for ground_name in ["GroundArt", "GroundPainting"]:
		var ground := region.get_node_or_null(ground_name) as Sprite2D
		if ground and ground.texture and not ground.centered:
			return ground
	return null


func _tint_color() -> Color:
	if _tint == null:
		_tint = get_parent().get_node_or_null("DayNight") as CanvasModulate
	if _tint == null or not _tint.visible:
		return Color.WHITE
	return _tint.color
