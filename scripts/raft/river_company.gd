class_name RiverCompany
extends Node
## Who and what else is on the river while a raft's yours: three more of
## Wade's rafts on their way down, a hat one of them has lost, the white water
## everyone stirs up (RaftWake) and the animals (RiverLife). It lasts as long as
## the raft is yours, ashore too, so the others go by while you sit on a beach.
##
## Another raft near you is a RaftBody like yours, kept to the channel by its
## own crew; far off it just goes along with the river.

## The crews (their sheets are in Rafting.CREW_DIR, port and starboard), in a
## new order each float.
const CREWS := ["family", "friends", "old_couple"]
## Each raft: where it is as you set off (x in the Valley's one frame), whether it's
## pulled up on a beach there, how near you come before it leaves it, how far
## to one side of the channel it keeps, and whether it stays by you a while.
const BOATS := [
	{"x": 5720.0, "off": -14.0},
	{"x": 4560.0, "beach": true, "south": true, "leaves": 600.0, "off": 16.0, "beside": true},
	{"x": 2110.0, "beach": true, "south": false, "off": -12.0, "lost": true},
]
## Rafts further from you than this go along without being worked out.
const NEAR := 1300.0
## They come out here, on the sand before the landing.
const HOME := -770.0
const HAT_AT := 3330.0
const HAT_REACH := 74.0
const TOSS_REACH := 190.0
const SPLASH_REACH := 118.0
const OFFER_FOR := 5.0
## The room a raft on a beach takes up.
const BERTH := 88.0
## What comes back for a hat.
const THANKS := {"family": "chocolate_bar", "friends": "trail_mix", "old_couple": "dried_apricots"}
const GIFT_WORDS := {"chocolate_bar": "a chocolate bar", "trail_mix": "trail mix", "dried_apricots": "dried apricots"}


class Boat:
	var crew := ""
	var body := RaftBody.new()
	var raft: RaftSprite
	var thing: RiverThing
	var riders: Array[RaftSprite.Rider] = []
	var off := 0.0
	var leaves := 0.0
	var beside := false
	## They're the ones who've lost a hat.
	var lost := false
	var home := false
	## Seconds left of waving their arms, and till they splash back (below 0
	## for not going to).
	var cheer := 0.0
	var splash_in := -1.0
	var rest := 0.0
	## How long you've had them in reach without splashing them: past
	## OFFER_FOR it isn't offered again till they've been away.
	var offered := 0.0


var wake := RaftWake.new()
var life: RiverLife
var boats: Array[Boat] = []
var _world: Node
## "" till it's found, then "held", then "given" (or "gone", sunk behind you).
var _hat: RiverThing
var _hat_age := 0.0
var _bodies: Array[RaftBody] = []


func _init() -> void:
	name = "RiverCompany"
	life = RiverLife.new(self)
	add_child(life)


func _ready() -> void:
	_world = get_parent()
	_world.add_child.call_deferred(wake)
	var you := Rafting.you_at()
	var crews: Array = Rafting.trip.get("crews", [])
	if crews.size() != CREWS.size():
		crews = CREWS.duplicate()
		crews.shuffle()
		Rafting.trip["crews"] = crews
	for i in BOATS.size():
		if float(BOATS[i].x) < you.x - 150.0:
			_put_out(BOATS[i], crews[i])
	if str(Rafting.trip.get("hat", "")) == "" and you.x > HAT_AT + 200.0:
		_hat = RiverThing.new()
		_hat.name = "Hat"
		_hat.at = Vector2(HAT_AT, River.lane(HAT_AT) + 14.0)
		_hat.draw.connect(_draw_hat)
	life.fill(you)


