class_name SmallLife
extends Node2D
## The small lives that make a place feel lived in, each a few pixels:
##
## - Band-winged grasshoppers that snap up from the dry grass ahead of your
##   feet on warm late-summer and fall days, a flash of colored hindwing in a
##   low arc, and vanish where they land (the clear-winged grasshopper of the
##   meadows, the red-orange speckle-winged early on, the yellow-and-black
##   ones on granite and gravel).
## - Dragonflies over still water and wet meadow on sunny, calm, warm days:
##   a darner patrolling its beat without ever landing, a skimmer darting out
##   from its perch and back to the same one.
## - A column of midges bobbing over the shore at dusk, lit by the last sun.
## - Trout rising in the lakes and slow river where there are trout (the
##   waters Fishing has fish in): rings spreading at dawn and dusk in summer,
##   in the warm middle of the day in spring and fall, and now and then one
##   jumping clear at dusk. Never on ice, in the rain or in a strong wind.
## - At night in the foothills and the Valley, in late spring and summer, a
##   glowworm or two: a steady faint green point in the leaf litter. (There
##   are no flashing fireflies in Yosemite; its lampyrids are glowworms,
##   flightless females and larvae that glow without blinking.)
##
## Nothing here is about indoors, and the flying insects keep to fair, calm,
## warm weather. World adds one.

const Terrain := preload("res://scripts/world/terrain.gd")

## Grasshoppers: the ground they live in, how warm the air must be (the sunny
## ground is warmer still: Tuolumne's summer afternoons are about 60), and how often
## one flushes ahead of you as you walk (a chance per second).
const HOPPER_GROUND := [Terrain.MEADOW, Terrain.FOOTHILL, Terrain.ALPINE, Terrain.GRANITE, Terrain.SAND, Terrain.SUBALPINE, Terrain.SCRUB]
const HOPPER_MIN_F := 55.0
const HOPPER_RATE := 1.8
const MAX_HOPPERS := 4
## Their hindwings: clear-winged (meadow), speckle-winged (red-orange, early
## in the season), and the yellow-and-black band-wings of granite and gravel.
const HOPPER_WINGS := {"meadow": Color("e8e2c8"), "red": Color("e0662c"), "yellow": Color("e8c23a")}
## Dragonflies: the warmth, the hours, the most at once.
const DRAGON_MIN_F := 58.0
const DRAGON_HOURS := [10, 18]
const MAX_DRAGONS := 3
## Water and wet ground a dragonfly works.
const WET := [Terrain.LAKE, Terrain.WET_MEADOW, Terrain.RIVER, Terrain.CREEK]
## Midges at dusk, by season (spring, summer): the hours.
const MIDGE_HOURS := {0: [18, 20], 1: [19, 21]}
const MIDGE_COUNT := 14
## Trout rise at these hours in summer (dawn and the last of the light), and
## at these in spring and fall (the warm middle of the day).
const RISE_SUMMER := [[5, 8], [18, 21]]
const RISE_SHOULDER := [[11, 16]]
## Seconds between rises, about.
const RISE_EVERY := 2.2
## Glowworms: below this height, and this warm after dark.
const GLOW_MAX_FT := 6500
const GLOW_MIN_F := 52.0
const GLOW_GROUND := [Terrain.FOREST, Terrain.FOOTHILL, Terrain.MEADOW, Terrain.SCRUB]
## Wind stronger than this (Wind.strength_now) grounds the flying insects.
const CALM := 1.2

var _hoppers: Array[Dictionary] = []
var _dragons: Array[Dictionary] = []
var _midges: Array[Dictionary] = []
var _rises: Array[Dictionary] = []
var _glows: Array[Dictionary] = []
var _glow_layer: Node2D
var _rng := RandomNumberGenerator.new()
var _last_region: Node
var _check := 0.0
var _rise_timer := 1.0
var _had_any := false
static var _add_mat: CanvasItemMaterial


func _ready() -> void:
	z_index = 4
	_rng.randomize()
	var world := _world()
	if world and world.has_signal("seam_crossed"):
		world.seam_crossed.connect(_on_seam_crossed)
	# glowworms glow: drawn additive, so they show through the night's tint
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_layer = Node2D.new()
	_glow_layer.name = "Glowworms"
	_glow_layer.material = _add_mat
	# bright enough to show through the night's tint, as Weather's lights do
	_glow_layer.modulate = Color(3.0, 3.0, 3.0)
	_glow_layer.draw.connect(_draw_glows)
	add_child(_glow_layer)


