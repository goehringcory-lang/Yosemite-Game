class_name AmbientFx
extends CPUParticles2D
## Small living touches that need no art: chimney smoke, campfire smoke,
## waterfall mist, rising sparks, and glowworms in the meadow grass after
## dark ("fireflies": Yosemite has no flashing fireflies, but its glowworms,
## flightless lampyrid females and larvae, glow a steady faint green on the
## ground in late spring and summer). Drop one where it should be and pick
## an [member effect] (Hearths puts smoke on every campfire and chimney by
## itself). Particles are plain
## pixels, so they match the pixel art at any zoom. Emitters never move, so
## particles live in the emitter's space: a seam shift carries the plume
## with the world, and a plume is already up when you arrive (preprocess).

## "drift" is blossom petals in spring and falling leaves in fall, and nothing
## the rest of the year. "smoke" is a chimney: it smokes in the cold months
## and at either end of the day. "campfire" is a thin column off a fire that
## is going, whatever the hour, until the rain puts it out.
@export_enum("smoke", "mist", "sparks", "fireflies", "drift", "campfire") var effect := "smoke"
## Half the width and height of the area it spreads over, in pixels (world px).
@export var area := Vector2(4, 2)
## The share of days a chimney smokes (each building has its own days, so a
## row of cabins isn't all lit at once).
@export_range(0.0, 1.0) var chance := 1.0
## A small stovepipe rather than a lodge chimney: fewer, fainter puffs.
@export var thin := false
## A High Sierra Camp's id: its chimneys only smoke while the camp is open.
@export var camp := ""

## How hard the rain has to come down to put out sparks and a campfire.
const RAIN_OUT := 0.5
## Seconds between looks at the wind, the hour and the rain.
const LOOK_EVERY := 0.5
## How far a plume leans downwind: gravity across, in pixels a second, in
## still air and in a full gust on an ordinary day.
const LEAN_STILL := 3.0
const LEAN_GUST := 10.0

var _tint: CanvasModulate
var _last_season := -1
var _look := 0.0
## A lit fire (WaxBoxFire) this smoke belongs to: it smokes only while lit.
var fire: Node
static var _puff_tex: Texture2D
static var _leaf_tex: Texture2D
static var _add_mat: CanvasItemMaterial


