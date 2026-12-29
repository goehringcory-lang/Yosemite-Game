class_name Player
extends CharacterBody2D
## The player: movement, facing, and talking to or using whatever is in front of them.

const SPEED := 160.0
## Holding the run button multiplies the walking speed by this.
const RUN_BOOST := 1.75
## How you get going and pull up: seconds from standing to full walking pace,
## and from full pace to standing. Short enough to read as instant, long
## enough that a step has weight rather than snapping on and off. Turning
## back the way you came ramps twice as quick, so reversing never feels
## slower than starting.
const WALK_RAMP := 0.08
const STOP_RAMP := 0.06
## Seconds to break into a run, and to ease out of one.
const RUN_IN := 0.15
const RUN_OUT := 0.12
## Walking straight into the corner of a wall, rock or doorway that only
## clips the edge of your feet, you slide round it if it would let you by
## within this many pixels to one side (a quarter tile), at this fraction of
## your pace, instead of stopping dead against it.
const NUDGE_REACH := 8.0
const NUDGE_PACE := 0.6

var facing := Vector2i.DOWN
## Set to false during cutscenes, menus, and sleeping.
var can_act := true
## A direction to walk in while a scene has the player (can_act false): the
## opening walks them up to Lamon's cabin with it. Zero leaves them standing.
var steer := Vector2.ZERO
## What you're riding (PlayerRide: a raft, a bike), or null on foot. It moves
## and draws you in place of the walk (see [method start_ride]).
var ride: PlayerRide = null

## Walking frames a second, and running ones (a run's strides come quicker).
const WALK_FPS := 8.0
const RUN_FPS := 12.0
## Carrying someone, you plod.
const CARRY_FPS := 5.5
## Standing about this long, you look round now and then, and after a
## while longer stretch your arms up.
const GLANCE_AFTER := 6.0
const STRETCH_AFTER := 24.0
## Left standing this long after the stretch (STRETCH_AFTER) on dry ground,
## you sit down (any move gets you straight up again); getting down takes SIT_SHIFT, a crouch on the way.
const SIT_AFTER := 20.0
const SIT_SHIFT := 0.16
## Ground you won't sit on (Footfall's step sounds).
const NO_SIT_GROUND := ["step_snow", "step_splash", "step_wet"]
## Turning right round (left to right, up to down) passes through the view
## between for this long, so the figure turns rather than flips.
const TURN_THROUGH := 0.07
## Crouched this long to pick something up.
const PICK_TIME := 0.45
## Use pressed up to this long (seconds) before you reach the thing still
## counts, so it works as you walk or turn up to it.
const USE_EARLY := 0.15
## Pixels walked for each frame of the walk, the run and the plod under
## someone you carry: the cycle turns over with the ground you cover, not
## the clock, so the feet stay planted whatever the pace (a stick tilted
## part way, Muir's Stride, a cold slog, a wall you lean into).
const WALK_STRIDE := SPEED / WALK_FPS
const RUN_STRIDE := SPEED * RUN_BOOST / RUN_FPS
const CARRY_STRIDE := SPEED * Rescues.CARRY_SPEED / CARRY_FPS
## Slower than this (pixels a second) and you're standing, not walking:
## pressing into a wall doesn't walk on the spot.
const STILL_SPEED := 12.0
## How far into the cycle a fresh start begins: a moment standing before
## the first step, so a tap to turn round doesn't flash a stride.
const FIRST_STEP := -0.45
## A stick has to lean this much further toward a new side before you turn
## to face it, so walking near a diagonal doesn't flicker between the two.
const TURN_LEAN := 0.2
## Letting go of a diagonal, the two keys rarely come up on the same tick:
## the last one held this briefly doesn't turn you before you stop.
const LET_GO_GRACE := 0.1
## Settling into bed: a crouch this long, then down.
const BED_CROUCH := 0.18
## However slowly you go, the cycle turns over at least this many frames a
## second, so a stick tilted a little way doesn't walk in slow motion.
const MIN_CYCLE_FPS := 5.0
## Held up (a wall, a fence) this long, you stop walking and stand.
const STALL_TIME := 0.08
## Pulling up, you settle onto your heels (the breathing frame) this long
## before standing tall.
const SETTLE_TIME := 0.08
## How far (pixels) the whole figure leaves the ground on a running stride
## (RUN_A, RUN_B), and the pixels drawn above the feet otherwise.
const RUN_LIFT := 2.0
const SPRITE_Y := -22.0

