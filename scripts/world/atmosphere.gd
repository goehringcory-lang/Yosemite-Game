extends CanvasLayer
## Grades the outdoor picture (assets/shaders/atmosphere.gdshader): cool
## shadows, warm lights, a little body in the midtones and soft corners, and
## the light of the hour from the sun's place in the sky (see Sun): golden
## hour, alpenglow on the granite after sunset, silver moonlit nights where
## only lamplight keeps its colour, and a haze in the summer heat and the fall
## smoke. Off indoors, where each room is painted with its own light, and in
## the regions listed in SKIP. It sits just above the world and below every
## menu. The high country (HighCountry) gets its own air: clear and nearly
## haze-free, blue in the shade, alpenglow strong on the domes, the light
## dimming under the afternoon storm, and darker, bluer nights.

const SKIP: Array[String] = []
## How hazy the air gets in each season, at its haziest (afternoon), before
## the day's own roll: summer heat, and the smoke of fall's fires.
const SEASON_HAZE := [0.1, 0.28, 0.38, 0.04]
## How clear and bright the daylight colour is in each season (the grade's
## sunlit-colour step): full in the green and gold seasons, softer in
## winter, whose low sun and snow light are paler.
const SEASON_VIVID := [1.0, 1.0, 1.0, 0.7]

const SHADER := preload("res://assets/shaders/atmosphere.gdshader")
## The same grade with AirGlow's glow laid in first (see set_glow).
const GLOW_SHADER := preload("res://assets/shaders/atmosphere_glow.gdshader")

const ALPEN_DUSK := Color(1.0, 0.7, 0.52)
const ALPEN_DAWN := Color(1.0, 0.76, 0.6)

var _rect: ColorRect
var _mat: ShaderMaterial
var _tint: CanvasModulate
var _high := false
var _last_gloom := -1.0
var _last_tint := Color(-1, -1, -1, -1)
var _last_golden := -1.0
var _last_player_uv := Vector2(-1, -1)
var _last_vivid := -1.0
var _last_alpen := -1.0
var _last_night := -1.0
var _last_moon := Color(-1, -1, -1, -1)
var _last_haze := -1.0
var _last_head := -1.0
var _last_alpine := -1.0
var _last_storm := -1.0
var _last_snowy := -1.0
var _last_flash := -1.0
var _last_fire := -1.0
var _last_glow := -1.0
var _last_glow_threshold := -1.0
## The storm light now, eased toward Storm.dark() so a shower rolls in.
var _storm := -1.0
## Lightning: seconds until the next stroke (while Storm.electric), how far
## through the one showing now (-1 none), and when its thunder is due.
var _strike_wait := 6.0
var _strike_t := -1.0
var _thunder_wait := -1.0
## How long a stroke's light lasts, in seconds: a flicker, then a slow fade.
const STRIKE_SECONDS := 0.7
## The gap between strokes at the storm's height, in seconds (shortest, longest).
const STRIKE_GAP := Vector2(7.0, 22.0)
## The most a stroke lights the picture (the shader's flash).
const STRIKE_LIGHT := 0.7


func _ready() -> void:
	layer = 1
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rect.material = _mat
	add_child(_rect)
	visible = false
	var world := get_parent()
	if world.has_signal("region_changed"):
		world.region_changed.connect(_on_region_changed)
	_tint = world.get_node_or_null("DayNight") as CanvasModulate


func _on_region_changed(region: Region) -> void:
	visible = not region.indoors and region.region_id not in SKIP
	_high = HighCountry.is_high(region.region_id)
	_alpine()


## The high country's air, part the next area's near a seam (see
## World.seam_share), so it doesn't switch over as the player crosses.
func _alpine() -> void:
	var world := get_parent()
	var amount := 1.0 if _high else 0.0
	var share: float = world.seam_share() if world and world.has_method("seam_share") else 0.0
	if share > 0.0:
		amount = lerpf(amount, 1.0 if HighCountry.is_high(world.seam.neighbor.region_id) else 0.0, share)
	if amount != _last_alpine:
		_last_alpine = amount
		_mat.set_shader_parameter("alpine", amount)


