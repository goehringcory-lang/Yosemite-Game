class_name Footfall
extends Node2D
## Little touches as the player moves: a puff of dust and a footstep sound at
## each step (kicked-up snow on snowy days, a splash when it rains, boards and
## no dust indoors). Pixel puffs in a small pool, drawn in world space so
## they stay where they were made, no two quite alike. Running kicks up a
## bigger spray, pulling up from a run skids a spray out ahead of the feet,
## and a landing ([method land]) throws a ring of dust. Player adds one as a
## child, and so does everyone walking about (NPC), [member quiet]: their
## steps make no sound. Breath in the cold is Breath's, and tracks in the
## snow are Footprints' (both World's).

## Pixels walked between steps (the walk cycle's footfalls).
const STEP_DISTANCE := 20.0
## Someone else's step ([member quiet]): this much under the sound's level,
## and heard only this many pixels off (Sound.play_at).
const QUIET_STEP_DB := -15.0
const QUIET_STEP_REACH := 220.0
const PUFF_LIFE := 0.45
const MAX_PUFFS := 12
## The snow on the ground it takes for steps to kick up powder.
const PRINT_SNOW := 0.3

## Each puff: [position, age, kind (0 dust, 2 a running kick, 3 wading rings,
## 4 a skid, 5 a landing, 6 pushing off into a run, 7 wading in), color,
## direction, seed (0..1, so no two puffs are drawn quite alike)].
const CLODS: Array[PackedStringArray] = [["W#", " ="], [" W", "#="], ["#W+", " = "]]

var _puffs: Array = []
var _walked := 0.0
var _left := false
var _last := Vector2.ZERO
## Puffs were drawn last frame, so the frame after the last one clears them.
var _puffed := false
## Soft footsteps heard only near (for other people's feet).
var quiet := false
## The walker says when each foot comes down ([method step]), so the steps
## land with the feet in its walk cycle rather than every STEP_DISTANCE.
var paced := false
## Faster than this (pixels a second), the feet kick up a spray.
const RUN_SPEED := 220.0
const RUN_SPEED_SQ := RUN_SPEED * RUN_SPEED
var _running := false
## Running last frame, to see the feet push off into a run.
var _was_running := false
## Seconds since the feet last ran: a run that only dipped under the pace a
## moment (a corner, a slope of the stick) doesn't push off again.
var _walked_for := 1.0
const PUSH_OFF_AFTER := 0.3
## What the last step came down on, to see the feet go into water.
var _last_surface := ""
## The body's speed when last looked at, to see it pull up from a run.
var _pace := 0.0
## Which way the body was running, to see it turn hard back.
var _heading := Vector2.ZERO
## Wading: the rings a step leaves on the water.
const SPLASH_COLOR := Color(0.86, 0.94, 1.0, 0.7)
var _parent_body: Node2D
var _mover: CharacterBody2D
var _cached_region: Region
var _region_dirty := true


## Reuse the footstep sample for animation instead of querying terrain
## on every physics tick.
func high_step() -> bool:
	return _last_surface in ["step_splash", "step_snow"]


func _notification(what: int) -> void:
	if what == NOTIFICATION_PARENTED or what == NOTIFICATION_ENTER_TREE:
		_parent_body = get_parent() as Node2D
		_mover = _parent_body as CharacterBody2D
		_region_dirty = true


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	# Step puffs lie on the ground, under people and props.
	z_index = -5
	z_as_relative = false
	_parent_body = get_parent() as Node2D
	_mover = _parent_body as CharacterBody2D
	_last = _parent_body.global_position if _parent_body else Vector2.ZERO


func _body() -> Node2D:
	return _parent_body


## Off the ground, riding a bike ([param up]), the feet leave nothing behind
## until they're back on it.
func lift(up: bool) -> void:
	set_process(not up)
	_puffs.clear()
	queue_redraw()
	_last = _parent_body.global_position if _parent_body else _last
	_last_surface = ""
	_pace = 0.0
	_heading = Vector2.ZERO
	_was_running = false


