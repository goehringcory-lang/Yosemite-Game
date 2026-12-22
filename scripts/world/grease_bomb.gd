class_name GreaseBomb
extends Node2D
## The High Sierra Camps' big night tradition at the fire: the cook saves the
## day's cooking grease (bacon, the griddle, the fryer) in a coffee can, and
## late in the evening someone flings it on the coals. It spits and hisses a
## moment, then goes up all at once: a pillar of flame, and a fireball that
## rolls up off the top of it into the night, lighting the whole camp, the
## trees and everyone round the ring, and the sky over it, orange.
##
## Each camp fire (WaxBoxFire) gets one ([method attach_to]); the fire's own
## menu offers it. One can a fire a night, only while the fire's going, not
## in the rain, and not while a wax box is still burning up.
##
## The drawing is pixel art on hard steps (FPS frames a second), like the
## painted world: the fireball is a cloud of round puffs, each with its own
## heat, drawn in bands (smoke, then red, orange, yellow, white-hot) so the
## puffs merge into one rolling cap whose hot heart shrinks as it cools. The
## light is smooth: the grade lights everything on screen by the fire
## (Atmosphere.set_fire_light), a NightLight rides up with the fireball, and
## the view gives a thump.
##
## Timeline from the throw: the grease arcs onto the fire (THROW s) -> it
## spits and hisses, the flames ducking (SPIT s) -> it catches: a white flash
## and a pillar of flame shoots up (COLUMN s) -> the pillar's top rolls into
## the fireball, which climbs and cools (BALL s) to a smoke cap lit from below
## -> embers drift down and the fire burns tall and settles (SETTLE s).

const FPS := 12.0
const THROW := 0.45
const SPIT := 0.55
const COLUMN := 0.55
const BALL := 2.6
const SETTLE := 5.0
## How high the pillar shoots, and how far the fireball climbs above the
## hearth, in pixels.
const COLUMN_HEIGHT := 150.0
const BALL_TOP := 185.0
## The fireball's radius when it's full grown.
const BALL_RADIUS := 58.0
## How far the fire's light reaches over the picture, in screen pixels.
const LIGHT_REACH := 420.0
## The fire's flames at the height of it, times as wide and tall.
const PEAK := Vector2(3.4, 7.5)

const WHITE := Color("fffbe6")
const CORE := Color("fff3b0")
const YELLOW := Color("ffc83d")
const ORANGE := Color("f07a1c")
const RED := Color("b8521c")
const EMBER_RED := Color("6e3416")
const SMOKE := Color("2f2626")
const SMOKE_LIT := Color("553828")
const GREASE := Color("e0a63a")
const GREASE_GLINT := Color("fff0b8")
const CAN := Color("9aa3a8")
const CAN_DARK := Color("5e666b")
const FIRE_LIGHT := Color(1.0, 0.62, 0.3)

## Heat each band needs to show, coolest first; a hot puff shows every band
## up to its heat, each ring smaller than the last.
const BANDS := [[0.0, SMOKE], [0.2, EMBER_RED], [0.36, RED], [0.56, ORANGE], [0.78, YELLOW], [0.93, CORE]]

## Cans thrown tonight, by "<region>:<ring>:<year>:<season>:<day>".
static var dropped := {}
## How many have gone up (for tests and shots).
static var bombs := 0

## The fire this sits on (its parent).
var fire: WaxBoxFire

## Seconds since the throw, or -1 when nothing's going up.
var _t := -1.0
var _clock := 0.0
var _from := Vector2.ZERO
var _player: Player
var _puffs: Array = []
var _embers: Array = []
var _spits: Array = []
var _rng := RandomNumberGenerator.new()
var _ball_light: NightLight
var _ground_light: NightLight
var _burst: Node2D
var _back: Node2D
var _cheered := false
## The fire light now (0..1), and where its heart is (local).
var light_level := 0.0
var light_at := Vector2.ZERO


