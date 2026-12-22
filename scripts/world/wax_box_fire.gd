class_name WaxBoxFire
extends Node2D
## The evening campfire at a High Sierra Camp, and the crew's old trick with
## it: toss an empty wax box on the fire (a waxed produce box the mules
## packed in full) and it roars up several times its size, then a fireball
## rolls off the top of it into the night.
##
## World attaches one to each camp's fire ring as the area is set up
## ([method attach]). The fire is going from evening until 1 AM while the
## camp is open (rings painted cold get flames drawn on them; Merced Lake's
## ring burns in its own art), and the cook keeps [constant BOXES_PER_NIGHT]
## empties a night for it. Not in the rain, and Vogelsang, above the park's
## 9,600 ft line for wood fires, has no fire at all.
##
## The flare runs on hard steps (FPS frames a second) like the painted art:
## toss (TOSS s) -> smoulder, the fire dipping (SMOULDER s) -> roar up to
## PEAK size (ROAR s) -> the fireball breaks off the top and rolls up RISE px
## (RISE_TIME s) while the fire holds (HOLD s) -> the fire settles back,
## burning low a while (SETTLE s). The third box of a night sends up a second
## puff after the first.

## Region -> its camp's lit fire rings (nodes under Entities). The crew's
## own fire out past the tents (CREW_RING, placed by CampLife) gets one too.
const FIRES := {
	"glen_aulin": ["BeachFireRing"],
	"may_lake": ["FireRing"],
	"sunrise_camp": ["CampFire"],
	"merced_lake": ["CampfireRing"],
}
## The crew's evening fire a way out from camp, where it has one.
const CREW_RING := "CrewFireRing"
## The fire is going from this hour until LIT_UNTIL (past midnight).
const LIT_FROM := 20
const LIT_UNTIL := 1
const BOXES_PER_NIGHT := 3
## Rain above this keeps the boxes under the tarp.
const RAIN_STOP := 0.3

const FPS := 12.0
const TOSS := 0.5
const SMOULDER := 0.8
const ROAR := 0.45
const HOLD := 1.3
const SETTLE := 2.6
const LOW_AFTER := 3.0
const RISE := 100.0
const RISE_TIME := 0.95
const SMOKE_TIME := 2.4
## How far the flames and the fireball make up for the night tint (the
## fire's own light does the rest).
const FLAME_LIFT := 0.3
const BALL_LIFT := 0.7
## Flame size at the peak: times as tall, times as wide.
const PEAK := Vector2(3.0, 6.0)

const CORE := Color("fff3b0")
const YELLOW := Color("ffc83d")
const ORANGE := Color("f07a1c")
const RED := Color("b5361a")
const SMOKE := Color("3a2f2f")
const SMOKE_LIGHT := Color("5d5150")
const ASH := Color("8f8784")
const BOX := Color("c9a46a")
const BOX_DARK := Color("8d6b3e")
const BOX_WAX := Color("e2cf9f")

## Boxes tossed tonight, by "<region>:<year>:<season>:<day>".
static var tossed := {}
## How many flares have gone up (for tests and shots).
static var flares := 0

## Where the burning sits, from the ring's origin.
var hearth := Vector2(0, -12)
## Base flame size in pixels (width, height); zero when the ring's own art
## burns (Merced Lake), so only the flare is drawn over it.
var base_flame := Vector2(14, 15)
var region_id := ""

## Seconds since the box left your hands, or -1 when nothing's burning up.
var _t := -1.0
var _third := false
var _from := Vector2.ZERO
var _clock := 0.0
var _lit := false
var _check := 0.0
var _sparks: Array = []
var _ash: Array = []
var _rng := RandomNumberGenerator.new()
var _burst: Node2D
var _hitbox: Area2D
var _light: NightLight
var _ball_light: NightLight
var _comp := Color.WHITE
var _player: Player
## Ahead of the ring's own menu (Station) while the fire's going.
var interact_priority := 1
## The flames' size on top of a wax box's flare (a grease bomb going up).
var flame_boost := Vector2.ONE
## The cook's can of grease for this fire (GreaseBomb).
var grease: GreaseBomb


