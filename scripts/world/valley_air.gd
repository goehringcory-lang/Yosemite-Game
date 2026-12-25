class_name ValleyAir
extends Node2D
## Morning mist and shafts of low sun (assets/shaders/valley_air.gdshader).
## Mist pools on the meadows in the cool hour around sunrise and burns off as
## the sun climbs: most mornings in spring and fall, thickest after a wet day,
## rare in the dry summer. Low sun in the first and last hours of the day
## slants through the air in soft shafts, brightest through the mist. Like
## the cloud shadows, it's one view-sized rectangle drawn in world space, and
## it's hidden indoors.

const SHADER := preload("res://assets/shaders/valley_air.gdshader")
## How fast the mist drifts, in world pixels a second.
const WIND := Vector2(5.0, 0.8)
## How likely a misty morning is in each season, and how thick it gets.
const MIST_CHANCE := [0.5, 0.25, 0.5, 0.4]
const MIST_THICKNESS := [0.85, 0.5, 0.9, 0.7]
## Mist gathers thickest on the open meadows and by the water.
const DAMP_PLACES := ["meadow", "lake", "happy_isles", "tenaya", "bridalveil", "leidig", "valley"]

var _drift := Vector2.ZERO
var _view := Rect2()
var _mat: ShaderMaterial
var _time := 0.0
## How far World has moved the world at seams (see the shader's anchor).
var _anchor := Vector2.ZERO
## The storm in the air now, eased toward Storm.murk() (-1: not yet read).
var _murk := -1.0
var _lamp := 0.0


func _ready() -> void:
	# after LandmarkFraming (10) has put the view in place, as CloudShadows
	process_priority = 15
	z_index = 16
	z_as_relative = false
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	material = _mat
	_drift = Vector2(randf() * 4000.0, randf() * 4000.0)
	var world := get_parent()
	if world and world.has_signal("seam_crossed"):
		world.seam_crossed.connect(shift)


## Over a seam the world moved by [param by]: the mist moves with it.
func shift(by: Vector2) -> void:
	_anchor += by
	_mat.set_shader_parameter("anchor", _anchor)


func _process(delta: float) -> void:
	var world := get_parent()
	var region: Region = world.region if world and "region" in world else null
	var mist := 0.0
	var rays := 0.0
	var share: float = world.seam_share() if world and world.has_method("seam_share") else 0.0
	if region and not region.indoors:
		mist = _mist_at(region.region_id)
		# near a seam, part the next area's mist, so it doesn't thin or
		# thicken all at once as the player crosses
		if share > 0.0:
			mist = lerpf(mist, _mist_at(world.seam.neighbor.region_id), share)
		rays = Sun.golden() * (1.0 - smoothstep(0.6, 0.9, Weather.clouds_now()))
	var veil := 0.0
	if region and not region.indoors:
		_murk = Storm.murk() if _murk < 0.0 else move_toward(_murk, Storm.murk(), delta * 0.25)
		veil = _murk
		# low cloud drags along the ground while it storms, and when a
		# shower has passed the wet ground steams as the sun comes back
		mist = maxf(mist, maxf(_murk * 0.3, steam()))
	# Scatter the actual headlamp beam through moisture, even on a
	# clear night when this layer would otherwise be asleep.
	var lamp := 0.0
	if region and not region.indoors and LitSprites.active() and world.player is Player:
		var player := world.player as Player
		lamp = player.headlamp_level()
		if lamp > 0.01:
			var aim := player.headlamp_dir()
			var start := player.global_position + Vector2(0, -30)
			var axis := aim * Vector2(1.0, PlayerHeadlamp.SQUASH) * PlayerHeadlamp.REACH + Vector2(0, 22)
			_mat.set_shader_parameter("beam", Vector4(start.x, start.y, axis.x, axis.y))
	if lamp != _lamp:
		_lamp = lamp
		_mat.set_shader_parameter("lamp", lamp)
	visible = mist > 0.01 or rays > 0.01 or veil > 0.01 or lamp > 0.01
	if not visible:
		return
	_time += delta
	_drift += WIND * delta
	var away := -Sun.direction()
	_mat.set_shader_parameter("drift", _drift)
	_mat.set_shader_parameter("time", _time)
	_mat.set_shader_parameter("mist", mist)
	_mat.set_shader_parameter("rays", rays)
	_mat.set_shader_parameter("veil", veil)
	_mat.set_shader_parameter("veil_snow", Storm.snowy())
	_mat.set_shader_parameter("high_quality", LitSprites.active())
	_mat.set_shader_parameter("ray_dir", Vector2(away.x, away.y * 0.62 + 0.25))
	# Mist catches the colour of the low sun. Up in the high country the dawn
	# is colder: the mist is whiter and bluer and the sun warms it less.
	var high_air := 1.0 if region != null and HighCountry.is_high(region.region_id) else 0.0
	if share > 0.0:
		high_air = lerpf(high_air, 1.0 if HighCountry.is_high(world.seam.neighbor.region_id) else 0.0, share)
	var cold := Color(0.86, 0.9, 0.97).lerp(Color(0.9, 0.94, 1.0), high_air)
	# under a storm the mist is cloud: greyer, with no sun in it
	cold = cold.lerp(Color(0.74, 0.78, 0.84).lerp(Color(0.9, 0.92, 0.96), Storm.snowy()), veil)
	_mat.set_shader_parameter("mist_color", cold.lerp(Color(1.0, 0.88, 0.78), Sun.golden() * (1.0 - veil) * lerpf(0.6, 0.4, high_air)))
	var size := get_viewport_rect().size
	var camera := get_viewport().get_camera_2d()
	var center := size / 2.0
	if camera:
		size /= camera.zoom
		center = camera.get_screen_center_position()
	var view := Rect2((center - size / 2.0).floor() - Vector2(4, 4), size.ceil() + Vector2(8, 8))
	if view != _view:
		_view = view
		queue_redraw()


