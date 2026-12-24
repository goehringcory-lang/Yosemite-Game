class_name SwimRide
extends PlayerRide
## A swim off the beach your raft's pulled up on. The keys swim, holding Run
## (or Use, over something on the bottom) ducks you under for as long as your
## breath lasts, and the sand or the raft gets you out again. The river's
## slack here at the edge, so it only leans on you. Rafting puts you in.

## How fast you swim, px a second, on top and under.
const PACE := 66.0
const PACE_UNDER := 88.0
const GRIP := 3.2
## Seconds from one stroke to the next, and the part of it your arms pull.
const STROKE := 0.85
const PULL := 0.42
## The share of the current you feel.
const CARRIED := 0.38
## Seconds you can stay under, and to get your breath back.
const BREATH := 5.0
const BREATHE := 2.6
## Out of breath, this much of it has to come back before you go under again.
const ENOUGH := 0.35
## How far you'll go along the river from the raft, in px.
const LEASH := 250.0
const BODY_R := 9.0
## Sand this close is close enough to walk out on, and how long you push at it
## before you just do.
const SHORE := 20.0
const WADE_OUT := 0.3
const REACH := 30.0

const WATER := Color(0.58, 0.88, 0.90, 0.58)
const LEGS := Color(0.26, 0.60, 0.64, 0.34)
const FOAM := Color(0.92, 0.98, 0.97, 0.85)

## In the Valley's one frame.
var at := Vector2.ZERO
var velocity := Vector2.ZERO
## Which bank the raft's on: you get out on that side.
var south := true
var sheet: Texture2D
## 0 on top to 1 all the way under, and the breath you have left (0 to 1).
var depth := 0.0
var breath := 1.0
var choice := RideChoice.new()

var _world: Node
var _layers := RiverLayers.new()
var _facing := FigurePainter32.Facing.DOWN
var _stroke := 0.0
var _pulled := false
var _winded := false
var _dive := 0.0
var _under := false
var _time := 0.0
var _wade := 0.0
var _far := 0.0
var _near: Array[River.Snag] = []
## [place, age] of each bubble on its way up, from where you are.
var _bubbles: Array = []
var _held := ""
var _held_for := 0.0


func _init(where: Vector2, raft_on_south: bool, painted: Texture2D) -> void:
	name = "SwimRide"
	at = where
	south = raft_on_south
	sheet = painted
	choice.position = Vector2(0, -30)
	add_child(choice)


func _ready() -> void:
	_world = get_tree().get_first_node_in_group("world")
	player.sprite.visible = false
	player.queue_redraw()
	_near = River.snags()


func origin() -> Vector2:
	return ValleyAtlas.pos(_world.region.region_id)


func tick(delta: float) -> void:
	_time += delta
	var push := Input.get_vector("move_left", "move_right", "move_up", "move_down") if player.can_act else Vector2.ZERO
	if _dive > 0.0 and is_instance_valid(Rafting.glint):
		push = (Rafting.glint.at - at).limit_length(20.0) / 20.0 # down for whatever you saw
	_duck(delta)
	_swim(delta, push)
	_keep_in(delta, push)
	RaftRide.carry(player, at - origin(), velocity)
	if push != Vector2.ZERO:
		player.facing = Player.facing_for(push, player.facing)
		_facing = [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT].find(player.facing) as FigurePainter32.Facing
		Lessons.did("swimming", "swim")
	_layers.tick(delta, _world, player, at)
	z_index = -5 if _under and depth > 0.5 else (RiverLayers.Z_UNDER if _layers.under else 0)
	if _time > 1.5:
		Rafting.stamp("swim")
	_look_for(delta)
	queue_redraw()


## Under while Run's held, for as long as there's breath.
func _duck(delta: float) -> void:
	_dive = maxf(_dive - delta, 0.0)
	var want := player.can_act and (Input.is_action_pressed("run") or _dive > 0.0) and not _winded
	if want and not _under:
		_under = true
		Lessons.did("swimming", "duck")
		_splash(0.25)
		Sound.play("splash_2", -9.0, 0.06, 0.85)
	elif not want and _under:
		_under = false
		_splash(0.35)
		Sound.play("splash_1", -8.0, 0.06, 1.1)
	Sound.head_under = _under
	depth = move_toward(depth, 1.0 if _under else 0.0, delta * 3.4)
	breath = clampf(breath - delta / BREATH if _under else breath + delta / BREATHE, 0.0, 1.0)
	if breath <= 0.0:
		_winded = true
	elif breath > ENOUGH:
		_winded = false
	for bubble: Array in _bubbles:
		bubble[1] += delta
	_bubbles = _bubbles.filter(func(bubble: Array) -> bool: return bubble[1] < 0.7)
	if _under and randf() < delta * 5.0:
		_bubbles.append([at + Vector2(randf_range(-7, 7), randf_range(-10, 2)), 0.0])