## Puts a WaxBoxFire on each camp fire ring in [param region] (see FIRES).
static func attach(region: Node) -> Array[WaxBoxFire]:
	var out: Array[WaxBoxFire] = []
	var id: String = str(region.get("region_id")) if region else ""
	if not FIRES.has(id):
		return out
	var entities: Node = region.get_node_or_null("Entities")
	if entities == null:
		return out
	var rings: Array = FIRES[id].duplicate()
	if entities.get_node_or_null(CREW_RING) != null:
		rings.append(CREW_RING)
	for ring_name: String in rings:
		var ring := entities.get_node_or_null(ring_name) as Node2D
		if ring == null or ring.get_node_or_null("WaxBoxFire") != null:
			continue
		var fire := WaxBoxFire.new()
		fire.name = "WaxBoxFire"
		fire.region_id = id
		fire._fit(ring)
		ring.add_child(fire)
		GreaseBomb.attach_to(fire)
		out.append(fire)
	return out


## Reads where the ring's painted fire sits from its art.
func _fit(ring: Node2D) -> void:
	var sprite: Sprite2D = null
	for child in ring.get_children():
		if child is Sprite2D:
			sprite = child
			break
	if sprite and sprite.texture:
		var size := sprite.texture.get_size() / Vector2(sprite.hframes, sprite.vframes)
		var middle := sprite.position + sprite.offset
		hearth = Vector2(0, roundf(middle.y + size.y * 0.12))
		# a ring wider than its pit (benches, stumps round it) keeps a
		# fire to the pit's size
		base_flame = Vector2(clampf(size.x * 0.3, 12.0, 18.0), 20.0)
	if ring is Station:
		# the ring's own painted flames burn day and night
		base_flame = Vector2.ZERO
		hearth = Vector2(0, -14)


func _ready() -> void:
	_rng.seed = hash(region_id + str(get_parent().name))
	_burst = Node2D.new()
	_burst.name = "Burst"
	_burst.z_index = 6
	_burst.draw.connect(_draw_burst)
	add_child(_burst)
	var has_light := false
	for child in get_parent().get_children():
		if child is NightLight:
			has_light = true
	_light = _make_light("FireLight", hearth + Vector2(0, -6), 0.0 if has_light else 0.9, 130.0)
	_ball_light = _make_light("FireballLight", hearth, 0.0, 120.0)
	_ball_light.flicker = 0.15
	# its crackle, heard only while the fire's going (a ring whose painted
	# flames burn day and night crackles anyway, SoundEmitter.attach_fires)
	if base_flame != Vector2.ZERO:
		var crackle := SoundEmitter.make("campfire", 240.0, 0.6)
		crackle.name = "Sound_campfire"
		crackle.position = hearth
		crackle.gate = is_lit
		add_child(crackle)
	# ahead of Merced Lake's cooking ring while the fire's going (its
	# cooking is in this menu too)
	_hitbox = Area2D.new()
	_hitbox.name = "Hitbox"
	_hitbox.collision_layer = 4
	_hitbox.collision_mask = 0
	_hitbox.monitoring = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(52, 36)
	shape.shape = rect
	shape.position = hearth
	_hitbox.add_child(shape)
	add_child(_hitbox)
	_refresh(true)
	grease = get_node_or_null("GreaseBomb") as GreaseBomb


func _make_light(light_name: String, at: Vector2, strength: float, radius: float) -> NightLight:
	var light := NightLight.new()
	light.name = light_name
	light.position = at
	light.strength = strength
	light.radius = radius
	light.flicker = 0.35
	light.color = Color(1.0, 0.7, 0.38)
	add_child(light)
	light.color = Color(1.0, 0.7, 0.38)
	return light


# ------------------------------------------------------------------ rules

## True while the fire is going: evening to 1 AM, the camp open.
func is_lit() -> bool:
	if not GameClock.hour_in_range(LIT_FROM, LIT_UNTIL):
		return false
	var camp := HighSierraCamps.camp_in(region_id)
	return camp == "" or HighSierraCamps.is_open(camp)


