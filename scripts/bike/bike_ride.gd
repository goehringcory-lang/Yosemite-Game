class_name BikeRide
extends PlayerRide
## You riding a bike (see Bikes, which gets you on and off). It moves the
## player and draws them in place of the walk for as long as they ride:
##
## - Hold a direction to pedal that way, and the run button to stand up on the
##   pedals. Let go and the bike coasts a long way, slowing gently. Hold the
##   other way to brake.
## - The bike keeps to the pavement (BikeGround): it follows the bends of the
##   path it is on, pedaling or coasting, steers round posts and people, and
##   stops at the pavement's edge. Dirt is for walking.
## - It has weight: it takes a moment to get up to speed, turns wider the
##   faster it goes, and loses a little way in a sharp turn.
## - G rings the bell, Use hops off.

## Pixels a second pedaling along, and up on the pedals (a run is 280).
const CRUISE := 330.0
const PUSH := 400.0
## Getting up to speed, in pixels a second each second, easing off near it.
const ACCEL := 330.0
const PUSH_ACCEL := 460.0
## What the road and the air take off, coasting: so much, and so much of the
## speed, each second. From full speed you roll some 900 pixels.
const ROLL := 26.0
const DRAG := 0.27
const BRAKE := 680.0
## Hopping off at speed, you stop short first.
const STOP_SHORT := 1300.0
const HOP_OFF_AT := 60.0
## How quickly the bars come round (radians a second), slow and at full speed.
const TURN_SLOW := 11.0
const TURN_FAST := 5.2
## Below this you can turn right round on the spot.
const TURN_ROUND := 70.0
## A turn takes this share of the speed for each radian.
const TURN_COST := 0.16
## How far ahead the way is looked over for its bends: this many seconds of
## riding, between these.
const LOOK_AHEAD := 0.19
const LOOK_MIN := 26.0
const LOOK_MAX := 78.0
## The same for what stands in the way (posts, planters, people).
const SOLID_AHEAD := 0.34
const SOLID_MAX := 136.0
## Along a bike path you ride in your lane, steering for a spot this many
## seconds on, as long as you push within this many degrees of the way it
## goes: more once you're riding along it, so a bend carries you round.
const LANE_AHEAD := 0.17
const LANE_JOIN := 50.0
const LANE_KEEP := 80.0
## Rolling along, the bike goes round bends of up to this many degrees off
## the way you push; slower than FLOWING, no more than the second, so pushing
## at the side of a road pulls you up there and doesn't send you along it.
const BEND := 72.0
const BEND_SLOW := 50.0
const FLOWING := 150.0
## Pushing where there's no way to go, the bike rolls on, slowing this many
## times as fast as coasting: push early for a turn and you'll make it.
const NO_WAY_ROLL := 2.2
## Coasting, the way you meant to go comes round with the path this quickly
## (radians a second), and the bike follows bends of up to this many degrees
## off it: it rolls on round a curve, and pulls up at a corner.
const COAST_ROUND := 1.3
const COAST_BEND := 48.0
## Wheels blur from this speed.
const BLUR_AT := 150.0
## Turns of the pedals a second (in BikePainter.PEDAL_STEPS), getting going
## and at full speed.
const CADENCE_SLOW := 5.0
const CADENCE := 12.0
## How far a heading leans past half way to the next before the picture
## turns, in radians, so a path on the slant doesn't flicker between two.
const TURN_SLACK := 0.1
## Rolling slower than this, the prompt offers to hop off.
const PROMPT_UNDER := 90.0
## Something in reach is offered up to this speed.
const USE_UNDER := 230.0
const SPRITE_Y := -24.0
## Ticks between pictures painted ahead of being wanted (BikeFrames), at least,
## and about how long one takes (usec).
const PAINT_EVERY := 5
const PAINT_USEC := 3000

## The bike: "share" or "own", and its paint (BikePainter.SHARE and its like).
var kind := "share"
var style: Dictionary = BikePainter.SHARE