@onready var sprite: Sprite2D = $Sprite
@onready var interaction_area: Area2D = $InteractionArea
## Casting from the bank, the thing to use when you face water with a rod.
var fishing := Fishing.new()
## Open ground in the evening with the backpacking pack on (Backpacking).
var camp_spot := CampSpot.new()
## Whether the walking sheet shows the backpacking pack.
var _pack_shown := false
## The look the walking sheet shows (PlayerLook.version and what's worn).
var _look_shown := ""
## A pose held over whatever you'd otherwise be doing (see [method pose]),
## and the seconds left on it (negative: until [method clear_pose]).
var action := ""
var _action_left := 0.0
## Seconds into the walk cycle, seconds standing still, and the look round
## you're giving while you stand.
var _stride := 0.0
var _idle := 0.0
var _glance := Vector2i.ZERO
var _glance_left := 0.0
var _stretched := false
var _sitting := false
var _sit_shift := 0.0
## The way the figure was last drawn facing, and a turn right round in hand.
var _shown_facing := Vector2i.DOWN
## Seconds left of a Use pressed with nothing in reach yet.
var _use_early := 0.0
var _turn_through := 0.0
var _turn_mid := Vector2i.DOWN
var _asleep := false
## Getting into bed: seconds left crouched before lying down.
var _bedding := 0.0
## The facing a just-changed input asks for, held back for LET_GO_GRACE in
## case it's only the end of a diagonal (see [method _turn]).
var _turn_to := Vector2i.ZERO
var _turn_wait := 0.0
var _last_input := Vector2.ZERO
## Seconds held up against something while trying to walk, seconds left
## settling after a stop, and which foot leads off next time you set out.
var _stalled := 0.0
var _settle := 0.0
var _lead_b := false
## Whether the last stride was a run (to keep the legs in step when you
## break into one or ease out of it), and seconds left saying your piece.
var _was_running := false
var _speaking := 0.0
## The cycle frame the last footfall was on (-1: standing).
var _last_step := -1
var _feet: Footfall
var _squash_tween: Tween
## 0 walking, 1 running, and between while breaking into a run or out of one.
var _run_blend := 0.0
## How fast you actually went last tick (walls and corners included).
var _real_speed := 0.0
## Seconds until the next shiver while out in the winter cold (Warmth).
var _shiver_left := Warmth.SHIVER_EVERY * 0.5


## Your Trail Headlamp, put on as night falls (PlayerHeadlamp).
var headlamp: PlayerHeadlamp
## Dara Whitlow's green laser pointer, switched on with the laser key (PlayerLaser).
var laser: PlayerLaser
## Your cross-country skis, on your feet in the snow up high (PlayerSkis).
var skis: PlayerSkis
## Seconds left standing still for something you're doing with your hands
## (the headlamp going on): walking input waits till it's done.
var hold_still := 0.0


func _ready() -> void:
	add_to_group("persist")
	# your own lines in a dialogue (DialogueBox calls on_line)
	add_to_group("talkers")
	apply_look()
	_feet = Footfall.new()
	# steps land with the feet in the walk cycle (see _footfall)
	_feet.paced = true
	add_child(_feet)
	add_child(fishing)
	camp_spot.name = "CampSpot"
	add_child(camp_spot)
	add_child(SmoothMotion.new())
	headlamp = PlayerHeadlamp.new(self)
	add_child(headlamp)
	laser = PlayerLaser.new(self)
	add_child(laser)
	skis = PlayerSkis.new(self)
	add_child(skis)
	# the snow over the trails up in winter stops you, and nobody else
	collision_mask |= SnowBank.LAYER
	Gear.changed.connect(_refresh_pack)
	# something you were wearing handed back, traded or lost comes off
	Inventory.changed.connect(_settle_clothes.bind("item"))
	Gear.changed.connect(_settle_clothes.bind("gear"))
	Finds.changed.connect(_settle_clothes.bind("keepsake"))