## Lays AirGlow's glow into the grade (as its first step, so it costs no
## pass of its own), or takes it out at 0. [param keep] keeps the glow's
## shader on at nothing (AirGlow warming it up while the game loads).
func set_glow(intensity: float, threshold: float, keep := false) -> void:
	var shader: Shader = GLOW_SHADER if intensity > 0.0 or keep else SHADER
	if _mat.shader != shader:
		_mat.shader = shader
	if intensity != _last_glow:
		_last_glow = intensity
		_mat.set_shader_parameter("glow_intensity", intensity)
	if threshold != _last_glow_threshold:
		_last_glow_threshold = threshold
		_mat.set_shader_parameter("glow_threshold", threshold)


func _process(delta: float) -> void:
	if not visible:
		return
	_alpine()
	_storm_light(delta)
	var clear: float = 1.0 - Weather.clouds_now() * 0.75
	var night := Sun.night()
	var gloom := 0.0
	if _high:
		gloom = HighCountry.storm_gloom() * (1.0 - night)
		clear *= 1.0 - gloom * 0.85
	if absf(gloom - _last_gloom) > 0.0005:
		_last_gloom = gloom
		_mat.set_shader_parameter("gloom", gloom)
	if _tint and _tint.color != _last_tint:
		_last_tint = _tint.color
		_mat.set_shader_parameter("tint", _last_tint)
	var golden := Sun.golden() * clear
	if absf(golden - _last_golden) > 0.0005:
		_last_golden = golden
		_mat.set_shader_parameter("golden", golden)
	# The camera leads the player on the trail and looks up at landmarks.
	# Anchor the pool of warm light to the player through both moves.
	if night < 1.0:
		var player: Node2D = get_parent().player
		var uv := (player.get_global_transform_with_canvas() * Vector2(0, -20)) / get_viewport().get_visible_rect().size
		if uv != _last_player_uv:
			_last_player_uv = uv
			_mat.set_shader_parameter("player_uv", uv)
	var vivid: float = SEASON_VIVID[clampi(GameClock.season, 0, 3)]
	if vivid != _last_vivid:
		_last_vivid = vivid
		_mat.set_shader_parameter("vivid", vivid)
	var alpen := Sun.alpenglow() * clear
	if absf(alpen - _last_alpen) > 0.0005:
		_last_alpen = alpen
		_mat.set_shader_parameter("alpenglow", alpen)
		# evening alpenglow is rose and orange; at dawn the first light on
		# the granite is a paler peach (it was lilac on the blue dawn tint)
		var dawn := Sun.arc() < 0.5
		_mat.set_shader_parameter("alpen_color", ALPEN_DAWN if dawn else ALPEN_DUSK)
	if absf(night - _last_night) > 0.0005:
		_last_night = night
		_mat.set_shader_parameter("night", night)
	var moon_col := Color(0.48, 0.64, 1.0).lerp(Color(0.7, 0.85, 1.0), Sun.moon())
	if moon_col != _last_moon:
		_last_moon = moon_col
		_mat.set_shader_parameter("moon_color", moon_col)
	_head_beam(night)
	var air := haze()
	if _high:
		air *= HighCountry.HAZE[clampi(GameClock.season, 0, 3)]
	var haze_v := air * (1.0 - night)
	if absf(haze_v - _last_haze) > 0.0005:
		_last_haze = haze_v
		_mat.set_shader_parameter("haze", haze_v)


## Tells the grade where the player's headlamp shines, so its white light
## isn't taken for a lantern's.
func _head_beam(night: float) -> void:
	var player := get_parent().player as Player
	var level := player.headlamp_level() if player and night > 0.0 else 0.0
	if level != _last_head:
		_last_head = level
		_mat.set_shader_parameter("head_level", level)
	if level <= 0.0:
		return
	var size := get_viewport().get_visible_rect().size
	var to_screen := player.get_global_transform_with_canvas()
	var from := to_screen * Vector2(0, -8)
	var by := to_screen.basis_xform(player.headlamp_dir() * Vector2(1.0, PlayerHeadlamp.SQUASH) * PlayerHeadlamp.REACH)
	_mat.set_shader_parameter("head_beam", Vector4(from.x / size.x, from.y / size.y, by.x / size.x, by.y / size.y))


