class_name VistaPicture
extends ColorRect
## A view painted from the real Yosemite, lit for the hour.
##
## tools/vistas/bake.py draws each viewer's and vista's view from where it
## really stands (the park's lidar for the shape of the land, the land cover
## map for what grows on it, the run of the water for rivers and falls) and
## writes it to assets/vistas/<id>/ in flat light. This shows one: the
## shader (assets/shaders/vista_picture.gdshader) puts the hour's sun and sky on it,
## the season's snow and the weather's cloud, and the camera says which
## part of the panorama is on screen.
##
##   var pic := VistaPicture.new()
##   pic.size = Vector2(480, 270)
##   pic.show_view("glacier_point")
##   pic.set_light(GameClock.minutes / 60.0, GameClock.season, Weather.today())
##   pic.set_camera(Vector2(-400, -60), 1.0)   # the panorama's top left, in this rect's pixels

const SHADER := preload("res://assets/shaders/vista_picture.gdshader")
const DIR := "res://assets/vistas/"
## A panorama pixel (the game's art pixel) is this many texels of the bake.
const TEXELS := 2.0

## The hours' light: sun weights (dawn, morning, afternoon, dusk), the
## sun's colour, the sky's light, the haze, and the sky from top to horizon.
## (The same table as tools/vistas/look.py.)
const KEYS := [
	[0.0, [0, 0, 0.5, 0], [0.27, 0.32, 0.47], [0.055, 0.07, 0.125], [0.10, 0.13, 0.24], [0.02, 0.03, 0.09], [0.05, 0.07, 0.17], [0.10, 0.13, 0.26]],
	[4.8, [0, 0, 0.5, 0], [0.27, 0.32, 0.47], [0.055, 0.07, 0.125], [0.10, 0.13, 0.24], [0.02, 0.03, 0.09], [0.05, 0.07, 0.17], [0.10, 0.13, 0.26]],
	[5.6, [0.15, 0, 0, 0], [1.00, 0.50, 0.42], [0.26, 0.26, 0.42], [0.52, 0.40, 0.52], [0.16, 0.18, 0.40], [0.46, 0.36, 0.56], [0.96, 0.62, 0.52]],
	[6.3, [1.0, 0, 0, 0], [1.10, 0.62, 0.40], [0.36, 0.36, 0.52], [0.80, 0.62, 0.62], [0.22, 0.32, 0.62], [0.62, 0.56, 0.74], [1.00, 0.78, 0.60]],
	[7.4, [0.45, 0.6, 0, 0], [1.09, 0.88, 0.66], [0.42, 0.48, 0.68], [0.78, 0.80, 0.86], [0.20, 0.42, 0.78], [0.50, 0.68, 0.90], [0.90, 0.88, 0.84]],
	[9.0, [0, 1.0, 0, 0], [1.09, 0.98, 0.82], [0.43, 0.51, 0.72], [0.72, 0.82, 0.94], [0.16, 0.40, 0.80], [0.40, 0.64, 0.92], [0.78, 0.88, 0.96]],
	[12.5, [0, 0.3, 0.85, 0], [1.09, 0.99, 0.84], [0.45, 0.53, 0.74], [0.72, 0.83, 0.95], [0.14, 0.38, 0.80], [0.38, 0.62, 0.92], [0.76, 0.87, 0.96]],
	[15.5, [0, 0, 1.0, 0], [1.10, 0.97, 0.78], [0.43, 0.50, 0.72], [0.76, 0.82, 0.90], [0.15, 0.38, 0.78], [0.42, 0.63, 0.90], [0.84, 0.88, 0.90]],
	[17.6, [0, 0, 1.0, 0.1], [1.12, 0.88, 0.60], [0.38, 0.43, 0.70], [0.90, 0.78, 0.70], [0.16, 0.32, 0.70], [0.50, 0.58, 0.82], [1.00, 0.84, 0.66]],
	[18.7, [0, 0, 0.35, 0.8], [1.18, 0.66, 0.38], [0.36, 0.38, 0.62], [0.94, 0.62, 0.52], [0.14, 0.22, 0.56], [0.52, 0.42, 0.68], [1.02, 0.66, 0.44]],
	[19.4, [0, 0, 0, 0.75], [1.10, 0.46, 0.38], [0.28, 0.30, 0.54], [0.72, 0.46, 0.54], [0.09, 0.14, 0.42], [0.38, 0.30, 0.58], [0.92, 0.50, 0.46]],
	[20.2, [0, 0, 0, 0.1], [0.80, 0.40, 0.44], [0.16, 0.19, 0.38], [0.30, 0.26, 0.42], [0.05, 0.08, 0.26], [0.16, 0.16, 0.38], [0.44, 0.30, 0.44]],
	[21.0, [0, 0, 0.5, 0], [0.27, 0.32, 0.47], [0.055, 0.07, 0.125], [0.10, 0.13, 0.24], [0.02, 0.03, 0.09], [0.05, 0.07, 0.17], [0.10, 0.13, 0.26]],
	[24.0, [0, 0, 0.5, 0], [0.27, 0.32, 0.47], [0.055, 0.07, 0.125], [0.10, 0.13, 0.24], [0.02, 0.03, 0.09], [0.05, 0.07, 0.17], [0.10, 0.13, 0.26]],
]
## By season (spring, summer, fall, winter): snow shows where a pixel's snow
## value is above the line; a fall still runs where its staying power is
## above the need; how much snow sits on the trees; the meadows' colour.
const SNOW_LINE := [0.56, 0.86, 0.93, -0.1]
const FALL_NEED := [0.0, 0.3, 0.74, 0.35]
const SNOW_ON_TREES := [0.15, 0.15, 0.15, 0.55]
## How far you see before the air takes half the colour (km): winter's is the clearest.
const HAZE_KM := [32.0, 30.0, 28.0, 50.0]
const MEADOW_TINT := [Vector3(0.82, 1.06, 0.86), Vector3(1, 1, 1), Vector3(1.18, 0.98, 0.72), Vector3(1.0, 0.96, 0.82)]
## How high a lake lies to be frozen over, on the snow's scale (as in the game
## itself: Seasons.ice_cover, where the highest keep their ice into spring).
const ICE_LINE := [0.62, 2.0, 2.0, 0.28]