func _process(delta: float) -> void:
	var body := _parent_body
	if body == null:
		return
	var feet := body.global_position
	var moved := 0.0
	if feet != _last:
		moved = feet.distance_to(_last)
		_last = feet
	# Read from the body's own speed where it has one: that holds between
	# physics ticks (the feet only move on the tick, so the distance covered
	# in one drawn frame reads as a run on a fast screen).
	var mover := _mover
	if mover:
		var speed_sq := mover.get_real_velocity().length_squared()
		_running = speed_sq > RUN_SPEED_SQ
		# Stopping dead from a run, or turning hard back the way you came.
		var going := mover.get_real_velocity()
		if _pace > RUN_SPEED and speed_sq < 1.0:
			_skid(feet, _heading)
		elif _running and _heading != Vector2.ZERO and going.normalized().dot(_heading) < -0.5:
			_skid(feet, _heading)
		if _running:
			_heading = going.normalized()
		elif speed_sq < 1.0:
			_heading = Vector2.ZERO
		_pace = sqrt(speed_sq) if _running else 0.0
		if _running and not _was_running and not quiet and _walked_for >= PUSH_OFF_AFTER:
			_push_off(feet, going.normalized())
		_walked_for = 0.0 if _running else _walked_for + delta
		_was_running = _running
	else:
		_running = delta > 0.0 and moved / delta > RUN_SPEED
	# A jump (a door, a spawn) is not a step, and the next step there is no
	# wading in.
	if moved >= 16.0:
		_last_surface = ""
	if moved > 0.0 and moved < 16.0 and not paced:
		_walked += moved
		if _walked >= STEP_DISTANCE:
			_walked = 0.0
			_left = not _left
			_step(feet + Vector2(-4 if _left else 4, 0))
	var i := 0
	while i < _puffs.size():
		var puff: Array = _puffs[i]
		puff[1] += delta
		if puff[1] >= PUFF_LIFE * (1.6 if puff[2] == 5 else 1.0):
			_puffs.remove_at(i)
		else:
			i += 1
	var puffing := not _puffs.is_empty()
	if visible != puffing:
		visible = puffing
	if puffing or _puffed:
		queue_redraw()
	_puffed = puffing


## A foot coming down now, one side then the other (for a [member paced]
## walker).
func step() -> void:
	if _parent_body == null:
		return
	_left = not _left
	_step(_parent_body.global_position + Vector2(-4 if _left else 4, 0))


func _step(at: Vector2) -> void:
	var surface := surface_at(at)
	if not quiet:
		_step_sound(at, surface)
	else:
		# other people's feet: soft, and only close by
		Sound.play_at(surface, at, QUIET_STEP_DB, QUIET_STEP_REACH, 0.1)
	if _indoors():
		return
	var wading_in := surface == "step_splash" and _last_surface != "" and _last_surface != "step_splash" and not quiet
	_last_surface = surface
	var color := _ground_color(surface)
	if color.a <= 0.0:
		return # frozen ground, the road, boards: no dust
	var behind := Vector2.ZERO
	if _parent_body and "facing" in _parent_body:
		behind = -Vector2(_parent_body.get("facing"))
	var kind := 2 if _running else 0
	if surface == "step_splash":
		# the first step in throws up a splash; after that, rings
		kind = 7 if wading_in else 3
		if wading_in and _parent_body:
			Sparkle.burst(_parent_body.get_parent(), at + Vector2(0, -2), Sparkle.SPLASH)
	if surface == "step_grass":
		# the grass lies flat a moment where the foot came down
		var tracks := get_tree().get_first_node_in_group("footprints")
		if tracks:
			tracks.trample(at, -1.0 if _left else 1.0)
		if not _running:
			return # a walk through grass bends it; only a run throws flecks
	_add([at, 0.0, kind, color, behind, randf()])