func _put_out(plan: Dictionary, crew: String) -> void:
	var boat := Boat.new()
	boat.crew = crew
	boat.off = plan.off
	boat.leaves = plan.get("leaves", 0.0)
	boat.beside = plan.get("beside", false)
	boat.lost = plan.get("lost", false)
	boat.riders = [RaftSprite.Rider.new(load(Rafting.CREW_DIR % (crew + "_left")), RaftCrew.Seat.PORT, -6.0),
			RaftSprite.Rider.new(load(Rafting.CREW_DIR % (crew + "_right")), RaftCrew.Seat.STARBOARD, 8.0)]
	var x: float = plan.x
	boat.body.at = Vector2(x, River.lane(x) + boat.off)
	if plan.get("beach", false):
		boat.body.at = RiverLife.shore(x, plan.south, 21.0)
		boat.body.heading = PI * 0.62 if plan.south else -PI * 0.62
		boat.body.beached = true
	boats.append(boat)
	_bodies.append(boat.body)


func _physics_process(delta: float) -> void:
	if _world.is_busy() or _world.region == null or not ValleyAtlas.has(_world.region.region_id):
		return
	var ride := Rafting.ride if Rafting.aboard and is_instance_valid(Rafting.ride) else null
	if ride and ride.doing == RaftRide.Doing.LOOKING:
		return
	var you := Rafting.you_at()
	wake.position = -ValleyAtlas.pos(_world.region.region_id)
	if ride:
		wake.follow(ride.body, delta)
		ride.body.others = _bodies
	for boat in boats:
		_go(boat, delta, you, ride)
	_float_hat(delta, you)
	life.tick(delta, _world, you, ride != null and ride.paddling())
	wake.step(delta)


# ---------------------------------------------------------------- other rafts

func _go(boat: Boat, delta: float, you: Vector2, ride: RaftRide) -> void:
	var body := boat.body
	var gap := body.at.distance_to(you)
	boat.rest = maxf(boat.rest - delta, 0.0)
	if gap < SPLASH_REACH:
		boat.offered += delta
	elif gap > SPLASH_REACH * 2.0:
		boat.offered = 0.0
	if gap > NEAR:
		if not body.beached:
			var x := body.at.x - River.pace() * delta
			body.at = Vector2(maxf(x, HOME), River.lane(x) + boat.off)
		_show(boat, delta, you)
		return
	if body.beached:
		var passed := you.x < body.at.x - 240.0
		if not boat.home and (passed or boat.leaves > 0.0 and gap < boat.leaves):
			body.shove_off()
			boat.leaves = 0.0
	else:
		body.others.assign(_bodies)
		if ride:
			body.others.append(ride.body)
		body.tick(delta, _helm(boat, you), false)
		wake.follow(body, delta)
		if body.at.x < HOME + 40.0 and RiverChart.to_bank(body.at) < 24.0:
			body.beached = true
			boat.home = true
	_splash_back(boat, delta, you, ride)
	if gap < 200.0 and not body.beached and boat.rest <= 0.0 and Rafting.aboard and Rafting.once("near_" + boat.crew):
		call_out(boat, "near")
	for bump: Array in body.bumps:
		if bump[0] == -2 and bump[1] > RaftRide.HARD_BUMP and boat.rest <= 0.0 and gap < 90.0:
			boat.rest = 6.0
			call_out(boat, "bump")
	_show(boat, delta, you)


## How that raft's crew paddles: down the channel, and one of them hangs back
## or digs in to stay near you.
func _helm(boat: Boat, you: Vector2) -> Vector2:
	var body := boat.body
	if body.at.x < HOME + 260.0:
		return (Vector2(HOME, River.lane(HOME) + 60.0) - body.at).normalized()
	var push := body.helm(boat.off)
	var behind := body.at.x - you.x
	var across := body.at.y - you.y
	if absf(behind) < 130.0 and absf(across) < 80.0:
		# room for you to go by: over to their own side, and out from under your bow
		push.y = clampf(push.y + signf(across) * 0.7, -1.0, 1.0)
		push.x = 0.5 if behind > -30.0 else -1.0
		return push
	if boat.beside and you.x > HAT_AT - 600.0:
		if behind > 170.0:
			return Vector2(-1.0, push.y)
		if behind < -190.0:
			return Vector2(0.55, push.y)
	elif behind < 60.0 and behind > -500.0 and not boat.lost:
		return Vector2(0.35, push.y) # taking their time, so you come up on them
	return push * 0.7