func _on_seam_crossed(shift: Vector2) -> void:
	for list: Array in [_hoppers, _dragons, _midges, _rises, _glows]:
		Critters.shift_places(list, shift)
	_last_region = _region()


func _world() -> Node:
	return get_parent()


func _region() -> Region:
	var world := _world()
	return world.region if world and "region" in world else null


func _critters() -> Critters:
	var world := _world()
	if world == null:
		return null
	for child in world.get_children():
		if child is Critters:
			return child
	return null


func _player() -> Player:
	var world := _world()
	return world.player if world and "player" in world else null


func _view() -> Rect2:
	var camera := get_viewport().get_camera_2d()
	var size := get_viewport_rect().size
	if camera == null:
		return Rect2(Vector2.ZERO, size)
	var extent := size / camera.zoom
	return Rect2(camera.get_screen_center_position() - extent / 2.0, extent)


func _kind_at(at: Vector2) -> int:
	var critters := _critters()
	return critters._kind_at(at) if critters else -1


## How many of each are about (for tests).
func counts() -> Dictionary:
	return {"hoppers": _hoppers.size(), "dragons": _dragons.size(), "midges": _midges.size(), "rises": _rises.size(), "glows": _glows.size()}


# ------------------------------------------------------------- when

static func _fair() -> bool:
	return Weather.rain_now() <= 0.0 and float(Weather.today().snow) <= 0.0


## True when grasshoppers are up in the grass: summer and fall, warm and
## sunny, by day.
static func hoppers_out() -> bool:
	var season := GameClock.season
	if season != GameClock.Season.SUMMER and season != GameClock.Season.FALL:
		return false
	return _fair() and float(Weather.today().clouds) < 0.75 and GameClock.hour >= 9 and GameClock.hour < 19 \
		and Climate.temperature_f() >= HOPPER_MIN_F


## True when dragonflies are flying: sunny, calm and warm, in spring and
## summer down low, in summer only up high.
static func dragons_out() -> bool:
	var season := GameClock.season
	var ok := season == GameClock.Season.SUMMER or (season == GameClock.Season.SPRING and not Climate.is_high())
	return ok and _fair() and float(Weather.today().clouds) < 0.7 and Wind.strength_now() <= CALM \
		and GameClock.hour >= DRAGON_HOURS[0] and GameClock.hour < DRAGON_HOURS[1] and Climate.temperature_f() >= DRAGON_MIN_F


## True when the midges dance over the shore: a calm spring or summer dusk.
static func midges_out() -> bool:
	if not MIDGE_HOURS.has(GameClock.season):
		return false
	var hours: Array = MIDGE_HOURS[GameClock.season]
	return _fair() and Wind.strength_now() <= CALM and GameClock.hour >= hours[0] and GameClock.hour < hours[1] \
		and Climate.temperature_f() >= 45.0


## True if the water of [param region] has trout in it (see Fishing.FISH).
static func has_trout(region: Region) -> bool:
	if region == null:
		return false
	for fish: Dictionary in Fishing.FISH:
		if String(fish.id).ends_with("_trout") and (region.hub_id in fish.hubs or region.region_id in fish.hubs):
			return true
	return false


## True when the trout are rising in [param region]'s water now.
static func rising(region: Region) -> bool:
	if not has_trout(region) or not _fair() or Wind.strength_now() > CALM + 0.1:
		return false
	if LakeIce.cover(region) > 0.1:
		return false
	var hour := GameClock.hour
	var spans: Array = []
	match GameClock.season:
		GameClock.Season.SUMMER:
			spans = RISE_SUMMER
		GameClock.Season.SPRING, GameClock.Season.FALL:
			spans = RISE_SHOULDER
	for span: Array in spans:
		if hour >= span[0] and hour < span[1]:
			return true
	return false


## True on a night the glowworms glow: late spring and summer, warm, low.
static func glowing(darkness: float) -> bool:
	var season := GameClock.season
	if season != GameClock.Season.SPRING and season != GameClock.Season.SUMMER:
		return false
	return darkness > 0.45 and Climate.elevation() <= GLOW_MAX_FT and Climate.temperature_f() >= GLOW_MIN_F and _fair()