func _splash(much: float) -> void:
	var wake := _wake()
	if wake:
		wake.splash(at + Vector2(0, 2), much, velocity * 0.4)
	WaterSurface.ripple(at - origin(), 0.4 + much)


func _wake() -> RaftWake:
	return Rafting.company.wake if is_instance_valid(Rafting.company) else null


func _swim(delta: float, push: Vector2) -> void:
	var water := River.current(at, _near.filter(func(snag: River.Snag) -> bool: return snag.at.distance_squared_to(at) < 14400.0), River.pace()) * CARRIED
	var want := push.limit_length()
	var way := Vector2.ZERO
	if want != Vector2.ZERO:
		var was := _stroke
		_stroke = fposmod(_stroke + delta / STROKE, 1.0)
		if _stroke < was:
			_pulled = false
		# one long pull a stroke, and a glide after it
		var swell := sin(clampf(_stroke / PULL, 0.0, 1.0) * PI) * (PI / 2.0) / PULL if _stroke < PULL else 0.0
		way = want * (PACE_UNDER if _under else PACE) * lerpf(swell, 1.0, 0.55)
		if _stroke > PULL * 0.4 and not _pulled:
			_pulled = true
			if not _under:
				Sound.play("paddle", -17.0, 0.12, 1.25)
				var wake := _wake()
				if wake:
					wake.splash(at - want * 5.0, 0.0, velocity * 0.3)
				WaterSurface.ripple(at - origin(), 0.3)
	else:
		_stroke = 0.9
		_pulled = false
	velocity = velocity.lerp(water + way, minf(GRIP * delta, 1.0))
	at += velocity * delta


## Off the banks, the rocks and the rafts, and never far from your own.
func _keep_in(delta: float, push: Vector2) -> void:
	var room := RiverChart.to_bank(at)
	if room < BODY_R:
		_press(RiverChart.off_bank(at), BODY_R - room)
	for snag in _near:
		if snag.kind == River.Kind.BAR:
			continue
		var off := at - snag.nearest(at)
		var gap := off.length() - snag.r - BODY_R
		if gap < 0.0:
			_press(off.normalized(), -gap)
	var hulls: Array[RaftBody] = []
	if Rafting.company:
		for boat in Rafting.company.boats:
			hulls.append(boat.body)
	for hull in hulls:
		_off_hull(hull.at, hull.ahead())
	_off_hull(Rafting.raft_at, Vector2(cos(Rafting.raft_heading), sin(Rafting.raft_heading) * RaftBody.FLAT))
	# whoever's in the raft calls you back
	var gone := at.x - Rafting.raft_at.x
	if absf(gone) > LEASH:
		velocity.x -= signf(gone) * (absf(gone) - LEASH) * 6.0 * delta
		at.x = clampf(at.x, Rafting.raft_at.x - LEASH - 40.0, Rafting.raft_at.x + LEASH + 40.0)
		_far -= delta
		if _far <= 0.0:
			_far = 9.0
			Rafting.say("far", true)
	# swimming at the sand, you walk out on it
	var inland := -RiverChart.off_bank(at)
	_wade = _wade + delta if room < SHORE and push.dot(inland) > 0.6 and not _under and _way_out() != Vector2.INF else 0.0
	if _wade > WADE_OUT:
		_get_out()


func _off_hull(middle: Vector2, way: Vector2) -> void:
	var arm := way * RaftBody.HULL_AHEAD
	var off := at - Geometry2D.get_closest_point_to_segment(at, middle - arm, middle + arm)
	var gap := off.length() - RaftBody.HULL_R - BODY_R
	if gap < 0.0:
		_press(off.normalized() if off != Vector2.ZERO else Vector2.DOWN, -gap)


func _press(out: Vector2, by: float) -> void:
	at += out * by * 0.7
	var into := -velocity.dot(out)
	if into > 0.0:
		velocity += out * into


# ------------------------------------------------------------------------- Use

func target(_found: Node) -> Node:
	if not player.can_act:
		return null
	if _find_near() != "" and not _under:
		return choice.offer("Dive for it", _dive_down)
	if at.distance_to(Rafting.raft_at) < 58.0:
		return choice.offer("Climb back in the raft", _climb_in)
	if RiverChart.to_bank(at) < SHORE + 8.0 and _way_out() != Vector2.INF:
		return choice.offer("Get out", _get_out)
	return null


## Where you'd stand getting out here (the area's px), or INF: sand, on the
## raft's side.
func _way_out() -> Vector2:
	var inland := -RiverChart.off_bank(at)
	if inland == Vector2.ZERO or (inland.y > 0.0) != south:
		return Vector2.INF
	var shore := at + inland * RiverChart.to_bank(at)
	if RiverChart.sand(shore) <= 0.5:
		return Vector2.INF
	return RaftRide.foothold(player, shore + inland * 16.0, origin())