## Tonight's key: a night that runs past midnight is still the same night,
## since the date only turns when you sleep.
func _night() -> String:
	return "%s:%d:%d:%d" % [region_id, GameClock.year, GameClock.season, GameClock.day]


func boxes_left() -> int:
	return maxi(0, BOXES_PER_NIGHT - int(tossed.get(_night(), 0)))


## Why you can't toss one now, or "" if you can.
func refusal() -> String:
	if not is_lit():
		return "The fire's out. The crew lights it after supper."
	if Weather.rain_now() > RAIN_STOP:
		return "Not in this rain. The empty wax boxes are stacked under a tarp till it clears."
	if _t >= 0.0 or (grease and grease.is_going()):
		return "Let this one burn down first."
	if boxes_left() <= 0:
		return "That's the last of tonight's empties. The cook will have more after tomorrow's supper."
	return ""


func can_toss() -> bool:
	return refusal() == ""


func is_flaring() -> bool:
	return _t >= 0.0


# ------------------------------------------------------------------ talking

func get_prompt() -> String:
	return "Campfire"


func interact(player: Player) -> void:
	if is_flaring() or (grease and grease.is_going()):
		return
	var station := get_parent() as Station
	var options: Array = ["Toss a wax box on the fire"]
	if station:
		options.append("Cook something")
	options.append("Leave")
	player.can_act = false
	var box := DialogueBox.open(player)
	var why := refusal()
	var prompt := ""
	if why != "":
		prompt = why
		options.remove_at(0)
	elif int(tossed.get(_night(), 0)) == 0:
		prompt = "The cook passes you an empty wax box from tonight's supper. \"The mules hauled it nine miles. Seems only right to send it off properly.\""
	else:
		prompt = "The fire's settled. %s by the woodpile." % ("One empty wax box left" if boxes_left() == 1 else "%d empty wax boxes left" % boxes_left())
	if grease and grease.can_throw():
		# the night's big one first, while the can's still full
		options.insert(0, "Throw the grease bomb")
		prompt = grease.offer_line()
	var choice := await box.choose(prompt, options)
	var picked: String = options[choice] if choice >= 0 and choice < options.size() else "Leave"
	box.close()
	player.can_act = true
	if picked == "Throw the grease bomb":
		grease.throw(player)
	elif picked == "Cook something":
		station.interact(player)
	elif picked == "Toss a wax box on the fire":
		toss(player)


## Throws a box on: the whole flare plays out from here.
func toss(player: Player = null) -> bool:
	if not can_toss():
		return false
	var key := _night()
	tossed[key] = int(tossed.get(key, 0)) + 1
	_third = int(tossed[key]) >= BOXES_PER_NIGHT
	_player = player
	_from = (player.global_position + Vector2(0, -14) - global_position) if player else hearth + Vector2(-40, -8)
	if player:
		var away := global_position + hearth - player.global_position
		player.facing = Vector2i(signi(roundi(away.x)), 0) if absf(away.x) > absf(away.y) else Vector2i(0, signi(roundi(away.y)))
		if player.facing == Vector2i.ZERO:
			player.facing = Vector2i.UP
		player.pose("reach", TOSS)
	_t = 0.0
	_sparks.clear()
	_ash.clear()
	Sound.play("pickup", -6.0)
	return true


# ------------------------------------------------------------------ timing

## Flame size (width, height multipliers) [param t] seconds after the toss.
static func flame_scale(t: float) -> Vector2:
	if t < 0.0:
		return Vector2.ONE
	var land := TOSS
	var roar := land + SMOULDER
	var peak := roar + ROAR
	var hold := peak + HOLD
	var settled := hold + SETTLE
	if t < land:
		return Vector2.ONE
	if t < roar:
		# the box smothers it a moment
		var dip := sin((t - land) / SMOULDER * PI)
		return Vector2(1.0 - 0.15 * dip, 1.0 - 0.3 * dip)
	if t < peak:
		var u := 1.0 - pow(1.0 - (t - roar) / ROAR, 3.0)
		return Vector2.ONE.lerp(PEAK, u)
	if t < hold:
		return PEAK
	if t < settled:
		var u := (t - hold) / SETTLE
		u = u * u * (3.0 - 2.0 * u)
		return PEAK.lerp(Vector2(0.85, 0.7), u)
	var low := clampf((t - settled) / LOW_AFTER, 0.0, 1.0)
	return Vector2(0.85, 0.7).lerp(Vector2.ONE, low)