func _darkness() -> float:
	var tint := NightLight.world_tint(get_tree())
	if tint == null or not tint.visible:
		return 0.0
	var lum := (tint.color.r + tint.color.g + tint.color.b) / 3.0
	return clampf((0.9 - lum) / 0.45, 0.0, 1.0)


# ------------------------------------------------------------- the frame

func _process(delta: float) -> void:
	var region := _region()
	if region != _last_region:
		_last_region = region
		for list: Array in [_hoppers, _dragons, _midges, _rises, _glows]:
			list.clear()
		_check = 0.5
	var outdoors := region != null and not region.indoors
	var view := _view()
	var player := _player()
	if outdoors:
		if player and player.velocity != Vector2.ZERO and hoppers_out():
			if _rng.randf() < HOPPER_RATE * delta:
				flush_hopper(player.global_position, player.velocity)
		_check -= delta
		if _check <= 0.0:
			_check = 1.5
			_try_dragon(view)
			_try_midges(view)
			_try_glow(view)
		_rise_timer -= delta
		if _rise_timer <= 0.0:
			_rise_timer = _rng.randf_range(RISE_EVERY * 0.5, RISE_EVERY * 1.6)
			if rising(region):
				_try_rise(view)
	_update(delta, view, player.global_position if player else Vector2.INF)
	var any := not (_hoppers.is_empty() and _dragons.is_empty() and _midges.is_empty() and _rises.is_empty())
	if any or _had_any:
		queue_redraw()
	_had_any = any
	if not _glows.is_empty() or _glow_layer.get_meta("had", false):
		_glow_layer.queue_redraw()
		_glow_layer.set_meta("had", not _glows.is_empty())


# ------------------------------------------------------------- grasshoppers

## A grasshopper snaps up out of the grass a step ahead of [param feet]
## (walking along [param going]) and arcs away. Returns it, or {} if the
## ground there isn't grasshopper ground.
func flush_hopper(feet: Vector2, going: Vector2) -> Dictionary:
	if _hoppers.size() >= MAX_HOPPERS:
		return {}
	var ahead := going.normalized() if going != Vector2.ZERO else Vector2.RIGHT
	var at := feet + ahead * _rng.randf_range(10.0, 22.0) + Vector2(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-6.0, 6.0))
	var ground := _kind_at(at)
	if not ground in HOPPER_GROUND:
		return {}
	var wing := "meadow"
	if ground in [Terrain.GRANITE, Terrain.SAND, Terrain.ALPINE, Terrain.SUBALPINE]:
		wing = "yellow"
	elif GameClock.season == GameClock.Season.SUMMER and GameClock.day < 10 or _rng.randf() < 0.2:
		wing = "red"
	# away from you, and a little to one side
	var dir := ahead.rotated(_rng.randf_range(-0.9, 0.9))
	var hopper := {"pos": at, "from": at, "to": at + dir * _rng.randf_range(34.0, 64.0), "time": 0.0,
		"flight": _rng.randf_range(0.55, 0.85), "wing": wing, "landed": 0.0}
	_hoppers.append(hopper)
	# the dry crackle of its wings (crepitation)
	Sound.play("rustle", -16.0, 0.1, 3.2)
	return hopper


# ------------------------------------------------------------- dragonflies

func _try_dragon(view: Rect2) -> void:
	if not dragons_out():
		for dragon in _dragons:
			dragon.leaving = true
		return
	if _dragons.size() >= MAX_DRAGONS or _rng.randf() > 0.5:
		return
	var at := _find(view, WET, 12)
	if at == Vector2.INF:
		return
	var darner := _rng.randf() < 0.5
	# the high country's are the four-spotted skimmers and the darners
	_dragons.append({"pos": at + Vector2(0, -14), "home": at, "kind": "darner" if darner else "skimmer",
		"beat": Vector2(_rng.randf_range(50.0, 90.0), _rng.randf_range(-12.0, 12.0)), "time": _rng.randf() * TAU,
		"state": "patrol" if darner else "perch", "wait": _rng.randf_range(1.0, 2.5), "dart": Vector2.ZERO,
		"high": Climate.is_high(), "leaving": false, "age": 0.0})