## What [param boat]'s crew calls out about [param kind] (RiverTalk.raft).
func call_out(boat: Boat, kind: String, now := false) -> void:
	if Rafting.hud_card:
		Rafting.hud_card.say(RiverTalk.raft(boat.crew, kind), _over.bind(boat), now)


## Over their heads, on the 960x540 view.
func _over(boat: Boat) -> Vector2:
	if not is_instance_valid(boat.raft) or not boat.raft.is_inside_tree():
		return Vector2(480, 120)
	return boat.raft.get_global_transform_with_canvas() * Vector2(0, -44)


func _show(boat: Boat, delta: float, you: Vector2) -> void:
	if not is_instance_valid(boat.thing):
		boat.raft = RaftSprite.new()
		boat.raft.riders = boat.riders
		boat.raft.step = posmod(roundi(boat.body.heading / TAU * RaftSprite.HEADINGS), RaftSprite.HEADINGS)
		boat.thing = RiverThing.new()
		boat.thing.name = "Raft_" + boat.crew
		boat.thing.add_child(boat.raft)
		boat.thing.add_child(SmoothMotion.new())
	boat.thing.at = boat.body.at
	if not boat.thing.settle(_world, you):
		return
	boat.raft.float_on(boat.body, delta)
	boat.cheer = maxf(boat.cheer - delta, 0.0)
	for rider in boat.riders:
		if boat.cheer > 0.0:
			boat.raft.pose(rider, RaftCrew.Pose.CHEER if int(boat.cheer * 5.0) % 2 == 0 else RaftCrew.Pose.WAVE_A)
		elif boat.body.beached:
			var near := boat.body.at.distance_to(you) < 260.0 and boat.lost and not boat.home
			boat.raft.pose(rider, (RaftCrew.Pose.WAVE_A if int(_hat_age * 4.0) % 2 == 0 else RaftCrew.Pose.WAVE_B) if near and rider == boat.riders[0] else RaftCrew.Pose.REST)
		else:
			boat.raft.row(rider, boat.body)


## Rafts near a bridge go under its deck, like yours (RaftRide._layers).
func under_bridge(on: bool) -> void:
	for boat in boats:
		if is_instance_valid(boat.raft):
			boat.raft.z_index = RiverLayers.Z_UNDER if on else 0


## True if another raft's pulled up at [param shore] already, or close by it.
func taken(shore: Vector2) -> bool:
	return boats.any(func(boat: Boat) -> bool: return boat.body.beached and boat.body.at.distance_to(shore) < BERTH)


# --------------------------------------------------------------- what Use does

## The hat, when it's what Use would act on: [what it says, what it does], or
## [] for nothing.
func hat_offer(at: Vector2) -> Array:
	match str(Rafting.trip.get("hat", "")):
		"":
			if is_instance_valid(_hat) and _hat.at.distance_to(at) < HAT_REACH:
				return ["Grab the hat", _grab]
		"held":
			for boat in boats:
				if boat.lost and boat.body.at.distance_to(at) < TOSS_REACH:
					return ["Toss the hat back", _toss.bind(boat)]
	return []


## A raft near enough to splash.
func splash_offer(at: Vector2) -> Array:
	for boat in boats:
		if not boat.home and boat.rest <= 0.0 and boat.offered < OFFER_FOR and boat.body.at.distance_to(at) < SPLASH_REACH:
			return ["Splash them", _splash.bind(boat)]
	return []


func _splash(boat: Boat) -> void:
	var you := Rafting.you_at()
	var way := (boat.body.at - you).normalized()
	boat.rest = 7.0
	boat.offered = 0.0
	boat.cheer = 1.1
	boat.splash_in = 1.3
	wake.splash(you + way * 34.0, 0.4, way * 30.0)
	wake.splash(boat.body.at - way * 18.0, 0.75)
	Sound.play("splash_2", -5.0)
	Rafting.ride.fling()
	call_out(boat, "splash", true)