var speed := 0.0
## The way it's heading.
var dir := Vector2.LEFT
## The way you last pushed, which the path bends it from.
var _meant := Vector2.LEFT
var pedaling := false
var pushing := false
var braking := false
## The heading drawn (BikePainter.HEADINGS).
var way := Vector2i(-1, 0)

## Pixels ridden this time.
var gone := 0.0

var _world: Node
var _frames: BikeFrames
var _look_shown := ""
var _was_lit := false
var _crank := float(BikeFrames.LEVEL)
var _spokes := 0.0
var _getting_off := false
var _through: Node = null
## The texture you're drawn from, and what's in it now.
var _shown: ImageTexture
var _painted: Array = []
var _paint_wait := 0
var _edge_told := 0.0
## Seconds coasting along, without a stop.
var _coasted := 0.0
var _voice: BikeVoice


func _ready() -> void:
	name = "BikeRide"
	show_behind_parent = true
	process_priority = 50
	_world = get_tree().get_first_node_in_group("world")
	BikeGround.share = kind != "own"
	# kept off the player, who leaves the tree for a moment crossing into the
	# next area: a player taken out of it stops
	_voice = BikeVoice.new()
	Bikes.add_child(_voice)
	player._feet.lift(true)
	var sprite := player.sprite
	_was_lit = sprite.has_meta("lit")
	LitSprites.detach_sprite(sprite)
	sprite.skew = 0.0
	sprite.scale = Vector2.ONE
	way = heading_for(dir, way, 0.0)
	_meant = dir
	_dress()
	_draw_rider(0.0)
	queue_redraw()
	Lessons.begin("bike")


## Quitting to the title mid-ride frees you without getting off: the sounds
## go too.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_voice):
		_voice.queue_free()


# ------------------------------------------------------------------ riding

func tick(delta: float) -> void:
	var input := Vector2.ZERO
	if player.hold_still > 0.0:
		player.hold_still = maxf(player.hold_still - delta, 0.0)
	elif player.can_act and not _getting_off:
		input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	pushing = input != Vector2.ZERO and (Input.is_action_pressed("run") != Settings.auto_run)
	_steer(input, delta)
	_roll(delta)
	if _getting_off and speed < HOP_OFF_AT:
		_step_off()
		return
	player.facing = Player.facing_for(dir, player.facing)
	player.interaction_area.position = dir * 26.0
	_edge_told = maxf(_edge_told - delta, 0.0)
	_dress()
	_draw_rider(delta)
	_voice.follow(self, delta)
	_teach(delta)


## The first-ride tips (Lessons): pedaling hard, then coasting a while.
func _teach(delta: float) -> void:
	if Lessons.current() != "bike":
		return
	if pushing and speed > CRUISE:
		Lessons.did("bike", "fast")
	_coasted = _coasted + delta if speed > PROMPT_UNDER and not pedaling and not braking else 0.0
	if _coasted > 0.6:
		Lessons.did("bike", "coast")


