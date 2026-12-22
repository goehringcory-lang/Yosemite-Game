class_name MegatronBurn
extends Node2D
## Megatron on fire, at the end of his night at Glen Aulin (see
## Festivals._light_megatron): CampFestivalSite puts one over the bear.
##
## Burning, the flames start as a torch at the feet (yours, if Cobble handed
## you his; the torch is drawn in your hand for a moment), climb his legs and
## belly to the pie-tin eyes over CLIMB seconds, and then he's a bear of
## fire, sparks riding up into the dark, his cardboard going black under the
## flames. That only plays right after the torch ([member Festivals.lit_ticks]);
## coming back to him later, or from a save, he's already burning full.
## After the party's hours, "embers": a low glowing heap where he stood.
##
## Drawn in hard pixel steps (FPS a second), like the wax box fire, and
## bright enough to read through the night tint.

const FPS := 12.0
## Seconds from the torch touching his feet to flames over his head.
const CLIMB := 3.2
## Seconds the torch shows in your hand before it touches him.
const TORCH := 0.9
## Seconds until his cardboard is charred black under the flames.
const CHAR_TIME := 15.0
## How tall the fire stands over him at full blaze (he's 136 px tall).
const FULL_HEIGHT := 176.0
const WIDTH := 104.0
## How far the flames make up for the night tint.
const LIFT := 0.35

const CORE := Color("fff3b0")
const YELLOW := Color("ffc83d")
const ORANGE := Color("f07a1c")
const RED := Color("b5361a")
const CHAR := Color(0.24, 0.19, 0.17)
const ASH := Color("5d5150")
const ASH_LIGHT := Color("8f8784")

## True for the heap of embers after the party.
var embers := false
## Megatron's sprite, darkened as he burns (null for embers).
var bear: CanvasItem

var _age := 999.0
var _clock := 0.0
var _rng := RandomNumberGenerator.new()
var _sparks: Array = []
var _light: NightLight
var _comp := Color.WHITE
var _torch_from := Vector2.INF
var _caught := false


func _init(as_embers := false, bear_sprite: CanvasItem = null) -> void:
	name = "MegatronBurn"
	embers = as_embers
	bear = bear_sprite
	z_index = 1
	# fire makes its own light: the lamps (its own included) mustn't wash
	# the reds and oranges out to yellow
	light_mask = 0


func _ready() -> void:
	_rng.seed = 909
	if not embers and Festivals.lit_ticks >= 0:
		_age = (Time.get_ticks_msec() - Festivals.lit_ticks) / 1000.0
	_caught = _age >= TORCH
	if not _caught:
		var world := get_tree().get_first_node_in_group("world")
		var player: Node2D = world.get("player") if world else null
		if player:
			_torch_from = to_local(player.global_position + Vector2(float(player.facing.x) * 10.0, -22.0))
	_light = NightLight.new()
	_light.name = "BurnLight"
	_light.position = Vector2(0, -20 if embers else -60)
	_light.radius = 120.0 if embers else 300.0
	_light.strength = 0.0
	_light.flicker = 0.45
	add_child(_light)
	_light.color = Color(1.0, 0.62, 0.3)
	_update_light()
	if embers and bear:
		bear.visible = false


## How far up him the fire has climbed, 0 (at his feet) to 1 (full).
func climb() -> float:
	if embers:
		return 0.0
	var u := clampf((_age - TORCH) / CLIMB, 0.0, 1.0)
	return 1.0 - pow(1.0 - u, 2.0)


## True once the flames are over his head.
func is_blazing() -> bool:
	return not embers and climb() >= 1.0


