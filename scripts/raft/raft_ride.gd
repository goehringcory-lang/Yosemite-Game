class_name RaftRide
extends PlayerRide
## You in a rental raft on the Merced. The keys paddle and the river does the
## rest (RaftBody); left alone, whoever's along keeps it to the channel. Use
## pulls over on sand, pushes off gravel, looks up at a view (RaftSights) or
## reaches for what's floating by (RiverCompany). Rafting puts you in it and
## takes you out.

enum Doing { FLOATING, LANDING, TAKING_OUT, LOOKING }

## Seconds with your paddle down before your mate takes over the steering.
const HELM_AFTER := 1.6
## Pulling over reaches sand this far off, in px.
const BEACH_REACH := 78.0
## And gives up if the river wins for this long, in seconds.
const BEACH_TRY := 5.0
## Just off a beach, Use doesn't put you straight back on it: not until the
## raft's gone this far, or this long has passed.
const CLEAR_OF_IT := 130.0
const CLEAR_AFTER := 6.0
## Bumps softer than this (px a second) only nudge.
const HARD_BUMP := 26.0
## They don't say anything about hitting the same sort of thing again so soon.
const SAY_AGAIN := 14.0
## Drifting this long, someone remarks on how quiet it is.
const QUIET_AFTER := 14.0
## Upstream of here is the bridge at Curry Village: rafts start below it.
const TOP := 6480.0
## How far up over the raft what Use does is written, clear of their heads.
const CHOICE_UP := 24.0

var body := RaftBody.new()
var raft := RaftSprite.new()
var you: RaftSprite.Rider
## Who came along, or null.
var mate: RaftSprite.Rider
var doing := Doing.FLOATING
var choice := RideChoice.new()

var _idle := 9.0
var _quiet := 0.0
var _world: Node
var _beach := Vector2.INF
var _beach_check := 0.0
## Where it set off from, and for how long it's been going; INF once it's clear.
var _from := Vector2.INF
var _going := 0.0
var _doing_for := 0.0
var _said_at := {}
var _bump_rest := 0.0
var _stuck := 0.0
var _flung := 0.0
var _in_water := false
var _rope: Node2D
var _layers := RiverLayers.new()
var _loop: AudioStreamPlayer
var _stormy := false


func _init(at: Vector2, heading: float) -> void:
	name = "RaftRide"
	body.at = at
	body.heading = heading
	_from = at
	raft.name = "Raft"
	add_child(raft)
	choice.position = Vector2(0, -CHOICE_UP)
	add_child(choice)


func _ready() -> void:
	_world = get_tree().get_first_node_in_group("world")
	player.sprite.visible = false
	player.queue_redraw()
	raft.step = posmod(roundi(body.heading / TAU * RaftSprite.HEADINGS), RaftSprite.HEADINGS)
	raft.queue_redraw()
	# (this runs again each time the player crosses into an area)
	if _loop == null:
		var stream := Sound.loop_stream("raft_water")
		if stream:
			_loop = AudioStreamPlayer.new()
			_loop.stream = stream
			_loop.bus = &"Ambience" if AudioServer.get_bus_index(&"Ambience") >= 0 else &"Master"
			_loop.volume_db = -30.0
			Rafting.add_child(_loop)
			_loop.play()


## The current area's corner in the Valley's one frame.
func origin() -> Vector2:
	return ValleyAtlas.pos(_world.region.region_id)


## [param at] (the Valley's one frame) in the current area's px.
func here(at: Vector2) -> Vector2:
	return at - origin()


