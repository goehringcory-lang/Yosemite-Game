class_name FallSpray
extends Node2D
## The spray at a waterfall's foot: droplets flung out of the plunge and
## falling back, more of them the harder the fall is running, and on a sunny
## day, while the sun stands behind the viewer, a rainbow in the spray.
## Bridalveil's rainbows are famous in the late afternoon; the falls under the
## north wall (Yosemite Falls and the cascades) catch theirs in the morning.
## SeasonalFalls adds one beside each fall's mist and sets [member flow] and
## [member kind] each day. The rainbow is laid out in 2px cells and dithered at
## its edges, like the Moonbow, so it reads as pixel art.

## Seconds the rainbow takes to come and go as the sun moves or clouds pass.
const FADE_TIME := 6.0
## Hours (from, to) the sun is low enough behind you, per Seasons.FALLS kind.
const HOURS := {"steady": Vector2(15.0, 18.3), "yosemite": Vector2(9.0, 12.0), "ephemeral": Vector2(9.5, 12.5)}
## Outside to inside, one 2px band each.
const BANDS := [
	Color(0.93, 0.25, 0.22), Color(0.97, 0.56, 0.2), Color(0.98, 0.88, 0.3),
	Color(0.38, 0.8, 0.36), Color(0.3, 0.55, 0.95), Color(0.52, 0.36, 0.86),
]

## Spread of the spray (half width and height), world pixels.
@export var area := Vector2(56, 12)
## Radius of the rainbow's arc, world pixels.
@export var radius := 92.0
## Today's flow, 0 (dry) to 1 (the spring roar).
var flow := 1.0
## Which Seasons.FALLS kind the fall is, for the rainbow's hours.
var kind := "yosemite"
## 0 when the rainbow is invisible, 1 at full strength.
var level := 0.0

var _time := 0.0
var _redraw_wait := 0.0
var _drawn_level := -1.0
var _was_in_view := false
var _drops: CPUParticles2D
var _bow: Node2D
## The bow and its haze painted once for each radius, a pixel a cell (see
## _painted_bow).
static var _painted := {}


func _ready() -> void:
	z_index = 7
	_drops = CPUParticles2D.new()
	_drops.local_coords = false
	_drops.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_drops.emission_rect_extents = Vector2(area.x * 0.6, 4.0)
	_drops.amount = 40
	_drops.lifetime = 1.4
	_drops.direction = Vector2(0, -1)
	_drops.spread = 70.0
	_drops.gravity = Vector2(0, 70)
	_drops.initial_velocity_min = 26.0
	_drops.initial_velocity_max = 60.0
	# drawn at their own size: a one pixel drop with a bright head
	_drops.texture = PixelStamp.of(["W", "#", "+"])
	var fade := Gradient.new()
	fade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	fade.offsets = PackedFloat32Array([0.0, 0.6, 0.85])
	fade.colors = PackedColorArray([Color(0.95, 0.98, 1.0, 0.8), Color(0.88, 0.95, 1.0, 0.5), Color(0.88, 0.95, 1.0, 0.0)])
	_drops.color_ramp = fade
	add_child(_drops)
	_bow = Node2D.new()
	_bow.z_index = 1
	# rising out of the pool below the spray, arching over it
	_bow.position = Vector2(0, 28)
	_bow.draw.connect(_draw_bow)
	add_child(_bow)
	apply()
	# already there if you arrive while it's showing
	if rainbow_time():
		level = 1.0


## Sets the droplets for today's [member flow].
func apply() -> void:
	if _drops == null:
		return
	_drops.emitting = flow > 0.0
	var amount := int(lerpf(8.0, 48.0, clampf(flow, 0.0, 1.0)))
	if _drops.amount != amount:
		_drops.amount = amount
	_drops.initial_velocity_max = lerpf(30.0, 64.0, flow)


