class_name OutdoorSky
extends Node
## The sky over the cliffs, by the hour: blue by day with clouds drifting
## over, gold and rose low on the side the sun goes down, deep blue after,
## and stars at night (assets/shaders/outdoor_sky.gdshader). The wall and
## skyline paintings (SKY_ART, and every "...Wall" in wall_skies.json) have a
## flat blue sky painted along their tops, which only took the day's tint: it
## went olive at sunset and stayed bare all night.
##
## [method attach_sprite] lays a Pane over each such painting; the pane
## draws only where the painting is sky, right over it, so trees and peaks in
## front still stand in front. World adds one OutdoorSky, which sets the
## hour's colours for all of them (global shader uniforms) each frame.
## CloudShadows asks [method panes] which parts are sky, so the shadows of
## clouds fall on the ground and the cliffs and not on the sky.

const SHADER := preload("res://assets/shaders/outdoor_sky.gdshader")
const VISTA_SHADER := preload("res://assets/shaders/vista.gdshader")
const GROUP := "sky_pane"
## Paintings that aren't cliff walls -> how many rows down their sky goes.
const SKY_ART := {
	"res://assets/sprites/buildings/upper_falls_backdrop.png": 154.0,
	"res://assets/sprites/tuolumne/skyline_summer.png": 296.0,
	"res://assets/sprites/tuolumne/skyline_thaw.png": 296.0,
	"res://assets/sprites/tuolumne/skyline_winter.png": 296.0,
	"res://assets/sprites/tuolumne/sunrise_skyline_summer.png": 211.0,
	"res://assets/sprites/tuolumne/sunrise_skyline_thaw.png": 211.0,
	"res://assets/sprites/tuolumne/sunrise_skyline_winter.png": 211.0,
	"res://assets/sprites/may_lake/backdrop/hoffmann.png": 156.0,
	"res://assets/sprites/may_lake/backdrop/hoffmann_thaw.png": 156.0,
	"res://assets/sprites/may_lake/backdrop/hoffmann_winter.png": 156.0,
}
## The overlooks' far views (vista.gdshader draws their sky itself) -> the same.
const VISTA_ART := {
	"res://assets/ui/title_background.png": 440.0,
	"res://assets/sprites/glacier/vista.png": 128.0,
	"res://assets/sprites/clouds_rest/vista.png": 594.0,
	"res://assets/sprites/glacier/dewey_vista.png": 160.0,
	"res://assets/sprites/half_dome/vista.png": 243.0,
	"res://assets/sprites/valley/tunnel_vista.png": 262.0,
}
## How fast the clouds cross the sky, in world pixels a second.
const WIND := Vector2(3.0, 0.0)

## How dark the shade is on the far views, against the sky that lights it.
const SHADE := 0.74
## How much snow (Seasons.snow_cover) whitens a slope seen from miles off.
const SNOW_SHOWS := 0.35
const CLOUDS := preload("res://assets/vistas/clouds.webp")

static var _rows := {}
static var _snow_date := Vector3i(-1, 0, 0)
static var _snow_line := 1.1

var _tint: CanvasModulate
var _drift := Vector2.ZERO
var _time := 0.0


func _ready() -> void:
	name = "OutdoorSky"
	var world := get_parent()
	if world and world.has_signal("seam_crossed"):
		world.seam_crossed.connect(shift)


## Over a seam the world moved by [param by]: the clouds move with it.
func shift(by: Vector2) -> void:
	_drift -= by