func tick(delta: float) -> void:
	_doing_for += delta
	var push := Vector2.ZERO
	var hard := false
	match doing:
		Doing.LOOKING:
			_show(delta)
			return
		Doing.LANDING:
			push = _toward_beach()
			hard = body.at.distance_to(_beach) > 46.0
		Doing.TAKING_OUT:
			_pull_in(delta)
			if doing != Doing.TAKING_OUT:
				return # on the sand, and Rafting has you now
		_:
			if player.can_act:
				push = Input.get_vector("move_left", "move_right", "move_up", "move_down")
				hard = Input.is_action_pressed("run")
			if push != Vector2.ZERO:
				_idle = 0.0
				Lessons.did("rafting", "paddle")
				if hard:
					Lessons.did("rafting", "hard")
			else:
				_idle += delta
				if mate and _idle > HELM_AFTER and not body.beached and not (Rafting.company and Rafting.company.life.hush(body.at)):
					push = body.helm() * 0.8
	if body.at.x > TOP:
		body.velocity.x = minf(body.velocity.x, -6.0)
	if doing != Doing.TAKING_OUT:
		body.tick(delta, push, hard)
	_move()
	_stir()
	_bumps(delta)
	_notice(delta)
	_show(delta)
	_layers.tick(delta, _world, player, body.at)
	raft.z_index = RiverLayers.Z_UNDER if _layers.under else 0


## Puts the player where the raft is.
func _move() -> void:
	RaftRide.carry(player, here(body.at), body.velocity)
	player.facing = Player.facing_for(body.ahead(), player.facing)


## Takes [param who] to [param to] (the area's px) over water they couldn't
## walk on, going at [param pace].
static func carry(who: Player, to: Vector2, pace: Vector2) -> void:
	var mask := who.collision_mask
	who.collision_mask = 0
	who.velocity = (to - who.global_position) / who.get_physics_process_delta_time()
	who.move_and_slide()
	who.collision_mask = mask
	who.global_position = to
	who.velocity = pace


## True while you're working your paddle.
func paddling() -> bool:
	return _idle < 0.4 or doing == Doing.LANDING


# ---------------------------------------------------------------- what's shown

func _show(delta: float) -> void:
	raft.float_on(body, delta)
	_flung = maxf(_flung - delta, 0.0)
	if you:
		if _flung > 0.0:
			raft.pose(you, RaftCrew.Pose.EXIT if _flung > 0.22 else RaftCrew.Pose.POINT)
		else:
			raft.row(you, body, _idle < HELM_AFTER and doing != Doing.TAKING_OUT)
	if mate and doing == Doing.TAKING_OUT:
		raft.pose(mate, RaftCrew.Pose.WAVE_A if int(_doing_for * 4.0) % 2 == 0 else RaftCrew.Pose.WAVE_B)
	elif mate:
		raft.row(mate, body)


## You throw something out over the side: water off your paddle, or a hat.
func fling() -> void:
	_flung = 0.42


## The hat you've fished out sits on the floor of the raft.
func carry_hat(on: bool) -> void:
	raft.hat = on
	raft.queue_redraw()


func _wake() -> RaftWake:
	return Rafting.company.wake if is_instance_valid(Rafting.company) else null


## The water their paddles stir up, and the sound of it.
func _stir() -> void:
	var blades := body.stroke >= 0.0 and body.stroke < RaftBody.PULL * 0.72
	if blades and not _in_water:
		var way := body.ahead()
		var side := way.orthogonal()
		for s: float in [-1.0, 1.0]:
			if s < 0.0 and _idle < HELM_AFTER or s > 0.0 and mate:
				var tip := body.at + side * s * 30.0 + way * 12.0
				if _wake():
					_wake().splash(tip, 0.0, body.water)
				WaterSurface.ripple(here(tip), 0.35)
		Sound.play("paddle", -13.0 if _idle > 0.0 else -8.0, 0.08)
	_in_water = blades
	if _loop:
		var fast := body.water.length() / River.PACE_HIGH
		_loop.volume_db = lerpf(-24.0, -11.0, clampf(fast, 0.0, 1.0))
		_loop.pitch_scale = lerpf(0.92, 1.08, clampf(fast, 0.0, 1.0))