## Puts a grease bomb on [param wax_fire] (once).
static func attach_to(wax_fire: WaxBoxFire) -> GreaseBomb:
	var have := wax_fire.get_node_or_null("GreaseBomb") as GreaseBomb
	if have:
		return have
	var bomb := GreaseBomb.new()
	bomb.name = "GreaseBomb"
	bomb.fire = wax_fire
	wax_fire.add_child(bomb)
	wax_fire.grease = bomb
	return bomb


func _ready() -> void:
	if fire == null:
		fire = get_parent() as WaxBoxFire
	_rng.seed = hash("grease:" + fire.region_id + str(fire.get_parent().name))
	# the smoke cap goes behind the flames; the fireball, sparks and grease
	# over everything near the ring
	_back = Node2D.new()
	_back.name = "Smoke"
	_back.z_index = 5
	_back.draw.connect(_draw_back)
	add_child(_back)
	_burst = Node2D.new()
	_burst.name = "Fireball"
	_burst.z_index = 7
	_burst.draw.connect(_draw_front)
	add_child(_burst)
	_ball_light = _make_light("GreaseLight", 0.0, 260.0)
	_ground_light = _make_light("GreaseGroundLight", 0.0, 200.0)


func _make_light(light_name: String, strength: float, radius: float) -> NightLight:
	var light := NightLight.new()
	light.name = light_name
	light.position = fire.hearth
	light.strength = strength
	light.radius = radius
	light.flicker = 0.2
	light.halo = 0.0
	add_child(light)
	light.color = Color(1.0, 0.66, 0.34)
	return light


# ------------------------------------------------------------------ rules

func _night() -> String:
	return "%s:%s:%d:%d:%d" % [fire.region_id, fire.get_parent().name, GameClock.year, GameClock.season, GameClock.day]


func has_can() -> bool:
	return not dropped.has(_night())


## Why you can't throw one now, or "" if you can.
func refusal() -> String:
	if not fire.is_lit():
		return "The fire's out. The crew lights it after supper."
	if Weather.rain_now() > WaxBoxFire.RAIN_STOP:
		return "Not in this rain. The grease can's staying in the kitchen."
	if is_going() or fire.is_flaring():
		return "Let this one burn down first."
	if not has_can():
		return "That was tonight's grease. The cook saves another can at tomorrow's supper."
	return ""


func can_throw() -> bool:
	return refusal() == ""


func is_going() -> bool:
	return _t >= 0.0


## What the cook says handing the can over.
func offer_line() -> String:
	return "The cook comes out of the kitchen with a coffee can of the day's grease, bacon and griddle and all. \"Stand back from it once it's in, and throw it, don't pour it. Everybody's watching.\""


## Flings the grease on: the whole thing plays out from here.
func throw(player: Player = null) -> bool:
	if not can_throw():
		return false
	dropped[_night()] = true
	_player = player
	_from = (player.global_position + Vector2(0, -16) - global_position) if player else fire.hearth + Vector2(-44, -10)
	if player:
		var away := global_position + fire.hearth - player.global_position
		player.facing = Vector2i(signi(roundi(away.x)), 0) if absf(away.x) > absf(away.y) else Vector2i(0, signi(roundi(away.y)))
		if player.facing == Vector2i.ZERO:
			player.facing = Vector2i.UP
		player.pose("reach", THROW)
	_t = 0.0
	_puffs.clear()
	_embers.clear()
	_spits.clear()
	_cheered = false
	visible = true
	Sound.play("pickup", -8.0)
	# the crew shush each other and look over
	for node in _people_near(220.0):
		Emote.pop(node, "surprised")
	return true


# ------------------------------------------------------------------ timing

static func lands_at() -> float:
	return THROW


static func catches_at() -> float:
	return THROW + SPIT


static func ball_at() -> float:
	return THROW + SPIT + COLUMN


static func duration() -> float:
	return THROW + SPIT + COLUMN + BALL + SETTLE