func _settle_clothes(from: String) -> void:
	Wardrobe.settle(from)
	_refresh_clothes()


## Repaints the walking sheet when what you wear changes (the Backpack's
## Wear, or something coming off by itself).
func _refresh_clothes() -> void:
	if _look_key() != _look_shown:
		apply_look()


func _look_key() -> String:
	return "%d:%d" % [PlayerLook.version, int(Wardrobe.hidden)]


## Puts the backpacking pack on your sheet, or takes it off, when it goes
## into the gear bag or onto the rack.
func _refresh_pack() -> void:
	if Backpacking.worn() != _pack_shown:
		_pack_shown = Backpacking.worn()
		apply_look()


## How strongly your headlamp is shining now, 0 (off, or daylight) to 1.
func headlamp_level() -> float:
	return headlamp.level if headlamp else 0.0


## Which way your headlamp's beam points (a unit vector on screen).
func headlamp_dir() -> Vector2:
	return headlamp.direction() if headlamp else Vector2(facing)


## The interactable in front of the player, or null. One with a higher
## interact_priority wins (a building's door over the building's sign); among
## equals (a person by a sign), the one nearest the middle of the reach wins,
## so the prompt names what you're facing rather than whichever came first.
## With nothing there, facing water with a fly rod, it's the water (Fishing);
## in the evening with the backpacking pack on, it's a place to camp (CampSpot).
## Riding something, the ride has the last word (PlayerRide.target).
func get_target() -> Node:
	var best := _in_reach()
	if ride:
		return ride.target(best)
	if best == null and Fishing.can_fish(self):
		return fishing
	if best == null and Backpacking.can_offer(self):
		if Lessons.current() == "" or Lessons.current() == "camp":
			Lessons.begin("camp") # first evening with the pack on: it says how
		return camp_spot
	return best


## The interactable the reach is over (see [method get_target]), or null.
func _in_reach() -> Node:
	var best: Node = null
	var best_priority := -1
	var best_distance := INF
	var reach := interaction_area.global_position
	for area in interaction_area.get_overlapping_areas():
		var target := area.get_parent()
		if target == null or target.is_queued_for_deletion() or not target.has_method("interact"):
			continue
		var priority: int = target.get("interact_priority") if "interact_priority" in target else 0
		var distance := reach.distance_squared_to(area.global_position)
		if priority > best_priority or (priority == best_priority and distance < best_distance):
			best = target
			best_priority = priority
			best_distance = distance
	return best


## A short verb for [param target], shown in the HUD prompt ("Talk", "Read").
static func prompt_for(target: Node) -> String:
	if target.has_method("get_prompt"):
		return target.call("get_prompt")
	if target is NPC:
		return "Talk to %s" % target.character.display_name if target.character else "Talk"
	if target is ClimbStart:
		return "Climb %s" % target.route.display_name if target.route else "Climb"
	if target is Station:
		return "Use %s" % target.display_name
	if target.has_signal("sleep_requested"):
		return "Sleep"
	return "Use"


## Gets on [param what]: from here on it moves and draws you each tick.
func start_ride(what: PlayerRide) -> void:
	end_ride()
	clear_pose()
	_sitting = false
	_idle = 0.0
	velocity = Vector2.ZERO
	what.player = self
	ride = what
	add_child(what)


## Gets off whatever you're riding, back on your feet.
func end_ride() -> void:
	if ride == null:
		return
	var was := ride
	ride = null
	velocity = Vector2.ZERO
	was.ended()
	was.queue_free()