## What it ran into: a thump, water over the side, and a word about it.
func _bumps(delta: float) -> void:
	_bump_rest = maxf(_bump_rest - delta, 0.0)
	if body.bumps.is_empty() or _bump_rest > 0.0:
		return
	var worst: Array = body.bumps[0]
	for bump: Array in body.bumps:
		if bump[1] > worst[1]:
			worst = bump
	var hard: float = clampf(worst[1] / 80.0, 0.0, 1.0)
	if worst[1] < 10.0:
		return
	_bump_rest = 0.9
	Sound.play("raft_bump", lerpf(-14.0, -3.0, hard))
	if _wake():
		_wake().splash(worst[2], 0.25 + hard * 0.75, body.water * 0.5)
	WaterSurface.ripple(here(worst[2]), 0.5 + hard * 0.5)
	if worst[1] < HARD_BUMP:
		return
	Sound.play("splash_1", lerpf(-14.0, -7.0, hard))
	LandmarkFraming.kick_view(self, 1.0 + hard * 2.0, 0.22)
	var what := "bank"
	match int(worst[0]):
		River.Kind.ROCK:
			what = "rock"
		River.Kind.LOG:
			what = "log"
		River.Kind.PIER:
			what = "pier"
		-2:
			what = "raft"
	if what != "bank" and what != "raft":
		Rafting.trip["bumps"] = int(Rafting.trip.get("bumps", 0)) + 1
	if _doing_for - float(_said_at.get(what, -99.0)) > SAY_AGAIN:
		_said_at[what] = _doing_for
		Rafting.say(what, true)


# ------------------------------------------------------------- what's going by

func _notice(delta: float) -> void:
	if doing == Doing.TAKING_OUT:
		return
	if Rafting.hud_card:
		Rafting.hud_card.at_x = body.at.x
		choice.position.y = 0.0 if Rafting.hud_card.held() else -CHOICE_UP
	if doing == Doing.FLOATING and body.at.distance_to(RaftLanding.RAFT_AT) < RaftLanding.REACH or body.at.x < RaftLanding.RAFT_AT.x + 40.0:
		_take_out()
		return
	for place: Dictionary in River.places():
		if body.at.x < float(place.x) and body.at.x > float(place.x) - 260.0 and Rafting.once("at_" + str(place.id)):
			_say_place(place.id)
	# parked on gravel, or held against something
	var still := body.velocity.length() < 9.0 and not body.beached
	_stuck = _stuck + delta if still else 0.0
	if body.on_bar and _stuck > 0.6 and Rafting.once("bar%d" % int(body.at.x / 200.0)):
		Rafting.say("bar", true)
	_quiet = _quiet + delta if _idle > 0.5 else 0.0
	if _quiet > QUIET_AFTER and Rafting.hud_card and not Rafting.hud_card.talking():
		_quiet = -20.0
		Rafting.say("quiet")
	if Storm.electric() != _stormy:
		_stormy = Storm.electric()
		if _stormy:
			Rafting.say("storm", true)
	_going += delta
	if _going > CLEAR_AFTER or body.at.distance_to(_from) > CLEAR_OF_IT:
		_from = Vector2.INF
	_beach_check -= delta
	if _beach_check <= 0.0 and doing == Doing.FLOATING:
		_beach_check = 0.12
		_beach = _sand_near() if _from == Vector2.INF else Vector2.INF
	if doing == Doing.LANDING:
		if body.aground > 0.55 or RiverChart.to_bank(body.at) < 20.0 and _doing_for > 1.0:
			_ashore()
		elif _doing_for > BEACH_TRY:
			doing = Doing.FLOATING


func _say_place(id: String) -> void:
	if Rafting.mate == "":
		return
	var line := ""
	if id == "yosemite_falls" and RaftSights.falls_dry():
		line = RiverTalk.place(Rafting.mate, id + "_dry")
	if line == "":
		line = RiverTalk.place(Rafting.mate, id)
	Rafting.speak(line)


## Over your mate's head, on the 960x540 view.
func mate_head() -> Vector2:
	return raft.get_global_transform_with_canvas() * (raft.seat_at(mate) + Vector2(0, -40)) if mate and raft.is_inside_tree() else Vector2(480, 200)


