class_name MuleString
extends Node2D
## A packer's string (PackTrains): the packer up on a saddle horse in place
## of walking, and the mules strung out behind, each tied by its lead rope to
## the one in front, stepping where the one ahead stepped. Put under a
## Traveler whose plan has "string" (Travelers.plans); it follows the
## packer's own trail of steps, so the string bends round the switchbacks,
## bunches up when the packer stops at a corral, and stands in line there.
##
## The art is assets/sprites/pack_string.png (tools/wildlife/animals):
## five loaded mule rows, a row of the same mules bare (TuolumneStables'
## corral), then the horse and rider, all facing right.

const ART := preload("res://assets/sprites/pack_string.png")
const MULE_SIZE := Vector2i(48, 44)
const HORSE_SIZE := Vector2i(48, 60)
const MULE_ROWS := 5
## The row of bare mules at rest (one coat a frame, then each again with an
## ear and its tail flicked), and the horse's row.
const BARE_ROW := 5
const HORSE_ROW := 6
## Pixels from one animal's feet to the next one's along the trail.
const SPACING := 46.0
## The first mule's distance behind the horse.
const FIRST := 46.0
## Keep a step in the trail every so many pixels walked.
const STEP := 3.0
## A move further than this in one tick is a jump, not a step.
const JUMP := 64.0
const ROPE := Color("c8bc98")
## The frames: eight of the walk, two standing (the second with an ear laid
## back) and two at rest, head low (the second with a swish of the tail).
const WALK_FRAMES := 8
const STAND := 8
const REST := 10
## Pixels of trail a cycle of the walk covers, so the hooves don't slide.
const STRIDE := 14.8
## Standing, each animal stirs once in so many seconds, for so long.
const STIR_EVERY := 3.4
const STIR_TIME := 0.5

var count := 5
## The packer's steps, newest first, in global pixels.
var _trail := PackedVector2Array()
var _horse: Sprite2D
var _mules: Array[Sprite2D] = []
## Pixels the string has walked, and seconds it has been about.
var _walked := 0.0
var _age := 0.0
var _was := Vector2.ZERO
var _moving := false
var _ropes: Node2D


func _ready() -> void:
	name = "MuleString"
	var packer := get_parent() as Node2D
	# the string's animals take turns in front of each other and the packer
	packer.y_sort_enabled = true
	_horse = _sprite(HORSE_SIZE, HORSE_ROW * MULE_SIZE.y)
	_horse.name = "Horse"
	packer.add_child.call_deferred(_horse)
	for i in count:
		var mule := _sprite(MULE_SIZE, (i % MULE_ROWS) * MULE_SIZE.y)
		mule.name = "Mule%d" % i
		_mules.append(mule)
		packer.add_child.call_deferred(mule)
	_ropes = Node2D.new()
	_ropes.name = "Ropes"
	_ropes.draw.connect(_draw_ropes)
	packer.add_child.call_deferred(_ropes)


func _sprite(size: Vector2i, y: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = ART
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0, y, size.x, size.y)
	sprite.offset = Vector2(0, -size.y / 2.0 + 2.0)
	# shaded by the sun like the world round it (an unlit sprite comes out
	# too bright on High graphics)
	LitSprites.attach_sprite(sprite)
	# a soft shadow on the trail under it
	var shadow := Node2D.new()
	shadow.name = "Shadow"
	shadow.show_behind_parent = true
	var w := 30.0 if size.y < HORSE_SIZE.y else 34.0
	shadow.draw.connect(func() -> void: GroundShadow.oval(shadow, Vector2(0, 1), w))
	sprite.add_child(shadow)
	return sprite


## Fills the trail behind the packer along [param points] (their region's
## way, [param region] to global), as if they'd come along it: for a string
## met part way along a walk.
func lay_back(points: PackedVector2Array, along: float, region: Node2D) -> void:
	_trail.clear()
	var back := along
	var reach := FIRST + SPACING * count + STEP
	var d := 0.0
	while d <= reach:
		var at: Array = Travelers.point_along(points, maxf(back - d, 0.0))
		var p: Vector2 = region.to_global(at[0]) if region else at[0]
		if back - d < 0.0:
			# before the way began: on back the way they came, in a line
			var heading: Vector2 = Travelers.point_along(points, 0.0)[1]
			p += -heading * (d - back) if heading != Vector2.ZERO else Vector2.ZERO
		_trail.append(p)
		d += STEP


func _physics_process(delta: float) -> void:
	var packer := get_parent() as Node2D
	if packer == null:
		return
	var here := packer.global_position
	if not _trail.is_empty() and _trail[0].distance_to(here) > JUMP:
		# put somewhere new (come into an area, or set right by the clock)
		_trail.clear()
	_moving = not _trail.is_empty() and _trail[0].distance_to(here) > 0.1
	if _moving:
		_walked += _was.distance_to(here)
	_was = here
	_age += delta
	if _trail.is_empty() or _trail[0].distance_to(here) >= STEP:
		_trail.insert(0, here)
	elif _trail[0].distance_to(here) > 0.0:
		_trail[0] = here
	var keep := int((FIRST + SPACING * count) / STEP) + 8
	if _trail.size() > keep:
		_trail.resize(keep)
	if _moving:
		_clop(delta)
	_place()


