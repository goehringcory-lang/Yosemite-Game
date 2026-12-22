class_name FallEdge
extends Control
## What a fall feels like at the edges of the screen (falls and the partner):
## the view darkens and beats like a heart as one gets close
## (ClimbFalls.dread), and air streaks past while you drop. It only draws; it
## never says anything the ring, the partner and the climber's legs don't.

## Darkest the corners get.
const DARK := 0.62
const STREAKS := 14

var session: ClimbSession
## 0..1, eased toward ClimbFalls.dread().
var dread := 0.0
## 0..1, how fast you are falling (FallsOverlay sets it).
var rush := 0.0
var still := false

var _beat := 0.0
var _time := 0.0
var _shade: GradientTexture2D
var _drawn := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0.05, 0.03, 0.08, 0.0), Color(0.05, 0.03, 0.08, 0.0), Color(0.05, 0.03, 0.08, 1.0)])
	_shade = GradientTexture2D.new()
	_shade.gradient = g
	_shade.fill = GradientTexture2D.FILL_RADIAL
	_shade.fill_from = Vector2(0.5, 0.5)
	_shade.fill_to = Vector2(1.06, 0.5)
	_shade.width = 128
	_shade.height = 128


## A slip just caught: the dark jumps in, then eases back to the dread.
func jolt() -> void:
	dread = 1.0
	_beat = 0.0


func step(delta: float) -> void:
	_time += delta
	var falls := session.sys.falls as ClimbFalls if session and session.sys else null
	dread = move_toward(dread, falls.dread() if falls else 0.0, delta * (1.6 if falls and falls.dread() > dread else 0.45))
	if dread > 0.0:
		_beat = fposmod(_beat + delta / LookSound.beat_seconds(dread), 1.0)
	else:
		_beat = 0.0
	if dread > 0.01 or rush > 0.01 or _drawn:
		queue_redraw()


func _draw() -> void:
	_drawn = dread > 0.01 or rush > 0.01
	if not _drawn:
		return
	var pulse := 0.0 if still else exp(-_beat * 5.0)
	var a := DARK * (smoothstep(0.15, 1.0, dread) * (0.75 + 0.25 * pulse) + 0.45 * rush)
	if a > 0.004:
		draw_texture_rect(_shade, Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, minf(a, DARK)))
	if rush > 0.05 and not still:
		for i in STREAKS:
			var k := float(i) / STREAKS
			# Down the two sides only, so the climber stays clear.
			var x := fposmod(k * 7.13, 1.0) * 0.24 * size.x
			if i % 2 == 1:
				x = size.x - x
			var y := size.y * (1.2 - 1.4 * fposmod(k * 3.7 + _time * (2.2 + fposmod(k * 5.3, 1.0)), 1.0))
			var length := (40.0 + 70.0 * fposmod(k * 9.1, 1.0)) * rush
			draw_line(Vector2(x, y), Vector2(x, y + length), Color(0.95, 0.96, 1.0, 0.2 * rush), 1.0)