## What the feet kick up from [param surface] (a footstep id, see
## [method surface_at]): dust off dirt and gravel, a few green flecks off
## grass, a faint pale puff off granite, rings in a creek, spray in the
## rain, powder in the snow, less off damp spring earth, and nothing (alpha
## 0) off frozen ground, the road or boards.
func _ground_color(surface := "step_dirt") -> Color:
	match surface:
		"step_splash":
			return SPLASH_COLOR
		"step_snow":
			return Color(0.96, 0.98, 1.0, 0.8)
		"step_wood", "step_paved":
			# hard and swept: only rain and snow on the boards kick anything up
			if Weather.today().snow > 0.0 or Seasons.snow_cover() >= PRINT_SNOW:
				return Color(0.96, 0.98, 1.0, 0.6)
			return Color(0.8, 0.88, 1.0, 0.5) if Weather.rain_now() > 0.0 else Color(0, 0, 0, 0)
	var color := Color(0.8, 0.72, 0.56, 0.45)
	if surface == "step_grass":
		color = Color(0.56, 0.68, 0.38, 0.45)
	elif surface == "step_rock":
		color = Color(0.86, 0.83, 0.78, 0.35)
	elif surface == "step_gravel":
		color = Color(0.78, 0.74, 0.66, 0.55)
	var weather := Weather.today()
	if Weather.rain_now() > 0.0:
		color = Color(0.8, 0.88, 1.0, 0.65)
	elif weather.snow > 0.0 or Seasons.snow_cover() >= PRINT_SNOW:
		color = Color(0.96, 0.98, 1.0, 0.8)
	elif GameClock.season == GameClock.Season.WINTER:
		color.a = 0.0
	elif GameClock.season == GameClock.Season.SPRING:
		color.a *= 0.7
	return color


## Pulling up from a run: the feet skid and throw a spray on ahead, the way
## they were going ([param heading]).
func _skid(feet: Vector2, heading := Vector2.ZERO) -> void:
	if _indoors():
		return
	var color := _ground_color(surface_at(feet))
	if color.a <= 0.0:
		return
	_add([feet, 0.0, 4, color, heading, randf()])


## Breaking into a run: the heels push off and kick a little spray back
## the way you came ([param heading] is where you're going).
func _push_off(feet: Vector2, heading: Vector2) -> void:
	if _indoors() or heading == Vector2.ZERO:
		return
	var surface := surface_at(feet)
	if surface == "step_splash":
		return # the wading rings say enough
	var color := _ground_color(surface)
	if color.a <= 0.0:
		return
	_add([feet, 0.0, 6, color, -heading, randf()])


## Coming down from a jump or a hop: a ring of dust round the feet,
## [param strength] 0 (a hop) to 1 (a big drop).
func land(strength := 0.5) -> void:
	if _parent_body == null or _indoors():
		return
	var feet := _parent_body.global_position
	var color := _ground_color(surface_at(feet))
	if color.a <= 0.0:
		return
	_add([feet, 0.0, 5, color, Vector2(clampf(strength, 0.0, 1.0), 0), randf()])


## A footstep, by what's underfoot (surface): boards indoors and on bridges,
## a splash wading a creek, a crunch in snow, and granite, grass, gravel, the
## road or plain dirt by the ground tile. In the rain soft ground squelches,
## and a hard step (granite, the road, boards) keeps its own sound with a
## little wet slap under it.
func _step_sound(at: Vector2, surface: String) -> void:
	Sound.play(surface, -9.0, 0.08)
	if surface in HARD_STEPS and not _indoors() and Weather.rain_now() > 0.0:
		Sound.play("step_wet", -17.0, 0.05, 1.15)


