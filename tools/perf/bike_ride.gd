extends Node
## Rides a bike across the Valley at full tilt, the way a player in a hurry
## would, and checks that the park keeps up: every frame, whether part of the
## view had no area laid out in it yet ("bare"), how long the frame took,
## what World was doing, and where the bike was pulled up short or got stuck
## on something standing in the road.
##
## It plans the way from stop to stop over the pavement (BikeNetwork) and
## then only presses the direction keys, so the steering, the lanes and the
## dodging are the game's own.
## Environment:
##   RIDE_STOPS    "region:x,y;region:x,y;..." (region pixels). Default: STOPS
##   RIDE_KIND     "share" or "own" (default "own": all the paths)
##   RIDE_RUN      "0" to pedal along rather than stand on the pedals
##   RIDE_SLOW_MS  frames longer than this are listed (default 50)
## Run: godot --headless --path . res://tools/perf/bike_ride.tscn (loading
## and the game's own work), or with a window for the drawing too.

const STOPS := "curry_village:1500,1300;the_ahwahnee:1500,1100;yosemite_village:3400,1236;yosemite_village:704,1500;el_capitan_meadow:1200,700"
## How far along the way ahead it steers for, in pixels.
const LEAD := 110.0
## Making less than this much way in STUCK_AFTER seconds is being stuck.
const STUCK_PX := 40.0
const STUCK_AFTER := 1.6

var _world: Node
var _player: Player
var _way := PackedVector2Array()
var _at := 0
var _riding := false
var _last := 0
var _ms: PackedFloat32Array = []
var _bare := 0
var _bare_most := 0.0
var _bare_where: Dictionary = {}
var _speed := 0.0
var _slow_ms := 50.0
var _laid := ""


func _env(key: String, other: String) -> String:
	var value := OS.get_environment(key)
	return value if value != "" else other


func _ready() -> void:
	seed(7)
	_slow_ms = float(_env("RIDE_SLOW_MS", "50"))
	var stops: Array = []
	for stop in _env("RIDE_STOPS", STOPS).split(";", false):
		var bits := stop.split(":")
		var xy := bits[1].split(",")
		stops.append([bits[0], Vector2(float(xy[0]), float(xy[1]))])
	var started := Time.get_ticks_msec()
	var net := BikeNetwork.new(false)
	for i in range(1, stops.size()):
		var part := net.way(stops[i - 1][0], stops[i - 1][1], stops[i][0], stops[i][1])
		if part.is_empty():
			print("NO WAY from %s to %s" % [stops[i - 1], stops[i]])
		_way.append_array(part)
	print("planned a way of %d points in %d ms" % [_way.size(), Time.get_ticks_msec() - started])
	SaveManager.save_path = "user://bike_ride_save.json"
	SaveManager.delete_save()
	_world = load("res://scenes/world/world.tscn").instantiate()
	add_child(_world)
	_player = _world.player
	Park.open_world = true
	for i in 5:
		await get_tree().process_frame
	GameClock.minutes = 11 * 60
	await _world.go_to_region(stops[0][0], "")
	_player.global_position = _world.region.to_global(_way[0] - ValleyAtlas.pos(stops[0][0]))
	_world._arrived_at = Vector2.INF
	_world._settle_view()
	for i in 60:
		await get_tree().process_frame
	_player.can_act = true
	Bikes.own_paint = "poppy"
	var way := _way[3] - _way[0]
	Bikes.get_on(_env("RIDE_KIND", "own"), _player, _player.global_position, BikeRide.heading_for(way.normalized(), Vector2i(1, 0), 0.0))
	while not _player.ride:
		await get_tree().process_frame
	_world.stream.region_streamed_in.connect(func(r: Region) -> void: _laid += " laid " + r.region_id)
	_world.seam_crossed.connect(func(_s: Vector2) -> void: _laid += " crossed")
	_last = Time.get_ticks_usec()
	_riding = true
	await _ride()
	_riding = false
	_ms.sort()
	print("\nBIKE RIDE  %d px in %d frames; median %.1f ms, p99 %.1f ms, worst %.1f ms" % [Bikes.ridden + (_player.ride.gone if _player.ride else 0.0),
			_ms.size(), _ms[_ms.size() / 2], _ms[int(_ms.size() * 0.99)], _ms[-1]])
	print("bare ground in view: %d frames, at most %d px deep %s" % [_bare, _bare_most, _bare_where])
	SaveManager.delete_save()
	get_tree().quit()


