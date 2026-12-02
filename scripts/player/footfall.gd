class_name Footfall
extends Node2D
## Little touches as the player moves: a puff of dust and a footstep sound at
## each step (kicked-up snow on snowy days, a splash when it rains, boards and
## no dust indoors), and on cold mornings and all winter, a breath of fog in
## front of their face. Pixel puffs in a small pool, drawn in world space so
## they stay where they were made. Where snow lies on the ground
## (Seasons.snow_cover), each step also leaves a boot print that stays for
## the rest of the day, unless fresh snow fills it in. Running kicks up a
## bigger spray, and pulling up from a run skids a puff out either side of
## the feet. Player adds one as a child, and so does everyone walking
## about (NPC), [member quiet]: their steps make no sound.

## Pixels walked between steps (the walk cycle's footfalls).
const STEP_DISTANCE := 20.0
## Someone else's step ([member quiet]): this much under the sound's level,
## and heard only this many pixels off (Sound.play_at).
const QUIET_STEP_DB := -15.0
const QUIET_STEP_REACH := 220.0
const PUFF_LIFE := 0.45
const BREATH_LIFE := 1.1
const BREATH_EVERY := 2.4
const MAX_PUFFS := 12
## Boot prints kept at once (the oldest go first), the snow it takes to hold
## them, and how long fresh snow takes to fill one in, in seconds.
const MAX_PRINTS := 240
const PRINT_SNOW := 0.3
const PRINT_FILL := 90.0

## Each puff: [position, age, kind (0 dust, 1 breath, 2 a running kick),
## color, direction].
var _puffs: Array = []
var _walked := 0.0
var _left := false
var _breath_timer := 1.0
var _last := Vector2.ZERO
var _breath: Node2D
## Each print: [position, region id, left foot, age in seconds].
var _prints: Array = []
var _prints_day := -1
var _print_layer: Node2D
## The prints changed (one made, filling in, gone, or the walker is in
## another region), so their layer draws again. Up to MAX_PRINTS of them for
## each walker, the player and everyone walking about, so they aren't drawn
## again every frame while they lie still.
var _prints_dirty := false
var _prints_region := ""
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
	_breath = Node2D.new()
	_breath.name = "Breath"
	_breath.z_index = 5
	_breath.z_as_relative = false
	_breath.draw.connect(_draw_breath)
	add_child(_breath)
	# Prints sit flat in the snow, under the puffs.
	_print_layer = Node2D.new()
	_print_layer.name = "Prints"
	_print_layer.z_index = -6
	_print_layer.z_as_relative = false
	_print_layer.draw.connect(_draw_prints)
	add_child(_print_layer)
	_parent_body = get_parent() as Node2D
	_mover = _parent_body as CharacterBody2D
	_last = _parent_body.global_position if _parent_body else Vector2.ZERO


func _body() -> Node2D:
	return _parent_body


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
			_skid(feet)
		elif _running and _heading != Vector2.ZERO and going.normalized().dot(_heading) < -0.5:
			_skid(feet)
		if _running:
			_heading = going.normalized()
		elif speed_sq < 1.0:
			_heading = Vector2.ZERO
		_pace = sqrt(speed_sq) if _running else 0.0
	else:
		_running = delta > 0.0 and moved / delta > RUN_SPEED
	# A jump (a door, a spawn) is not a step.
	if moved > 0.0 and moved < 16.0 and not paced:
		_walked += moved
		if _walked >= STEP_DISTANCE:
			_walked = 0.0
			_left = not _left
			_step(feet + Vector2(-4 if _left else 4, 0))
	_breath_timer -= delta
	if _breath_timer <= 0.0:
		_breath_timer = BREATH_EVERY + randf() * 0.6
		if _cold():
			var facing: Vector2i = body.get("facing") if "facing" in body else Vector2i.DOWN
			var mouth := feet + Vector2(0, -32) + Vector2(facing) * Vector2(10, 4)
			_add([mouth, 0.0, 1, Color(0.95, 0.97, 1.0, 0.55), Vector2(facing.x * 8.0, -6.0)])
	var i := 0
	while i < _puffs.size():
		var puff: Array = _puffs[i]
		puff[1] += delta
		if puff[1] >= (BREATH_LIFE if puff[2] == 1 else PUFF_LIFE):
			_puffs.remove_at(i)
		else:
			i += 1
	_age_prints(delta)
	var puffing := not _puffs.is_empty()
	var want_visible := puffing or not _prints.is_empty()
	if visible != want_visible:
		visible = want_visible
	if puffing or _puffed:
		queue_redraw()
		_breath.queue_redraw()
	_puffed = puffing
	if _prints_dirty:
		_prints_dirty = false
		_print_layer.queue_redraw()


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
	if Seasons.snow_cover() >= PRINT_SNOW:
		var region := _region()
		_prints.append([at.floor(), region.region_id if region else "", _left, 0.0])
		if _prints.size() > MAX_PRINTS:
			_prints.pop_front()
		_prints_dirty = true
	var color := _ground_color(surface)
	if color.a <= 0.0:
		return # frozen ground, the road, boards: no dust
	var behind := Vector2.ZERO
	if _parent_body and "facing" in _parent_body:
		behind = -Vector2(_parent_body.get("facing"))
	var kind := 2 if _running else 0
	if surface == "step_splash":
		kind = 3
	_add([at, 0.0, kind, color, behind])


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
	var color := Color(0.8, 0.72, 0.56, 0.6)
	if surface == "step_grass":
		color = Color(0.56, 0.68, 0.38, 0.55)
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
		color.a = 0.4
	return color