## A spot in [param view] on one of [param kinds] of ground, beside ground
## of another kind (the edge of the water, or of the wet meadow); INF if
## there's none after [param tries].
func _find(view: Rect2, kinds: Array, tries: int, edge := true) -> Vector2:
	for i in tries:
		var at := Vector2(_rng.randf_range(view.position.x + 30, view.end.x - 30), _rng.randf_range(view.position.y + 40, view.end.y - 30))
		if not _kind_at(at) in kinds:
			continue
		if not edge:
			return at
		for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var beside := _kind_at(at + dir * 40.0)
			if beside >= 0 and not beside in kinds:
				return at
	return Vector2.INF


# ------------------------------------------------------------- midges

func _try_midges(view: Rect2) -> void:
	if not midges_out():
		_midges.clear()
		return
	if not _midges.is_empty():
		var home: Vector2 = _midges[0].home
		if view.grow(60.0).has_point(home):
			return
		_midges.clear()
	var at := _find(view, [Terrain.LAKE, Terrain.RIVER, Terrain.CREEK, Terrain.WET_MEADOW], 10)
	if at == Vector2.INF:
		return
	for i in MIDGE_COUNT:
		_midges.append({"pos": at, "home": at + Vector2(0, -18), "seed": _rng.randf() * TAU, "rate": _rng.randf_range(2.0, 4.5),
			"dx": _rng.randf_range(-5.0, 5.0), "dy": _rng.randf_range(-14.0, 6.0)})


# ------------------------------------------------------------- rises

func _try_rise(view: Rect2) -> void:
	if _rises.size() >= 4:
		return
	var at := _find(view, [Terrain.LAKE, Terrain.RIVER], 12, false)
	if at == Vector2.INF:
		return
	# keep off the very rim, where a trout wouldn't lie
	for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		if not _kind_at(at + dir * 20.0) in [Terrain.LAKE, Terrain.RIVER]:
			return
	add_rise(at, GameClock.hour >= 18 and _rng.randf() < 0.18)


## A trout rising at [param at]: rings spreading (and drifting down the
## river's current), and with [param jump] the fish clear of the water first.
func add_rise(at: Vector2, jump := false) -> Dictionary:
	var drift := Vector2.ZERO
	if _kind_at(at) == Terrain.RIVER:
		drift = Vector2(_rng.randf_range(-6.0, 6.0), _rng.randf_range(3.0, 7.0))
	var rise := {"pos": at, "age": 0.0, "jump": jump, "drift": drift, "facing": 1 if _rng.randf() < 0.5 else -1}
	_rises.append(rise)
	return rise


# ------------------------------------------------------------- glowworms

func _try_glow(view: Rect2) -> void:
	if not glowing(_darkness()):
		_glows.clear()
		return
	for i in range(_glows.size() - 1, -1, -1):
		if not view.grow(40.0).has_point(_glows[i].pos):
			_glows.remove_at(i)
	if _glows.size() >= 2 or _rng.randf() > 0.12:
		return
	var at := _find(view, GLOW_GROUND, 6, false)
	if at == Vector2.INF:
		return
	var critters := _critters()
	if critters and (not critters._open(at) or critters._under_canopy(at)):
		return
	var player := _player()
	if player and at.distance_to(player.global_position) < 90.0:
		return
	_glows.append({"pos": at.round(), "seed": _rng.randf() * TAU, "age": 0.0})


# ------------------------------------------------------------- moving