func _get_out() -> void:
	var foot := _way_out()
	if foot != Vector2.INF:
		Lessons.did("swimming", "out")
		Rafting.out_of_water(player, foot)


func _climb_in() -> void:
	Lessons.did("swimming", "out")
	Rafting.out_of_water(player, player.global_position)
	await Rafting.get_in(player)


func _dive_down() -> void:
	_winded = false
	breath = maxf(breath, 0.5)
	_dive = 1.8


## What's on the bottom within reach (one of RiverGlint.IDS), or "".
func _find_near() -> String:
	var glint := Rafting.glint
	return glint.id if is_instance_valid(glint) and glint.at.distance_to(at) < REACH else ""


## Under water, you come up with whatever you reach.
func _look_for(delta: float) -> void:
	_held_for = maxf(_held_for - delta, 0.0)
	if not _under or depth < 0.8:
		return
	var id := _find_near()
	if id == "":
		return
	_held = id
	_held_for = 2.4
	_dive = 0.0
	_winded = true # up you come
	breath = minf(breath, 0.2)
	Rafting.found(id)


# --------------------------------------------------------------------- drawing

func _draw() -> void:
	if sheet == null:
		return
	for bubble: Array in _bubbles:
		var where: Vector2 = (bubble[0] - at).round()
		if bubble[1] < 0.5:
			draw_rect(Rect2(where, Vector2(1, 1)), FOAM)
			draw_rect(Rect2(where + Vector2(1, 1), Vector2(1, 1)), Color(FOAM, 0.4))
		else:
			draw_rect(Rect2(where + Vector2(-1, 0), Vector2(3, 1)), Color(FOAM, 0.5))
	if depth > 0.45:
		_draw_under()
	else:
		_draw_on_top()
	if _held_for > 0.0 and not _under:
		var up := minf((2.4 - _held_for) / 0.25, 1.0)
		draw_texture_rect_region(RiverLife.SHEET, Rect2(Vector2(-24, -58 + (1.0 - up) * 14.0).round(), RiverLife.CELL),
				Rect2(Vector2(RiverGlint.IDS.find(_held), RiverLife.Row.LOST) * RiverLife.CELL, RiverLife.CELL))


## Seen from above through the water, stretched out the way you're going.
func _draw_under() -> void:
	# a frog kick, then a glide
	var kick := SwimSheet.Pose.UNDER_B if fmod(_time, 0.9) < 0.32 else SwimSheet.Pose.UNDER_A
	var from := SwimSheet.region(kick, FigurePainter32.Facing.UP)
	var turn: float = {FigurePainter32.Facing.UP: 0.0, FigurePainter32.Facing.DOWN: PI, FigurePainter32.Facing.LEFT: -PI / 2.0, FigurePainter32.Facing.RIGHT: PI / 2.0}[_facing]
	draw_set_transform(Vector2(0, -2), turn)
	draw_texture_rect_region(sheet, Rect2(-16, -24, 32, 48), from, WATER)
	draw_set_transform(Vector2.ZERO)


func _draw_on_top() -> void:
	var pose := SwimSheet.Pose.TREAD_A if int(_time * 2.4) % 2 == 0 else SwimSheet.Pose.TREAD_B
	if velocity.length() > 24.0 and _stroke != 0.9:
		pose = SwimSheet.Pose.SWEEP if _stroke < PULL else (SwimSheet.Pose.TUCK if _stroke < 0.6 else SwimSheet.Pose.REACH)
	var from := SwimSheet.region(pose, _facing)
	var dry := SwimSheet.DRY
	var bob := roundi(sin(_time * 2.2) * 0.7) + roundi(depth * 14.0)
	# your legs, through the water
	draw_texture_rect_region(sheet, Rect2(-16, 0, 32, 48 - dry), Rect2(from.position + Vector2(0, dry - bob), Vector2(32, 48 - dry)), LEGS)
	draw_texture_rect_region(sheet, Rect2(-16, -dry + bob, 32, dry - bob), Rect2(from.position, Vector2(32, dry - bob)))
	# where the river meets you
	for x in range(-10, 10):
		var lift := sin(x * 0.9 + _time * 5.0)
		if lift > -0.35:
			draw_rect(Rect2(x, -1 if lift > 0.5 else 0, 1, 1), FOAM)
	for x: int in [-13, -12, 11, 12]:
		draw_rect(Rect2(x, 1, 1, 1), Color(FOAM, 0.5))


func ended() -> void:
	player.sprite.visible = true
	player.queue_redraw()
	_layers.clear()
	Sound.head_under = false