func _draw() -> void:
	draw_rect(_view, Color.WHITE)


## Steam off the wet ground after the high country's afternoon shower has
## passed (0..1): it rises as the rain stops and is gone within the hour or
## two the ground stays wet.
static func steam() -> float:
	if Climate.shower_strength() <= 0.0 or Climate.elevation() < Climate.SHOWER_FT:
		return 0.0
	var since := Climate.since_storm()
	if since < 0.0:
		return 0.0
	var up := smoothstep(Climate.SHOWER_HOURS - 0.2, Climate.SHOWER_HOURS + 0.15, since)
	var gone := 1.0 - smoothstep(Climate.SHOWER_HOURS + 0.5, Climate.SHOWER_WET, since)
	return 0.5 * up * gone * (1.0 - Sun.night())


static var _mist_key := -1
static var _mist_thick_base := 0.0
static var _mist_roll := 1.0
static var _mist_yday_rain := 0.0


## How thick the morning mist is right now, before the place is counted (0..1).
## [param high]: in the high country, where cold air pools on the meadows on
## summer nights too (HighCountry.MIST_CHANCE).
static func mist_now(high := false) -> float:
	var season := clampi(GameClock.season, 0, 3)
	if Weather.snow_now() > 0.0:
		return 0.0
	var key := (GameClock.year * 4 + season) * 64 + GameClock.day
	if key != _mist_key:
		_mist_key = key
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("mist:%d:%d:%d" % [GameClock.year, season, GameClock.day])
		_mist_thick_base = MIST_THICKNESS[season] * rng.randf_range(0.6, 1.0)
		_mist_roll = rng.randf()
		var yesterday: Dictionary = Weather.on_day(GameClock.year, season, GameClock.day - 1) if GameClock.day > 1 else {}
		_mist_yday_rain = yesterday.get("rain", 0.0)
	var thick := _mist_thick_base
	var chance: float = HighCountry.MIST_CHANCE[season] if high else MIST_CHANCE[season]
	var misty: bool = _mist_roll < chance
	# The ground is wet after rain, and the mist comes up thick the next morning.
	if _mist_yday_rain > 0.0:
		misty = true
		thick = maxf(thick, 0.95)
	if Weather.rain_now() > 0.0:
		misty = true
		thick = maxf(thick, 0.55)
	if not misty:
		return 0.0
	var t := Sun.times()
	var h := fposmod(Sun.hour_now(), 24.0)
	# Up before dawn, thickest just after sunrise, gone a couple of hours later.
	var rise := smoothstep(t.x - 1.5, t.x + 0.2, h)
	var burn := 1.0 - smoothstep(t.x + 0.6, t.x + 2.6, h)
	return thick * rise * burn


## How thick the mist is in [param region_id] now.
static func _mist_at(region_id: String) -> float:
	return mist_now(HighCountry.is_high(region_id)) * (1.0 if _damp(region_id) else 0.6)


static func _damp(region_id: String) -> bool:
	for word in DAMP_PLACES:
		if word in region_id:
			return true
	return false
