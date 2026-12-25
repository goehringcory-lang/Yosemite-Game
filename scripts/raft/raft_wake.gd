class_name RaftWake
extends Node2D
## The white water a raft makes: a cushion where the bow pushes the river
## aside, flecks that drift off behind, and drops thrown up by paddles and
## bumps. Drawn a pixel at a time on the river under everything that floats,
## in the Valley's one frame, so it stays put on the water as areas change
## under it (RaftRide moves it).

const Z := -4
const FOAM := Color(0.95, 0.99, 0.98, 0.9)
const SOFT := Color(0.78, 0.93, 0.92, 0.6)
const DROP := Color(0.9, 0.98, 1.0, 0.95)
const MOST := 160

## [at, velocity, age, life, wide, high, up speed] for each fleck and drop; a
## drop has a height, and falls back.
var _flecks: Array = []
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	name = "RaftWake"
	z_index = Z


## What [param body] stirs up in [param delta]: more the faster it goes
## through the water.
func follow(body: RaftBody, delta: float) -> void:
	if body.beached:
		return
	var through := body.velocity - body.water
	var speed := through.length()
	var way := through.normalized() if speed > 4.0 else body.ahead()
	if speed > 9.0:
		var side := way.orthogonal()
		var flecks := speed * delta * 0.16
		while _rng.randf() < flecks:
			flecks -= 1.0
			var across := _rng.randf_range(-1.0, 1.0)
			var from := body.at + way * (20.0 + 20.0 * (1.0 - absf(across))) + side * across * 22.0
			var out := body.water + way * speed * 0.25 + side * signf(across) * (6.0 + speed * 0.14)
			_add(from, out, _rng.randf_range(0.5, 1.2), 3 + _rng.randi() % 3)
	# the river itself breaks a little round the hull
	if _rng.randf() < delta * (1.5 + body.water.length() * 0.05):
		var round_it := Vector2.from_angle(_rng.randf() * TAU)
		_add(body.at + Vector2(round_it.x * 42.0, round_it.y * 24.0), body.water, _rng.randf_range(0.6, 1.4), 2 + _rng.randi() % 3)


## Drops thrown up at [param at]: [param much] from 0 (a blade going in) to 1
## (the raft into a rock).
func splash(at: Vector2, much: float, carried := Vector2.ZERO) -> void:
	for i in roundi(lerpf(4.0, 26.0, much)):
		var out := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(6.0, lerpf(20.0, 58.0, much))
		_flecks.append([at, carried + Vector2(out.x, out.y * 0.6), 0.0, 1.5, 1 + int(_rng.randf() < much * 0.6), 1.0, _rng.randf_range(24.0, lerpf(44.0, 105.0, much))])
	for i in roundi(lerpf(2.0, 9.0, much)):
		_add(at + Vector2(_rng.randf_range(-8, 8), _rng.randf_range(-4, 4)) * (0.5 + much), carried, _rng.randf_range(0.4, 0.9), 3 + _rng.randi() % 4)


func _add(at: Vector2, velocity: Vector2, life: float, wide: int) -> void:
	if _flecks.size() < MOST:
		_flecks.append([at, velocity, 0.0, life, wide, 0.0, 0.0])


func step(delta: float) -> void:
	if _flecks.is_empty():
		return
	for f: Array in _flecks:
		f[2] += delta
		f[0] += f[1] * delta
		if f[5] > 0.0:
			f[6] -= 190.0 * delta
			f[5] += f[6] * delta
			if f[5] <= 0.0:
				f[2] = f[3] # back in the river
		else:
			f[1] = (f[1] as Vector2).lerp(Vector2.ZERO, minf(delta * 0.4, 1.0))
	_flecks = _flecks.filter(func(f: Array) -> bool: return f[2] < f[3])
	queue_redraw()


func _draw() -> void:
	for f: Array in _flecks:
		var at := (f[0] as Vector2) - Vector2(0, f[5])
		if f[5] > 0.0:
			draw_rect(Rect2(at.round(), Vector2(f[4], f[4])), DROP)
			continue
		var left: float = 1.0 - f[2] / f[3]
		var wide := maxi(ceili(f[4] * (0.4 + 0.6 * left)), 1)
		draw_rect(Rect2(at.round() - Vector2(floori(wide / 2.0), 0), Vector2(wide, 1)), FOAM if left > 0.6 else Color(SOFT, SOFT.a * left * 1.6))