## The fireball breaks off when the fire reaches full size.
static func fireball_at() -> float:
	return TOSS + SMOULDER + ROAR


static func duration() -> float:
	return TOSS + SMOULDER + ROAR + HOLD + SETTLE + LOW_AFTER


func _process(delta: float) -> void:
	_clock += delta
	_check -= delta
	if _check <= 0.0:
		_check = 0.5
		_refresh()
	var tint := NightLight.world_tint(get_tree())
	if tint and tint.visible:
		var c := tint.color
		_comp = Color(1.0 / maxf(c.r, 0.3), 1.0 / maxf(c.g, 0.3), 1.0 / maxf(c.b, 0.3))
	else:
		_comp = Color.WHITE
	if _t >= 0.0:
		_step_flare(delta)
	elif not _lit:
		return
	queue_redraw()
	_burst.queue_redraw()


func _refresh(first := false) -> void:
	var lit := is_lit()
	if lit == _lit and not first:
		return
	_lit = lit
	visible = lit or _t >= 0.0 or (grease != null and grease.is_going())
	if _hitbox:
		_hitbox.monitorable = lit


func _step_flare(delta: float) -> void:
	var before := _t
	_t += delta
	var ball := fireball_at()
	if before < TOSS and _t >= TOSS:
		Sound.play("fire_roar", 0.0, 0.02)
	if before < ball and _t >= ball:
		_launch()
	if _third and before < ball + 0.4 and _t >= ball + 0.4:
		Sound.play("fire_whoomp", -5.0, 0.0, 1.15)
	# sparks while the fire's big, flung up out of the flames
	var size := flame_scale(_t)
	if size.y > 1.4:
		var count := int(size.y * 18.0 * delta + _rng.randf())
		for i in count:
			_spark(hearth + Vector2(_rng.randf_range(-1.0, 1.0) * base_width() * size.x * 0.4, -base_height() * size.y * _rng.randf_range(0.3, 0.9)), 1.0)
	_move_bits(delta)
	# the light swells with the fire and follows the fireball up
	var swell := clampf((size.y - 1.0) / (PEAK.y - 1.0), 0.0, 1.0)
	_light.radius = 130.0 * (1.0 + 1.2 * swell)
	_light.strength = _light_base() + 0.55 * swell
	var ball_age := _t - ball
	if ball_age >= 0.0 and ball_age < RISE_TIME + 0.6:
		var heat := 1.0 - clampf(ball_age / (RISE_TIME + 0.6), 0.0, 1.0)
		_ball_light.position = hearth + Vector2(0, _ball_y(ball_age))
		_ball_light.strength = 0.8 * heat * (1.6 if ball_age < 1.0 / FPS else 1.0)
		_ball_light.radius = 110.0 + 60.0 * (1.0 - heat)
	else:
		_ball_light.strength = 0.0
	if _t > duration() and _sparks.is_empty() and _ash.is_empty():
		_t = -1.0
		_light.strength = _light_base()
		_light.radius = 130.0
		_refresh(true)


func _light_base() -> float:
	for child in get_parent().get_children():
		if child is NightLight:
			return 0.0
	return 0.9