## Ground kinds (Terrain) and the footstep each one makes. Anything not here
## (the forest floor, trails, camps, around buildings) is dirt and duff.
const _Terrain := preload("res://scripts/world/terrain.gd")
const SURFACE_STEPS := {
	_Terrain.GRANITE: "step_rock", _Terrain.TALUS: "step_rock", _Terrain.CLIFF: "step_rock",
	_Terrain.MEADOW: "step_grass", _Terrain.LAWN: "step_grass", _Terrain.FOOTHILL: "step_grass",
	_Terrain.WET_MEADOW: "step_wet",
	_Terrain.SAND: "step_gravel", _Terrain.SUBALPINE: "step_gravel", _Terrain.ALPINE: "step_gravel", _Terrain.SCREE: "step_gravel",
	_Terrain.ROAD: "step_paved", _Terrain.PARKING: "step_paved", _Terrain.PAVED: "step_paved",
	_Terrain.BRIDGE: "step_wood",
	_Terrain.CREEK: "step_splash", _Terrain.RIVER: "step_splash", _Terrain.LAKE: "step_splash",
	_Terrain.SNOW: "step_snow",
}
## Steps that stay themselves in the rain (a wet slap goes under them).
const HARD_STEPS := ["step_rock", "step_paved", "step_wood"]
## Soft ground, which turns to a squelch in the rain.
const SOFT_STEPS := ["step_dirt", "step_grass"]


## The footstep sound (a Sound id) for a step at [param at] (global): the
## ground tile there, then the weather on top. Snow lying on the ground or
## falling covers everything but boards and water; rain turns soft ground to
## a squelch.
func surface_at(at: Vector2) -> String:
	if _indoors():
		return "step_wood"
	var surface := _tile_step(at)
	if surface in ["step_wood", "step_splash"]:
		return surface
	if surface == "step_snow" or Weather.today().snow > 0.0 or Seasons.snow_cover() >= PRINT_SNOW:
		return "step_snow"
	if surface in SOFT_STEPS and Weather.rain_now() > 0.0:
		return "step_wet"
	return surface


func _tile_step(at: Vector2) -> String:
	var region := _region()
	var ground: TileMapLayer = region.get_ground() if region else null
	if ground == null:
		return "step_dirt"
	var cell := ground.local_to_map(ground.to_local(at))
	if ground.get_cell_source_id(cell) != ForageSpawner.SOURCE_TERRAIN:
		return "step_dirt"
	return SURFACE_STEPS.get(ground.get_cell_atlas_coords(cell).y, "step_dirt")


func _add(puff: Array) -> void:
	if _puffs.size() >= MAX_PUFFS:
		_puffs.pop_front()
	_puffs.append(puff)
	visible = true



func _indoors() -> bool:
	var region := _region()
	return region != null and region.indoors


func _region() -> Region:
	if _region_dirty or not is_instance_valid(_cached_region):
		_region_dirty = false
		var node := get_parent()
		while node and not node is Region:
			node = node.get_parent()
		_cached_region = node as Region
	return _cached_region