# ------------------------------------------------------------------------- Use

## What Use does here, or null.
func target(_found: Node) -> Node:
	if doing != Doing.FLOATING or not player.can_act:
		return null
	var company := Rafting.company
	var near: Array = company.hat_offer(body.at) if company else []
	if not near.is_empty():
		return choice.offer(near[0], near[1])
	if _stuck > 0.5 and body.aground > 0.3:
		return choice.offer("Push off", _push_off)
	for sight: Dictionary in River.sights():
		if body.at.x < float(sight.x[1]) and body.at.x > float(sight.x[0]) and not sight.id in Rafting.trip.get("looked", []):
			return choice.offer("Look up at %s" % sight.name, _look_up.bind(str(sight.id)))
	var splash: Array = company.splash_offer(body.at) if company else []
	if _beach != Vector2.INF and (splash.is_empty() or body.at.distance_to(_beach) < 40.0):
		return choice.offer("Pull over", _pull_over)
	return choice.offer(splash[0], splash[1]) if not splash.is_empty() else null


func _push_off() -> void:
	body.shove_off()
	_stuck = 0.0
	if _wake():
		_wake().splash(body.at - body.ahead() * 30.0, 0.4)
	Sound.play("raft_scrape", -8.0)
	Sound.play("step_splash_1", -4.0)


## The nearest sand a paddle or two off, on either bank, as a point on its
## waterline; INF for none.
func _sand_near() -> Vector2:
	var best := Vector2.INF
	var least := BEACH_REACH
	for way: float in [-1.0, 1.0]:
		for ahead_by: float in [0.0, 26.0, 52.0]:
			var from := body.at - Vector2(ahead_by, 0)
			var off := 0.0
			while off < BEACH_REACH and RiverChart.to_bank(from + Vector2(0, way * off)) > 1.0:
				off += 6.0
			var shore := from + Vector2(0, way * off)
			var far := body.at.distance_to(shore) + ahead_by * 0.4
			if off < BEACH_REACH and far < least and RiverChart.sand(shore) > 0.5 and _roomy(shore, way) \
					and not (Rafting.company and Rafting.company.taken(shore)):
				least = far
				best = shore
	return best


## True if there's room to step out behind [param shore]: open ground.
func _roomy(shore: Vector2, way: float) -> bool:
	return RaftRide.foothold(player, shore + Vector2(0, way * 26.0), origin()) != Vector2.INF


## Somewhere for [param who] to stand near [param at] (the Valley's one frame),
## in the px of the area whose corner is [param corner], or INF.
static func foothold(who: Player, at: Vector2, corner: Vector2) -> Vector2:
	for off: Vector2 in [Vector2.ZERO, Vector2(22, 0), Vector2(-22, 0), Vector2(0, 14), Vector2(0, -14), Vector2(44, 0), Vector2(-44, 0)]:
		var spot := at + off
		if RiverChart.to_bank(spot) > -8.0:
			continue
		if not who.test_move(Transform2D(0.0, spot - corner), Vector2.ZERO):
			return spot - corner
	return Vector2.INF


## The same for getting out of a raft at [param at] with sand under its bow:
## a step or two inland of it.
static func step_out(who: Player, at: Vector2, inland: Vector2, corner: Vector2) -> Vector2:
	for far: float in [60.0, 72.0, 84.0, 50.0, 98.0]:
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
			var foot := foothold(who, at + inland.rotated(turn) * far, corner)
			if foot != Vector2.INF:
				return foot
	return Vector2.INF


func _pull_over() -> void:
	doing = Doing.LANDING
	_doing_for = 0.0
	Lessons.did("rafting", "land")


func _toward_beach() -> Vector2:
	var way := _beach - body.at
	# lead it a little: the river carries it past
	way.x -= body.velocity.x * 0.35
	return way.normalized()