func _process(delta: float) -> void:
	if _tint == null:
		_tint = get_parent().get_node_or_null("DayNight") as CanvasModulate
	if _tint == null or not _tint.visible or get_tree().get_first_node_in_group(GROUP) == null:
		return
	_time = fposmod(_time + delta, 3600.0)
	_drift += WIND * delta
	var world := get_parent()
	var region: Region = world.region if "region" in world else null
	var pal := colours(Sun.gradient_progress() * 24.0)
	for key: String in ["top", "mid", "low"]:
		var c: Color = pal[key]
		RenderingServer.global_shader_parameter_set("sky_" + key, Vector3(c.r, c.g, c.b))
	var overcast := overcast_now()
	var golden := Sun.golden()
	var after := smoothstep(-9.0, 0.0, Sun.height()) * (1.0 - smoothstep(4.0, 16.0, Sun.height()))
	var side := -1.0 if Sun.arc() > 0.5 else 1.0
	var glow: Color = (pal.low as Color).lerp(Color(1.0, 0.8, 0.5), 0.35 + golden * 0.35)
	RenderingServer.global_shader_parameter_set("sky_side", Vector4(glow.r, glow.g, glow.b, side * after * (1.0 - overcast)))
	# the canvas modulate as SunLight leaves it, taken back out by the shader
	var sun := get_parent().get_node_or_null("SunLight") as SunLight
	var lift := Color.BLACK
	if sun and sun.enabled:
		lift = SunLight.NOON.lerp(SunLight.GOLDEN, golden) * sun.energy
	var t := _tint.color
	var undo := Color(1.0 / maxf(t.r * (1.0 + lift.r), 0.05), 1.0 / maxf(t.g * (1.0 + lift.g), 0.05), 1.0 / maxf(t.b * (1.0 + lift.b), 0.05))
	RenderingServer.global_shader_parameter_set("sky_undo", Vector3(undo.r, undo.g, undo.b))
	RenderingServer.global_shader_parameter_set("sky_look", Vector4(
			stars_now(), WaterSurface.cloud_cover(Weather.today(), region), overcast, _time))
	RenderingServer.global_shader_parameter_set("sky_drift", _drift)
	RenderingServer.global_shader_parameter_set("sky_suns", suns_now())
	var shade := shade_now(pal.mid, undo)
	RenderingServer.global_shader_parameter_set("sky_shade", Vector4(shade.r, shade.g, shade.b, snow_line()))


## The sky's colours, top to horizon, at [param hour] on the sun's own day
## (Sun.gradient_progress), as dark as the night is now: the climbing screen's sky, so the two agree.
static func colours(hour: float) -> Dictionary:
	var pal := ClimbSky.palette(hour)
	# full dark by the sun's depth, not hours later at the palette's midnight
	var dark := smoothstep(0.55, 1.0, Sun.night())
	if dark > 0.0:
		var midnight := ClimbSky.palette(0.0)
		for key: String in ["top", "mid", "low"]:
			pal[key] = (pal[key] as Color).lerp(midnight[key], dark)
	return pal


## How many stars are out now (0..1): the first at dusk, fewest under a full
## moon.
static func stars_now() -> float:
	return smoothstep(0.35, 0.95, Sun.night()) * (1.0 - 0.45 * Sun.moon())


## How the sun shines on the far views now from the dawn, morning, afternoon and
## dusk sides their light was painted for (VistaPicture's table, on the sun's own
## day); the sum is how strongly. The moon shines from the afternoon's side.
static func suns_now() -> Vector4:
	var from: Vector4 = VistaPicture.light(Sun.gradient_progress() * 24.0).w
	var strong := from.x + from.y + from.z + from.w
	if strong > 1.0:
		from /= strong
	return from * lerpf(1.0, 0.25 + 0.75 * Sun.moon(), Sun.night()) * (1.0 - 0.85 * overcast_now())


## The colour of land in the shade beside sunlit land: lit by the sky alone, so
## it takes the sky's own colour ([param sky], as it should show; [param undo]
## takes the day's tint back out), blue at noon and violet as the sun goes.
static func shade_now(sky: Color, undo: Color) -> Color:
	var shade := Color(sky.r * undo.r, sky.g * undo.g, sky.b * undo.b) * SHADE
	shade = shade.lerp(Color(0.6, 0.66, 0.8), Sun.night())
	return Color(clampf(shade.r, 0.2, 0.9), clampf(shade.g, 0.2, 0.9), clampf(shade.b, 0.2, 0.95))


## How far down snow lies over the far views today, on their own scale (0 the
## Valley floor, 1 about 12,600 feet; tools/vistas/bake.py's snow_value): the
## same snow as on the ground at each height.
static func snow_line() -> float:
	var date := Vector3i(GameClock.year, GameClock.season, GameClock.day)
	if date != _snow_date:
		_snow_date = date
		_snow_line = 1.1
		for ft in range(12500, Climate.MOUNTAIN_FT - 1, -500):
			if Climate.mountain_snow(date.x, date.y, date.z, ft) < SNOW_SHOWS:
				break
			_snow_line = (ft * 0.3048 - 1150.0) / 2700.0
		if Seasons.snow_cover(date.x, date.y, date.z, "yosemite_valley") >= SNOW_SHOWS:
			_snow_line = -0.1
	return _snow_line