func _process(delta: float) -> void:
	_clock += delta
	# from the clock on the wall, not summed frame times: slow frames
	# mustn't slow the fire
	if not embers and Festivals.lit_ticks >= 0:
		_age = (Time.get_ticks_msec() - Festivals.lit_ticks) / 1000.0
	else:
		_age += delta
	if not _caught and _age >= TORCH:
		_caught = true
		Sound.play("fire_roar", 0.0, 0.02)
		Rumble.play("flare")
	var tint := NightLight.world_tint(get_tree())
	if tint and tint.visible:
		var c := tint.color
		_comp = Color(1.0 / maxf(c.r, 0.3), 1.0 / maxf(c.g, 0.3), 1.0 / maxf(c.b, 0.3))
	else:
		_comp = Color.WHITE
	_step_sparks(delta)
	_update_light()
	if bear and not embers:
		var charred := clampf((_age - TORCH) / CHAR_TIME, 0.0, 1.0)
		bear.modulate = Color.WHITE.lerp(CHAR, charred * 0.85)
	queue_redraw()


func _update_light() -> void:
	if _light == null:
		return
	if embers:
		_light.strength = 0.7
		_light.radius = 120.0
		return
	var c := climb()
	_light.strength = 0.5 + 1.0 * c if _caught else 0.35
	_light.radius = 140.0 + 200.0 * c
	_light.position = Vector2(0, -20.0 - 50.0 * c)


func _step_sparks(delta: float) -> void:
	var rate := 6.0 if embers else 40.0 * climb()
	var count := int(rate * delta + _rng.randf())
	for i in count:
		var h := 10.0 if embers else FULL_HEIGHT * climb()
		_sparks.append({"p": Vector2(_rng.randf_range(-0.45, 0.45) * WIDTH, -h * _rng.randf_range(0.5, 1.0)),
			"v": Vector2(_rng.randf_range(-16.0, 16.0), _rng.randf_range(-90.0, -40.0)),
			"life": _rng.randf_range(1.0, 2.6), "age": 0.0, "big": _rng.randf() < 0.25})
	for s: Dictionary in _sparks:
		s.age += delta
		s.v.x += sin(_clock * 3.0 + s.p.y * 0.1) * 14.0 * delta
		s.v *= 1.0 - 0.5 * delta
		s.p += s.v * delta
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return s.age < s.life)


func _lit(c: Color, amount := LIFT) -> Color:
	var k := Color(1, 1, 1).lerp(_comp, amount)
	return Color(c.r * k.r, c.g * k.g, c.b * k.b, c.a)


func _stepped(t: float) -> float:
	return floorf(t * FPS) / FPS


func _draw() -> void:
	var clock := _stepped(_clock)
	if embers:
		_draw_embers(clock)
	else:
		if not _caught:
			_draw_torch(clock)
		else:
			_draw_fire(clock)
	for s: Dictionary in _sparks:
		var fade: float = 1.0 - s.age / s.life
		var color: Color = YELLOW.lerp(RED, 1.0 - fade) if fade > 0.3 else RED
		var px: float = 2.0 if s.big and fade > 0.5 else 1.0
		draw_rect(Rect2(s.p.round(), Vector2(px, px)), _lit(color, 1.0))


## The torch in your hand on its way to his feet.
func _draw_torch(clock: float) -> void:
	var from := _torch_from if _torch_from != Vector2.INF else Vector2(-70, -20)
	var u := clampf(_age / TORCH, 0.0, 1.0)
	var at := from.lerp(Vector2(-18, -6), u * u).round()
	# the stick
	draw_rect(Rect2(at + Vector2(-1, 0), Vector2(2, 9)), Color("6a4628"))
	draw_rect(Rect2(at + Vector2(-2, -2), Vector2(4, 3)), Color("8a8270"))
	_flames(at + Vector2(0, -2), Vector2(7, 10), clock, 1)