## Where the player is in the atlas's frame.
func _here() -> Vector2:
	return ValleyAtlas.pos(_world.region.region_id) + _world.region.to_local(_player.global_position)


func _ride() -> void:
	if _env("RIDE_RUN", "1") != "0":
		Input.action_press("run")
	var since := 0.0
	var from := _here()
	while _at < _way.size() - 1:
		await get_tree().physics_frame
		if not _player.ride:
			print("OFF THE BIKE at %s %s" % [_world.region.region_id, _world.region.to_local(_player.global_position)])
			break
		var here := _here()
		# on to the point of the way nearest here, and steer past it
		while _at < _way.size() - 1 and _way[_at + 1].distance_to(here) <= _way[_at].distance_to(here) + 8.0:
			_at += 1
		var ahead := _at
		while ahead < _way.size() - 1 and _way[ahead].distance_to(here) < LEAD:
			ahead += 1
		_press((_way[ahead] - here).normalized())
		if ahead == _way.size() - 1 and _way[ahead].distance_to(here) < 40.0:
			break
		since += get_physics_process_delta_time()
		if since > STUCK_AFTER:
			if here.distance_to(from) < STUCK_PX:
				print("STUCK at %s %s heading %.1v against %s" % [_world.region.region_id, _world.region.to_local(_player.global_position).round(),
						(_way[ahead] - here).normalized(), _against((_way[ahead] - here).normalized())])
				# carried past it
				_at = mini(_at + 14, _way.size() - 1)
				_player.global_position += _way[_at] - here
			since = 0.0
			from = _here()
	_press(Vector2.ZERO)
	Input.action_release("run")


## What stands in the way along [param dir], if anything does.
func _against(dir: Vector2) -> String:
	var hit := KinematicCollision2D.new()
	if not _player.test_move(_player.global_transform, dir * 40.0, hit):
		return "nothing" if BikeGround.rideable(_world, _player.global_position + dir * 30.0) else "the pavement's edge"
	var node := hit.get_collider() as Node
	return "%s (%s)" % [node.get_parent().name if node.name in ["Body", "StaticBody2D", "Solid"] else node.name, node.get_class()]


func _press(dir: Vector2) -> void:
	for pair: Array in [["move_left", -dir.x], ["move_right", dir.x], ["move_up", -dir.y], ["move_down", dir.y]]:
		if pair[1] > 0.05:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


func _process(_delta: float) -> void:
	if not _riding:
		return
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0
	_last = now
	_ms.append(ms)
	var where: String = "%s %s" % [_world.region.region_id, _world.region.to_local(_player.global_position).round()]
	if ms > _slow_ms or _laid != "":
		print("%6.1f ms at %s v %d%s" % [ms, where, _player.ride.speed if _player.ride else 0.0, _laid])
	# (the frame of a crossing, the view is still in the last area's pixels)
	var crossed := _laid.contains("crossed")
	_laid = ""
	# an area whose ground is in view and isn't there yet
	var view: Rect2 = _world._view_rect()
	for id: String in ValleyAtlas.ids() if not crossed else []:
		var rect := ValleyAtlas.rect_in(_world.region.region_id, id).intersection(view)
		if id == _world.region.region_id or not rect.has_area() or minf(rect.size.x, rect.size.y) <= 66.0:
			continue # (the maps overlap by two tiles)
		if _world._extras.has(id) or (_world.seam and _world.seam.neighbor.region_id == id):
			continue
		_bare += 1
		_bare_most = maxf(_bare_most, minf(rect.size.x, rect.size.y))
		_bare_where["%s>%s" % [_world.region.region_id, id]] = _bare_where.get("%s>%s" % [_world.region.region_id, id], 0) + 1
	var speed: float = _player.ride.speed if _player.ride else 0.0
	if speed < 1.0 and _speed > 150.0:
		print("PULLED UP at %s from %d" % [where, _speed])
	_speed = speed