func _physics_process(delta: float) -> void:
	_refresh_clothes()
	if ride:
		ride.tick(delta)
		_catch_early_use(delta)
		return
	var input := Vector2.ZERO
	if hold_still > 0.0:
		hold_still = maxf(hold_still - delta, 0.0)
	elif can_act:
		input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	elif steer != Vector2.ZERO:
		input = steer.limit_length(1.0)
	var running := can_act and input != Vector2.ZERO and (Input.is_action_pressed("run") != Settings.auto_run)
	_run_blend = move_toward(_run_blend, 1.0 if running else 0.0, delta / (RUN_IN if running else RUN_OUT))
	var speed := SPEED * (1.0 + Perks.bonus("muirs_stride") + Perks.bonus("park_walker")) \
			* lerpf(1.0, RUN_BOOST, _run_blend) * Rescues.speed_factor() * Warmth.speed_factor() * Wardrobe.speed_factor() * skis.speed_factor()
	if not can_act and steer == Vector2.ZERO:
		# a scene has you (talking, a door, sleep): stand where you are
		velocity = Vector2.ZERO
	else:
		velocity = _ramp(velocity, input * speed, speed, delta, skis.stop_time())
	_shiver(delta)
	var from := global_position
	move_and_slide()
	if input != Vector2.ZERO:
		_round_corner(input, speed, delta)
	_real_speed = global_position.distance_to(from) / delta if delta > 0.0 else 0.0
	if input != Vector2.ZERO and _action_left != 0.0:
		# walking off ends a crouch or a wave
		clear_pose()

	_turn(input, delta)
	# the ground really covered (walls and corners included); still stepping
	# for the few ticks you pull up in, so you don't glide to a stop standing
	var pace := _real_speed if input != Vector2.ZERO or _real_speed > SPEED * 0.25 else 0.0
	if skis.on and input == Vector2.ZERO:
		pace = 0.0 # gliding: the skis run, the legs don't
	_animate(delta, pace, running)
	_catch_early_use(delta)


## Eases [param current] toward [param target] one axis at a time, so a
## quarter turn brings the new way in while the old one dies away (no wide
## arcs), a reversal turns at twice the starting rate, and letting go pulls
## up a touch quicker than starting. [param top] is full pace, and
## [param stop_time] the seconds it takes to pull up from it (skis run on).
static func _ramp(current: Vector2, target: Vector2, top: float, delta: float, stop_time := STOP_RAMP) -> Vector2:
	var accel := top / WALK_RAMP
	var stop := top / stop_time
	var out := current
	for axis in 2:
		var c: float = current[axis]
		var t: float = target[axis]
		var rate := accel
		if c != 0.0 and signf(t) != signf(c):
			rate = accel * 2.0 if t != 0.0 else stop
		elif absf(t) < absf(c):
			rate = stop
		out[axis] = move_toward(c, t, rate * delta)
	return out


## Walking straight at the corner of something that only catches the edge of
## your feet: slides you round it, toward the side that lets you by within
## [constant NUDGE_REACH] pixels. Only on a straight push (not a diagonal,
## which already slides), only when one side alone is clear, and never round
## people or animals (they move; you'd squeeze past them oddly).
func _round_corner(input: Vector2, speed: float, delta: float) -> void:
	var dir := Vector2.ZERO
	if absf(input.x) >= absf(input.y) * 3.0:
		dir = Vector2(signf(input.x), 0.0)
	elif absf(input.y) >= absf(input.x) * 3.0:
		dir = Vector2(0.0, signf(input.y))
	else:
		return
	if not _blocked_by_scenery(dir):
		return
	var side := Vector2(-dir.y, dir.x)
	var here := global_transform
	var best := 0.0
	var off := 1.0
	while off <= NUDGE_REACH and best == 0.0:
		var clear := []
		for s in [-1.0, 1.0]:
			var shift: Vector2 = side * s * off
			if not test_move(here, shift) and not test_move(here.translated(shift), dir * 2.0):
				clear.append(s)
		if clear.size() == 1:
			best = clear[0] * off
		elif clear.size() == 2:
			return # square on to a post: no side to choose
		off += 1.0
	if best == 0.0:
		return
	var step := minf(speed * NUDGE_PACE * delta, absf(best))
	move_and_collide(side * signf(best) * step)