func _launch() -> void:
	flares += 1
	Sound.play("fire_whoomp", 0.0, 0.03)
	Rumble.play("flare")
	LandmarkFraming.kick_view(self, 2.0, 0.3)
	for i in 26:
		var a := _rng.randf_range(-PI * 0.8, -PI * 0.2)
		var v := Vector2(cos(a), sin(a)) * _rng.randf_range(40.0, 120.0)
		_spark(hearth + Vector2(0, -base_height() * PEAK.y * 0.8), _rng.randf_range(1.6, 3.0), v)
	if _player and is_instance_valid(_player):
		_player.pose("arms_up", 1.2)
		Emote.pop(_player, "surprised")
	# everyone round the ring gasps
	var entities := get_parent().get_parent()
	if entities:
		var at := global_position
		var i := 0
		for node in entities.get_children():
			if node is NPC and node.global_position.distance_to(at) < 200.0:
				Emote.pop(node, ["surprised", "glad", "sparkle"][i % 3])
				i += 1


func _spark(at: Vector2, life: float, velocity := Vector2.INF) -> void:
	if velocity == Vector2.INF:
		velocity = Vector2(_rng.randf_range(-14.0, 14.0), _rng.randf_range(-70.0, -35.0))
	_sparks.append({"p": at, "v": velocity, "life": life, "age": 0.0, "big": _rng.randf() < 0.25})


func _move_bits(delta: float) -> void:
	for s: Dictionary in _sparks:
		s.age += delta
		s.v.y += 18.0 * delta
		s.v.x += sin(_clock * 3.0 + s.p.y * 0.1) * 12.0 * delta
		s.v *= 1.0 - 0.9 * delta
		s.p += s.v * delta
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return s.age < s.life)
	# ash flecks drifting down from where the fireball burned out
	var ball_age := _t - fireball_at()
	if ball_age > RISE_TIME * 0.7 and ball_age < RISE_TIME + 2.0 and _rng.randf() < delta * 14.0:
		_ash.append({"p": hearth + Vector2(_rng.randf_range(-30.0, 30.0), _ball_y(RISE_TIME) + _rng.randf_range(-10.0, 10.0)),
			"age": 0.0, "life": _rng.randf_range(2.5, 4.0), "phase": _rng.randf() * TAU})
	for a: Dictionary in _ash:
		a.age += delta
		a.p += Vector2(sin(_clock * 2.0 + a.phase) * 10.0, 16.0) * delta
	_ash = _ash.filter(func(a: Dictionary) -> bool: return a.age < a.life)


## The fireball's height over the hearth [param age] seconds after it breaks
## off: fast, then slowing.
func _ball_y(age: float) -> float:
	var top := -base_height() * PEAK.y * 0.75
	if age <= RISE_TIME:
		var u := age / RISE_TIME
		return top - RISE * (1.0 - pow(1.0 - u, 2.2))
	return top - RISE - (age - RISE_TIME) * 14.0


func base_width() -> float:
	return base_flame.x if base_flame.x > 0.0 else 16.0


func base_height() -> float:
	return base_flame.y if base_flame.y > 0.0 else 16.0


# ------------------------------------------------------------------ drawing

## Drawn bright enough to read through the night tint, the way the lamps'
## halos are.
func _lit_color(c: Color, amount := 1.0) -> Color:
	var k := Color(1, 1, 1).lerp(_comp, amount)
	return Color(c.r * k.r, c.g * k.g, c.b * k.b, c.a)


func _stepped(t: float) -> float:
	return floorf(t * FPS) / FPS


func _draw() -> void:
	if not _lit and _t < 0.0:
		return
	var size := flame_scale(_t) * flame_boost
	var clock := _stepped(_clock)
	if base_flame.x > 0.0:
		# embers under the flames
		draw_rect(Rect2(hearth + Vector2(-base_flame.x * 0.4, -2), Vector2(base_flame.x * 0.8, 2)), _lit_color(RED, FLAME_LIFT))
		_draw_flames(hearth, base_flame * size, clock)
	elif size.y > 1.08 or size.y < 0.95:
		_draw_flames(hearth, Vector2(16, 16) * size, clock)
	if _t >= 0.0 and _t < TOSS + SMOULDER + 0.2:
		_draw_box()