## The view's own facts (view.json): the projection, and "anchors", where
## each landmark sits.
var meta: Dictionary = {}
var view_id := ""

static var _metas: Dictionary = {}


## True when a painted view exists for [param id].
static func has_view(id: String) -> bool:
	return not facts(id).is_empty()


## The folder name for a viewer's or a vista's own panorama ("vista:tunnel_view").
static func key(id: String) -> String:
	return id.replace("vista:", "vista_")


## [param id]'s view.json, or {} when it hasn't been painted.
static func facts(id: String) -> Dictionary:
	id = key(id)
	if not _metas.has(id):
		var path := DIR + id + "/view.json"
		var out := {}
		if FileAccess.file_exists(path) and ResourceLoader.exists(DIR + id + "/albedo.webp"):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary:
				out = parsed
		_metas[id] = out
	return _metas[id]


## The panorama's size in art pixels.
static func size_of(m: Dictionary) -> Vector2:
	return Vector2(float(m.size[0]), float(m.size[1])) / TEXELS


## The level line's height in the panorama, in art pixels from its top.
static func horizon_of(m: Dictionary) -> float:
	return float(m.horizon_row) / TEXELS


## Art pixels per degree across.
static func density_of(m: Dictionary) -> float:
	return float(m.hpx) / TEXELS


## Where [param target_id] sits in [param m]'s panorama (art pixels), or
## Vector2.INF when the view doesn't have it.
static func anchor_of(m: Dictionary, target_id: String) -> Vector2:
	var a: Array = (m.get("anchors", {}) as Dictionary).get(target_id, [])
	return Vector2(float(a[0]), float(a[1])) / TEXELS if a.size() >= 2 else Vector2.INF


## The panorama x (art pixels) of [param bearing] in [param m]'s view.
static func x_of(m: Dictionary, bearing: float) -> float:
	return fposmod(bearing - float(m.az0), 360.0) * float(m.hpx) / TEXELS


## The panorama y (art pixels) of [param up] degrees above the level line.
static func y_of(m: Dictionary, up: float) -> float:
	var top := float(m.top)
	var knee := float(m.knee)
	var vpx := float(m.vpx)
	if up >= knee:
		return (top - up) * vpx / TEXELS
	return ((top - knee) * vpx + (knee - up) * vpx * float(m.squeeze)) / TEXELS


