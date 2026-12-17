class_name SkyLife
extends Node2D
## The birds that live in the air over you, seen from below as they pass:
## common ravens in pairs, rowing slowly over or tumbling in the wind;
## white-throated swifts screaming past the Valley's walls on scythe wings;
## violet-green swallows hawking low over the meadows and the water;
## turkey vultures rocking on a V of wings once the morning's warmth has
## made thermals; and now and then a red-tailed hawk circling over. Each
## has its shadow on the ground below it. When the hawk's shadow slides over
## the little birds and squirrels they freeze or dive for cover (Critters
## .alarm), the way a meadow goes still under a hawk. World adds one.
##
## Each keeps to its own place and time (as a Yosemite naturalist would
## see it): ravens all year at any height; swifts from spring to summer
## under the big walls (Falcons.CLIFFS); swallows spring to summer over open
## meadow and water below 9,500 ft; vultures spring to fall, from mid-morning
## and below 6,500 ft; red-tails all year below 8,500 ft. None in the rain
## or after dark, except the swallows and swifts that come out to feed low
## right after a high-country storm passes.

## Seconds outdoors between chances of something going over.
const CHECK_EVERY := 6.0
## Most groups in the air at once.
const MAX_GROUPS := 2
## Each kind: the chance at a check, the seasons (GameClock.Season), the
## hours, the highest it's seen (ft), how many come together, how high
## (px above its shadow) and how fast it flies, and how it flies:
##   "row"     slow flaps with long glides (raven)
##   "scythe"  fast flickering beats, straight across (swift)
##   "hawk"    flutter and glide, looping over the ground (swallow)
##   "soar"    circles on still wings, rocking (vulture, hawk)
const KINDS := {
	"common_raven": {"chance": 0.18, "seasons": [0, 1, 2, 3], "hours": [6, 19], "max_ft": 14000,
		"flock": [1, 2], "alt": [90.0, 140.0], "speed": 46.0, "fly": "row", "call": "call_raven"},
	"white_throated_swift": {"chance": 0.35, "seasons": [0, 1], "hours": [7, 20], "max_ft": 9000,
		"flock": [3, 6], "alt": [60.0, 130.0], "speed": 190.0, "fly": "scythe", "call": "call_swift", "cliffs": true},
	"violet_green_swallow": {"chance": 0.22, "seasons": [0, 1], "hours": [7, 20], "max_ft": 9500,
		"flock": [2, 4], "alt": [22.0, 46.0], "speed": 95.0, "fly": "hawk", "open": true},
	"turkey_vulture": {"chance": 0.12, "seasons": [0, 1, 2], "hours": [10, 17], "max_ft": 6500,
		"flock": [1, 2], "alt": [110.0, 160.0], "speed": 34.0, "fly": "soar"},
	"red_tailed_hawk": {"chance": 0.1, "seasons": [0, 1, 2, 3], "hours": [9, 17], "max_ft": 8500,
		"flock": [1, 1], "alt": [100.0, 150.0], "speed": 38.0, "fly": "soar", "hawk": true},
}
## The look of each from below: wingspan (px), how far up the wings are
## held in a glide (a vulture's V), how far back the tips sweep (a
## swift's scythe), and its colors: wing, the light trailing edge seen from
## below (a vulture's silver flight feathers), and a mark on the body.
const LOOKS := {
	"common_raven": {"span": 27, "v": 0, "sweep": 1, "wing": Color("17161c"), "trail": Color("2a2a32"), "mark": Color("17161c"), "tail": 5},
	"white_throated_swift": {"span": 13, "v": 0, "sweep": 4, "wing": Color("26252c"), "trail": Color("26252c"), "mark": Color("f0efe8"), "tail": 1},
	"violet_green_swallow": {"span": 11, "v": 0, "sweep": 2, "wing": Color("2f4a40"), "trail": Color("2f4a40"), "mark": Color("f4f4ee"), "tail": 1},
	"turkey_vulture": {"span": 35, "v": 4, "sweep": 0, "wing": Color("1e1a1a"), "trail": Color("9a9590"), "mark": Color("b8433a"), "tail": 3},
	"red_tailed_hawk": {"span": 31, "v": 1, "sweep": 0, "wing": Color("6a4a32"), "trail": Color("e8dcc6"), "mark": Color("f0e6d4"), "tail": 3},
}
## A hawk's shadow this close sends the little ones under cover.
const HAWK_ALARM := 130.0
## Wind this strong (Wind.strength_now) and the ravens play in it, and the
## swallows and swifts stay down.
const WINDY := 1.15
## Hours after a high-country storm breaks when swallows and swifts come out
## to feed low over the wet ground.
const AFTER_STORM := [0.2, 1.4]