## Pulling up from a run: the feet skid and throw a puff either side.
func _skid(feet: Vector2) -> void:
	if _indoors():
		return
	var color := _ground_color(surface_at(feet))
	if color.a <= 0.0:
		return
	_add([feet + Vector2(-5, 0), 0.0, 0, color, Vector2.ZERO])
	_add([feet + Vector2(5, 0), 0.0, 0, color, Vector2.ZERO])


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


func _cold() -> bool:
	if _indoors():
		return false
	var hour := GameClock.hour
	match GameClock.season:
		GameClock.Season.WINTER:
			return true
		GameClock.Season.FALL, GameClock.Season.SPRING:
			return hour < 9 or hour >= 21
	return false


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


## Prints last the day; falling snow fills them in.
func _age_prints(delta: float) -> void:
	var today := (GameClock.year * 4 + GameClock.season) * 32 + GameClock.day
	if today != _prints_day:
		_prints_day = today
		if not _prints.is_empty():
			_prints.clear()
			_prints_dirty = true
	if _prints.is_empty():
		return
	var region := _region()
	var here := region.region_id if region else ""
	if here != _prints_region:
		_prints_region = here
		_prints_dirty = true
	if Weather.today().snow <= 0.0:
		return
	_prints_dirty = true # fading as the snow fills them in
	var i := 0
	while i < _prints.size():
		_prints[i][3] += delta
		if _prints[i][3] >= PRINT_FILL:
			_prints.remove_at(i)
		else:
			i += 1


## Each boot print: a sole and a heel pressed into the snow, in shadow blue.
func _draw_prints() -> void:
	var region := _region()
	var here := region.region_id if region else ""
	for mark: Array in _prints:
		if mark[1] != here:
			continue
		var p: Vector2 = mark[0]
		var c := Color(0.62, 0.71, 0.86, 0.75 * (1.0 - mark[3] / PRINT_FILL))
		var x := -2.0 if mark[2] else 0.0
		_print_layer.draw_rect(Rect2(p + Vector2(x, -6), Vector2(4, 4)), c)
		_print_layer.draw_rect(Rect2(p + Vector2(x, 0), Vector2(4, 2)), c)


func _draw() -> void:
	for puff: Array in _puffs:
		if puff[2] == 1:
			continue
		var t: float = puff[1] / PUFF_LIFE
		var p: Vector2 = (puff[0] as Vector2).floor()
		var c: Color = puff[3]
		c.a *= 1.0 - t
		if puff[2] == 3:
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
		if puff[2] == 2:
			# a running kick: a spray flung back off the toe, arcing down
			var back: Vector2 = puff[4]
			for i in 4:
				var fly := back * (4.0 + i * 3.0) * (0.4 + t) + Vector2((i - 1.5) * 3.0, -8.0 * t * (1.0 - t) * (2.0 + i))
				draw_rect(Rect2((p + fly).floor(), Vector2(2, 2)), c)
			continue
		# Three motes spreading out from the heel and settling, drifting a
		# little back the way the foot pushed off.
		p += ((puff[4] as Vector2) * floorf(t * 3.0)).floor()
		var spread := floorf(1.0 + t * 3.0) * 2.0
		var lift := floorf(t * 2.0) * 2.0
		draw_rect(Rect2(p + Vector2(-spread, -lift), Vector2(2, 2)), c)
		draw_rect(Rect2(p + Vector2(spread, -lift), Vector2(2, 2)), c)
		if t < 0.5:
			draw_rect(Rect2(p + Vector2(0, -2 - lift), Vector2(2, 2)), c)


func _draw_breath() -> void:
	for puff: Array in _puffs:
		if puff[2] != 1:
			continue
		var t: float = puff[1] / BREATH_LIFE
		var p: Vector2 = ((puff[0] as Vector2) + (puff[4] as Vector2) * t).floor()
		var c: Color = puff[3]
		c.a *= 1.0 - t
		# A little cloud that grows from one pixel to a soft plus.
		_breath.draw_rect(Rect2(p, Vector2(2, 2)), c)
		if t > 0.15:
			_breath.draw_rect(Rect2(p + Vector2(-2, 0), Vector2(6, 2)), Color(c, c.a * 0.7))
		if t > 0.4:
			_breath.draw_rect(Rect2(p + Vector2(0, -2), Vector2(2, 6)), Color(c, c.a * 0.5))