## The fire's flame size (width, height multipliers) [param t] seconds after
## the throw.
static func flame_scale(t: float) -> Vector2:
	if t < 0.0 or t < THROW:
		return Vector2.ONE
	var catch_t := catches_at()
	if t < catch_t:
		# ducking under the grease, spitting
		var u := (t - THROW) / SPIT
		return Vector2(1.0 - 0.2 * sin(u * PI), 1.0 - 0.45 * sin(u * PI * 0.5))
	var ball_t := ball_at()
	if t < ball_t:
		var u := 1.0 - pow(1.0 - (t - catch_t) / COLUMN, 3.0)
		return Vector2(0.8, 0.55).lerp(PEAK, u)
	var end_ball := ball_t + BALL
	if t < end_ball:
		var u := (t - ball_t) / BALL
		return PEAK.lerp(Vector2(2.2, 3.4), u * u)
	var u := clampf((t - end_ball) / SETTLE, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	return Vector2(2.2, 3.4).lerp(Vector2.ONE, u)


## How brightly the fire lights the picture [param t] seconds after the
## throw (0..1): a white flash as it catches, a broad glow while the fireball
## burns, fading as it goes to smoke.
static func light_curve(t: float) -> float:
	var catch_t := catches_at()
	if t < catch_t or t > duration():
		return 0.0
	var since := t - catch_t
	var flash := exp(-since * 9.0) * 0.35 * Settings.flash_scale()
	var up := smoothstep(0.0, 0.12, since)
	var burn_end := COLUMN + BALL * 0.75
	var down := 1.0 - smoothstep(COLUMN + 0.3, burn_end + 1.2, since)
	return clampf(0.65 * up * down + flash + 0.12 * up * (1.0 - smoothstep(burn_end, burn_end + SETTLE, since)), 0.0, 1.0)


## The fireball's height over the hearth [param age] seconds after it
## breaks off (negative is up): quick, then slowing, then drifting.
static func ball_y(age: float) -> float:
	var u := clampf(age / BALL, 0.0, 1.0)
	return -COLUMN_HEIGHT * 0.75 - (BALL_TOP - COLUMN_HEIGHT * 0.75) * (1.0 - pow(1.0 - u, 2.4)) - maxf(0.0, age - BALL) * 10.0


# ------------------------------------------------------------------ stepping

func _process(delta: float) -> void:
	_clock += delta
	if _t < 0.0:
		if visible and _puffs.is_empty():
			visible = false
		return
	var before := _t
	_t += delta
	var hearth := fire.hearth
	if before < lands_at() and _t >= lands_at():
		_land()
	if before < catches_at() and _t >= catches_at():
		_catch()
	if before < ball_at() and _t >= ball_at():
		_roll_off()
	if not _cheered and _t >= ball_at() + 0.6:
		_cheered = true
		_cheer()
	_emit(delta)
	_move(delta)
	fire.flame_boost = flame_scale(_t)
	# the light rides up with the fireball, and pools on the ground under it
	var level := light_curve(_t)
	light_level = level
	var age := _t - ball_at()
	var heart := hearth + Vector2(0, -fire.base_height() * flame_scale(_t).y * 0.5)
	if age >= 0.0:
		heart = hearth + Vector2(0, ball_y(age) * minf(1.0, 0.4 + age))
	light_at = heart
	_ball_light.position = heart
	_ball_light.strength = level * 0.55
	_ball_light.radius = 220.0 + 120.0 * level
	_ground_light.position = hearth + Vector2(0, -6)
	_ground_light.strength = level * 0.35
	_ground_light.radius = 150.0 + 90.0 * level
	_set_world_light(level, heart)
	if _t > duration() and _puffs.is_empty() and _embers.is_empty():
		_t = -1.0
		fire.flame_boost = Vector2.ONE
		_ball_light.strength = 0.0
		_ground_light.strength = 0.0
		light_level = 0.0
		_set_world_light(0.0, heart)
	queue_redraw()
	_back.queue_redraw()
	_burst.queue_redraw()


func _exit_tree() -> void:
	if light_level > 0.0:
		_set_world_light(0.0, Vector2.ZERO)


## Hands the light to the grade (Atmosphere), in screen pixels.
func _set_world_light(level: float, at: Vector2) -> void:
	if not is_inside_tree():
		return
	var world := get_tree().get_first_node_in_group("world")
	var grade: Node = world.get_node_or_null("Atmosphere") if world else null
	if grade == null or not grade.has_method("set_fire_light"):
		return
	var screen := get_global_transform_with_canvas() * at
	var scale := get_global_transform_with_canvas().get_scale().x
	grade.set_fire_light(level, screen, LIGHT_REACH * scale, FIRE_LIGHT)


func _land() -> void:
	Sound.play("grease_sizzle", -2.0, 0.0)
	# hot fat spitting off the coals
	for i in 22:
		var a := _rng.randf_range(-PI * 0.95, -PI * 0.05)
		_spits.append({"p": fire.hearth + Vector2(_rng.randf_range(-6, 6), -4), "v": Vector2(cos(a), sin(a)) * _rng.randf_range(30.0, 110.0),
			"age": 0.0, "life": _rng.randf_range(0.25, 0.6), "steam": _rng.randf() < 0.45})


func _catch() -> void:
	bombs += 1
	Sound.play("grease_whoosh", 0.0, 0.0)
	Rumble.play("flare")
	LandmarkFraming.kick_view(self, 4.0, 0.45)
	if _player and is_instance_valid(_player):
		_player.pose("arms_up", 2.2)
		Emote.pop(_player, "surprised")


func _roll_off() -> void:
	Sound.play("fire_whoomp", -2.0, 0.0, 0.8)
	Rumble.play("flare")
	# the cap of the pillar balls up into the fireball: a ring of puffs that
	# roll outward over the top and down the sides as it climbs
	# (the outside cools first, so the hot heart shrinks inward)
	var count := 34
	for i in count:
		var a := TAU * float(i) / count + _rng.randf_range(-0.12, 0.12)
		var d := sqrt(_rng.randf_range(0.04, 1.0))
		_puffs.append({"kind": "ball", "a": a, "d": d, "r": _rng.randf_range(11.0, 18.0),
			"heat": _rng.randf_range(0.98, 1.08), "age": 0.0, "life": BALL + _rng.randf_range(0.6, 1.8),
			"cool": _rng.randf_range(0.42, 0.55) * (0.55 + 0.75 * d), "spin": 1.0 if cos(a) >= 0.0 else -1.0,
			"p": Vector2.ZERO, "drift": Vector2.ZERO})
	for i in 50:
		var a := _rng.randf_range(-PI, 0.0)
		_embers.append(_ember(fire.hearth + Vector2(0, ball_y(0.0)), Vector2(cos(a), sin(a) * 0.8) * _rng.randf_range(60.0, 190.0), _rng.randf_range(2.0, 4.2)))


func _cheer() -> void:
	Sound.play("slack_cheer", -9.0, 0.08, 0.9)
	var i := 0
	for node in _people_near(260.0):
		Emote.pop(node, ["glad", "sparkle", "heart"][i % 3])
		i += 1


func _people_near(reach: float) -> Array:
	var out: Array = []
	var entities := fire.get_parent().get_parent() if fire.get_parent() else null
	if entities == null:
		return out
	var at := global_position + fire.hearth
	for node in entities.get_children():
		if node is NPC and node.global_position.distance_to(at) < reach:
			out.append(node)
	return out


func _ember(at: Vector2, v: Vector2, life: float) -> Dictionary:
	return {"p": at, "v": v, "age": 0.0, "life": life, "phase": _rng.randf() * TAU, "big": _rng.randf() < 0.3}


## New puffs for the pillar while it's going up, and sparks off the big fire.
func _emit(delta: float) -> void:
	var hearth := fire.hearth
	var since := _t - catches_at()
	if since >= 0.0 and since < COLUMN + 0.25:
		# the pillar: hot puffs shot straight up out of the coals
		var count := int(70.0 * delta + _rng.randf())
		for i in count:
			_puffs.append({"kind": "column", "p": hearth + Vector2(_rng.randf_range(-7.0, 7.0), -4.0),
				"v": Vector2(_rng.randf_range(-14.0, 14.0), -_rng.randf_range(330.0, 430.0)),
				"r": _rng.randf_range(6.0, 10.0), "heat": _rng.randf_range(0.95, 1.08), "age": 0.0,
				"life": _rng.randf_range(0.5, 0.75), "cool": 0.75, "a": 0.0, "d": 0.0, "spin": 0.0, "drift": Vector2.ZERO})
	var size := flame_scale(_t)
	if since >= 0.0 and size.y > 1.6:
		var count := int(size.y * 9.0 * delta + _rng.randf())
		for i in count:
			var at := hearth + Vector2(_rng.randf_range(-1.0, 1.0) * fire.base_width() * size.x * 0.35, -fire.base_height() * size.y * _rng.randf_range(0.3, 0.9))
			_embers.append(_ember(at, Vector2(_rng.randf_range(-20.0, 20.0), _rng.randf_range(-130.0, -50.0)), _rng.randf_range(0.8, 1.8)))


func _move(delta: float) -> void:
	var hearth := fire.hearth
	var age_ball := _t - ball_at()
	var center := hearth + Vector2(0, ball_y(maxf(age_ball, 0.0)))
	var grow := clampf(age_ball / (BALL * 0.5), 0.0, 1.0)
	var radius := BALL_RADIUS * (0.45 + 0.55 * (1.0 - pow(1.0 - grow, 2.0)))
	for p: Dictionary in _puffs:
		p.age += delta
		p.heat -= delta * p.cool * (1.6 if p.kind == "column" else 1.0)
		if p.kind == "column":
			p.v *= 1.0 - 2.2 * delta
			p.p += p.v * delta
			p.r += delta * 10.0
		else:
			# rolling round the fireball's ring: out over the top and down
			# the sides, the whole of it climbing
			p.a += p.spin * delta * (2.4 - grow * 1.3)
			var ring := Vector2(cos(p.a) * radius * p.d * 1.05, sin(p.a) * radius * p.d * 0.78)
			# late on, the cap loosens: each puff drifts off on its own
			if p.heat < 0.3:
				p.drift += Vector2(cos(p.a) * 9.0, -14.0 - 6.0 * p.d) * delta
			p.p = center + ring + p.drift
			p.r += delta * (6.0 + 5.0 * grow)
	_puffs = _puffs.filter(func(p: Dictionary) -> bool: return p.age < p.life and p.heat > -0.9)
	for e: Dictionary in _embers:
		e.age += delta
		e.v.y += 26.0 * delta
		e.v *= 1.0 - 1.1 * delta
		e.v.x += sin(_clock * 2.3 + e.phase) * 22.0 * delta
		e.p += e.v * delta
	_embers = _embers.filter(func(e: Dictionary) -> bool: return e.age < e.life)
	for s: Dictionary in _spits:
		s.age += delta
		s.v.y += 240.0 * delta
		s.p += s.v * delta
	_spits = _spits.filter(func(s: Dictionary) -> bool: return s.age < s.life)


# ------------------------------------------------------------------ drawing

func _stepped(t: float) -> float:
	return floorf(t * FPS) / FPS


func _lit(c: Color, amount := 1.0) -> Color:
	return fire._lit_color(c, amount)


## On the ring: the grease in flight, the can in your hand, the spits.
func _draw() -> void:
	if _t < 0.0:
		return
	var hearth := fire.hearth
	if _t < THROW:
		# a glistening rope of grease arcing from the can onto the coals
		var u := _stepped(_t) / THROW
		var head := _from.lerp(hearth + Vector2(0, -6), u) + Vector2(0, -34.0 * sin(u * PI))
		for k in 7:
			var back := maxf(0.0, u - k * 0.035)
			var at := _from.lerp(hearth + Vector2(0, -6), back) + Vector2(0, -34.0 * sin(back * PI))
			var w := 3.0 if k < 2 else (2.0 if k < 5 else 1.0)
			draw_rect(Rect2(at.round(), Vector2(w, w)), _lit(GREASE, 0.5))
		draw_rect(Rect2(head.round() + Vector2(1, 0), Vector2.ONE), _lit(GREASE_GLINT, 0.5))
	if _t < THROW + SPIT + COLUMN and _player and is_instance_valid(_player):
		# the empty can, in your hand
		var at := (_player.global_position - global_position + Vector2(_player.facing.x * 7, -14)).round()
		draw_rect(Rect2(at + Vector2(-2, -3), Vector2(5, 6)), CAN_DARK)
		draw_rect(Rect2(at + Vector2(-2, -3), Vector2(4, 5)), CAN)
	for s: Dictionary in _spits:
		var fade: float = 1.0 - s.age / s.life
		var color: Color = Color(0.85, 0.82, 0.78, 0.7 * fade) if s.steam else _lit(YELLOW.lerp(ORANGE, 1.0 - fade))
		draw_rect(Rect2(Vector2(s.p).round(), Vector2.ONE), color)
		if s.steam:
			# a wisp, not a block
			draw_rect(Rect2(Vector2(s.p).round() + Vector2(1, -1), Vector2.ONE), Color(color, color.a * 0.6))
	# grease burning across the stones of the ring a while after
	var since := _t - catches_at()
	if since > 0.0 and since < COLUMN + BALL + SETTLE * 0.6:
		var left := 1.0 - since / (COLUMN + BALL + SETTLE * 0.6)
		var clock := _stepped(_clock)
		for j in 6:
			var side := (float(j) - 2.5) / 2.5
			var x := hearth.x + side * (16.0 + 4.0 * absf(side))
			var h := (4.0 + 5.0 * absf(sin(clock * 8.0 + j * 1.9))) * left
			if h >= 1.0:
				_tongue(Vector2(x, hearth.y + 2.0 - absf(side) * 2.0), 4.0, h, sin(clock * 6.0 + j) * 2.0, _lit(ORANGE if j % 2 else YELLOW, WaxBoxFire.FLAME_LIFT))


## One small teardrop flame, a pixel row at a time from its base.
func _tongue(base: Vector2, w: float, h: float, sway: float, color: Color) -> void:
	for r in int(h):
		var u := float(r) / maxf(h, 1.0)
		var half := w * 0.5 * pow(1.0 - u, 0.85) * clampf(u * 5.0 + 0.45, 0.0, 1.0)
		if half < 0.5:
			continue
		draw_rect(Rect2(roundf(base.x + sway * u * u - half), base.y - r - 1, roundf(half * 2.0), 1), color)


## Behind the flames: the smoke the fireball leaves, lit from below.
func _draw_back() -> void:
	if _puffs.is_empty():
		return
	var glow := clampf(light_level * 1.6, 0.0, 1.0)
	var smoke := SMOKE.lerp(SMOKE_LIT, glow)
	for p: Dictionary in _puffs:
		if p.kind != "ball" or p.heat > 0.3:
			continue
		var fade: float = 1.0 - clampf((p.age - (p.life - 1.6)) / 1.6, 0.0, 1.0)
		if fade <= 0.05:
			continue
		# thinning out as it goes, in steps like the rest of the art
		var steps := ceilf(fade * 4.0) / 4.0
		var r: float = p.r * (1.0 + 0.35 * (1.0 - fade))
		var c := _lit(smoke, 0.15)
		c.a = 0.85 * steps
		_disc(_back, p.p, r, c, 1, int(p.age * FPS) + int(p.a * 10.0))
		# the underside catching the firelight
		if glow > 0.1 and fade > 0.85:
			_disc(_back, p.p + Vector2(0, r * 0.35), r * 0.6, _lit(SMOKE_LIT.lerp(RED, glow * 0.35), 0.25), 2, int(p.age * FPS))


## The pillar, the fireball and the embers.
func _draw_front() -> void:
	if _t < 0.0 and _embers.is_empty():
		return
	var since := _t - catches_at()
	# the flash as it catches: a white-hot bloom over the coals
	if since >= 0.0 and since < 0.25:
		var r := 22.0 + since * 160.0
		var k := 1.0 - since / 0.25
		_disc(_burst, fire.hearth + Vector2(0, -10), r, _lit(Color(ORANGE, 0.45 * k * Settings.flash_scale()), 0.4), 1, int(since * FPS))
		_disc(_burst, fire.hearth + Vector2(0, -12), r * 0.6, _lit(Color(WHITE, 0.6 * k * Settings.flash_scale()), 0.4), 1, int(since * FPS) + 3)
	# hot bands, coolest first, so the puffs merge into one shape and each
	# hotter band sits inside the last
	var step_age := _stepped(_t)
	for b in BANDS.size():
		var need: float = BANDS[b][0]
		var color: Color = BANDS[b][1]
		if b == 0:
			# the smoke edge of still-hot puffs (cool ones are drawn behind)
			color = SMOKE.lerp(SMOKE_LIT, clampf(light_level * 1.6, 0.0, 1.0))
		# cooler bands are lifted more against the night, or the blue night
		# grade turns the cooling reds to pink
		var c := _lit(color, [0.2, 0.6, 0.75, 0.6, 0.5, 0.45][b])
		for p: Dictionary in _puffs:
			var heat: float = p.heat
			if b == 0 and p.kind == "ball" and heat <= 0.3:
				continue
			if heat < need:
				continue
			# how far into this band the puff is: hotter puffs show it wider
			var into := clampf((heat - need) / 0.42, 0.0, 1.0)
			var scale := 1.0 if b == 0 else 0.42 + 0.5 * into
			if b >= 4:
				scale *= 0.85
			var r: float = p.r * scale
			_disc(_burst, p.p, r, c, 1, int(step_age * FPS) * 3 + int(p.r * 7.0) + b)
	for e: Dictionary in _embers:
		var fade: float = 1.0 - e.age / e.life
		var color: Color = CORE.lerp(YELLOW, 1.0 - fade * 1.4) if fade > 0.7 else (YELLOW.lerp(RED, (0.7 - fade) / 0.4) if fade > 0.3 else EMBER_RED)
		_burst.draw_rect(Rect2(Vector2(e.p).round(), Vector2.ONE), _lit(color))
		if e.big and fade > 0.45:
			_burst.draw_rect(Rect2(Vector2(e.p).round() + Vector2(0, 1), Vector2.ONE), _lit(color))


## A filled pixel circle on [param canvas] with a ragged edge that changes
## each step ([param wobble]); [param thin] > 1 draws only every thin-th row.
func _disc(canvas: CanvasItem, center: Vector2, radius: float, color: Color, thin := 1, wobble := 0) -> void:
	if radius < 0.5:
		return
	var cx := roundf(center.x)
	var cy := roundf(center.y)
	var ri := int(ceilf(radius))
	for dy in range(-ri, ri + 1):
		var span := radius * radius - dy * dy
		if span < 0.0:
			continue
		if thin > 1 and posmod(int(cy) + dy, thin) != 0:
			continue
		var hw := floorf(sqrt(span))
		if radius > 4.0:
			hw = maxf(0.0, hw + float(posmod(wobble * 7 + dy * 13 + dy * dy, 5)) * 0.5 - 1.0)
		canvas.draw_rect(Rect2(cx - hw, cy + dy, hw * 2.0 + 1.0, 1), color)
