class_name AirGlow
extends CanvasLayer
## Real glow after dark, on High graphics (the Forward+ renderer): the bright
## cores of lamps, fires and lit windows spill soft light into the night air
## round them. It takes over from the halo sprites NightLight draws on Low.
## Only the world glows: the HUD and menus sit on canvas layers above it. It
## fades in with the night (as DayNight's tint darkens), so nothing pale
## blooms by day; indoors it follows the room's lamps (RoomLight).
##
## The glow is drawn in the 2D canvas (assets/shaders/air_glow.gdshaderinc)
## from the screen's blurred mipmaps. Outdoors the grade (Atmosphere) lays it
## in as the first step of its own pass, so it costs no extra copy of the
## screen; where the grade is off (rooms) this layer's own rect draws it. It
## used to be a WorldEnvironment's glow, which sent the whole 2D picture
## through the 3D pipeline and doubled the cost of a frame after dusk.

## How strong the glow is at full night.
const STRENGTH := 1.2
## Only pixels brighter than this glow. At night, under the tint, only the
## lights themselves and the ground right under them get that bright.
const THRESHOLD := 0.72
const SHADER := preload("res://assets/shaders/air_glow.gdshader")

## How strong the glow is now (0: nothing glows, and no glow pass runs).
var intensity := 0.0
## The brightness a pixel needs to glow, now.
var threshold := THRESHOLD
## How far the evening light is in: the night's dark, or golden hour's low
## sun (0..1). The old glow environment was on for both, and RadianceGI keeps
## the look its light had then (see gi_composite.gdshader). Golden hour's own
## glow, on glints above a 0.96 threshold, never showed in the 2D picture's
## colours, so the glow itself follows the dark only.
var evening := 0.0

var _tint: CanvasModulate
var _atmosphere: Node
var _rect: ColorRect
var _mat: ShaderMaterial
var _frames := 0


## True when the game draws real glow (and NightLight skips its halos).
static func active() -> bool:
	return LitSprites.active()


func _ready() -> void:
	name = "AirGlow"
	# just above the world (and RadianceGI's light on layer 0), with the grade
	layer = 1
	_rect = ColorRect.new()
	_rect.name = "GlowRect"
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rect.material = _mat
	add_child(_rect)


## True while something glows.
func glowing() -> bool:
	return intensity > 0.0


func _process(_delta: float) -> void:
	if _tint == null:
		_tint = get_parent().get_node_or_null("DayNight") as CanvasModulate
	if _atmosphere == null:
		_atmosphere = get_parent().get_node_or_null("Atmosphere")
	var dark := 0.0
	var golden_glow := 0.0
	if active() and _tint != null and _tint.visible:
		var lum := (_tint.color.r + _tint.color.g + _tint.color.b) / 3.0
		dark = clampf((0.9 - lum) / 0.45, 0.0, 1.0)
		var weather := Weather.today()
		var clear: float = 1.0 - float(weather.clouds) * 0.75
		golden_glow = Sun.golden() * clear * 0.42
	elif active():
		# a room at night: firelight and lamps glow, more gently
		dark = RoomLight.level * 0.6
	var level := maxf(dark, golden_glow)
	evening = level if level > 0.01 else 0.0
	# The glow builds as the dark deepens (the old one, from the 2D picture's
	# colours, hardly showed until full night), so a dim afternoon sets no
	# pale thing glowing.
	intensity = STRENGTH * dark * dark
	# while golden hour outshines the dusk, only the very brightest light
	# glows (as the old environment's threshold did)
	var golden_share := clampf(golden_glow / maxf(level, 0.001) * (1.0 - dark), 0.0, 1.0)
	threshold = lerpf(THRESHOLD, 0.96, golden_share)
	# ...which in the 2D picture's colours (none brighter than white) came to
	# nothing: so the glow fades out as golden hour takes over, and no pass
	# runs for it
	intensity *= 1.0 - golden_share
	if intensity < 0.01:
		intensity = 0.0
	# The first frames draw the glow (at nothing) both ways, so its shaders
	# are built while the game loads, not with a hitch the first time night
	# falls.
	_frames += 1
	var warm_up := _frames <= 2 and active()
	var graded: bool = _atmosphere != null and (_atmosphere as CanvasLayer).visible
	if _atmosphere != null and _atmosphere.has_method("set_glow"):
		_atmosphere.set_glow(intensity, threshold, warm_up)
	var own := (glowing() and not graded) or warm_up
	if _rect.visible != own:
		_rect.visible = own
	if own:
		_mat.set_shader_parameter("glow_intensity", intensity)
		_mat.set_shader_parameter("glow_threshold", threshold)