## Flames climbing him from the feet, then over his head.
func _draw_fire(clock: float) -> void:
	var c := climb()
	# at first a ring of small flames round the feet, spreading out as they climb
	var height := lerpf(14.0, FULL_HEIGHT, c)
	var width := lerpf(40.0, WIDTH, minf(1.0, c * 1.6))
	# the embers along the ground under him
	draw_rect(Rect2(Vector2(-width * 0.45, -2).round(), Vector2(roundf(width * 0.9), 3)), _lit(RED))
	_flames(Vector2(0, 0), Vector2(width, height), clock, 7)
	# tongues licking up his sides ahead of the main fire
	if c > 0.15 and c < 1.0:
		for side: float in [-1.0, 1.0]:
			_flames(Vector2(side * width * 0.38, -height * 0.5), Vector2(12, height * 0.45), clock + side, 2)


## The heap where he stood: black and grey, glowing orange in the cracks, a
## few small flames still at it.
func _draw_embers(clock: float) -> void:
	for row in 10:
		var half := 46.0 * sqrt(1.0 - pow(row / 10.0, 2.0))
		draw_rect(Rect2(Vector2(-half, -row - 1).round(), Vector2(roundf(half * 2.0), 1)), ASH if row % 3 else Color("3a2f2f"))
	for i in 26:
		var x := roundf(sin(i * 12.9898) * 40.0)
		var y := -roundf(absf(sin(i * 78.233)) * 7.0) - 1.0
		var glow := 0.5 + 0.5 * sin(clock * 4.0 + i * 1.7)
		var color := ORANGE.lerp(YELLOW, glow) if i % 3 == 0 else RED.lerp(ORANGE, glow)
		draw_rect(Rect2(Vector2(x, y), Vector2(2, 1)), _lit(color, 1.0))
	for i in 3:
		_flames(Vector2(-24.0 + i * 24.0, -4), Vector2(10, 9.0 + 3.0 * sin(clock * 3.0 + i)), clock + i, 1)
	# grey ash rising off it
	for k in 4:
		var y := -14.0 - k * 6.0 - fmod(clock * 12.0, 6.0)
		PixelStamp.draw(self, [" + ", "+#.", " . "], Vector2(roundf(sin(clock * 2.0 + k) * 6.0) - 4.0 + k * 3.0, y), Color(ASH_LIGHT.r, ASH_LIGHT.g, ASH_LIGHT.b, 0.7 - k * 0.15))


## A fire of [param tongues] tongues, [param size] across and high, standing on [param base].
func _flames(base: Vector2, size: Vector2, clock: float, tongues: int) -> void:
	var layers := [[RED, 1.0, 1.0], [ORANGE, 0.82, 0.86], [YELLOW, 0.58, 0.62], [CORE, 0.3, 0.34]]
	for layer: Array in layers:
		var color: Color = layer[0]
		for j in tongues:
			var side := float(j) - (tongues - 1) / 2.0
			var middle := 1.0 - absf(side) / maxf(1.0, tongues / 2.0) * 0.6
			# each tongue its own height, so the top is ragged
			var own := 0.72 + 0.28 * absf(sin(j * 1.9 + 3.0))
			var wob := sin(clock * 9.0 + j * 2.1) * 0.5 + sin(clock * 13.0 + j * 0.7) * 0.5
			var h: float = size.y * middle * own * (0.8 + 0.2 * wob) * float(layer[2])
			var w: float = size.x / tongues * 1.8 * float(layer[1])
			var x0: float = base.x + side * size.x / tongues * 0.9
			_tongue(Vector2(x0, base.y), w, h, sin(clock * 7.0 + j * 1.7) * size.x / tongues * 0.4, _lit(color))


## One teardrop flame, drawn a pixel row at a time from its base.
func _tongue(base: Vector2, w: float, h: float, sway: float, color: Color) -> void:
	var rows := int(h)
	for r in rows:
		var u := float(r) / maxf(h, 1.0)
		var half := w * 0.5 * pow(1.0 - u, 0.85) * clampf(u * 5.0 + 0.45, 0.0, 1.0)
		if half < 0.5:
			continue
		var x := roundf(base.x + sway * u * u - half)
		draw_rect(Rect2(x, base.y - r - 1, roundf(half * 2.0), 1), color)