func _update(delta: float, view: Rect2, player: Vector2) -> void:
	for i in range(_hoppers.size() - 1, -1, -1):
		var h: Dictionary = _hoppers[i]
		h.time += delta
		var t := clampf(float(h.time) / float(h.flight), 0.0, 1.0)
		h.pos = (h.from as Vector2).lerp(h.to, t)
		if t >= 1.0:
			h.landed += delta
			if h.landed > 0.12:
				_hoppers.remove_at(i) # gone into the grass, the same color as it
	for i in range(_dragons.size() - 1, -1, -1):
		var d: Dictionary = _dragons[i]
		d.time += delta
		d.age += delta
		if d.leaving or d.age > 40.0 or (player != Vector2.INF and d.pos.distance_to(player) < 26.0 and d.state == "perch"):
			d.state = "leave"
		match str(d.state):
			"patrol":
				# up and down its beat, with hovering pauses
				var phase: float = float(d.time) * 0.55
				var target: Vector2 = d.home + Vector2(sin(phase) * d.beat.x, sin(phase * 2.0) * 6.0 + d.beat.y - 14.0)
				var hover := fmod(float(d.time), 3.1) < 0.5
				d.pos = (d.pos as Vector2).move_toward(target, (12.0 if hover else 95.0) * delta)
			"perch":
				d.wait -= delta
				d.pos = (d.pos as Vector2).move_toward(d.home + Vector2(0, -6), 80.0 * delta)
				if d.wait <= 0.0:
					d.state = "dart"
					d.dart = d.home + Vector2(_rng.randf_range(-36.0, 36.0), _rng.randf_range(-26.0, -8.0))
					d.wait = 0.7
			"dart":
				# out after a gnat, and straight back to the same perch
				d.wait -= delta
				d.pos = (d.pos as Vector2).move_toward(d.dart, 140.0 * delta)
				if d.wait <= 0.0:
					d.state = "perch"
					d.wait = _rng.randf_range(1.5, 4.0)
			"leave":
				d.pos += Vector2(1.0 if fmod(float(d.home.x), 2.0) < 1.0 else -1.0, -0.6).normalized() * 150.0 * delta
		if d.state == "leave" and not view.grow(30.0).has_point(d.pos):
			_dragons.remove_at(i)
		elif not view.grow(200.0).has_point(d.home):
			_dragons.remove_at(i)
	for m in _midges:
		var t := Time.get_ticks_msec() / 1000.0
		m.pos = (m.home as Vector2) + Vector2(sin(t * m.rate + m.seed) * m.dx, m.dy + sin(t * m.rate * 1.7 + m.seed * 2.0) * 4.0)
	for i in range(_rises.size() - 1, -1, -1):
		var r: Dictionary = _rises[i]
		r.age += delta
		r.pos += r.drift * delta
		if r.age > 2.6:
			_rises.remove_at(i)
	for g in _glows:
		g.age += delta


# ------------------------------------------------------------- drawing

func _draw() -> void:
	for r in _rises:
		_draw_rise(r)
	for h in _hoppers:
		_draw_hopper(h)
	var low_sun := Color(1.0, 0.86, 0.56, 0.85)
	for m in _midges:
		draw_rect(Rect2((m.pos as Vector2).round(), Vector2(1, 1)), low_sun)
	for d in _dragons:
		_draw_dragon(d)


func _draw_hopper(h: Dictionary) -> void:
	var t := clampf(float(h.time) / float(h.flight), 0.0, 1.0)
	var lift := sin(t * PI) * 16.0
	var p: Vector2 = (h.pos as Vector2).round()
	draw_rect(Rect2(p + Vector2(-2, 0), Vector2(5, 1)), Color(0, 0, 0, 0.2))
	var body := Color("7a6a44")
	var q := p - Vector2(0, round(lift))
	draw_rect(Rect2(q + Vector2(-2, 0), Vector2(5, 2)), body)
	draw_rect(Rect2(q + Vector2(-2, 0), Vector2(5, 1)), body.lightened(0.25))
	if t < 1.0:
		# the hindwings open, flickering: the flash you see
		var wing: Color = HOPPER_WINGS[h.wing]
		var up := int(float(h.time) * 24.0) % 2 == 0
		var edge := wing.darkened(0.45)
		for side: int in [-1, 1]:
			var w := q + Vector2(-4 if side < 0 else 2, -2 if up else 1)
			draw_rect(Rect2(w, Vector2(3, 2)), wing)
			draw_rect(Rect2(w + Vector2(0 if side < 0 else 2, 0), Vector2(1, 2)), edge)


