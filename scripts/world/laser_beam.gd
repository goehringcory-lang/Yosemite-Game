class_name LaserBeam
extends Node2D
## A green laser pointer's beam at night: a crisp one-pixel core with a soft
## glow round it, from the hand up across the screen into the sky, fading
## out with distance. The night air catches the light, so it shows only
## after dark: in daylight there's nothing but a faint stub at the lens.
##
## It's drawn on its own canvas layer above the world (sky_layer), which
## follows the camera, so the night tint doesn't dim it and trees and roofs
## don't hide it: it's up in the sky. A few motes of dust drift up through
## it, and held still for a moment a small star twinkles where it fades out.
## Used for your own pointer (PlayerLaser) and Dara's on the ballfield
## (SchoolField). The same LaserBeam draws nothing useful by day.

## 532 nm: a slightly yellowish green, the color of real pointers.
const CORE := Color(0.82, 1.0, 0.72)
const GREEN := Color(0.28, 1.0, 0.36)
## How long the beam is (world pixels) and how many steps it's faded in.
const LENGTH := 290.0
const STEPS := 36
## Seconds held still before the tip twinkles.
const TWINKLE_AFTER := 0.4

## Where it starts (world pixels: the lens in the hand).
var origin := Vector2.ZERO
## Which way it points (radians; straight up the screen is -PI/2).
var angle := -PI / 2.0
var length := LENGTH
## 0 off to 1 full night strength.
var level := 0.0

var _time := 0.0
var _still := 0.0
var _last_angle := 0.0
var _motes: Array[float] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add
	_rng.randomize()
	for i in 4:
		_motes.append(_rng.randf())


## The canvas layer the beams draw on, made once under [param near]'s scene
## root (World, or whatever holds it): above the world and its night tint,
## below the HUD and menus, and following the camera like the world does.
static func sky_layer(near: Node) -> CanvasLayer:
	var root := near.get_tree().current_scene if near.get_tree().current_scene else near.get_tree().root
	var layer := root.get_node_or_null("LaserSky") as CanvasLayer
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = "LaserSky"
		layer.layer = 3
		layer.follow_viewport_enabled = true
		root.add_child(layer)
	return layer


## How visible a beam is now: 0 indoors, a faint trace by day, full at night
## (the darkness NightLight and the headlamp go by).
static func night_level(tree: SceneTree) -> float:
	var dark := PlayerHeadlamp.darkness(tree)
	if dark < 0.0:
		return 0.0
	return lerpf(0.06, 1.0, smoothstep(0.2, 0.85, dark))


func _process(delta: float) -> void:
	_time += delta
	if absf(angle_difference(angle, _last_angle)) > 0.004:
		_still = 0.0
	else:
		_still += delta
	_last_angle = angle
	for i in _motes.size():
		_motes[i] += delta * (0.18 + 0.05 * i)
		if _motes[i] > 1.0:
			_motes[i] -= 1.0
	queue_redraw()


func _draw() -> void:
	if level <= 0.01:
		return
	var dir := Vector2.from_angle(angle)
	var from := origin.round()
	# ±8% shimmer in the air, never in width
	var shimmer := 0.92 + 0.08 * sin(_time * 7.0) * sin(_time * 2.3 + 1.0)
	var lit := level * shimmer
	var faint := level < 0.2
	var reach := length * (0.12 if faint else 1.0)
	for i in STEPS:
		var t0 := float(i) / STEPS
		var t1 := float(i + 1) / STEPS
		var a := from + dir * reach * t0
		var b := from + dir * reach * t1
		# bright from the lens, fading to nothing up in the sky
		var fade := pow(1.0 - t0, 1.35) * lit
		draw_line(a, b, Color(GREEN.r, GREEN.g, GREEN.b, 0.06 * fade), 9.0)
		draw_line(a, b, Color(GREEN.r, GREEN.g, GREEN.b, 0.14 * fade), 5.0)
		draw_line(a, b, Color(GREEN.r, GREEN.g, GREEN.b, 0.42 * fade), 3.0)
		draw_line(a.round(), b.round(), Color(CORE.r, CORE.g, CORE.b, minf(fade + 0.1, 1.0)), 1.0)
	# the lens, and the little bloom round it
	draw_circle(from, 4.0, Color(GREEN.r, GREEN.g, GREEN.b, 0.18 * lit))
	draw_rect(Rect2(from - Vector2(1, 1), Vector2(2, 2)), Color(CORE.r, CORE.g, CORE.b, minf(lit * 1.2, 1.0)))
	if faint:
		return
	# dust drifting up the beam, catching the light
	for m in _motes:
		var p := (from + dir * reach * m * 0.85).round()
		draw_rect(Rect2(p, Vector2.ONE), Color(1, 1, 1, 0.6 * lit * (1.0 - m)))
	# held still: a small star twinkles where the beam fades out
	if _still > TWINKLE_AFTER:
		var tw := smoothstep(TWINKLE_AFTER, TWINKLE_AFTER + 0.5, _still) * (0.6 + 0.4 * sin(_time * 5.0))
		var tip := (from + dir * reach * 0.86).round()
		var c := Color(0.9, 1.0, 0.9, 0.85 * tw * level)
		draw_rect(Rect2(tip, Vector2.ONE), c)
		var arm := 1 + int(tw * 2.5)
		for k in range(1, arm + 1):
			var fall := Color(c.r, c.g, c.b, c.a * (1.0 - float(k) / (arm + 1)))
			draw_rect(Rect2(tip + Vector2(k, 0), Vector2.ONE), fall)
			draw_rect(Rect2(tip + Vector2(-k, 0), Vector2.ONE), fall)
			draw_rect(Rect2(tip + Vector2(0, k), Vector2.ONE), fall)
			draw_rect(Rect2(tip + Vector2(0, -k), Vector2.ONE), fall)