## Pedals, coasts or brakes, and brings the bars round.
func _steer(input: Vector2, delta: float) -> void:
	pedaling = false
	braking = false
	var at := player.global_position
	var aim := dir
	var reach := clampf(speed * LOOK_AHEAD, LOOK_MIN, LOOK_MAX)
	if _getting_off or not player.can_act:
		braking = true
	elif input == Vector2.ZERO:
		if speed > 0.0:
			# rolling on the way you last meant to go, round with the path
			var lane := _lane(at, dir)
			if lane != Vector2.ZERO:
				_meant = dir
				aim = _way(at, lane, reach)
			else:
				_meant = _meant.rotated(clampf(_meant.angle_to(dir), -COAST_ROUND * delta, COAST_ROUND * delta))
				aim = _way(at, _meant, reach, COAST_BEND)
	else:
		_meant = input.normalized()
		if speed > TURN_ROUND and _meant.dot(dir) < -0.35:
			braking = true
		else:
			var lane := _lane(at, _meant)
			aim = _way(at, lane if lane != Vector2.ZERO else _meant, reach)
			pedaling = true
	var no_way := aim == Vector2.ZERO
	if no_way:
		# the pavement ends ahead: pull up at the edge of it
		speed = minf(speed, sqrt(2.0 * BRAKE * BikeGround.room(_world, at, dir, 120.0)))
		aim = _meant if pedaling and speed < TURN_ROUND else dir
		if pedaling and speed < HOP_OFF_AT:
			_at_edge()
		pedaling = false
	var rate := lerpf(TURN_SLOW, TURN_FAST, clampf(speed / PUSH, 0.0, 1.0))
	var off := dir.angle_to(aim)
	var turned := clampf(off, -rate * delta, rate * delta)
	dir = dir.rotated(turned).normalized()
	speed -= speed * absf(turned) * TURN_COST
	if braking:
		speed = move_toward(speed, 0.0, (STOP_SHORT if _getting_off else BRAKE) * delta)
		return
	var top := 0.0
	if pedaling:
		# half way round a turn you wait for the bars before you push on
		top = (PUSH if pushing else CRUISE) * clampf(input.length(), 0.35, 1.0) * lerpf(1.0, 0.45, clampf(absf(off) / (PI / 2.0), 0.0, 1.0))
	if speed < top:
		var push := (PUSH_ACCEL if pushing else ACCEL) * (1.0 - 0.6 * speed / PUSH)
		speed = minf(speed + push * delta, top)
	else:
		speed = maxf(speed - (ROLL + DRAG * speed) * (NO_WAY_ROLL if no_way else 1.0) * delta, top)


## The way that keeps to the pavement and clear of what stands on it, meaning
## to go [param want].
func _way(at: Vector2, want: Vector2, reach: float, most := BEND) -> Vector2:
	if speed < FLOWING:
		most = minf(most, BEND_SLOW)
	return BikeGround.way_ahead(_world, at, want, reach, dir, most, player, clampf(speed * SOLID_AHEAD, LOOK_MIN, SOLID_MAX))


## The way along the lane of the bike path you're on, meaning to go
## [param want], or Vector2.ZERO off the paths or across one.
func _lane(at: Vector2, want: Vector2) -> Vector2:
	var ahead := clampf(speed * LANE_AHEAD, LOOK_MIN, LOOK_MAX)
	var lane := BikeGround.lane(_world, at, want, ahead, LANE_KEEP)
	if lane == Vector2.ZERO or lane.dot(want) >= cos(deg_to_rad(LANE_JOIN)):
		return lane
	return lane if speed > TURN_ROUND and lane.dot(dir) > cos(deg_to_rad(LANE_JOIN)) else Vector2.ZERO


## Rolls on: along the pavement's edge where it comes in at a slant, to a stop
## where it's square ahead, and into nothing solid.
func _roll(delta: float) -> void:
	var at := player.global_position
	if speed > 0.0:
		var step := maxf(speed * delta, 4.0)
		if not BikeGround.rideable(_world, at + dir * step):
			var along := BikeGround.way_ahead(_world, at, dir, step, dir)
			if along == Vector2.ZERO:
				speed = 0.0
			else:
				speed *= maxf(cos(dir.angle_to(along)), 0.3)
				dir = along
	player.velocity = dir * speed
	player.move_and_slide()
	var went := player.global_position.distance_to(at) / delta if delta > 0.0 else 0.0
	player._real_speed = went
	gone += went * delta
	if speed > 30.0 and went < speed * 0.7:
		speed = went * 0.8
	player.velocity = dir * speed


## Held at the pavement's edge, pushing on: says why, now and then.
func _at_edge() -> void:
	if _edge_told > 0.0:
		return
	_edge_told = 12.0
	Bikes.told_edge(self, _world, player.global_position + _meant * 44.0)


# -------------------------------------------------------------- getting off