## True while the sun can make a rainbow here: the right hours, enough water
## coming down, and no cloud over the sun.
func rainbow_time() -> bool:
	if flow < 0.3:
		return false
	var hours: Vector2 = HOURS.get(kind, HOURS["yosemite"])
	var hour := GameClock.minutes / 60.0
	if hour < hours.x or hour > hours.y:
		return false
	return Weather.rain_now() <= 0.0 and Weather.snow_now() <= 0.0 and Weather.clouds_now() < 0.6


func _bow_in_view() -> bool:
	var vp := get_viewport()
	if vp == null:
		return true
	var size := vp.get_visible_rect().size
	var cam := vp.get_camera_2d()
	var center := size * 0.5
	if cam != null:
		size /= cam.zoom
		center = cam.get_screen_center_position()
	var pos := _bow.global_position
	var pad := radius + 32.0
	var half := size * 0.5
	return absf(pos.x - center.x) <= half.x + pad and absf(pos.y - center.y) <= half.y + pad


func _process(delta: float) -> void:
	var on := rainbow_time()
	level = move_toward(level, 1.0 if on else 0.0, delta / FADE_TIME)
	var was_visible := _bow.visible
	_bow.visible = level > 0.0
	if not _bow.visible:
		_was_in_view = false
		return
	_time += delta
	var in_view := _bow_in_view()
	if not in_view:
		_was_in_view = false
		return
	_redraw_wait -= delta
	if not was_visible or not _was_in_view or _redraw_wait <= 0.0 or absf(level - _drawn_level) > 0.01:
		_was_in_view = true
		_redraw_wait = 0.05
		_drawn_level = level
		_bow.queue_redraw()


## The bow for radius [param r], painted once a pixel at a time. Every frame
## only its strength changes, so it is one picture drawn with a fading alpha,
## and every fall's of that size is the same one.
static func _painted_bow(r: float) -> ImageTexture:
	if _painted.has(r):
		return _painted[r]
	var reach := int(r) + 8
	var image := Image.create_empty(reach * 2 + 1, reach + 3, false, Image.FORMAT_RGBA8)
	var band_count := BANDS.size()
	# a faint bright haze inside the bow, as in a real one
	var inner_sq := (r - 8.0) * (r - 8.0)
	for py in range(-reach, 3):
		# (only out to where the bow is on this row: it's round)
		var wide := mini(reach, ceili(sqrt(maxf((r + 8.0) * (r + 8.0) - py * py, 0.0))))
		for px in range(-wide, wide + 1):
			var dist := sqrt(float(px * px + py * py))
			var band := int(floor((r - dist) / 2.0 + 3.0))
			if band < 0 or band >= band_count:
				if float(px * px + py * py) < inner_sq and py >= -int(r * 1.2) and absi(px) <= int(r * 0.8) and posmod(px + py, 4) == 0:
					image.set_pixel(px + reach, py + reach, Color(1, 1, 0.95, 0.04))
				continue
			# the outermost and innermost bands are dithered, so the edge stays crisp
			if (band == 0 or band == band_count - 1) and posmod(px + py, 2) == 0:
				continue
			# brightest low down, where the spray is thickest; the crown thins out
			var up := -float(py) / r
			var alpha := 0.42 * clampf(1.15 - up * 0.9, 0.15, 1.0) * clampf((up + 0.025) * 4.0, 0.0, 1.0)
			# the bow's feet, down in the white of the plunge, would show as red
			# specks on it: they fade out instead
			alpha *= clampf(-float(py) / (r * 0.3), 0.2, 1.0)
			if alpha > 0.0:
				image.set_pixel(px + reach, py + reach, Color(BANDS[band], alpha))
	_painted[r] = ImageTexture.create_from_image(image)
	return _painted[r]


func _draw_bow() -> void:
	# The bow is strongest in the thick of the spray and fades toward its feet
	# and its crown; it breathes as the spray gusts.
	var reach := int(radius) + 8
	var strength := level * lerpf(0.55, 1.0, flow) * (0.75 + 0.25 * sin(_time * 1.3))
	_bow.draw_texture(_painted_bow(radius), Vector2(-reach, -reach), Color(1, 1, 1, strength))