## Each bird: {kind, pos (its shadow on the ground), alt, vel, flap, time,
## roll, alarmed, turn}.
var _birds: Array[Dictionary] = []
var _timer := 2.0
var _rng := RandomNumberGenerator.new()
var _last_region: Node
var _had_any := false


func _ready() -> void:
	z_index = 30
	_rng.randomize()
	add_to_group("photo_subjects")
	var world := _world()
	if world and world.has_signal("seam_crossed"):
		world.seam_crossed.connect(_on_seam_crossed)


func _on_seam_crossed(shift: Vector2) -> void:
	Critters.shift_places(_birds, shift)
	_last_region = _region()


## What a camera pointed this way sees (Photos): each bird up where it flies.
func photo_subjects() -> Array:
	var out := []
	for bird in _birds:
		var info := FieldLog.get_animal(bird.kind)
		if not info.is_empty():
			out.append({"kind": "animal", "id": bird.kind, "name": str(info.get("name", "A bird")), "at": to_global(bird.pos - Vector2(0, bird.alt))})
	return out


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


func _view() -> Rect2:
	var camera := get_viewport().get_camera_2d()
	var size := get_viewport_rect().size
	if camera == null:
		return Rect2(Vector2.ZERO, size)
	var extent := size / camera.zoom
	return Rect2(camera.get_screen_center_position() - extent / 2.0, extent)


## The birds in the air now (for tests).
func birds() -> Array[Dictionary]:
	return _birds


## True if [param kind] could be over [param region_id] now: its season,
## its hours, its height, fair weather (or just after a storm, for the
## swallows and swifts), and the wind.
static func can_fly(kind: String, region_id: String, open_ground: bool) -> bool:
	var info: Dictionary = KINDS[kind]
	if not GameClock.season in info.seasons:
		return false
	var hour := GameClock.hour
	if hour < int(info.hours[0]) or hour >= int(info.hours[1]):
		return false
	if Climate.elevation() > int(info.max_ft):
		return false
	if info.get("cliffs", false) and not region_id in Falcons.CLIFFS:
		return false
	if info.get("open", false) and not open_ground:
		return false
	var small: bool = info.fly in ["scythe", "hawk"]
	if Weather.rain_now() > 0.0 or Weather.today().snow > 0.0:
		return false
	if small and Wind.strength_now() > WINDY + 0.2:
		return false
	return true


## How much likelier [param kind] is now than usual: swallows and swifts
## feed low after a storm, ravens play in a wind.
static func boost(kind: String) -> float:
	var since := Climate.since_storm()
	if kind in ["violet_green_swallow", "white_throated_swift"] and since >= AFTER_STORM[0] and since <= AFTER_STORM[1]:
		return 3.0
	if kind == "common_raven" and Wind.strength_now() > WINDY:
		return 1.8
	return 1.0


func _outdoors() -> bool:
	var region := _region()
	return region != null and not region.indoors


## True if much of the view is open meadow or water, where swallows hawk.
func _open_view(view: Rect2) -> bool:
	var critters := _critters()
	if critters == null:
		return false
	var open := 0
	for i in 12:
		var at := Vector2(_rng.randf_range(view.position.x, view.end.x), _rng.randf_range(view.position.y, view.end.y))
		if critters._kind_at(at) in [Critters.Terrain.MEADOW, Critters.Terrain.WET_MEADOW, Critters.Terrain.LAKE, Critters.Terrain.RIVER, Critters.Terrain.ALPINE, Critters.Terrain.LAWN]:
			open += 1
	return open >= 4


func _process(delta: float) -> void:
	var region := _region()
	if region != _last_region:
		_last_region = region
		_birds.clear()
		_timer = 2.0
	if _outdoors():
		_timer -= delta
		if _timer <= 0.0:
			_timer = CHECK_EVERY
			_try_spawn()
	if _birds.is_empty():
		if _had_any:
			_had_any = false
			queue_redraw()
		return
	var view := _view()
	for bird in _birds:
		_update(bird, delta, view)
	for i in range(_birds.size() - 1, -1, -1):
		var bird: Dictionary = _birds[i]
		if bird.time > 3.0 and not view.grow(90.0).has_point(bird.pos - Vector2(0, bird.alt)) and not view.grow(90.0).has_point(bird.pos):
			_birds.remove_at(i)
	_had_any = not _birds.is_empty()
	queue_redraw()