## Use, on a bike: whatever is in reach (you get off for it), or hopping off.
func target(found: Node) -> Node:
	if _getting_off or player == null or not player.can_act:
		return null
	_through = null
	if found == null and speed < USE_UNDER:
		found = Bikes.rack_by(player.global_position)
	if found and found.has_method("for_bikes"):
		return found if speed < USE_UNDER else null
	if found and speed < USE_UNDER and not found is ParkedBike:
		_through = found
		return self
	return self if speed < PROMPT_UNDER else null


func get_prompt() -> String:
	return Player.prompt_for(_through) if is_instance_valid(_through) else "Hop off"


func interact(_player: Player) -> void:
	hop_off(_through)


## Pulls up and gets off, then uses [param then] if there's something.
func hop_off(then: Node = null) -> void:
	_through = then
	_getting_off = true


func _step_off() -> void:
	Bikes.leave_here(_through if is_instance_valid(_through) else null)


func _unhandled_input(event: InputEvent) -> void:
	if player == null or not player.can_act:
		return
	if event.is_action_pressed("gift"):
		get_viewport().set_input_as_handled()
		ring()
	elif event.is_action_pressed("interact") or event.is_action_pressed("use_tool"):
		if player.get_target() == null and not _getting_off:
			# rolling along with nothing in reach: pull up and hop off
			get_viewport().set_input_as_handled()
			hop_off()


## Rings the bell: people ahead look round, and animals think again.
func ring() -> void:
	_voice.ring()
	Lessons.did("bike", "bell")
	Bikes.rang(player.global_position, dir)


func ended() -> void:
	BikeGround.share = false
	Lessons.stop("bike")
	_voice.queue_free()
	player._feet.lift(false)
	var sprite := player.sprite
	sprite.hframes = 1
	sprite.vframes = 4
	sprite.offset = Vector2(0.0, Player.SPRITE_Y)
	sprite.rotation = 0.0
	sprite.skew = 0.0
	player.apply_look()
	if _was_lit:
		LitSprites.attach_sprite(sprite)
	player.facing = Player.facing_for(dir, player.facing)
	player.interaction_area.position = Vector2(player.facing) * 24.0
	sprite.frame = CharacterSheet.frame(sprite.texture, player.facing, CharacterSheet.Col.STAND)
	Bikes.got_down(self)


# ----------------------------------------------------------------- drawing

## The heading to draw for [param to], keeping [param now] until it leans
## past half way to the next by [param slack] radians.
static func heading_for(to: Vector2, now: Vector2i, slack := TURN_SLACK) -> Vector2i:
	if absf(to.angle_to(Vector2(now))) < PI / 8.0 + slack:
		return now
	var best := now
	var nearest := INF
	for heading in BikePainter.HEADINGS:
		var off := absf(to.angle_to(Vector2(heading)))
		if off < nearest:
			nearest = off
			best = heading
	return best


## Fetches your pictures again when what you wear changes.
func _dress() -> void:
	var key := "%s:%s" % [player._look_key(), Backpacking.worn()]
	if key == _look_shown and _frames:
		return
	_look_shown = key
	var look := PlayerLook.look()
	if Backpacking.worn():
		look["pack"] = "backpacking"
	_frames = BikeFrames.of(look, style)
	_painted = []