## Whether the last slide stopped you on [param dir] against something that
## stays put: a wall, a rock, a building, a tree (not a person or animal).
func _blocked_by_scenery(dir: Vector2) -> bool:
	var stopped := false
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_normal().dot(dir) > -0.7:
			continue
		if hit.get_collider() is CharacterBody2D:
			return false
		stopped = true
	return stopped


## Faces the way [param input] leads. A stick near a diagonal keeps the side
## you're facing until the other side clearly leads (TURN_LEAN), and the end
## of a diagonal (one key let go a moment before the other) doesn't turn you
## unless you keep walking that way (LET_GO_GRACE).
func _turn(input: Vector2, delta: float) -> void:
	var was := _last_input
	_last_input = input
	if input == Vector2.ZERO:
		_turn_to = Vector2i.ZERO
		_turn_wait = 0.0
		return
	var want := Player.facing_for(input, facing)
	if want == facing:
		_turn_to = Vector2i.ZERO
		return
	var was_diagonal := absf(was.x) > 0.3 and absf(was.y) > 0.3
	var on_axis := absf(input.x) < 0.05 or absf(input.y) < 0.05
	if _turn_to == Vector2i.ZERO and was_diagonal and on_axis:
		_turn_to = want
		_turn_wait = LET_GO_GRACE
	if _turn_to != Vector2i.ZERO:
		if _turn_to != want:
			_turn_to = want
		_turn_wait -= delta
		if _turn_wait > 0.0:
			return
		_turn_to = Vector2i.ZERO
	facing = want
	interaction_area.position = Vector2(facing) * 24.0


## The facing for [param input] when facing [param current]: the side the
## input leads toward, by sign rather than rounding (a stick tilted part way
## gives less than 0.5, which rounds to no facing at all), keeping
## [param current] while it's within TURN_LEAN of leading.
static func facing_for(input: Vector2, current: Vector2i) -> Vector2i:
	var along := input.dot(Vector2(current))
	var across := absf(input.dot(Vector2(current.y, current.x)))
	if along > 0.0 and along + TURN_LEAN * input.length() >= across:
		return current
	if absf(input.x) > absf(input.y):
		return Vector2i.RIGHT if input.x > 0.0 else Vector2i.LEFT
	return Vector2i.DOWN if input.y > 0.0 else Vector2i.UP


## Holds [param name] ("crouch", "arms_up", "reach", "carry", "talk", "sit",
## "wave") for
## [param seconds], or until [method clear_pose] when negative: foraging,
## casting, a stretch.
func pose(name: String, seconds := -1.0) -> void:
	action = name
	_action_left = seconds
	_idle = 0.0
	_sitting = false


func clear_pose() -> void:
	action = ""
	_action_left = 0.0