func _place() -> void:
	var packer := get_parent() as Node2D
	var sprite: Sprite2D = packer.get("_sprite")
	if sprite:
		sprite.visible = false
	var ahead := packer.global_position
	var heading := _heading_at(0.0)
	if _horse:
		_horse.position = Vector2.ZERO
		_horse.flip_h = heading.x < 0.0
		_horse.region_rect.position.x = _frame(0) * HORSE_SIZE.x
	for i in _mules.size():
		var at := _point_at(FIRST + SPACING * i)
		var mule := _mules[i]
		mule.position = at - packer.global_position
		var toward := ahead - at
		if absf(toward.x) > 1.0:
			mule.flip_h = toward.x < 0.0
		# each one a little off the others' step
		mule.region_rect.position.x = _frame(i + 1) * MULE_SIZE.x
		ahead = at
	if _ropes:
		_ropes.queue_redraw()


## Hooves on the trail while the string walks, one animal's step at a time
## from somewhere along it, and the lead mule's bell now and then
## (Sound.play_at: heard only near).
const HOOF_EVERY := 0.17
const BELL_EVERY := Vector2(1.2, 2.6)
const HEAR := 380.0
var _hoof_wait := 0.0
var _bell_wait := 0.5


func _clop(delta: float) -> void:
	_hoof_wait -= delta
	_bell_wait -= delta
	var packer := get_parent() as Node2D
	if _hoof_wait <= 0.0:
		_hoof_wait = HOOF_EVERY * randf_range(0.8, 1.25)
		var which := randi_range(-1, _mules.size() - 1)
		var at := packer.global_position if which < 0 else _point_at(FIRST + SPACING * which)
		Sound.play_at("hoof", at, -6.0 if which < 0 else -8.0, HEAR, 0.08)
	if _bell_wait <= 0.0 and not _mules.is_empty():
		_bell_wait = randf_range(BELL_EVERY.x, BELL_EVERY.y)
		Sound.play_at("pack_bell", _point_at(FIRST), -4.0, HEAR * 1.3, 0.03)


## The frame of animal [param which] (0 the horse): walking steps while
## moving, standing, resting at a stop.
func _frame(which: int) -> int:
	if _moving:
		return (int(_walked / STRIDE * WALK_FRAMES) + which * 3) % WALK_FRAMES
	var packer := get_parent()
	var segment: Dictionary = packer.get("segment") if packer else {}
	var still := REST if segment.get("kind", "") == "stop" else STAND
	return still + (1 if stirring(_age, which) else 0)


## Whether animal [param which] of a standing lot is flicking an ear or its
## tail at [param time] seconds: each in its own time.
static func stirring(time: float, which: int) -> bool:
	return fmod(time + which * 0.83, STIR_EVERY) > STIR_EVERY - STIR_TIME


## Where the bare mule of coat [param coat] is on the sheet, at rest or
## (with [param stir]) with its tail swished.
static func bare_cell(coat: int, stir: bool) -> Rect2:
	return Rect2(Vector2(coat + (MULE_ROWS if stir else 0), BARE_ROW) * Vector2(MULE_SIZE), MULE_SIZE)


## The point [param distance] back along the packer's trail.
func _point_at(distance: float) -> Vector2:
	if _trail.is_empty():
		return global_position
	var left := distance
	for i in range(1, _trail.size()):
		var step := _trail[i - 1].distance_to(_trail[i])
		if left <= step:
			return _trail[i - 1].lerp(_trail[i], left / maxf(step, 0.001))
		left -= step
	# the trail runs out (just set off): on back in a line, the way the
	# trail's last steps came, or behind the packer
	var last := _trail[_trail.size() - 1]
	var dir := _facing_dir()
	if _trail.size() >= 2 and _trail[_trail.size() - 2].distance_to(last) > 0.5:
		dir = (_trail[_trail.size() - 2] - last).normalized()
	return last - dir * left


## The way the packer faces when nothing has caught their eye: not a look
## at you as you come near (NPC._notice_player), a glance round or a chat.
## Following those swung the whole string from one side of the horse to the
## other, back and forth, while you stood near.
func _facing_dir() -> Vector2:
	var packer := get_parent()
	if packer == null:
		return Vector2.RIGHT
	var facing: Vector2i = packer.get("facing")
	var rest: Variant = packer.get("_rest_facing")
	var glance: Variant = packer.get("_glance_back")
	var looking: bool = packer.get("_noticing") == true or packer.get("_talking") == true \
		or packer.get("_chat_with") != null
	if looking and rest is Vector2i and rest != Vector2i.ZERO:
		facing = rest
	elif glance is Vector2i and glance != Vector2i.ZERO:
		facing = glance
	return Vector2.LEFT if facing == Vector2i.LEFT else Vector2.RIGHT


## Which way the trail heads at [param distance] back.
func _heading_at(distance: float) -> Vector2:
	var a := _point_at(distance)
	var b := _point_at(distance + 8.0)
	var d := a - b
	if d.length() < 0.5:
		# standing where they started: the way the packer faces
		return _facing_dir()
	return d.normalized()


## The lead ropes: from each mule's halter forward to the tail of the one in
## front (and the first to the packer's saddle horn).
func _draw_ropes() -> void:
	var packer := get_parent() as Node2D
	# the first lead rope is dallied round the saddle horn and runs back
	# past the cantle
	var front := Vector2(-14.0 if not _horse.flip_h else 14.0, -28)
	for mule in _mules:
		var head := mule.position + Vector2(18.0 if not mule.flip_h else -18.0, -22.0)
		var sag := (head + front) / 2.0 + Vector2(0, 5)
		_ropes.draw_polyline(PackedVector2Array([head, sag, front]), ROPE, 1.0)
		front = mule.position + Vector2(-16.0 if not mule.flip_h else 16.0, -24.0)
	if packer == null:
		return
