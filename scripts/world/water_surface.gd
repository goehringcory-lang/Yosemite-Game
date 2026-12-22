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

const Terrain := preload("res://scripts/world/terrain.gd")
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
## The part of the world the shader reads this frame (see _copy_rect).
var _copy_world := Rect2()
## How far above the water the shader reads the screen, in world pixels: a
## reflection reaches 30 art pixels below the bank and mirrors as far above
## it, plus the ripples' sway.
const READ_ABOVE := 128.0
const READ_AROUND := 8.0
## How strongly the sky's clouds show in still water, and in a running river.
const CLOUDS_LAKE := 0.42
const CLOUDS_RIVER := 0.16
var _clouds: CloudShadows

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
var _last_ice := -1.0
var _last_ice_key := -1
var _last_run_key := -1
## Which way the region's streams run (WaterFlow.build), or null.
var _flow: Variant = null

## The surface drawing now, for [method ripple].
static var _current: WaterSurface
## Rings spreading on the water: [where (world px), age (s), strength].
var _rings: Array = []
const MAX_RINGS := 8
var _wade_wait := 0.0
var _rings_shown := 0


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
	_current = self


func _exit_tree() -> void:
	if _current == self:
		_current = null


## Starts a ring spreading on the water at [param at] (global position),
## [param strength] 0..1 (a fly landing ~0.4, a fish thrown out 1). Nothing
## if no water is drawn there; the shader only draws it on water.
static func ripple(at: Vector2, strength := 0.5) -> void:
	if _current == null or not is_instance_valid(_current):
		return
	var rings := _current._rings
	if rings.size() >= MAX_RINGS:
		rings.pop_front()
	rings.append([at, 0.0, clampf(strength, 0.05, 1.0)])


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
		_last_ice_key = -1
		_last_run_key = -1
		_rings.clear()
		_flow = null
		if _ground:
			_mat.set_shader_parameter("ground_tex", _ground.texture)
			_mat.set_shader_parameter("ground_size", _ground.texture.get_size())
			_water = water_rects(_ground.texture.resource_path)
			_set_flow(region as Region)
	# rings keep spreading (and going) while no water is in view
	_update_rings(_delta)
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
		_copy_world = _copy_rect(_draw_rects, view)
		queue_redraw()
	# The renderer takes a BackBufferCopy's rect as pixels of the picture it
	# is drawing, not as world pixels: handed the world rect, it copied the
	# wrong part of the screen, and the water outside that part read a stale
	# picture (a box of rippling water in a still lake). So the rect goes
	# over in screen pixels, wherever the camera is this frame.
	var copy_px := (get_viewport().get_final_transform() * xf * _copy_world).grow(2.0)
	copy_px = Rect2(copy_px.position.floor(), copy_px.size.ceil() + Vector2.ONE)
	if copy_px != _copy.rect:
		_copy.rect = copy_px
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
	# the lake's ice, from the date and how high it lies; rivers never freeze
	var ice_key := hash([GameClock.season, GameClock.day, _region.get_instance_id()])
	if ice_key != _last_ice_key:
		_last_ice_key = ice_key
		var reg := region as Region
		# (a lake lying still in a running river's region freezes: still_zone)
		var still: Array[Rect2] = []
		if reg:
			still = RiverFlow.still_zones(reg.region_id)
		_mat.set_shader_parameter("still_count", still.size() if runs == 1 else 0)
		if runs == 1 and not still.is_empty():
			var rects := PackedVector4Array()
			for r: Rect2 in still:
				rects.append(Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
			rects.resize(4)
			_mat.set_shader_parameter("still_zone", rects)
		var frozen := 0.0 if runs == 1 and still.is_empty() else Seasons.ice_cover(-1, -1, reg.region_id, reg.hub_id)
		if frozen != _last_ice:
			_last_ice = frozen
			_mat.set_shader_parameter("ice", frozen)
		_mat.set_shader_parameter("bank_ice", Seasons.shore_ice(reg.region_id, reg.hub_id))
	var run_key := hash([GameClock.season, GameClock.day])
	if run_key != _last_run_key:
		_last_run_key = run_key
		_mat.set_shader_parameter("run_flow", Seasons.snowmelt(-1, -1))
	var tint := _tint_color()
	if tint != _last_tint:
		_last_tint = tint
		_mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	# smooth minutes: the clock ticks every ten, which stepped the sky colour
	# and stars in the water at dusk
	var hour := GameClock.smooth_minutes() / 60.0
	var weather := Weather.today()
	# the date too: the same hour on another day has another sun and moon
	var w_key := hash([weather, GameClock.season, GameClock.day])
	if absf(hour - _last_hour) > 0.0002 or w_key != _last_weather_id:
		_last_hour = hour
		_last_weather_id = w_key
		# the sky's colours by the sun, not the clock: ClimbSky's day runs
		# sunrise 6:12 to sunset 7:12 PM, and the season stretches the real
		# day over it (as DayNight does), so the water turns gold when the
		# light does, at 5 PM in winter and after 8 in summer
		var pal := ClimbSky.palette(Sun.gradient_progress() * 24.0)
		var storm := maxf(Storm.rain(), Storm.snow())
		var overcast := clampf(maxf(Weather.clouds_now() - 0.4, 0.0) / 0.6 + storm, 0.0, 1.0)
		var sky_col: Color = (pal.mid as Color).lerp(pal.low, 0.35)
		sky_col = sky_col.lerp(Color(0.62, 0.66, 0.7), overcast * 0.7)
		_mat.set_shader_parameter("sky", Vector3(sky_col.r, sky_col.g, sky_col.b))
		# The sky shows most in the water at either end of the day.
		var glow := float(pal.glow)
		_mat.set_shader_parameter("sky_amount", 0.12 + 0.22 * glow)
		_mat.set_shader_parameter("clear", 1.0 - overcast)
		var daylight := Sun.daylight()
		_mat.set_shader_parameter("daylight", daylight)
		var sun: Color = pal.sun
		_mat.set_shader_parameter("sun", Vector3(sun.r, sun.g, sun.b))
		_mat.set_shader_parameter("glow", glow)
		var night := Sun.night()
		_mat.set_shader_parameter("stars", clampf(night * 1.6 - 0.3, 0.0, 1.0) * (1.0 - overcast))
		_mat.set_shader_parameter("moon", night * Sun.moon() * (1.0 - overcast))
		_mat.set_shader_parameter("rain", Storm.rain())
		_mat.set_shader_parameter("rises", rise_rate(GameClock.smooth_minutes() / 60.0, GameClock.season, Storm.rain()))
		# Clouds mirrored in the open water: white by day, lit rose and gold
		# from below at either end of it, and by the moon after dark. None
		# under a full overcast (the water is already its grey).
		var cover := cloud_cover(weather, region as Region)
		var lit_cloud := Color(0.95, 0.97, 1.0).lerp(Color(1.0, 0.74, 0.58), glow)
		var night_cloud := Color(0.5, 0.56, 0.7)
		var cloud_col := night_cloud.lerp(lit_cloud, daylight)
		_mat.set_shader_parameter("cloud_color", Vector3(cloud_col.r, cloud_col.g, cloud_col.b))
		_mat.set_shader_parameter("cloud_cover", cover)
		var show := lerpf(0.3 * Sun.moon(), 1.0, daylight) * (1.0 - overcast)
		_mat.set_shader_parameter("cloud_amount", (CLOUDS_RIVER if runs == 1 else CLOUDS_LAKE) * show if cover > 0.02 else 0.0)
	if _clouds == null:
		_clouds = world.get_node_or_null("CloudShadows") as CloudShadows
	if _clouds:
		_mat.set_shader_parameter("cloud_drift", _clouds.drift())


## How often fish rise on open water (0..1) at [param hour]: an evening and
## a morning hatch, a few through the day, hardly any in the dark or in
## winter, and fewer in rain (its own rings fill the water).
static func rise_rate(hour: float, season: int, rain: float) -> float:
	var dawn := 1.0 - smoothstep(0.0, 1.8, absf(hour - 7.0))
	var dusk := 1.0 - smoothstep(0.0, 1.8, absf(hour - 19.5))
	var day := 0.25 if hour > 6.0 and hour < 21.0 else 0.04
	var rate := maxf(day, maxf(dawn, dusk))
	if season == 3:
		rate *= 0.2
	return rate * (1.0 - 0.6 * rain)


## Reads which way the region's streams run (WaterFlow) and adds their
## white water to the parts of the view drawn.
func _set_flow(region: Region) -> void:
	var runs_own: bool = region.has_meta("water_flow") or RiverFlow.RIVERS.has(region.region_id)
	_flow = null if runs_own else WaterFlow.build(region)
	_mat.set_shader_parameter("has_flow", _flow != null)
	if _flow == null:
		return
	var tex: ImageTexture = _flow.tex
	_mat.set_shader_parameter("flow_tex", tex)
	_mat.set_shader_parameter("flow_size", Vector2(tex.get_size()) * WaterFlow.CELL)
	if _water != null:
		# the streams' white water, where the painted water's cells don't
		# already cover it (drawn twice, it cost twice)
		var all: Array[Rect2] = (_water as Array[Rect2]).duplicate()
		all.append_array(WaterFlow.rects(_flow.cells, _water as Array[Rect2]))
		_water = all


## Ages the rings on the water, starts the ones where the player wades a
## creek, and hands the live ones to the shader.
func _update_rings(delta: float) -> void:
	_wade(delta)
	var i := 0
	while i < _rings.size():
		_rings[i][1] += delta
		if _rings[i][1] > 0.8 + 0.8 * float(_rings[i][2]):
			_rings.remove_at(i)
		else:
			i += 1
	if _rings.is_empty() and _rings_shown == 0:
		return
	var arr := PackedVector4Array()
	for r: Array in _rings:
		var at: Vector2 = r[0]
		arr.append(Vector4(at.x, at.y, r[1], r[2]))
	while arr.size() < MAX_RINGS:
		arr.append(Vector4.ZERO)
	_mat.set_shader_parameter("ripples", arr)
	_mat.set_shader_parameter("ripple_count", _rings.size())
	_rings_shown = _rings.size()


## Wading a creek: rings round the player's feet, quick while they walk
## through it and slow while they stand in it.
func _wade(delta: float) -> void:
	_wade_wait -= delta
	if _wade_wait > 0.0:
		return
	var world := get_parent()
	var player: Node2D = world.player if world and "player" in world else null
	var forage: ForageSpawner = world.forage if world and "forage" in world else null
	if player == null or forage == null or forage.ground == null:
		_wade_wait = 0.5
		return
	var ground := forage.ground
	var cell := ground.local_to_map(ground.to_local(player.global_position))
	var wading := ground.get_cell_source_id(cell) == ForageSpawner.SOURCE_TERRAIN and ground.get_cell_atlas_coords(cell).y == Terrain.CREEK
	if not wading:
		_wade_wait = 0.25
		return
	var moving := "velocity" in player and (player.velocity as Vector2).length() > 5.0
	ripple(player.global_position + Vector2(0, -1), 0.35 if moving else 0.25)
	_wade_wait = 0.35 if moving else 1.2


## How much of the sky the clouds cover over [param region], as CloudShadows
## draws their shadows (the high country's afternoon build included).
static func cloud_cover(weather: Dictionary, region: Region) -> float:
	var clouds := Weather.clouds_now()
	if region and HighCountry.is_high(region.region_id) and clouds < 1.0:
		clouds = lerpf(clouds, 0.72, HighCountry.cloud_build())
	return clampf(clouds, 0.0, 0.75)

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