func _splash_back(boat: Boat, delta: float, you: Vector2, ride: RaftRide) -> void:
	if boat.splash_in < 0.0:
		return
	boat.splash_in -= delta
	if boat.splash_in >= 0.0:
		return
	if ride == null or boat.body.at.distance_to(you) > SPLASH_REACH * 1.6:
		return
	var way := (you - boat.body.at).normalized()
	wake.splash(boat.body.at + way * 34.0, 0.4, way * 30.0)
	wake.splash(you - way * 14.0, 0.85)
	Sound.play("splash_1", -4.0)
	LandmarkFraming.kick_view(ride, 1.2, 0.2)
	Rafting.say("splash")


func _float_hat(delta: float, you: Vector2) -> void:
	_hat_age += delta
	if not is_instance_valid(_hat):
		return
	if _hat.at.x > you.x + 330.0:
		_hat.queue_free() # gone on by behind you
		Rafting.trip["hat"] = "gone"
		return
	if you.x - _hat.at.x > 620.0:
		return
	# it goes slower than you do, turning on the eddies
	_hat.at.x -= River.pace() * 0.42 * delta
	_hat.at.y = move_toward(_hat.at.y, River.lane(_hat.at.x) + 14.0 + sin(_hat_age * 0.6) * 8.0, 20.0 * delta)
	if _hat.settle(_world, you):
		_hat.queue_redraw()
		if Rafting.aboard and _hat.at.distance_to(you) < 300.0 and Rafting.once("saw_hat"):
			Rafting.speak(RiverTalk.saw(Rafting.mate, "hat"))


func _draw_hat() -> void:
	_hat.draw_texture_rect_region(RiverLife.SHEET, Rect2(-24, -30, 48, 32), Rect2(int(_hat_age * 1.8) % 2 * 48, RiverLife.Row.HAT * 32, 48, 32))


func _grab() -> void:
	Rafting.trip["hat"] = "held"
	wake.splash(_hat.at, 0.1)
	Sound.play("drip", -2.0)
	Sound.play("pickup", -4.0)
	_hat.queue_free()
	_hat = null
	Rafting.ride.carry_hat(true)
	get_tree().call_group("hud", "show_message", "Somebody downriver is missing this hat.")


## It sails over to them, spinning.
func _toss(boat: Boat) -> void:
	Rafting.trip["hat"] = "given"
	Rafting.ride.carry_hat(false)
	Rafting.ride.fling()
	Sound.play("disc_catch", -10.0)
	var hat := Node2D.new()
	hat.z_index = 3
	hat.draw.connect(func() -> void: hat.draw_texture_rect_region(RiverLife.SHEET, Rect2(-24, -24, 48, 32), Rect2(96, RiverLife.Row.HAT * 32, 48, 32)))
	wake.add_sibling(hat)
	var from := Rafting.you_at()
	var fly := func(t: float) -> void:
		if not is_instance_valid(hat) or _world.region == null:
			return
		var spot := from.lerp(boat.body.at, t) - ValleyAtlas.pos(_world.region.region_id)
		hat.position = (spot + Vector2(0, -26.0 - sin(t * PI) * 46.0)).round()
		hat.scale.x = 1.0 if int(t * 7.0) % 2 == 0 else -1.0
	var tween := create_tween()
	tween.tween_method(fly, 0.0, 1.0, 0.75)
	await tween.finished
	if is_instance_valid(hat):
		hat.queue_free()
	Sound.play("disc_catch", -4.0)
	boat.cheer = 1.8
	boat.rest = 8.0
	call_out(boat, "hat", true)
	Rafting.say("gave")
	Rafting.stamp("hat")
	var gift: String = THANKS[boat.crew]
	Inventory.add(gift)
	get_tree().call_group("hud", "show_message", "They tossed something back. It's %s." % GIFT_WORDS[gift])


## It's all off the river.
func _exit_tree() -> void:
	life.clear()
	for boat in boats:
		if is_instance_valid(boat.thing):
			boat.thing.queue_free()
	if is_instance_valid(_hat):
		_hat.queue_free()
	if is_instance_valid(wake):
		wake.queue_free()