## A little squash and spring back from the feet, as something lands in
## your pack: a nod that you got it.
func squash() -> void:
	if _asleep or sprite == null:
		return
	if _squash_tween and _squash_tween.is_valid():
		_squash_tween.kill()
	sprite.scale = Vector2(1.08, 0.92)
	_squash_tween = create_tween()
	_squash_tween.tween_property(sprite, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Lies down to sleep (on your back, eyes shut), or gets up again.
## Going down, you crouch for a moment first (BED_CROUCH) rather than
## tipping straight over.
func lie_down(asleep := true) -> void:
	end_ride()
	_asleep = asleep
	_sitting = false
	if _squash_tween and _squash_tween.is_valid():
		_squash_tween.kill()
	sprite.scale = Vector2.ONE
	sprite.skew = 0.0
	sprite.offset.y = SPRITE_Y
	clear_pose()
	_stride = 0.0
	_bedding = BED_CROUCH if asleep else 0.0
	if asleep:
		sprite.rotation = 0.0
		sprite.position = Vector2.ZERO
		sprite.frame = CharacterSheet.frame(sprite.texture, facing, CharacterSheet.Col.CROUCH)
	else:
		_lie(false)


## Down flat on your back, eyes shut, or up on your feet again.
func _lie(flat: bool) -> void:
	_bedding = 0.0
	sprite.rotation = -PI / 2.0 if flat else 0.0
	# lying down, your middle is where your feet were
	sprite.position = Vector2(-22, -8) if flat else Vector2.ZERO
	sprite.offset.y = SPRITE_Y
	sprite.frame = CharacterSheet.frame(sprite.texture, Vector2i.DOWN, CharacterSheet.Col.BLINK)


## Picks the frame: the walk or run cycle, a held pose, or standing about
## (blinking, a look round, a stretch after a long wait).
## Out in the winter cold without a jacket, a snowflake bubble now and then.
func _shiver(delta: float) -> void:
	if not can_act or not Warmth.is_cold():
		_shiver_left = Warmth.SHIVER_EVERY * 0.5
		return
	_shiver_left -= delta
	if _shiver_left <= 0.0:
		_shiver_left = Warmth.SHIVER_EVERY
		Emote.pop(self, "cold")


## [param pace] is how fast you're really going (pixels a second; 0 with no
## input), so the cycle turns over with the ground covered.
func _animate(delta: float, pace: float, running: bool) -> void:
	if _asleep:
		if _bedding > 0.0:
			_bedding -= delta
			if _bedding <= 0.0:
				_lie(true)
		return
	var sheet := sprite.texture
	var carrying := Rescues.current_stage() == "carry"
	if _action_left > 0.0:
		_action_left = maxf(_action_left - delta, 0.0)
		if _action_left == 0.0:
			action = ""
	var col: int = CharacterSheet.Col.STAND
	var look := facing
	if pace > STILL_SPEED:
		_stalled = 0.0
	elif _stride != 0.0 and _last_input != Vector2.ZERO:
		# held up: keep the stride a moment, in case it's only a snag
		_stalled += delta
		if _stalled < STALL_TIME:
			pace = STILL_SPEED + 0.01
	if _speaking > 0.0:
		_speaking = maxf(_speaking - delta, 0.0)
	if pace > STILL_SPEED:
		_idle = 0.0
		_glance_left = 0.0
		_stretched = false
		_sitting = false
		_settle = SETTLE_TIME
		if _stride == 0.0:
			# setting out: a moment standing, then off on the other foot
			# from last time
			_lead_b = not _lead_b
			_stride = FIRST_STEP + (2.0 if _lead_b else 0.0)
			_was_running = running
		elif running != _was_running:
			_was_running = running
			if facing.x != 0:
				# seen side on, the run's legs are painted in the other phase
				# from the walk's: half a cycle on keeps the same leg forward
				_stride += 2.0
		var stride := CARRY_STRIDE if carrying else (RUN_STRIDE if running else WALK_STRIDE)
		_stride += maxf(pace / stride, MIN_CYCLE_FPS) * delta
		var cycle: Array = CharacterSheet.CARRY_WALK if carrying else (CharacterSheet.RUN if running else CharacterSheet.WALK)
		var at := floori(_stride)
		if at < 0:
			col = CharacterSheet.Col.CARRY if carrying else CharacterSheet.Col.STAND
		else:
			col = cycle[at % cycle.size()]
			if not carrying and not running:
				col = CharacterSheet.walk_col(sheet, _stride)
		_footfall(at, cycle)
	else:
		_stride = 0.0
		_stalled = 0.0
		_last_step = -1
		if can_act:
			_idle += delta
		if action != "":
			_settle = 0.0
			col = _pose_column(action)
		elif carrying:
			_settle = 0.0
			col = CharacterSheet.Col.CARRY
		elif _settle > 0.0:
			# down onto your heels for a moment as you pull up
			_settle = maxf(_settle - delta, 0.0)
			col = CharacterSheet.Col.BREATHE
		elif _speaking > 0.0:
			col = CharacterSheet.Col.TALK if int(_speaking * NPC.TALK_FPS) % 2 == 0 else CharacterSheet.Col.STAND
		else:
			col = _idle_column(delta)
			if _glance_left > 0.0:
				look = _glance
	look = _turning(look, delta)
	# Foot contact still comes from the painted cycle. Between contacts
	# the body follows a short arc, with a higher step in snow and water.
	var lift := 0.0
	var lean := 0.0
	if pace > STILL_SPEED and _stride >= 0.0:
		var travel := velocity.normalized()
		lean = CharacterSheet.stride_lean(travel, _stride, running, carrying)
		var airborne := col == CharacterSheet.Col.RUN_A or col == CharacterSheet.Col.RUN_B
		if airborne:
			lift = RUN_LIFT * (0.55 + 0.45 * sin(fmod(_stride, 1.0) * PI))
		elif not carrying and not skis.on and _feet and _feet.high_step():
			lift = maxf(0.0, -sin(_stride * PI)) * 1.5
	sprite.skew = move_toward(sprite.skew, lean, delta * 0.85)
	sprite.offset.y = SPRITE_Y - lift
	sprite.frame = CharacterSheet.frame(sheet, look, col)


## A footfall (dust, a sound, a print in the snow: Footfall) as a foot comes
## down in [param cycle], on frame [param at] of it.
func _footfall(at: int, cycle: Array) -> void:
	if at < 0 or at == _last_step:
		return
	_last_step = at
	var col: int = cycle[at % cycle.size()]
	if col in [CharacterSheet.Col.STEP_A, CharacterSheet.Col.STEP_B, CharacterSheet.Col.CARRY_A, CharacterSheet.Col.CARRY_B]:
		if _feet:
			_feet.step()


## Your own line in a dialogue (DialogueBox calls every "talkers" one): your
## mouth goes for as long as it takes to say.
func on_line(speaker: String, text: String, _mood: String) -> void:
	if speaker != "You":
		return
	_speaking = clampf(text.length() * NPC.TALK_PER_LETTER, NPC.TALK_MIN, NPC.TALK_MAX)


func _pose_column(name: String) -> int:
	match name:
		"crouch":
			return CharacterSheet.Col.CROUCH
		"arms_up":
			return CharacterSheet.Col.ARMS_UP
		"reach":
			return CharacterSheet.Col.REACH
		"carry":
			return CharacterSheet.Col.CARRY
		"talk":
			return CharacterSheet.Col.TALK
		"sit":
			return CharacterSheet.Col.SIT
		"wave":
			return CharacterSheet.Col.WAVE_A
	return CharacterSheet.Col.STAND


## The way to draw the figure facing: [param look], or on a turn right
## round, the view between for a moment (TURN_THROUGH): side on between up
## and down (the side you're heading), facing you between left and right.
func _turning(look: Vector2i, delta: float) -> Vector2i:
	if facing != _shown_facing:
		if facing == -_shown_facing:
			_turn_through = TURN_THROUGH
			if facing.x != 0:
				_turn_mid = Vector2i.DOWN
			else:
				_turn_mid = Vector2i.LEFT if _last_input.x < 0.0 else Vector2i.RIGHT
		else:
			_turn_through = 0.0
		_shown_facing = facing
	if _turn_through > 0.0:
		_turn_through = maxf(_turn_through - delta, 0.0)
		if look == facing:
			return _turn_mid
	return look


## True if you'd sit down where you stand: dry ground, outdoors or in, not
## carrying anyone or out in the rain.
func _can_sit() -> bool:
	if not can_act or Rescues.current_stage() == "carry" or not CharacterSheet.has_acted(sprite.texture):
		return false
	if _feet and _feet.surface_at(global_position) in NO_SIT_GROUND:
		return false
	return true


## Standing about: a blink every few seconds, a look round once you've
## stood a while, one long stretch, and then sitting down a while.
func _idle_column(delta: float) -> int:
	if _sitting:
		if _sit_shift > 0.0:
			_sit_shift = maxf(_sit_shift - delta, 0.0)
			return CharacterSheet.Col.CROUCH
	elif _idle > SIT_AFTER and _stretched and _can_sit():
		_sitting = true
		_sit_shift = SIT_SHIFT
		_glance_left = 0.0
		return CharacterSheet.Col.CROUCH
	if _glance_left > 0.0:
		_glance_left -= delta
	elif can_act and _idle > GLANCE_AFTER and fmod(_idle, GLANCE_AFTER) < delta:
		var turns: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]
		turns.erase(facing)
		_glance = turns[int(_idle / GLANCE_AFTER) % turns.size()]
		_glance_left = 1.1
	if _idle > STRETCH_AFTER and not _stretched:
		_stretched = true
		# not looking round as well (24 s is a glance's beat too)
		_glance_left = 0.0
		pose("arms_up", 1.0)
		if GameClock.hour >= 21 or GameClock.hour < 6:
			Emote.pop(self, "sleep") # a yawn, late at night
		return CharacterSheet.Col.ARMS_UP
	var now := Time.get_ticks_msec() / 1000.0
	if _sitting:
		return CharacterSheet.Col.SIT_BLINK if CharacterSheet.blinking(now, 7) else CharacterSheet.Col.SIT
	if CharacterSheet.blinking(now, 7):
		return CharacterSheet.Col.BLINK
	if CharacterSheet.breathing(now, 7):
		return CharacterSheet.Col.BREATHE
	return CharacterSheet.Col.STAND