func _ready() -> void:
	local_coords = true
	emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	emission_rect_extents = area
	var fade := Gradient.new()
	match effect:
		"smoke":
			amount = 9
			lifetime = 4.0
			direction = Vector2(0.25, -1)
			spread = 14.0
			gravity = Vector2(3.0, -2.0)
			initial_velocity_min = 10.0
			initial_velocity_max = 18.0
			fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
			fade.colors = PackedColorArray([Color(0.9, 0.9, 0.9, 0.0), Color(0.9, 0.9, 0.9, 0.5), Color(0.75, 0.75, 0.78, 0.0)])
		"campfire":
			# a thin grey column, rising slower and further than a chimney's
			amount = 6
			lifetime = 5.0
			direction = Vector2(0.1, -1)
			spread = 8.0
			gravity = Vector2(LEAN_STILL, -1.5)
			initial_velocity_min = 9.0
			initial_velocity_max = 14.0
			fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
			# woodsmoke grey-blue, dark enough to read against snow and granite
			fade.colors = PackedColorArray([Color(0.56, 0.56, 0.6, 0.0), Color(0.56, 0.56, 0.6, 0.62), Color(0.64, 0.66, 0.72, 0.0)])
		"mist":
			amount = 18
			lifetime = 2.6
			direction = Vector2(0, -1)
			spread = 30.0
			gravity = Vector2.ZERO
			initial_velocity_min = 4.0
			initial_velocity_max = 12.0
			fade.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
			fade.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(0.92, 0.97, 1.0, 0.32), Color(0.92, 0.97, 1.0, 0.0)])
		"sparks":
			amount = 9
			lifetime = 1.3
			direction = Vector2(0, -1)
			spread = 25.0
			gravity = Vector2(0, -6)
			initial_velocity_min = 16.0
			initial_velocity_max = 32.0
			fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
			fade.colors = PackedColorArray([Color(1, 0.85, 0.3, 0.0), Color(1, 0.7, 0.25, 1.0), Color(0.9, 0.3, 0.1, 0.0)])
		"fireflies":
			# a few glowworms, each lying still in the grass, glowing steadily
			# for a while and slowly going out
			amount = 3
			lifetime = 14.0
			direction = Vector2(1, 0)
			spread = 0.0
			gravity = Vector2.ZERO
			initial_velocity_min = 0.0
			initial_velocity_max = 0.0
			emitting = false
			fade.offsets = PackedFloat32Array([0.0, 0.15, 0.85, 1.0])
			fade.colors = PackedColorArray([Color(0.4, 0.9, 0.35, 0.0), Color(0.55, 1.0, 0.45, 0.7), Color(0.55, 1.0, 0.45, 0.7), Color(0.4, 0.9, 0.35, 0.0)])
		"drift":
			amount = 26
			lifetime = 7.0
			direction = Vector2(1, 1)
			spread = 35.0
			gravity = Vector2(6.0, 8.0)
			initial_velocity_min = 2.0
			initial_velocity_max = 8.0
			emitting = false
			fade.offsets = PackedFloat32Array([0.0, 0.15, 0.85, 1.0])
			fade.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.0)])
	if thin and effect == "smoke":
		amount = 4
		lifetime = 3.2
		initial_velocity_min = 7.0
		initial_velocity_max = 12.0
		fade.colors = PackedColorArray([Color(0.66, 0.67, 0.72, 0.0), Color(0.66, 0.67, 0.72, 0.55), Color(0.72, 0.74, 0.8, 0.0)])
	color_ramp = fade
	lifetime_randomness = 0.3 if effect != "fireflies" else 0.0
	# Already going when you arrive, not building from nothing.
	preprocess = lifetime
	var smoky := effect == "smoke" or effect == "campfire"
	if smoky:
		# Each plume its own way, a little, before the wind has its say.
		var lean := _hash01(1) * 0.3 - 0.15
		direction = Vector2(direction.x + lean, direction.y)
	if effect == "mist" or smoky:
		# Puffs painted a pixel at a time, fading in steps, so they read as
		# pixel art and don't blur into a soft blob.
		fade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		var steps := Gradient.new()
		steps.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		var tint: Color = fade.colors[1]
		steps.offsets = PackedFloat32Array([0.0, 0.15, 0.35, 0.7, 0.88])
		steps.colors = PackedColorArray([Color(tint, tint.a * 0.4), Color(tint, tint.a * 0.75), Color(tint, tint.a), Color(tint, tint.a * 0.6), Color(tint, tint.a * 0.3)])
		color_ramp = steps
		if smoky:
			# Smoke spreads as it rises: each puff goes through three bigger
			# drawings of itself over its life (never a stretched one).
			_animate(_puff_sheet(), 3, 1.0, 0.0)
		else:
			texture = _puff(Vector2i(16, 13))
	elif effect == "drift":
		# a petal or a leaf turning over as it goes, in three drawings
		_animate(_leaf_sheet(), 3, 3.0, 1.0)
	elif effect == "sparks":
		texture = PixelStamp.of([" W", "W#", "+ "])
	elif effect == "fireflies":
		texture = PixelStamp.of(["  .  ", " .+. ", ".+W+.", " .+. ", "  .  "])
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Fires crackle and waterfalls roar, heard from nearby.
	if effect == "sparks":
		add_child(SoundEmitter.make("campfire", 300.0, 0.8))
	elif effect == "mist":
		add_child(SoundEmitter.make("waterfall", 720.0, 1.0))
		set_process(false)
	if effect == "fireflies" or effect == "sparks":
		# Glowworms and sparks glow: additive, so they show against the night
		# tint instead of going muddy in it.
		if _add_mat == null:
			_add_mat = CanvasItemMaterial.new()
			_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = _add_mat
		self_modulate = Color(1.6, 1.6, 1.6)
	if smoky:
		# Out of sight, nothing to simulate. (Not sparks: their crackle is a
		# child and must keep playing as you walk away.)
		var on_screen := VisibleOnScreenEnabler2D.new()
		on_screen.rect = Rect2(-24, -80, 48, 88)
		on_screen.enable_node_path = NodePath("..")
		add_child(on_screen)
	if smoky or effect == "sparks":
		set_process(true)
		_look = randf() * LOOK_EVERY
		_check()


func _process(delta: float) -> void:
	if effect == "drift":
		var season := GameClock.season
		if season == _last_season:
			return
		_last_season = season
		# Petals of apple blossom in spring, gold leaves in fall.
		match season:
			GameClock.Season.SPRING:
				color = Color(0.98, 0.84, 0.88)
				emitting = true
			GameClock.Season.FALL:
				color = Color(0.9, 0.66, 0.22)
				emitting = true
			_:
				emitting = false
	elif effect == "fireflies":
		# Warm nights of late spring and summer only.
		var season := GameClock.season
		var want := (season == GameClock.Season.SPRING or season == GameClock.Season.SUMMER) and _darkness() > 0.45
		if emitting != want:
			emitting = want
	else:
		_look -= delta
		if _look <= 0.0:
			_look = LOOK_EVERY
			_check()


## Whether it should be going now, and which way the wind takes the smoke.
func _check() -> void:
	var want := true
	var rained_out := Weather.rain_now() > RAIN_OUT
	match effect:
		"smoke":
			# Chimneys smoke in the cold months and at either end of the day,
			# on their own days, and at a camp only while the camp is open.
			var hour := GameClock.hour
			want = GameClock.season >= GameClock.Season.FALL or hour < 9 or hour >= 17
			if want and chance < 1.0:
				want = _hash01(GameClock.day * 4 + GameClock.season + GameClock.year * 131) < chance
			if want and camp != "":
				want = HighSierraCamps.is_open(camp)
		"campfire":
			want = not rained_out and (fire == null or fire.is_lit())
		"sparks":
			want = not rained_out and (fire == null or fire.is_lit())
	if emitting != want:
		emitting = want
	if effect == "campfire" or effect == "sparks":
		# After dark the fire lights its own smoke and sparks: lift them
		# back out of the night tint, as WaxBoxFire lifts its flames.
		var lift := _darkness()
		self_modulate = Color(1.0, 0.92, 0.84) * (1.0 + 0.7 * lift) if effect == "campfire" else Color(1.6, 1.6, 1.6) * (1.0 + 1.4 * lift)
	if effect == "smoke" or effect == "campfire":
		var gust := Wind.gust_at(global_position)
		gravity.x = LEAN_STILL + LEAN_GUST * Wind.strength_now() * gust