## How far a storm's cloud has closed the sky over (0..1).
static func overcast_now() -> float:
	return smoothstep(0.75, 1.0, Weather.clouds_now())


## Lays the sky over every painting in [param region] that has one (World
## does it sprite by sprite, with the rest of a region's set-up). Safe to call
## again: a painting keeps the pane it has.
static func attach(region: Node) -> void:
	for node in region.find_children("*", "Sprite2D", true, false):
		attach_sprite(node as Sprite2D)


## Lays the sky over one painting, or turns it on in an overlook's far view.
## Anything else is left alone.
static func attach_sprite(art: Sprite2D) -> void:
	# (paintings hang from their top-left corner; most sprites stand centred)
	if art.centered or art.texture == null or art is Pane or art.has_node("Sky"):
		return
	var mat := art.material as ShaderMaterial
	if mat and mat.shader == VISTA_SHADER:
		var painting := mat.get_shader_parameter("painting") as Texture2D
		if painting:
			mat.set_shader_parameter("sky_rows", VISTA_ART.get(painting.resource_path, 0.0))
			mat.set_shader_parameter("cloud_strip", CLOUDS)
		# draws nothing: it only keeps the clouds' shadows off the view
		var pane := Pane.new(art.texture.get_height())
		pane.drop = true
		pane.visible = false
		art.add_child(pane)
		return
	var rows := sky_rows(SeamBackdrop.art_path(art.texture))
	if rows > 0.0:
		art.add_child(Pane.new(rows))


## How many rows down from its top the painting at [param path] has sky, or
## 0.0 if it has none.
static func sky_rows(path: String) -> float:
	if SKY_ART.has(path):
		return SKY_ART[path]
	if not _rows.has(path):
		var deepest := 0.0
		for span: Array in SeamBackdrop.wall_skies().get(path, []):
			deepest = maxf(deepest, float(span[2]))
		_rows[path] = deepest
	return _rows[path]


## Every pane in the tree.
static func panes(tree: SceneTree) -> Array[Node]:
	return tree.get_nodes_in_group(GROUP)


## The sky over one painting: a sprite of the same picture, right on top of
## it, that keeps up with its picture (seasons) and with what its material
## does to it (thinning over a seam, sliding behind the map).
class Pane:
	extends Sprite2D

	const COPIED := ["hide", "hide_soft", "lag", "anchor"]
	const SEAM_COPIED := ["seam_band", "seam_axis", "seam_span", "seam_origin", "seam_flip"]

	var rows := 0.0
	## True for an overlook's drop, whose far view has its own sky.
	var drop := false
	var _of: Material
	var _mat := ShaderMaterial.new()

	func _init(sky_rows_down := 0.0) -> void:
		name = "Sky"
		rows = sky_rows_down
		centered = false
		_mat.shader = SHADER
		_mat.set_shader_parameter("sky_rows", rows)
		material = _mat
		add_to_group(GROUP)

	func _ready() -> void:
		_follow(true)

	func _process(_delta: float) -> void:
		_follow(false)

	func _follow(first: bool) -> void:
		var art := get_parent() as Sprite2D
		if texture != art.texture:
			texture = art.texture
		if offset != art.offset:
			offset = art.offset
		if drop or (art.material == _of and not first):
			return
		_of = art.material
		var theirs := art.material as ShaderMaterial
		var over_seam := theirs != null and theirs.shader == Seam.WALL_SHADER
		_mat.set_shader_parameter("seam_on", over_seam)
		for key: String in SEAM_COPIED if over_seam else COPIED:
			_mat.set_shader_parameter(key, theirs.get_shader_parameter(key) if theirs else null)

	## How far the painting has slid behind the map (backdrop_unlit's lag)
	## with the camera's middle at [param camera_x], in world pixels.
	func slid(camera_x: float) -> float:
		var lag = _mat.get_shader_parameter("lag")
		if lag == null or lag <= 0.0:
			return 0.0
		var anchor = _mat.get_shader_parameter("anchor")
		return roundf((camera_x - global_position.x - (anchor if anchor != null else 0.0)) * lag * 2.0) / 2.0