## A fire of tongues [param size] across and high, standing on [param base].
func _draw_flames(base: Vector2, size: Vector2, clock: float) -> void:
	var tongues := 3 if size.x < 24.0 else 5
	var layers := [[RED, 1.0, 1.0], [ORANGE, 0.82, 0.88], [YELLOW, 0.58, 0.66], [CORE, 0.3, 0.38]]
	for layer: Array in layers:
		var color: Color = layer[0]
		for j in tongues:
			var side := float(j) - (tongues - 1) / 2.0
			var middle := 1.0 - absf(side) / maxf(1.0, tongues / 2.0) * 0.55
			var wob := sin(clock * 9.0 + j * 2.1) * 0.5 + sin(clock * 13.0 + j * 0.7) * 0.5
			var h: float = size.y * middle * (0.85 + 0.15 * wob) * float(layer[2])
			var w: float = size.x / tongues * 1.7 * float(layer[1])
			var x0: float = base.x + side * size.x / tongues * 0.85
			_tongue(Vector2(x0, base.y), w, h, sin(clock * 7.0 + j * 1.7) * size.x * 0.12, _lit_color(color, FLAME_LIFT))


## One teardrop flame, drawn a pixel row at a time from its base.
func _tongue(base: Vector2, w: float, h: float, sway: float, color: Color) -> void:
	var rows := int(h)
	for r in rows:
		var u := float(r) / maxf(h, 1.0)
		var half := w * 0.5 * pow(1.0 - u, 0.85) * clampf(u * 5.0 + 0.45, 0.0, 1.0)
		if half < 0.5:
			continue
		var x := roundf(base.x + sway * u * u - half)
		draw_rect(Rect2(x, base.y - r - 1, roundf(half * 2.0), 1), color)


## The box flying in, then sitting in the fire going dark.
func _draw_box() -> void:
	var at: Vector2
	var burn := 0.0
	if _t < TOSS:
		var u := _t / TOSS
		at = _from.lerp(hearth + Vector2(0, -4), u) + Vector2(0, -28.0 * sin(u * PI))
	else:
		at = hearth + Vector2(0, -4)
		burn = clampf((_t - TOSS) / SMOULDER, 0.0, 1.0)
	at = at.round()
	var body := BOX.lerp(SMOKE, burn)
	draw_rect(Rect2(at + Vector2(-5, -4), Vector2(10, 7)), _lit_color(BOX_DARK.lerp(SMOKE, burn), 0.6))
	draw_rect(Rect2(at + Vector2(-4, -3), Vector2(8, 5)), _lit_color(body, 0.6))
	draw_rect(Rect2(at + Vector2(-4, -3), Vector2(8, 1)), _lit_color(BOX_WAX.lerp(SMOKE, burn), 0.6))
	if burn > 0.2:
		# a thin grey wisp off it
		for k in 4:
			var y := -6.0 - k * 4.0 - fmod(_stepped(_t) * 20.0, 4.0)
			PixelStamp.draw(self, [" + ", "+#.", " . "], at + Vector2(roundf(sin(_t * 5.0 + k) * 2.0), y), SMOKE_LIGHT * Color(1, 1, 1, 0.9 - k * 0.18))


func _draw_burst() -> void:
	if _t < 0.0:
		return
	var age := _t - fireball_at()
	if age >= 0.0:
		_draw_fireball(_stepped(age), 1.0)
		if _third and age >= 0.4:
			_draw_fireball(_stepped(age - 0.4), 0.7)
	for s: Dictionary in _sparks:
		var fade: float = 1.0 - s.age / s.life
		var color: Color = YELLOW.lerp(RED, 1.0 - fade) if fade > 0.3 else RED
		_burst.draw_rect(Rect2(s.p.round(), Vector2.ONE), _lit_color(color))
		if s.big and fade > 0.5:
			# the big ones trail a dimmer pixel
			_burst.draw_rect(Rect2(s.p.round() + Vector2(0, 1), Vector2.ONE), _lit_color(RED))
	for a: Dictionary in _ash:
		var fade: float = 1.0 - a.age / a.life
		_burst.draw_rect(Rect2(a.p.round(), Vector2.ONE), Color(ASH.r, ASH.g, ASH.b, minf(1.0, fade * 2.0)))