## The bow's on the sand.
func _ashore() -> void:
	doing = Doing.FLOATING
	body.beached = true
	var in_from_water := -RiverChart.off_bank(body.at)
	if in_from_water == Vector2.ZERO:
		in_from_water = (_beach - body.at).normalized()
	var foot := RaftRide.step_out(player, body.at, in_from_water, origin())
	if foot == Vector2.INF:
		body.beached = false
		body.shove_off()
		return
	Sound.play("raft_scrape", -5.0)
	var beach := River.beach_at(_beach)
	var stops: Array = Rafting.trip.get_or_add("stops", [])
	var id := str(beach.get("id", "sand"))
	if not id in stops:
		stops.append(id)
	if not beach.is_empty():
		Rafting.stamp("beach")
	Rafting.go_ashore(player, foot)


## A long look at what's over the trees, painted from the real thing.
func _look_up(id: String) -> void:
	doing = Doing.LOOKING
	var looked: Array = Rafting.trip.get_or_add("looked", [])
	looked.append(id)
	var card := Rafting.hud_card
	if card:
		card.visible = false
	await RaftSights.show(player, id)
	Rafting.stamp(id)
	if is_instance_valid(card):
		card.visible = true
	_doing_for = 0.0
	doing = Doing.FLOATING


# ---------------------------------------------------------------- the take-out

## Rory's rope has you.
func _take_out() -> void:
	doing = Doing.TAKING_OUT
	_doing_for = 0.0
	player.can_act = false
	Sound.play("rope_throw", -6.0)
	if Rafting.hud_card:
		Rafting.hud_card.say(RiverTalk.rory("rope"), _rory_head, true)
	_rope = Node2D.new()
	_rope.name = "Rope"
	_rope.z_index = 1
	_rope.draw.connect(_draw_rope)
	_world.add_child(_rope)


func _rory_head() -> Vector2:
	return get_viewport().get_canvas_transform() * (here(RaftLanding.HAND_AT) + Vector2(0, -54))


func _pull_in(delta: float) -> void:
	var to := RaftLanding.RAFT_AT - body.at
	body.velocity = body.velocity.lerp(to.limit_length(1.0) * minf(24.0 + to.length() * 0.9, 74.0), minf(delta * 3.0, 1.0))
	body.at += body.velocity * delta
	body.heading = lerp_angle(body.heading, PI * 0.62, minf(delta * 1.6, 1.0))
	body.stroke = -1.0
	if _rope:
		_rope.queue_redraw()
	if to.length() < 5.0 or _doing_for > 6.0:
		doing = Doing.LOOKING
		Sound.play("raft_scrape", -5.0)
		Rafting.finish(player)


func _draw_rope() -> void:
	var from := here(RaftLanding.HAND_AT) + Vector2(-6, -22)
	var to := here(body.bow()) + Vector2(0, -8)
	# it flies out, then comes tight
	var out := clampf(_doing_for / 0.35, 0.0, 1.0)
	to = from.lerp(to, out)
	var sag := lerpf(34.0, 7.0, clampf((_doing_for - 0.35) / 0.5, 0.0, 1.0))
	var steps := maxi(ceili(from.distance_to(to)), 1)
	for i in steps:
		var t := float(i) / steps
		var p := from.lerp(to, t) + Vector2(0, sin(t * PI) * sag * (1.0 if out >= 1.0 else -0.6))
		_rope.draw_rect(Rect2(p.round() + Vector2(0, 1), Vector2(1, 1)), Color("4a3420"))
		_rope.draw_rect(Rect2(p.round(), Vector2(1, 1)), Color("e8d8a8") if i % 5 < 3 else Color("c8a868"))


## Off it: everything it put about the place goes with it.
func ended() -> void:
	player.sprite.visible = true
	player.queue_redraw()
	_layers.clear()
	if is_instance_valid(_rope):
		_rope.queue_free()
	if is_instance_valid(_loop):
		_loop.queue_free()
	Rafting.lost(self)