func _draw() -> void:
	for puff: Array in _puffs:
		var kind: int = puff[2]
		var t: float = puff[1] / (PUFF_LIFE * (1.6 if kind == 5 else 1.0))
		var p: Vector2 = (puff[0] as Vector2).floor()
		var c: Color = puff[3]
		c.a *= 1.0 - t
		var seed_of: float = puff[5] if puff.size() > 5 else 0.5
		if kind == 7:
			# wading in: a wide ring, and drops thrown up and falling back
			var wide := floorf(3.0 + t * 8.0)
			draw_rect(Rect2(p + Vector2(-wide, 0), Vector2(wide * 2.0, 1)), c)
			draw_rect(Rect2(p + Vector2(-wide + 2.0, -2), Vector2(wide * 2.0 - 4.0, 1)), Color(c, c.a * 0.6))
			var drops := 3 if Settings.low() else 5
			for i in drops:
				var side := (float(i) - float(drops - 1) / 2.0) * 3.0
				var up := floorf((14.0 + 4.0 * fposmod(seed_of * 3.0 + i * 0.41, 1.0)) * t - 26.0 * t * t)
				draw_rect(Rect2((p + Vector2(side * (1.0 + t), -2.0 - up)).floor(), Vector2(1, 2) if i % 2 == 0 else Vector2(1, 1)), c)
			continue
		if kind == 6:
			# pushing off: three or four motes flung back off the heels, low
			var back6: Vector2 = puff[4]
			var count6 := 2 if Settings.low() else 3 + int(seed_of * 2.0)
			var side6 := Vector2(-back6.y, back6.x)
			for i in count6:
				var reach6 := (6.0 + 2.0 * float(i % 2)) * minf(1.0, t * 2.0)
				var fan6 := float(i - count6 / 2) * 2.0
				var hop6 := -floorf(4.0 * t * (1.0 - t) * 2.0)
				_clod(p + back6 * reach6 + side6 * fan6 + Vector2(0, hop6), c, i)
			continue
		if kind == 3:
			# wading: a ring spreading on the water round the step, and a
			# couple of drops flicked up
			var r := floorf(2.0 + t * 6.0)
			draw_rect(Rect2(p + Vector2(-r, 0), Vector2(r * 2.0, 1)), c)
			draw_rect(Rect2(p + Vector2(-r + 2.0, -2), Vector2(r * 2.0 - 4.0, 1)), Color(c, c.a * 0.6))
			if t < 0.4:
				var up := floorf(t * 20.0)
				draw_rect(Rect2(p + Vector2(-3, -3 - up), Vector2(1, 1)), c)
				draw_rect(Rect2(p + Vector2(3, -4 - up), Vector2(1, 1)), c)
			continue
		if kind == 2:
			# a running kick: a spray flung back off the toe, arcing down
			var back: Vector2 = puff[4]
			for i in 4:
				var jitter := floorf(fposmod(seed_of * 7.0 + i * 0.37, 1.0) * 3.0) - 1.0
				var fly := back * (4.0 + i * 3.0) * (0.4 + t) + Vector2((i - 1.5) * 3.0 + jitter, -8.0 * t * (1.0 - t) * (2.0 + i))
				_clod(p + fly, c, i)
			continue
		if kind == 4:
			# a skid: a low spray thrown on ahead, fanning out and settling
			var ahead: Vector2 = puff[4]
			var side := Vector2(-ahead.y, ahead.x)
			for i in 5:
				var fan := float(i - 2) * (2.0 + t * 4.0)
				var reach := (6.0 + 6.0 * fposmod(seed_of * 5.0 + i * 0.29, 1.0)) * (0.3 + t)
				var hop := -floorf(5.0 * t * (1.0 - t) * (1.0 + (i % 2)))
				_clod(p + ahead * reach + side * fan + Vector2(0, hop), c, i)
			continue
		if kind == 5:
			# a landing: a flat ring of dust thrown out round the feet
			var strength: float = (puff[4] as Vector2).x
			var count := 6 + int(strength * 4.0)
			var r := floorf((3.0 + t * (6.0 + strength * 8.0)) * 0.5) * 2.0
			for i in count:
				var ang := TAU * (float(i) + seed_of) / count
				var at := p + Vector2(cos(ang) * r, sin(ang) * r * 0.45 - floorf(t * 2.0) * 2.0)
				_clod(at, c, i)
			continue
		# Two to four motes spreading out from the heel and settling,
		# drifting a little back the way the foot pushed off; each step
		# a little different.
		p += ((puff[4] as Vector2) * floorf(t * 3.0)).floor()
		var motes := 2 + int(seed_of * 3.0)
		var spread := floorf(1.0 + t * 3.0) * 2.0
		var lift := floorf(t * 2.0) * 2.0
		for i in motes:
			var r := fposmod(seed_of * 13.0 + i * 0.618, 1.0)
			var dx := (spread + floorf(r * 2.0) * 2.0) * (1.0 if i % 2 == 0 else -1.0)
			var dy := -lift - (2.0 if i >= 2 and t < 0.5 else 0.0) - floorf(r * 1.5)
			_clod(p + Vector2(dx, dy), c, i)


## One crumb of dust or spray, three or four pixels, no two the same shape.
func _clod(at: Vector2, c: Color, i: int) -> void:
	PixelStamp.draw(self, CLODS[i % CLODS.size()], at + Vector2.ONE, Color(c.r * PixelStamp.LIFT, c.g * PixelStamp.LIFT, c.b * PixelStamp.LIFT, c.a))