func _groups() -> int:
	var groups := {}
	for bird in _birds:
		groups[bird.group] = true
	return groups.size()


func _try_spawn() -> void:
	if _groups() >= MAX_GROUPS:
		return
	var region := _region()
	var here := region.region_id if region else ""
	var view := _view()
	var open := _open_view(view)
	var kinds := KINDS.keys()
	kinds.shuffle()
	for kind: String in kinds:
		if not can_fly(kind, here, open):
			continue
		if _rng.randf() < float(KINDS[kind].chance) * boost(kind):
			send(kind, view)
			return


## Sends a group of [param kind] across [param view] (also for tests and
## shots). Returns the birds.
func send(kind: String, view: Rect2) -> Array[Dictionary]:
	var info: Dictionary = KINDS[kind]
	var from_left := _rng.randf() < 0.5
	var group := _rng.randi()
	var count := _rng.randi_range(int(info.flock[0]), int(info.flock[1]))
	var y := _rng.randf_range(view.position.y + view.size.y * 0.3, view.end.y + 40.0)
	var speed: float = info.speed
	var dir := Vector2(1.0 if from_left else -1.0, _rng.randf_range(-0.35, 0.2)).normalized()
	var out: Array[Dictionary] = []
	for i in count:
		var lag := Vector2(-dir.x * (i * _rng.randf_range(14.0, 30.0)), _rng.randf_range(-14.0, 14.0) * i)
		var alt := _rng.randf_range(float(info.alt[0]), float(info.alt[1]))
		var x := view.position.x - 40.0 if from_left else view.end.x + 40.0
		var bird := {"kind": kind, "group": group, "pos": Vector2(x, y + alt) + lag, "alt": alt,
			"vel": dir * speed * _rng.randf_range(0.9, 1.1), "flap": _rng.randf() * 3.0, "time": 0.0,
			"roll": 0.0, "alarmed": false, "turn": (_rng.randf_range(0.35, 0.6) * (1 if _rng.randf() < 0.5 else -1)),
			"facing": 1 if from_left else -1, "seed": _rng.randf() * TAU}
		_birds.append(bird)
		out.append(bird)
	if info.has("call") and _rng.randf() < 0.6:
		Sound.play(str(info.call), -10.0, 0.08)
	return out


func _update(bird: Dictionary, delta: float, view: Rect2) -> void:
	var info: Dictionary = KINDS[bird.kind]
	bird.time += delta
	bird.flap += delta
	match str(info.fly):
		"row", "scythe":
			bird.pos += bird.vel * delta
			if info.fly == "row" and Wind.strength_now() > WINDY and bird.roll <= 0.0 and _rng.randf() < delta * 0.25:
				bird.roll = 0.6 # a raven's barrel roll, for the fun of it
		"hawk":
			# swallows loop and swerve low over the ground after insects
			bird.vel = bird.vel.rotated(sin(bird.time * 1.7 + bird.seed) * 2.4 * delta)
			bird.pos += bird.vel * delta
			bird.alt = clampf(bird.alt + sin(bird.time * 2.3 + bird.seed) * 18.0 * delta, 14.0, 60.0)
			if bird.time > 9.0:
				bird.vel = bird.vel.lerp(Vector2(signf(bird.vel.x) * 120.0, -30.0), delta)
		"soar":
			# a slow circle that drifts on across the view
			var drift := Vector2(float(bird.facing) * 16.0, -4.0)
			if bird.time < 14.0:
				bird.vel = bird.vel.rotated(bird.turn * delta)
				bird.pos += (bird.vel * 0.7 + drift) * delta
			else:
				# straightens out of the circle gradually (it used to jump)
				bird.vel = bird.vel.lerp(drift.normalized() * float(info.speed), 1.0 - exp(-0.8 * delta))
				bird.pos += (bird.vel * 0.7 + drift) * delta
	if absf(bird.vel.x) > 4.0:
		bird.facing = 1 if bird.vel.x > 0.0 else -1
	bird.roll = maxf(float(bird.roll) - delta, 0.0)
	if info.get("hawk", false) and not bird.alarmed and view.has_point(bird.pos):
		var critters := _critters()
		if critters and critters.alarm(bird.pos, HAWK_ALARM, "air") > 0:
			bird.alarmed = true


func _draw() -> void:
	for bird in _birds:
		_draw_shadow(bird)
	for bird in _birds:
		_draw_bird(bird)


