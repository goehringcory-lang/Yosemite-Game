class_name NightLight
extends PointLight2D
## A lamp, lantern, window or fire that glows after dark. It's off by day and
## fades up as the world's day and night tint darkens (see DayNight).

## How bright it gets at full night.
@export var strength := 1.0
## Radius in world pixels.
@export var radius := 80.0
## 0 is steady; higher flickers like a flame.
@export_range(0.0, 1.0) var flicker := 0.0
## Only lit during these hours, from (included) to (excluded), wrapping past
## midnight: (0, 4) is midnight until 4 AM. (-1, -1) means all night.
@export var lit_hours := Vector2i(-1, -1)
## How bright the soft halo in the air round the lamp itself is (0 for none),
## like light caught in the night air. Its size follows [member radius].
## Only on Low graphics: on High, AirGlow makes real glow instead.
@export var halo := 1.0
## Stays off indoors, where a room's own lamps come up at night (RoomLight).
@export var outdoor_only := false

static var _glow: GradientTexture2D
static var _halo_tex: GradientTexture2D
static var _add_mat: CanvasItemMaterial

var _tint: CanvasModulate
var _phase := 0.0
var _halo: Sprite2D
## 1 inside [member lit_hours], 0 outside, easing between over HOURS_FADE
## seconds, so a lamp on a timer comes up or goes out rather than cutting.
var _hours_level := 1.0
const HOURS_FADE := 1.5
## Full light energy before RadianceGI direct-spill tightening (read by RadianceGI).
var gi_energy := 0.0
var _last_level := -1.0
var _last_gi_on := -1
var _last_halo_on := -1


func _ready() -> void:
	if _glow == null:
		# A soft pool: bright at the lamp, then an eased fall-off with no hard rim.
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.2, 0.5, 0.78, 1.0])
		gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0.07), Color(1, 1, 1, 0)])
		_glow = GradientTexture2D.new()
		_glow.gradient = gradient
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128
		_glow.height = 128
	texture = _glow
	texture_scale = radius / 64.0
	color = Color(1.0, 0.76, 0.44)
	shadow_enabled = false
	# how high the lamp hangs over the ground, for sprites with normal maps
	# (LitSprites): the sides of things facing it catch its light
	height = 24.0
	_phase = randf() * TAU
	energy = 0.0
	_hours_level = 1.0 if _in_hours() else 0.0
	if halo > 0.0:
		_add_halo()


## How far outdoor lamps may be lit by the sun's height (0..1). The warm
## evening tint is dim by its mean while the sun is still up, so on the tint
## alone lamps burned an hour before sunset: they wait for the last twenty
## minutes or so of sun and are full a quarter hour after it sets.
static func sun_gate() -> float:
	return 1.0 - smoothstep(-3.0, 6.0, Sun.height())


## World's day and night tint (its DayNight child), or null outside the game.
## Found through the "world" group rather than by searching the tree: World
## keeps the region ahead of DayNight, so a search walks the region's
## thousands of nodes first, and every lamp in a region does it on arrival.
static func world_tint(tree: SceneTree) -> CanvasModulate:
	var world: Node = tree.get_first_node_in_group("world") if tree else null
	return world.get_node_or_null("DayNight") as CanvasModulate if world else null


## A flame lifts and wanders inside the hearth. Move the source in
## the occluded light pass so nearby shadows move with it. Never move
## the fire prop or its interaction area.
func flame_offset() -> Vector2:
	if flicker <= 0.0:
		return Vector2.ZERO
	var sway := Vector2(sin(_phase * 0.64), -absf(sin(_phase * 0.47)))
	return sway * minf(radius * 0.12, 16.0) * flicker


func _process(delta: float) -> void:
	if _tint == null:
		_tint = world_tint(get_tree())
		if _tint == null:
			return
	var dark := 0.0
	if _tint.visible:
		var c := _tint.color
		var lum := (c.r + c.g + c.b) / 3.0
		if lum < 0.9:
			dark = clampf((0.9 - lum) / 0.45, 0.0, 1.0)
		dark = minf(dark, sun_gate())
	elif not outdoor_only:
		dark = RoomLight.level
	if lit_hours.x >= 0:
		_hours_level = move_toward(_hours_level, 1.0 if _in_hours() else 0.0, delta / HOURS_FADE)
	if dark <= 0.0:
		if not visible and gi_energy == 0.0:
			return
		gi_energy = 0.0
		energy = 0.0
		visible = false
		if _halo:
			_halo.visible = false
		_last_level = 0.0
		return
	var level := strength * dark * _hours_level
	if flicker > 0.0 and level > 0.0:
		_phase += delta * 9.0
		level *= 1.0 - flicker * (0.5 + 0.5 * sin(_phase) * sin(_phase * 0.37 + 1.0))
	var gi_on := 1 if RadianceGI.active() else 0
	var halo_on := 1 if (_halo != null and not AirGlow.active()) else 0
	if flicker == 0.0 and absf(level - _last_level) < 0.0005 and gi_on == _last_gi_on and halo_on == _last_halo_on:
		return
	_last_level = level
	_last_gi_on = gi_on
	_last_halo_on = halo_on
	# A touch over 1 so a lamp clearly lifts the blue night, not just a speck.
	gi_energy = level * 1.25
	var want_visible := level > 0.01
	if gi_on == 1:
		# RadianceGI carries the wide, occluded light pool and soft shadows;
		# keep the direct PointLight2D tighter for close normal-map bevels
		# without bleeding unoccluded light behind boulders and walls.
		energy = level * 0.72
		var want_scale := radius * 0.62 / 64.0
		if texture_scale != want_scale:
			texture_scale = want_scale
	else:
		energy = gi_energy
		var want_scale := radius / 64.0
		if texture_scale != want_scale:
			texture_scale = want_scale
	if visible != want_visible:
		visible = want_visible
	if _halo and not want_visible:
		_halo.visible = false
	elif _halo:
		# On High graphics the real glow (AirGlow) does this instead.
		var want_halo := halo_on == 1
		if _halo.visible != want_halo:
			_halo.visible = want_halo
		if want_halo:
			# Drawn bright, since the night tint dims it with everything else;
			# its blue is lifted least, so under the blue night the halo is
			# still lamplight (evenly lifted, it came out a cool white).
			_halo.modulate = Color(color.r * 2.2, color.g * 1.9, color.b * 1.3, minf(level * halo * 0.5, 1.0))


func _in_hours() -> bool:
	return lit_hours.x < 0 or GameClock.hour_in_range(lit_hours.x, lit_hours.y)


## A soft additive glow round the lamp head, over everything near it.
func _add_halo() -> void:
	if _halo_tex == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.12, 0.4, 1.0])
		gradient.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)])
		_halo_tex = GradientTexture2D.new()
		_halo_tex.gradient = gradient
		_halo_tex.fill = GradientTexture2D.FILL_RADIAL
		_halo_tex.fill_from = Vector2(0.5, 0.5)
		_halo_tex.fill_to = Vector2(1.0, 0.5)
		_halo_tex.width = 64
		_halo_tex.height = 64
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo = Sprite2D.new()
	_halo.name = "Halo"
	_halo.texture = _halo_tex
	_halo.scale = Vector2.ONE * clampf(radius * 0.4, 10.0, 34.0) / 32.0
	_halo.z_index = 18
	_halo.z_as_relative = false
	_halo.material = _add_mat
	# shown once the lamp is lit (_process), never before
	_halo.visible = false
	add_child(_halo)