## Degrees above the level line at panorama y [param y] (art pixels).
static func up_of(m: Dictionary, y: float) -> float:
	var top := float(m.top)
	var knee := float(m.knee)
	var vpx := float(m.vpx)
	var row := y * TEXELS
	var knee_row := (top - knee) * vpx
	return top - row / vpx if row <= knee_row else knee - (row - knee_row) / (vpx * float(m.squeeze))


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Loads [param id]'s painted view. False when there isn't one.
func show_view(id: String) -> bool:
	id = key(id)
	meta = facts(id)
	if meta.is_empty():
		return false
	view_id = id
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	for part in ["albedo", "light", "terrain", "water"]:
		mat.set_shader_parameter(part + "_tex", load("%s%s/%s.webp" % [DIR, id, part]))
	if meta.has("climb_m"):
		mat.set_shader_parameter("reach_tex", load("%s%s/reach.webp" % [DIR, id]))
		mat.set_shader_parameter("climb_m", float(meta.climb_m))
	mat.set_shader_parameter("cloud_tex", load(DIR + "clouds.webp"))
	mat.set_shader_parameter("tex_size", Vector2(float(meta.size[0]), float(meta.size[1])))
	for k in ["az0", "hpx", "vpx", "knee", "squeeze"]:
		mat.set_shader_parameter(k, float(meta[k]))
	mat.set_shader_parameter("top_deg", float(meta.top))
	var eye: Dictionary = meta.get("eye", {})
	mat.set_shader_parameter("alpine", smoothstep(1200.0, 2800.0, float(eye.get("elevation_m", 1200.0))))
	# a summit's own rock in the sun; an overlook's railing edge in shade
	# a story view stands on the floor, its near woods half lit so the trees show;
	# an overlook keeps them dark, a frame round the distance
	var shaded := 0.65 if id.begins_with("story_") else 1.0
	mat.set_shader_parameter("near_shade", 0.0 if meta.get("lit_near", false) else shaded)
	mat.set_shader_parameter("cloud_scale", float(meta.get("cloud_scale", 1.0)))
	material = mat
	set_camera(Vector2.ZERO, 1.0)
	return true


## Puts the panorama's top left at [param origin] (this rect's pixels), drawn
## [param zoom] times its size.
func set_camera(origin: Vector2, zoom: float) -> void:
	var mat := material as ShaderMaterial
	if mat == null:
		return
	mat.set_shader_parameter("rect_size", size)
	mat.set_shader_parameter("origin", origin)
	mat.set_shader_parameter("texel_px", zoom / TEXELS)


## Lowers the eye [param metres] below where the view was painted from. Only
## for the views beside the climbs ("climb_m" in their facts: how far down the
## foot of the route is), which know how far away everything stands: the near
## walls rise over you and the far country drops behind them.
func set_lower(metres: float) -> void:
	var mat := material as ShaderMaterial
	if mat and meta.has("climb_m"):
		mat.set_shader_parameter("lower", clampf(metres, 0.0, float(meta.climb_m)))