## A number from 0 to 1 that is always the same for this spot and [param salt].
func _hash01(salt: int) -> float:
	# where it stands in its place (its holder's spot too: many cabins share
	# the same pipe offset), steady across seams
	var spot := position
	var holder := get_parent() as Node2D
	if holder:
		spot += holder.position
	var at := Vector2i(spot.round())
	return float(posmod(hash([at.x, at.y, salt]), 1000)) / 1000.0


## Plays [param sheet]'s [param frames] drawings over each particle's life,
## [param loops] times round, starting anywhere up to [param offset] of a turn.
func _animate(sheet: Texture2D, frames: int, loops: float, offset: float) -> void:
	texture = sheet
	var mat := CanvasItemMaterial.new()
	mat.particles_animation = true
	mat.particles_anim_h_frames = frames
	mat.particles_anim_v_frames = 1
	mat.particles_anim_loop = loops > 1.0
	material = mat
	anim_speed_min = loops
	anim_speed_max = loops
	anim_offset_max = offset


## Paints a puff [param size] pixels into [param image] at [param at]: round
## lobes, lit toward the top left, shaded underneath, with a dithered rim.
static func _paint_puff(image: Image, at: Vector2i, size: Vector2i) -> void:
	# [centre x, centre y, radius] of the lobes, as shares of the size
	var lobes := [Vector3(0.36, 0.56, 0.3), Vector3(0.62, 0.42, 0.28), Vector3(0.66, 0.66, 0.24), Vector3(0.42, 0.34, 0.2)]
	for y in size.y:
		for x in size.x:
			var p := Vector2((x + 0.5) / size.x, (y + 0.5) / size.y)
			var near := 9.0
			var lit := 0.0
			for lobe: Vector3 in lobes:
				var off := Vector2(p.x - lobe.x, (p.y - lobe.y) * size.y / size.x)
				var d := off.length() / lobe.z
				if d < near:
					near = d
					lit = -(off.x + off.y) / lobe.z
			if near > 1.12 or (near > 0.86 and (x + y) % 2 != 0):
				continue
			var tone := 1.0 if lit > 0.55 else (0.84 if lit < -0.45 else 0.93)
			image.set_pixel(at.x + x, at.y + y, Color(tone, tone, tone, 1.0 if near <= 0.86 else 0.7))


static func _puff(size: Vector2i) -> Texture2D:
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	_paint_puff(image, Vector2i.ZERO, size)
	return ImageTexture.create_from_image(image)


## The smoke's three sizes side by side, each in the middle of its own cell.
static func _puff_sheet() -> Texture2D:
	if _puff_tex != null:
		return _puff_tex
	var sizes := [Vector2i(10, 8), Vector2i(16, 13), Vector2i(22, 18)]
	var cell := Vector2i(22, 18)
	var image := Image.create_empty(cell.x * 3, cell.y, false, Image.FORMAT_RGBA8)
	for i in 3:
		_paint_puff(image, Vector2i(cell.x * i, 0) + (cell - sizes[i]) / 2, sizes[i])
	_puff_tex = ImageTexture.create_from_image(image)
	return _puff_tex


## A leaf (or petal) face on, turning, and edge on.
static func _leaf_sheet() -> Texture2D:
	if _leaf_tex != null:
		return _leaf_tex
	var frames := [
		["       ", "  WW#  ", " WW=## ", " #=##= ", "  ##=  ", "       "],
		["       ", "    W# ", "  WW#= ", " ##==  ", " =     ", "       "],
		["       ", "       ", " W##== ", "  +++  ", "       ", "       "],
	]
	var image := Image.create_empty(21, 6, false, Image.FORMAT_RGBA8)
	for i in 3:
		for y in 6:
			for x in 7:
				var ink: Variant = PixelStamp.INKS.get(frames[i][y][x])
				if ink != null:
					image.set_pixel(i * 7 + x, y, ink)
	_leaf_tex = ImageTexture.create_from_image(image)
	return _leaf_tex


func _darkness() -> float:
	if _tint == null:
		_tint = NightLight.world_tint(get_tree())
		if _tint == null:
			return 0.0
	if not _tint.visible:
		return 0.0
	var lum := (_tint.color.r + _tint.color.g + _tint.color.b) / 3.0
	return clampf((0.9 - lum) / 0.45, 0.0, 1.0)