## Clicking back into the window shouldn't also act on whatever you face:
## mouse clicks interact, so one that arrives with the window's focus doesn't.
const FOCUS_CLICK_GRACE_MS := 250
var _focused_ms := -1000


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused_ms = Time.get_ticks_msec()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and Time.get_ticks_msec() - _focused_ms < FOCUS_CLICK_GRACE_MS:
		return
	# There are no tools any more, so the tool button interacts too.
	if can_act and (event.is_action_pressed("interact") or event.is_action_pressed("use_tool")):
		get_viewport().set_input_as_handled()
		if not _interact():
			_use_early = USE_EARLY
	elif can_act and event.is_action_pressed("gift"):
		var target := get_target()
		if target and target.has_method("receive_gift"):
			get_viewport().set_input_as_handled()
			target.receive_gift(self)


## Uses what's in front of you. False when nothing is.
func _interact() -> bool:
	var target := get_target()
	if target == null:
		return false
	_use_early = 0.0
	UseNudge.pressed(self, target)
	target.interact(self)
	return true


## Lets a Use pressed a moment too soon take hold once something's in reach.
func _catch_early_use(delta: float) -> void:
	if _use_early <= 0.0:
		return
	_use_early -= delta
	if not can_act:
		_use_early = 0.0
	else:
		_interact()