## Up to [param count] spots on the ground that lies [param elevation] metres
## above the sea, for the fires and lamps of a night: where each stands in the
## picture (art pixels) with the eye lowered [param metres]. For the views
## beside the climbs; spots that something nearer hides are left out.
func lights_on(elevation: float, metres: float, count: int, from_x := 270.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var tex: Texture2D = load("%s%s/reach.webp" % [DIR, view_id]) if meta.has("climb_m") else null
	var reach := tex.get_image() if tex else null
	if reach == null:
		return out
	if reach.is_compressed():
		reach.decompress()
	var drop := elevation - float(meta.eye.elevation_m)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(view_id)
	for i in 4000:
		if out.size() >= count:
			break
		var x := rng.randi_range(int(from_x * TEXELS), reach.get_width() - 1)
		var row := rng.randi_range(int(meta.horizon_row) + 8, reach.get_height() - 1)
		var far := _far(reach, x, row)
		var slope := tan(deg_to_rad(up_of(meta, (row + 0.5) / TEXELS)))
		if far < 500.0 or far > 9000.0 or absf(far * slope - drop) > 40.0:
			continue
		var stands := slope + metres / far
		var hidden := false
		for r in range(row + 1, reach.get_height(), 2):
			if tan(deg_to_rad(up_of(meta, (r + 0.5) / TEXELS))) + metres / _far(reach, x, r) > stands + 0.002:
				hidden = true
				break
		if not hidden:
			out.append(Vector2(x / TEXELS, y_of(meta, rad_to_deg(atan(stands)))).snappedf(1.0 / TEXELS))
	return out


## How far away (m) texel [param x], [param row] of a climb's view stands
## (tools/vistas/bake.py, reach).
static func _far(reach: Image, x: int, row: int) -> float:
	var c := reach.get_pixel(x, row)
	return 8.0 * pow(2.0, (c.r8 * 256 + c.g8) / 65535.0 * 14.0)


## Stops the clouds, the water and the stars where they'd be at
## [param seconds] (for stills and tests).
func freeze(seconds := 0.0) -> void:
	var mat := material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("still", 1.0)
		mat.set_shader_parameter("clock", seconds)


## Shows the view as an old black and white print.
func set_photograph(on: bool) -> void:
	var mat := material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("photo", 1.0 if on else 0.0)


## Lights the view for [param hour] (0..24), [param season] (GameClock.Season)
## and [param weather] (Weather.today(): "clouds", "rain", "snow").
func set_light(hour: float, season := 1, weather: Dictionary = {}) -> void:
	var mat := material as ShaderMaterial
	if mat == null:
		return
	var l := light(hour)
	mat.set_shader_parameter("sun_w", l.w)
	mat.set_shader_parameter("sun_col", l.sun)
	mat.set_shader_parameter("amb_col", l.amb)
	mat.set_shader_parameter("haze_col", l.haze)
	mat.set_shader_parameter("sky_top", l.top)
	mat.set_shader_parameter("sky_mid", l.mid)
	mat.set_shader_parameter("sky_low", l.low)
	mat.set_shader_parameter("night", l.night)
	mat.set_shader_parameter("sun_at", sun_position(hour))
	mat.set_shader_parameter("moon_at", moon_position(hour))
	season = clampi(season, 0, 3)
	mat.set_shader_parameter("snow_line", SNOW_LINE[season])
	mat.set_shader_parameter("ice_line", ICE_LINE[season])
	mat.set_shader_parameter("fall_need", FALL_NEED[season])
	mat.set_shader_parameter("snow_on_trees", SNOW_ON_TREES[season])
	mat.set_shader_parameter("meadow_tint", MEADOW_TINT[season])
	var storm: float = clampf(maxf(weather.get("rain", 0.0), weather.get("snow", 0.0)), 0.0, 1.0)
	mat.set_shader_parameter("storm", storm)
	mat.set_shader_parameter("cover", clampf(0.12 + float(weather.get("clouds", 0.3)) * 0.9, 0.0, 1.0))
	mat.set_shader_parameter("haze_km", HAZE_KM[season])


## The falls that quit by the end of summer have quit, as in fall: for a late
## summer's day. Call it after [method set_light].
func dry_falls() -> void:
	var mat := material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("fall_need", FALL_NEED[2])


## Lifts what the night's sky sheds on the land [param times] over: a wall in
## the moon's shade fills a climber's view for a whole night, so it wants to be
## made out. Nothing by day. Call it after [method set_light].
func set_moonlight(times: float) -> void:
	var mat := material as ShaderMaterial
	if mat:
		var dark: float = mat.get_shader_parameter("night")
		mat.set_shader_parameter("amb_col", (mat.get_shader_parameter("amb_col") as Vector3) * lerpf(1.0, times, dark))


## Lays the snow by how deep it lies today (Seasons.snow_now, 0..1) in place
## of the season's usual. Call it after [method set_light].
func set_snow(depth: float) -> void:
	var mat := material as ShaderMaterial
	if mat == null:
		return
	var bare: float = mat.get_shader_parameter("snow_line")
	if bare < 0.0:
		bare = SNOW_LINE[GameClock.Season.FALL]
	var lying := smoothstep(0.0, 0.35, depth)
	mat.set_shader_parameter("snow_line", lerpf(bare, SNOW_LINE[GameClock.Season.WINTER], lying))
	mat.set_shader_parameter("ice_line", lerpf(1.2, ICE_LINE[GameClock.Season.WINTER], lying))
	mat.set_shader_parameter("snow_on_trees", lerpf(0.15, SNOW_ON_TREES[GameClock.Season.WINTER], lying))


## The light at [param hour]: {w: Vector4, sun, amb, haze, top, mid, low:
## Vector3, night: 0..1}.
static func light(hour: float) -> Dictionary:
	hour = fposmod(hour, 24.0)
	var a: Array = KEYS[0]
	var b: Array = KEYS[1]
	for i in KEYS.size() - 1:
		if hour >= KEYS[i][0] and hour <= KEYS[i + 1][0]:
			a = KEYS[i]
			b = KEYS[i + 1]
			break
	var t: float = (hour - a[0]) / maxf(b[0] - a[0], 0.001)
	var out := {}
	var names := ["", "w", "sun", "amb", "haze", "top", "mid", "low"]
	for i in range(2, 8):
		out[names[i]] = Vector3(a[i][0], a[i][1], a[i][2]).lerp(Vector3(b[i][0], b[i][1], b[i][2]), t)
	out["w"] = Vector4(a[1][0], a[1][1], a[1][2], a[1][3]).lerp(Vector4(b[1][0], b[1][1], b[1][2], b[1][3]), t)
	# the stars come out as the last light goes, and fade with the first
	out["night"] = clampf(maxf((5.6 - hour) / 0.8, (hour - 20.2) / 0.8), 0.0, 1.0)
	return out


## The sun's bearing and height (degrees) at [param hour] of a Sierra day.
static func sun_position(hour: float) -> Vector2:
	var t := (hour - 5.6) / (20.0 - 5.6)
	return Vector2(62.0 + t * 236.0, sin(clampf(t, 0.0, 1.0) * PI) * 68.0 - 1.0)


## The moon's, through the night.
static func moon_position(hour: float) -> Vector2:
	var t := fposmod(hour - 20.0, 24.0) / 10.0
	return Vector2(100.0 + t * 160.0, sin(clampf(t, 0.0, 1.0) * PI) * 46.0 + 4.0)