## Its shadow on the ground: smaller and fainter the higher it flies.
func _draw_shadow(bird: Dictionary) -> void:
	var look: Dictionary = LOOKS[bird.kind]
	var fade := clampf(1.0 - float(bird.alt) / 220.0, 0.25, 0.9)
	var w := maxi(int(look.span * 0.8), 4)
	var p: Vector2 = bird.pos.round()
	draw_rect(Rect2(p + Vector2(-w / 2.0, 0).round(), Vector2(w, 2)), Color(0, 0, 0, 0.2 * fade))
	draw_rect(Rect2(p + Vector2(-2, -2), Vector2(4, 5)), Color(0, 0, 0, 0.16 * fade))


## The bird from below, a few pixels across: two wings out from a small
## body, held flat (a raven, a hawk) or in a V (a vulture), swept back to a
## scythe (a swift), beating or still for its way of flying.
func _draw_bird(bird: Dictionary) -> void:
	var info: Dictionary = KINDS[bird.kind]
	var look: Dictionary = LOOKS[bird.kind]
	var p: Vector2 = (bird.pos - Vector2(0, bird.alt)).round()
	var lift := 0.0 # how far the tips are raised this frame
	match str(info.fly):
		"row":
			var beat := fmod(float(bird.flap), 2.2)
			lift = (2.0 if fmod(beat * 4.0, 2.0) < 1.0 else -2.0) if beat < 0.9 else 0.0
		"scythe":
			lift = 2.0 if int(bird.flap * 18.0) % 2 == 0 else -1.0
			if fmod(float(bird.flap) + bird.seed, 1.4) > 0.9:
				lift = 0.0 # and a glide
		"hawk":
			var beat := fmod(float(bird.flap) + bird.seed, 1.0)
			lift = (2.0 if int(bird.flap * 14.0) % 2 == 0 else -1.0) if beat < 0.55 else 0.0
		"soar":
			# a vulture teeters side to side on its V; a hawk holds steady
			lift = 0.0
	var tilt := 0.0
	if bird.kind == "turkey_vulture":
		tilt = round(sin(float(bird.time) * 1.6 + bird.seed) * 1.4)
	if float(bird.roll) > 0.0:
		lift = -lift - 2.0 # wings over, belly up for a moment
	var half: int = int(look.span) / 2
	for side: int in [-1, 1]:
		for i in range(1, half + 1):
			var t := float(i) / float(half)
			var y := -float(look.v) * t - lift * t * t + float(look.sweep) * t * t + tilt * side * t
			var at := p + Vector2(side * i, round(y))
			# the leading edge, two pixels deep but at the tip; the
			# trailing edge (a vulture's silver flight feathers) under it
			var deep := 1 if t >= 0.85 else (3 if t < 0.5 and look.span > 20 else 2)
			draw_rect(Rect2(at, Vector2(1, deep)), look.wing)
			if t > 0.15 and t < 0.8:
				draw_rect(Rect2(at + Vector2(0, deep), Vector2(1, 1)), look.trail)
		if bird.kind == "common_raven" or bird.kind == "turkey_vulture":
			# fingered wingtips
			var tip := p + Vector2(side * (half + 1), round(-float(look.v) - lift + float(look.sweep) + tilt * side))
			draw_rect(Rect2(tip + Vector2(0, -1), Vector2(1, 1)), look.wing)
	# the body, head and tail
	draw_rect(Rect2(p + Vector2(-1, -1), Vector2(3, 4)), look.wing)
	draw_rect(Rect2(p + Vector2(0, -2), Vector2(1, 1)), look.mark)
	var tail: int = look.tail
	draw_rect(Rect2(p + Vector2(-(tail - 1) / 2, 3), Vector2(tail, 2)), look.wing)
	if bird.kind == "red_tailed_hawk":
		draw_rect(Rect2(p + Vector2(-1, 3), Vector2(3, 2)), Color("b8562e")) # the red tail
		draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 2)), look.mark) # pale belly
	elif bird.kind == "white_throated_swift":
		draw_rect(Rect2(p + Vector2(0, 0), Vector2(1, 2)), look.mark) # white down the front
	elif bird.kind == "violet_green_swallow":
		# white below, and the white saddlebags either side of the rump
		draw_rect(Rect2(p + Vector2(0, 0), Vector2(1, 2)), look.mark)
		draw_rect(Rect2(p + Vector2(-2, 2), Vector2(1, 1)), look.mark)
		draw_rect(Rect2(p + Vector2(2, 2), Vector2(1, 1)), look.mark)