func _draw_dragon(d: Dictionary) -> void:
	var p: Vector2 = (d.pos as Vector2).round()
	var body := Color("3a7ac8") if d.kind == "darner" else Color("8a5a2a")
	if d.high and d.kind == "skimmer":
		body = Color("9a7a3a") # four-spotted skimmer
	elif d.high:
		body = Color("4a8aa8")
	var shine := Color(0.85, 0.92, 1.0, 0.55)
	var flick := int(float(d.time) * 30.0) % 2 == 0
	# its shadow on the water or the grass below
	draw_rect(Rect2(p + Vector2(-3, 10), Vector2(7, 1)), Color(0, 0, 0, 0.14))
	draw_rect(Rect2(p + Vector2(-4, 0), Vector2(8, 1)), body)
	draw_rect(Rect2(p + Vector2(2, -1), Vector2(2, 3)), body.lightened(0.35)) # the head and eyes
	if d.state == "perch" and (d.pos as Vector2).distance_to(d.home + Vector2(0, -6)) < 1.0:
		# perched, wings flat out to the sides
		draw_rect(Rect2(p + Vector2(-3, -2), Vector2(3, 2)), shine)
		draw_rect(Rect2(p + Vector2(0, -2), Vector2(3, 2)), shine)
		draw_rect(Rect2(p + Vector2(-3, 1), Vector2(3, 2)), shine)
		draw_rect(Rect2(p + Vector2(0, 1), Vector2(3, 2)), shine)
		return
	var y := -2 if flick else -3
	draw_rect(Rect2(p + Vector2(-3, y), Vector2(3, 2)), shine)
	draw_rect(Rect2(p + Vector2(0, y), Vector2(3, 2)), shine)
	draw_rect(Rect2(p + Vector2(-3, 1 if flick else 2), Vector2(3, 2)), shine)
	draw_rect(Rect2(p + Vector2(0, 1 if flick else 2), Vector2(3, 2)), shine)


## Rings spreading from a rise, fading as they go; a jump first shows the
## fish curving out of the water and back in.
func _draw_rise(r: Dictionary) -> void:
	var p: Vector2 = (r.pos as Vector2).round()
	var age: float = r.age
	if r.jump and age < 0.45:
		var t := age / 0.45
		var q := p + Vector2(round((t - 0.5) * 8.0) * r.facing, -round(sin(t * PI) * 7.0))
		draw_rect(Rect2(q + Vector2(-2, 0), Vector2(4, 1)), Color("c8ccc4"))
		draw_rect(Rect2(q + Vector2(-1, 1), Vector2(2, 1)), Color("8a8e84"))
		return
	var start: float = 0.45 if r.jump else 0.0
	for i in 2:
		var t := (age - start - i * 0.5) / 1.6
		if t < 0.0 or t > 1.0:
			continue
		var w := roundf(3.0 + t * 16.0)
		var h := maxf(roundf(w * 0.36), 1.0)
		var c := Color(0.92, 0.96, 1.0, (1.0 - t) * 0.55)
		draw_rect(Rect2(p + Vector2(-w / 2.0, -h / 2.0).round(), Vector2(w, 1)), c)
		draw_rect(Rect2(p + Vector2(-w / 2.0, h / 2.0).round(), Vector2(w, 1)), c)
		if h > 2.0:
			draw_rect(Rect2(p + Vector2(-w / 2.0 - 1, -h / 2.0 + 1).round(), Vector2(1, h - 1)), c)
			draw_rect(Rect2(p + Vector2(w / 2.0, -h / 2.0 + 1).round(), Vector2(1, h - 1)), c)
	if age - start < 0.3:
		draw_rect(Rect2(p, Vector2(1, 1)), Color(1, 1, 1, 0.8)) # the dimple


## A glowworm's light: steady, faint, green, breathing slowly; no blink.
func _draw_glows() -> void:
	var dark := _darkness()
	for g in _glows:
		var fade := clampf(float(g.age) / 2.0, 0.0, 1.0) * dark
		var breathe := 0.8 + 0.2 * sin(float(g.age) * 0.7 + g.seed)
		var p: Vector2 = g.pos
		_glow_layer.draw_rect(Rect2(p, Vector2(2, 1)), Color(0.55, 1.0, 0.45, 0.95 * fade * breathe))
		var halo := Color(0.25, 0.6, 0.2, 0.3 * fade * breathe)
		_glow_layer.draw_rect(Rect2(p + Vector2(-2, 0), Vector2(6, 1)), halo)
		_glow_layer.draw_rect(Rect2(p + Vector2(0, -1), Vector2(2, 3)), halo)
		_glow_layer.draw_rect(Rect2(p + Vector2(-1, -1), Vector2(4, 3)), Color(halo, halo.a * 0.4))