func _draw_rider(delta: float) -> void:
	var was := way
	way = heading_for(dir, way)
	if way != was:
		queue_redraw()
	var pose := "pedal"
	if speed < 12.0 and not pedaling:
		pose = _standing()
		_crank = BikeFrames.LEVEL
	elif pedaling:
		pose = "push" if pushing else "pedal"
		_crank += lerpf(CADENCE_SLOW, CADENCE, clampf(speed / CRUISE, 0.0, 1.0)) * delta
	else:
		# coasting: the pedals come round level and rest there
		var to_level := fposmod(BikeFrames.LEVEL - _crank, BikePainter.PEDAL_STEPS)
		_crank += minf(to_level, CADENCE_SLOW * delta) if to_level > 0.01 else 0.0
	var blurred := speed > BLUR_AT
	_spokes += (10.0 if blurred else speed / 2.4) * delta
	_paint([way, pose, posmod(floori(_crank), BikePainter.PEDAL_STEPS), posmod(floori(_spokes), BikePainter.SPOKE_STEPS), blurred])
	_show()
	player.sprite.offset = Vector2(0.0, SPRITE_Y)
	_paint_wait += 1
	if _paint_wait >= PAINT_EVERY and not SpareTime.busy():
		_paint_wait = 0
		if _frames.paint_ahead(way):
			# (one can't be cut up, so whatever else can wait gets less)
			SpareTime.until(PAINT_USEC)


## Puts picture [param now] (BikeFrames.picture's arguments) in the texture
## you're drawn from, if it isn't there already.
func _paint(now: Array) -> void:
	if (now[0] as Vector2i).x == 0:
		# end on, no spokes show
		now[3] = 0
		now[4] = false
	if now == _painted:
		return
	_painted = now
	var image: Image = _frames.picture(now[0], now[1], now[2], now[3], now[4])
	if _shown == null:
		_shown = ImageTexture.create_from_image(image)
	else:
		_shown.update(image)


func _standing() -> String:
	var now := Time.get_ticks_msec() / 1000.0
	if CharacterSheet.blinking(now, 7):
		return "stop_blink"
	return "stop_breathe" if CharacterSheet.breathing(now, 7) else "stop"


func _show() -> void:
	var sprite := player.sprite
	if sprite.texture != _shown or sprite.vframes != 1:
		sprite.texture = _shown
		sprite.hframes = 1
		sprite.vframes = 1
		sprite.frame = 0


## Put back over anything that dressed the sprite for walking since the tick.
func _process(_delta: float) -> void:
	if _shown and player and player.ride == self:
		_show()


func _draw() -> void:
	BikeRide.draw_shadow(self, way)


## The shadow of a bike heading [param heading], on [param ci]: under each
## wheel, and the rider between them.
static func draw_shadow(ci: CanvasItem, heading: Vector2i, rider := true) -> void:
	var front := Vector2(0, 5)
	var rear := Vector2(0, -7)
	if heading.x != 0:
		front = Vector2(-14 if heading.x < 0 else 14, 0)
		if heading.y != 0:
			front = Vector2(front.x * BikePainter.NARROW, 14.0 * BikePainter.SLANT * heading.y)
		rear = -front
	elif heading.y < 0:
		front = Vector2(0, -7)
		rear = Vector2(0, 5)
	GroundShadow.oval(ci, front + Vector2(0, 1), 17.0 if heading.x != 0 else 10.0, 0.9)
	GroundShadow.oval(ci, rear + Vector2(0, 1), 17.0 if heading.x != 0 else 10.0, 0.9)
	if rider:
		GroundShadow.oval(ci, Vector2(0, 2), 24.0 if heading.x != 0 else 16.0, 1.0)


## Where a headlamp sits on the helmet, for PlayerHeadlamp: the figure's
## frame in the sprite's own pixels, and the lamp and head in the frame's.
func lamp_place() -> Dictionary:
	var row := 0
	if way.x < 0:
		row = 2
	elif way.x > 0:
		row = 3
	elif way.y < 0:
		row = 1
	var corner := BikeRider.seat(way, speed < 12.0 and not pedaling, pedaling and pushing, posmod(floori(_crank), BikePainter.PEDAL_STEPS))
	var at := Vector2(15.5, 6)
	if row == 2:
		at.x = 9
	elif row == 3:
		at.x = 22
	return {"origin": Vector2(-BikePainter.W / 2.0, player.sprite.offset.y - BikePainter.H / 2.0) + Vector2(corner),
		"at": at, "row": row, "head": Vector3i(2, 9, 22), "strap": false}