static var _haze_key := -1
static var _haze_roll := 0.7


## How hazy the valley air is now (0..1): a little each day by season, more
## in the afternoon, less after rain has washed the air clean.
static func haze() -> float:
	var season := clampi(GameClock.season, 0, 3)
	var key := (GameClock.year * 4 + season) * 64 + GameClock.day
	if key != _haze_key:
		_haze_key = key
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("haze:%d:%d:%d" % [GameClock.year, season, GameClock.day])
		_haze_roll = rng.randf_range(0.4, 1.0)
	var afternoon := 0.5 + 0.5 * smoothstep(0.2, 0.75, Sun.arc())
	var washed: float = 1.0 - maxf(Weather.rain_now(), Weather.snow_now())
	return SEASON_HAZE[season] * _haze_roll * afternoon * washed


## Lights the picture from a big fire for a moment (GreaseBomb): [param level]
## 0..1, its heart at [param at] and its reach [param reach], in the
## viewport's pixels, in [param color]. 0 puts it out.
func set_fire_light(level: float, at: Vector2, reach: float, color: Color) -> void:
	if level <= 0.0:
		if _last_fire != 0.0:
			_last_fire = 0.0
			_mat.set_shader_parameter("fire_light", 0.0)
		return
	var size := get_viewport().get_visible_rect().size
	_last_fire = level
	_mat.set_shader_parameter("fire_light", level)
	_mat.set_shader_parameter("fire_pos", at / size)
	_mat.set_shader_parameter("fire_reach", reach / size.y)
	_mat.set_shader_parameter("fire_color", color)


## The grey of a rain or snow day, and its lightning.
func _storm_light(delta: float) -> void:
	var want := Storm.dark()
	# the first frame takes it whole; after that it comes and goes over a
	# few seconds, as a shower does
	_storm = want if _storm < 0.0 else move_toward(_storm, want, delta * 0.25)
	var dark := _storm * (1.0 - Sun.night() * 0.6)
	if absf(dark - _last_storm) > 0.0005:
		_last_storm = dark
		_mat.set_shader_parameter("storm", dark)
	var snowy := Storm.snowy()
	if absf(snowy - _last_snowy) > 0.0005:
		_last_snowy = snowy
		_mat.set_shader_parameter("snowy", snowy)
	var flash := _lightning(delta)
	if absf(flash - _last_flash) > 0.0005:
		_last_flash = flash
		_mat.set_shader_parameter("flash", flash)


## Steps the lightning and returns how brightly a stroke lights the picture
## now (0 none). A stroke is one soft double flicker and a fade, well under
## the rate that troubles photosensitive players, and its thunder follows a
## second or two behind.
func _lightning(delta: float) -> float:
	if _thunder_wait >= 0.0:
		_thunder_wait -= delta
		if _thunder_wait < 0.0:
			Sound.play_call("thunder")
			# a low roll you feel as well as hear
			Rumble.play("thunder")
			LandmarkFraming.kick_view(self, 1.0, 0.6)
	if _strike_t >= 0.0:
		_strike_t += delta
		if _strike_t >= STRIKE_SECONDS:
			_strike_t = -1.0
		else:
			return strike_light(_strike_t) * STRIKE_LIGHT * Settings.flash_scale()
	if not Storm.electric() or GameClock.paused:
		_strike_wait = maxf(_strike_wait, 2.0)
		return 0.0
	_strike_wait -= delta
	if _strike_wait <= 0.0:
		_strike_wait = randf_range(STRIKE_GAP.x, STRIKE_GAP.y)
		_strike_t = 0.0
		_thunder_wait = randf_range(0.7, 2.6)
	return 0.0


## The shape of a lightning stroke's light over its [param t] seconds (0..1):
## up fast, a dip, a second weaker pulse, then a slow fade.
static func strike_light(t: float) -> float:
	if t < 0.0 or t >= STRIKE_SECONDS:
		return 0.0
	var first := smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.05, 0.16, t))
	var second := smoothstep(0.14, 0.2, t) * (1.0 - smoothstep(0.2, STRIKE_SECONDS, t)) * 0.7
	return clampf(maxf(first, second), 0.0, 1.0)