## Puts on the look you chose (PlayerLook): on arriving, and again whenever
## it changes.
func apply_look() -> void:
	_pack_shown = Backpacking.worn()
	_look_shown = _look_key()
	var frame := sprite.frame
	sprite.texture = PlayerLook.sheet()
	sprite.hframes = CharacterSheet.columns(sprite.texture)
	sprite.frame = mini(frame, sprite.hframes * sprite.vframes - 1)
	if _asleep and _bedding <= 0.0:
		_lie(true) # the new sheet's columns may not line up with the old


func save_data() -> Dictionary:
	return {"x": position.x, "y": position.y, "facing_x": facing.x, "facing_y": facing.y}


func load_data(data: Dictionary) -> void:
	position = Vector2(data.get("x", position.x), data.get("y", position.y))
	facing = Vector2i(int(data.get("facing_x", 0)), int(data.get("facing_y", 1)))
	if not CharacterSheet.ROWS.has(facing):
		facing = Vector2i.DOWN # a save from when a part-tilted stick could leave no facing
	interaction_area.position = Vector2(facing) * 24.0
	if headlamp and headlamp.is_inside_tree():
		# loaded at night, you've already got it on
		headlamp.snap.call_deferred()


func _draw() -> void:
	GroundShadow.draw_under(self)