## The fireball [param age] seconds after it broke off: a mushroom cap of
## lobes, white-hot inside, curling out and down at its rim while smoke eats
## in from the edge, then only a smoke puff drifting up.
func _draw_fireball(age: float, size: float) -> void:
	if age < 0.0 or age > RISE_TIME + SMOKE_TIME:
		return
	var y := _ball_y(age) * (0.8 + 0.2 * size)
	var center := hearth + Vector2(0, y)
	var grow := clampf(age / RISE_TIME, 0.0, 1.0)
	var r := (16.0 + 26.0 * (1.0 - pow(1.0 - grow, 2.0)) + maxf(0.0, age - RISE_TIME) * 8.0) * size
	# 0 hot .. 1 burned out to smoke
	var cool := clampf(age / (RISE_TIME + 0.35), 0.0, 1.0)
	var smoke_fade := 1.0 - clampf((age - RISE_TIME) / SMOKE_TIME, 0.0, 1.0)
	# the stalk joining it to the fire for a moment
	if age < 0.3:
		var top := hearth.y - base_height() * PEAK.y * 0.7
		var w := (8.0 - age * 20.0) * size
		if w >= 1.0:
			_burst.draw_rect(Rect2(roundf(center.x - w / 2.0), center.y, roundf(w), top - center.y), _lit_color(ORANGE))
			_burst.draw_rect(Rect2(roundf(center.x - w / 4.0), center.y, roundf(w / 2.0), top - center.y), _lit_color(YELLOW))
	# the lobes: one up top, two curling out and down, one under
	var curl := grow * 0.9
	var lobes := [
		[Vector2(0, -0.3), 0.6],
		[Vector2(-0.62, 0.0 + curl * 0.35), 0.46],
		[Vector2(0.62, 0.0 + curl * 0.35), 0.46],
		[Vector2(-0.3, -0.12), 0.5],
		[Vector2(0.32, -0.18), 0.48],
		[Vector2(0.05, 0.22), 0.4],
	]
	var bands := [[SMOKE, 1.0, 0.0], [RED, 0.86, 0.75], [ORANGE, 0.7, 0.6], [YELLOW, 0.5, 0.42], [CORE, 0.3, 0.22]]
	for band: Array in bands:
		var color: Color = band[0]
		var scale: float = band[1]
		# hotter bands go out as it cools
		var lasts: float = band[2]
		if lasts > 0.0 and cool > lasts:
			continue
		var shrink := 1.0 if lasts == 0.0 else 1.0 - cool / lasts * 0.5
		# smoke thins out by dropping rows, pixel-art style, not by fading
		var thin := 1 if lasts > 0.0 or smoke_fade > 0.6 else (2 if smoke_fade > 0.3 else 3)
		if lasts == 0.0 and smoke_fade <= 0.05:
			continue
		var c := _lit_color(color, BALL_LIFT if lasts > 0.0 else 0.35 * (1.0 - cool))
		if color == CORE:
			# one white-hot heart, not a spot in every lobe
			_disc(center + Vector2(0, -0.12) * r, r * 0.34 * shrink, c, 1, int(age * FPS))
			continue
		var k := 0
		for lobe: Array in lobes:
			# the yellow keeps to the middle of the cap
			if color == YELLOW and k in [1, 2, 5]:
				k += 1
				continue
			var off: Vector2 = lobe[0]
			var lr: float = r * float(lobe[1]) * scale * shrink * (1.25 if color == YELLOW else 1.0)
			_disc(center + off * r * (0.6 if color == YELLOW else 1.0), lr, c, thin, k * 3 + int(age * FPS))
			k += 1


## A filled pixel circle with a ragged edge that changes each step
## ([param wobble]); [param thin] > 1 draws only every thin-th row.
func _disc(center: Vector2, radius: float, color: Color, thin := 1, wobble := 0) -> void:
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
		_burst.draw_rect(Rect2(cx - hw, cy + dy, hw * 2.0 + 1.0, 1), color)
